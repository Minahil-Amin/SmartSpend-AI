"""Trains the category classifier and saves it to category_model.pkl"""
import joblib
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report
from sklearn.model_selection import train_test_split
from sklearn.pipeline import make_pipeline

# 1. Load the data
df = pd.read_csv("data.csv")
print(f"Loaded {len(df)} examples\n")

# 2. Split: 80% to learn from, 20% to test on
X_train, X_test, y_train, y_test = train_test_split(
    df["text"], df["category"],
    test_size=0.2, random_state=42, stratify=df["category"],
)

# 3. Build the model
#    TF-IDF turns text into numbers (using small letter chunks,
#    so "Careem", "careem ride" and "Careeem" all look similar).
#    Logistic Regression learns which numbers mean which category.
model = make_pipeline(
    TfidfVectorizer(lowercase=True, analyzer="char_wb", ngram_range=(2, 4)),
   LogisticRegression(max_iter=1000, C=10),
)

# 4. Train
model.fit(X_train, y_train)

# 5. Test on data the model has NOT seen during training
predictions = model.predict(X_test)
print(f"Accuracy: {accuracy_score(y_test, predictions):.0%}\n")
print(classification_report(y_test, predictions))

# 6. Save the trained model to a file
joblib.dump(model, "category_model.pkl")
print("Model saved to category_model.pkl\n")

# 7. Try it on new sentences
examples = [
    "Careem ride to F-7",
    "KFC zinger meal",
    "daraz order",
    "PTCL bill",
    "Panadol",
    "Netflix subscription",
    "uni fee",
    "Foodpanda",
]
print("Try it yourself:")
for text in examples:
    category = model.predict([text])[0]
    confidence = model.predict_proba([text]).max()
    print(f"  {text:<22} -> {category:<14} ({confidence:.0%} sure)")