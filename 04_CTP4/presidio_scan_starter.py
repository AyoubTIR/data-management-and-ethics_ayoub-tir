"""CTP 4 - Exercise 1b STARTER: find PII hidden in free text with Microsoft Presidio.
Run from 04_CTP4:  python presidio_scan_starter.py
"""
import pandas as pd
from presidio_analyzer import AnalyzerEngine
from presidio_analyzer.nlp_engine import NlpEngineProvider
from presidio_analyzer.predefined_recognizers import PhoneRecognizer
from presidio_anonymizer import AnonymizerEngine
from presidio_anonymizer.entities import OperatorConfig
from presidio_analyzer import PatternRecognizer, Pattern

# 1. Small English model (fits 8 GB laptops). Default would download the large model.
nlp = NlpEngineProvider(nlp_configuration={"nlp_engine_name": "spacy",
                                           "models": [{"lang_code": "en", "model_name": "en_core_web_sm"}]}).create_engine()
analyzer = AnalyzerEngine(nlp_engine=nlp, supported_languages=["en"])
# TODO 2: the default phone recognizer only knows some countries (print PhoneRecognizer().supported_regions).
#         ShopFast also sells in Belgium and Spain: add PhoneRecognizer(supported_regions=["BE", "ES"]) to analyzer.registry.

analyzer.registry.add_recognizer(PhoneRecognizer(supported_regions=["BE", "ES"]))

# phones written in international format, even if the number is not "valid"
intl_phone = PatternRecognizer(supported_entity="PHONE_NUMBER",
    patterns=[Pattern("intl_phone", r"\+\d{2}[\d .]{8,14}\d", 0.6)])
analyzer.registry.add_recognizer(intl_phone)

# first name after "Thanks," at the end of a message
thanks_name = PatternRecognizer(supported_entity="PERSON",
    patterns=[Pattern("thanks_name", r"(?<=Thanks, )[A-ZÀ-Ý][a-zà-ÿ]+", 0.6)])
analyzer.registry.add_recognizer(thanks_name)

#ENTITIES = ["PERSON", "EMAIL_ADDRESS", "PHONE_NUMBER", "IBAN_CODE", "CREDIT_CARD", "DATE_TIME", "LOCATION"]
ENTITIES = {
    "message": ["PERSON", "EMAIL_ADDRESS", "PHONE_NUMBER", "IBAN_CODE", "CREDIT_CARD", "LOCATION"],
    "agent_notes": ["DATE_TIME", "PERSON", "PHONE_NUMBER"],
}

df = pd.read_csv("../shopfast-kit/data/support_tickets.csv", dtype=str).fillna("")

hits = []
for _, row in df.iterrows():
    for col in ["message", "agent_notes"]:
        for r in analyzer.analyze(text=row[col], language="en", entities=ENTITIES[col], score_threshold=0.4):
            hits.append({"ticket_id": row["ticket_id"], "column": col, "entity": r.entity_type,
                         "text": row[col][r.start:r.end], "score": round(r.score, 2)})
hits = pd.DataFrame(hits)
hits.to_csv("pii_findings.csv", index=False)
print(hits.groupby(["column", "entity"]).size().to_string())

# TODO 3: open pii_findings.csv. Look at 20 DATE_TIME and PERSON findings: how many are real PII? (precision)

# We checked 20 DATE_TIME and 20 PERSON findings. 
# DATE_TIME has a precision of 5% (1/20): almost all hits are order numbers or pieces of phone and card numbers, the only real one is a birth date in agent_notes. 
# PERSON is much better with 85% (17/20), the errors are street names or names cut in the wrong place. So we remove DATE_TIME from message and keep it only for agent_notes where agents write birth dates.

# TODO 4: tune ENTITIES per column to remove the false positives - and re-run
# Done

# TODO 5: redact the texts with presidio_anonymizer.AnonymizerEngine and save support_tickets_redacted.csv

anonymizer = AnonymizerEngine()

def redact(text, col):
    if not text:
        return text
    results = analyzer.analyze(text=text, language="en", entities=ENTITIES[col], score_threshold=0.4)
    return anonymizer.anonymize(text=text, analyzer_results=results).text

redacted = df.copy()
for col in ["message", "agent_notes"]:
    redacted[col] = df[col].map(lambda t: redact(t, col))
redacted.to_csv("support_tickets_redacted.csv", index=False)
print("Written: support_tickets_redacted.csv")
print(redacted[["message", "agent_notes"]].head(3).to_string())
