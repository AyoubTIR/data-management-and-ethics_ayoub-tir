"""CTP 4 - Exercise 4: Presidio re-scan after the erasure of customer 10423.
Reads the support tickets that are left in PostgreSQL, scans them with Presidio
and checks that no finding belongs to Camille (name, phone, email, address, birth date).
Run from 04_CTP4:  python verify_presidio_10423.py
"""
import pandas as pd
import psycopg2
from presidio_analyzer import AnalyzerEngine, PatternRecognizer, Pattern
from presidio_analyzer.nlp_engine import NlpEngineProvider

nlp = NlpEngineProvider(nlp_configuration={"nlp_engine_name": "spacy",
                                           "models": [{"lang_code": "en", "model_name": "en_core_web_sm"}]}).create_engine()
analyzer = AnalyzerEngine(nlp_engine=nlp, supported_languages=["en"])
analyzer.registry.add_recognizer(PatternRecognizer(supported_entity="PHONE_NUMBER",
                                 patterns=[Pattern("intl_phone", r"\+\d{2}[\d .]{8,14}\d", 0.6)]))

con = psycopg2.connect(host="localhost", port=5432, dbname="shopfast", user="shopfast_admin", password="shopfast_admin")
tickets = pd.read_sql("select ticket_id, customer_id, message, agent_notes from raw.support_tickets", con).fillna("")
con.close()

# what we know about her (only used here to check, never written to a file or a log)
# (not "camille" alone: other customers have the same first name, ex. camille pascal)
her = ["rousseau", "12 48 93 27", "camille.rousseau@orange.fr", "paul bert", "1991-03-08"]

findings = []
for _, row in tickets.iterrows():
    for col in ["message", "agent_notes"]:
        for r in analyzer.analyze(text=row[col], language="en", score_threshold=0.4,
                                  entities=["PERSON", "PHONE_NUMBER", "EMAIL_ADDRESS", "LOCATION", "DATE_TIME"]):
            findings.append(row[col][r.start:r.end].lower())

about_her = [f for f in findings if any(h in f for h in her)]
print(f"Tickets left: {len(tickets)} (was 422) | tickets of 10423/11233: {tickets['customer_id'].isin(['10423', '11233']).sum()}")
print(f"Presidio findings in the remaining tickets: {len(findings)} | findings about Camille: {len(about_her)}")
print("RESULT:", "NOTHING LEFT ABOUT CUSTOMER 10423" if not about_her else f"STILL FOUND: {about_her}")
