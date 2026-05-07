import logging
import pickle
from pathlib import Path
from typing import Optional
from sklearn.pipeline import Pipeline
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.naive_bayes import MultinomialNB

logger = logging.getLogger(__name__)

MODEL_PATH = Path(__file__).parent.parent / "ml_model.pkl"

# (merchant_keyword, category_name)
_SEED: list[tuple[str, str]] = [
    # Food & Dining
    ("swiggy", "Food & Dining"), ("zomato", "Food & Dining"), ("dominos", "Food & Dining"),
    ("domino", "Food & Dining"), ("pizza hut", "Food & Dining"), ("kfc", "Food & Dining"),
    ("mcdonald", "Food & Dining"), ("burger king", "Food & Dining"), ("subway", "Food & Dining"),
    ("starbucks", "Food & Dining"), ("cafe coffee day", "Food & Dining"), ("ccd", "Food & Dining"),
    ("haldiram", "Food & Dining"), ("barbeque", "Food & Dining"), ("restaurant", "Food & Dining"),
    ("biryani", "Food & Dining"), ("dhaba", "Food & Dining"), ("eatfit", "Food & Dining"),
    ("box8", "Food & Dining"), ("freshmenu", "Food & Dining"), ("hotel food", "Food & Dining"),
    ("dining", "Food & Dining"), ("canteen", "Food & Dining"), ("food", "Food & Dining"),
    # Groceries
    ("bigbasket", "Groceries"), ("grofers", "Groceries"), ("blinkit", "Groceries"),
    ("dmart", "Groceries"), ("reliance fresh", "Groceries"), ("more supermarket", "Groceries"),
    ("spencers", "Groceries"), ("nature basket", "Groceries"), ("zepto", "Groceries"),
    ("grocery", "Groceries"), ("supermarket", "Groceries"), ("kirana", "Groceries"),
    ("vegetables", "Groceries"), ("fruits", "Groceries"), ("milk booth", "Groceries"),
    # Transport
    ("uber", "Transport"), ("ola", "Transport"), ("rapido", "Transport"),
    ("metro card", "Transport"), ("bus", "Transport"), ("auto", "Transport"),
    ("meru", "Transport"), ("taxi", "Transport"), ("redbus", "Transport"),
    ("irctc", "Transport"), ("railway", "Transport"), ("make my trip", "Transport"),
    ("goibibo", "Transport"), ("easemytrip", "Transport"), ("indigo", "Transport"),
    ("air india", "Transport"), ("spicejet", "Transport"), ("vistara", "Transport"),
    ("flight", "Transport"), ("airport", "Transport"),
    # Fuel
    ("petroleum", "Fuel"), ("petrol pump", "Fuel"), ("diesel", "Fuel"),
    ("hp petrol", "Fuel"), ("indian oil", "Fuel"), ("iocl", "Fuel"),
    ("bpcl", "Fuel"), ("reliance petroleum", "Fuel"), ("bharat petroleum", "Fuel"),
    ("fuel station", "Fuel"), ("cng station", "Fuel"), ("hpcl", "Fuel"),
    # Shopping
    ("amazon", "Shopping"), ("flipkart", "Shopping"), ("myntra", "Shopping"),
    ("meesho", "Shopping"), ("snapdeal", "Shopping"), ("ajio", "Shopping"),
    ("nykaa", "Shopping"), ("tata cliq", "Shopping"), ("shoppers stop", "Shopping"),
    ("lifestyle store", "Shopping"), ("westside", "Shopping"), ("pantaloons", "Shopping"),
    ("shopping", "Shopping"), ("mall", "Shopping"), ("retail", "Shopping"),
    # Entertainment
    ("netflix", "Entertainment"), ("hotstar", "Entertainment"), ("amazon prime", "Entertainment"),
    ("spotify", "Entertainment"), ("gaana", "Entertainment"), ("zee5", "Entertainment"),
    ("sony liv", "Entertainment"), ("book my show", "Entertainment"), ("bookmyshow", "Entertainment"),
    ("inox", "Entertainment"), ("pvr", "Entertainment"), ("cinema", "Entertainment"),
    ("gaming", "Entertainment"), ("playstation", "Entertainment"), ("steam", "Entertainment"),
    # Health & Medical
    ("apollo pharmacy", "Health & Medical"), ("medplus", "Health & Medical"),
    ("1mg", "Health & Medical"), ("pharmeasy", "Health & Medical"),
    ("netmeds", "Health & Medical"), ("hospital", "Health & Medical"),
    ("clinic", "Health & Medical"), ("doctor", "Health & Medical"),
    ("pharmacy", "Health & Medical"), ("pathology", "Health & Medical"),
    ("diagnostic", "Health & Medical"), ("health checkup", "Health & Medical"),
    ("medibuddy", "Health & Medical"), ("practo", "Health & Medical"),
    # Utilities
    ("electricity", "Utilities"), ("bescom", "Utilities"), ("tata power", "Utilities"),
    ("adani electricity", "Utilities"), ("msedcl", "Utilities"), ("water bill", "Utilities"),
    ("broadband", "Utilities"), ("airtel", "Utilities"), ("jio recharge", "Utilities"),
    ("bsnl", "Utilities"), ("vodafone", "Utilities"), ("vi mobile", "Utilities"),
    ("recharge", "Utilities"), ("postpaid", "Utilities"), ("gas bill", "Utilities"),
    ("lpg cylinder", "Utilities"), ("piped gas", "Utilities"), ("igl", "Utilities"),
    ("internet", "Utilities"), ("dth recharge", "Utilities"),
    # Rent & Housing
    ("rent", "Rent & Housing"), ("housing society", "Rent & Housing"),
    ("maintenance society", "Rent & Housing"), ("emi home loan", "Rent & Housing"),
    ("home loan", "Rent & Housing"), ("property tax", "Rent & Housing"),
    # Education
    ("school fees", "Education"), ("college fees", "Education"), ("tuition", "Education"),
    ("coaching", "Education"), ("udemy", "Education"), ("coursera", "Education"),
    ("byju", "Education"), ("unacademy", "Education"), ("vedantu", "Education"),
    ("exam fee", "Education"), ("university fees", "Education"),
    # Insurance
    ("insurance premium", "Insurance"), ("lic premium", "Insurance"), ("max life", "Insurance"),
    ("hdfc life", "Insurance"), ("icici prudential", "Insurance"), ("bajaj allianz", "Insurance"),
    ("star health", "Insurance"), ("niva bupa", "Insurance"), ("health insurance", "Insurance"),
    # Investments
    ("mutual fund", "Investments"), ("sip investment", "Investments"), ("zerodha", "Investments"),
    ("groww", "Investments"), ("upstox", "Investments"), ("angel broking", "Investments"),
    ("fixed deposit", "Investments"), ("ppf deposit", "Investments"), ("nps", "Investments"),
    ("elss", "Investments"), ("demat", "Investments"),
    # Salary
    ("salary credit", "Salary"), ("payroll", "Salary"), ("wages", "Salary"),
    ("stipend", "Salary"), ("monthly salary", "Salary"),
    # Subscriptions
    ("subscription", "Subscriptions"), ("annual plan", "Subscriptions"),
    ("monthly plan", "Subscriptions"), ("apple subscription", "Subscriptions"),
    ("google one", "Subscriptions"), ("microsoft 365", "Subscriptions"),
    ("adobe", "Subscriptions"), ("dropbox", "Subscriptions"),
    # Personal Care
    ("salon", "Personal Care"), ("parlour", "Personal Care"), ("spa", "Personal Care"),
    ("haircut", "Personal Care"), ("beauty salon", "Personal Care"),
    # Gifts & Donations
    ("donation", "Gifts & Donations"), ("charity", "Gifts & Donations"),
    ("temple", "Gifts & Donations"), ("gift", "Gifts & Donations"),
    ("ngo", "Gifts & Donations"), ("pm cares", "Gifts & Donations"),
    # Other Income
    ("interest credit", "Other Income"), ("dividend", "Other Income"),
    ("cashback", "Other Income"), ("refund", "Other Income"),
]


