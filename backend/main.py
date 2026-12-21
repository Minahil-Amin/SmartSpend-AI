"""SmartSpend AI backend: our ML model + Gemini behind a simple API."""
import json
import os
import re
import time
from pathlib import Path

import joblib
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from google import genai
from google.genai import types
from pydantic import BaseModel

from ml.forecast import forecast_month_total

# ---------- Setup ----------
load_dotenv()  # reads GEMINI_API_KEY from the .env file

BASE_DIR = Path(__file__).parent
# Hindi (Devanagari) or Urdu (Arabic) script characters
NON_LATIN = re.compile(r"[\u0600-\u06FF\u0900-\u097F]")
CATEGORIES = [
    "Food", "Transport", "Shopping", "Bills",
    "Health", "Education", "Entertainment", "Other",
]

# Tried in this order. If one is busy, we move to the next.
GEMINI_MODELS = [
    m.strip()
    for m in os.getenv(
        "GEMINI_MODELS",
        "gemini-3.8-flash,gemini-3.6-flash,gemini-3.5-flash-lite",
    ).split(",")
    if m.strip()
]

category_model = joblib.load(BASE_DIR / "ml" / "category_model.pkl")
gemini = genai.Client(
    api_key=os.getenv("GEMINI_API_KEY"),
    http_options=types.HttpOptions(timeout=20_000),  # 20 seconds per call
)

app = FastAPI(title="SmartSpend AI API", version="1.1")

# Lets the Flutter web version call this API from the browser
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def ask_gemini(prompt: str, config: types.GenerateContentConfig | None = None):
    """Calls Gemini with retry + fallback to other models when busy."""
    last_error = None
    for model in GEMINI_MODELS:
        for attempt in range(2):  # 2 tries per model
            try:
                return gemini.models.generate_content(
                    model=model, contents=prompt, config=config
                )
            except Exception as e:
                last_error = e
                print(f"[Gemini] {model} attempt {attempt + 1} failed: {e}")
                busy = any(
                    code in str(e)
                    for code in ("503", "429", "UNAVAILABLE", "RESOURCE_EXHAUSTED")
                )
                if not busy:
                    break  # a different problem: go straight to the next model
                time.sleep(1.5)
    raise HTTPException(
        status_code=503,
        detail=f"AI is busy right now, please try again. ({last_error})",
    )


# ---------- Request / response shapes ----------
class TextIn(BaseModel):
    text: str


class CategoryOut(BaseModel):
    category: str
    confidence: float


class ForecastIn(BaseModel):
    daily_totals: list[float]  # money spent on day 1, day 2, ...
    year: int
    month: int


class ForecastOut(BaseModel):
    spent_so_far: float
    predicted_total: float


class ReceiptIn(BaseModel):
    ocr_text: str


class ReceiptOut(BaseModel):
    merchant: str
    total: float
    date: str  # YYYY-MM-DD, or "" if not found
    category: str


class CoachIn(BaseModel):
    question: str
    summary: dict  # this month's spending, sent by the app


class CoachOut(BaseModel):
    answer: str


# ---------- Endpoints ----------
@app.get("/")
def health():
    """Quick check that the server is alive."""
    return {"status": "ok", "gemini_models": GEMINI_MODELS}


@app.post("/categorize", response_model=CategoryOut)
def categorize(body: TextIn):
    """Our own ML model: text -> category."""
    probs = category_model.predict_proba([body.text])[0]
    best = probs.argmax()
    return CategoryOut(
        category=str(category_model.classes_[best]),
        confidence=round(float(probs[best]), 2),
    )


@app.post("/forecast", response_model=ForecastOut)
def forecast(body: ForecastIn):
    """Our own ML model: predicts the month-end total."""
    if not body.daily_totals:
        raise HTTPException(status_code=400, detail="daily_totals is empty")
    predicted = forecast_month_total(body.daily_totals, body.year, body.month)
    return ForecastOut(
        spent_so_far=round(sum(body.daily_totals), 2),
        predicted_total=round(predicted, 2),
    )


@app.post("/parse-receipt", response_model=ReceiptOut)
def parse_receipt(body: ReceiptIn):
    """Gemini: understands messy receipt text and returns clean fields."""
    prompt = f"""You are reading text from a shop receipt. The text came from OCR,
so it may be messy, and item names and prices may be split into separate columns.

Return:
- merchant: the shop name
- total: the final amount paid (NOT the cash given, NOT the change)
- date: the receipt date as YYYY-MM-DD, or "" if there is none
- category: the best match from: {", ".join(CATEGORIES)}

Receipt text:
{body.ocr_text}"""

    response = ask_gemini(
        prompt,
        types.GenerateContentConfig(
            response_mime_type="application/json",
            response_schema=ReceiptOut,
            temperature=0,
        ),
    )
    result = response.parsed
    if result is None:
        raise HTTPException(status_code=502, detail="Gemini returned no result")
    if result.category not in CATEGORIES:
        result.category = "Other"
    return result


@app.post("/coach", response_model=CoachOut)
def coach(body: CoachIn):
    """Gemini: a friendly money coach that knows this month's spending."""
    prompt = f"""You are SmartSpend AI, a friendly money coach for young people in Pakistan.
The currency is PKR (Rs.).
LANGUAGE RULE: If the question is written in English, reply ONLY in English.
If it is written in Roman Urdu, reply ONLY in Roman Urdu. Never mix the two.
Always write with English (Latin) letters only. Never use Hindi or Urdu script.
Address the user in a gender-neutral way (do not say "bhai", "behen", "sir" or "madam").
Keep it short: at most 4 bullet points or 80 words.
Be practical and kind. Do not give investment advice.

The user's spending this month (JSON):
{json.dumps(body.summary)}

Question: {body.question}"""

    response = ask_gemini(prompt)
    answer = (response.text or "").strip()

    # Safety net: if Hindi/Urdu script slipped in, ask Gemini to rewrite it
    if NON_LATIN.search(answer):
        fix = ask_gemini(
            "Rewrite the text below using only English (Latin) letters. "
            "Keep the same meaning, the same language style and the bullet points. "
            "Return only the rewritten text.\n\n" + answer
        )
        answer = (fix.text or answer).strip()

    return CoachOut(answer=answer)