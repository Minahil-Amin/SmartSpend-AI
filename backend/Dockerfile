# 1. Start from a small computer that already has Python 3.14
FROM python:3.14-slim

# 2. Work inside a folder called /app
WORKDIR /app

# 3. Install the packages from our shopping list
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 4. Copy our code (main.py, ml/ ...)
COPY . .

# 5. Hugging Face expects apps on port 7860
EXPOSE 7860
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "7860"]