class CategoryPredictor:
    def __init__(self):
        self._pipeline: Optional[Pipeline] = None
        self._load_or_train()

    def _load_or_train(self) -> None:
        if MODEL_PATH.exists():
            try:
                with open(MODEL_PATH, "rb") as f:
                    self._pipeline = pickle.load(f)
                logger.info("Loaded ML model from %s", MODEL_PATH)
                return
            except Exception:
                logger.warning("Failed to load saved ML model, retraining")
        self._train()

    def _train(self) -> None:
        texts = [t[0] for t in _SEED]
        labels = [t[1] for t in _SEED]
        self._pipeline = Pipeline([
            ("tfidf", TfidfVectorizer(ngram_range=(1, 2), analyzer="char_wb", min_df=1)),
            ("clf", MultinomialNB(alpha=0.3)),
        ])
        self._pipeline.fit(texts, labels)
        try:
            with open(MODEL_PATH, "wb") as f:
                pickle.dump(self._pipeline, f)
        except Exception:
            logger.warning("Could not save ML model to disk")
        logger.info("Trained ML categorization model on %d samples", len(texts))

    def predict(self, merchant: str, description: str = "") -> tuple[str, float]:
        if not self._pipeline:
            return "Other Expense", 0.0
        text = f"{merchant} {description}".lower().strip()
        if not text:
            return "Other Expense", 0.0
        try:
            proba = self._pipeline.predict_proba([text])[0]
            idx = int(proba.argmax())
            return str(self._pipeline.classes_[idx]), float(proba[idx])
        except Exception:
            return "Other Expense", 0.0

    def predict_batch(self, items: list[dict]) -> list[dict]:
        results = []
        for item in items:
            cat, conf = self.predict(item.get("merchant", ""), item.get("description", ""))
            results.append({**item, "suggested_category": cat, "confidence": round(conf, 4)})
        return results


_predictor: Optional[CategoryPredictor] = None


def get_predictor() -> CategoryPredictor:
    global _predictor
    if _predictor is None:
        _predictor = CategoryPredictor()
    return _predictor
