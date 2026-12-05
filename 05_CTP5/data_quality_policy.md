# ShopFast — Data Quality Policy (1 page)

**Version** 0.1 · **Owner** CDO · **Approved by the Data Council on** 2026-12-02 · **Review** every 12 months

## 1. Purpose
In November the payments team sent the amounts in cents instead of euros and nobody saw it, so the net revenue in the reports went from +889 645 € to -12.2 M€. With this policy our main data has an owner, written rules and tests, so a change like this is blocked before it goes into the reports.

## 2. Scope
For year 1 we only take the gold data: customers, orders, order_items and payments. Support tickets, marketing exports and working files are not in the scope for now, we will add them at the next review.

## 3. Principles (policy = WHAT, not HOW)
- Each gold dataset has a Data Owner who decides the rules and the thresholds.
- Gold data must be tested before anyone uses it.
- The rules are written in Git (data contracts and tests).
- A breaking change (field removed, new type or new unit) must be approved by the consumers first.
- We measure the quality every week with a scorecard and KPIs.

## 4. Standards (measurable rules that apply everywhere)
| Dimension | Standard | Threshold |
|---|---|---|
| Completeness | Mandatory fields are filled (ids, dates, amounts, email, country) | ≥ 99 % of rows |
| Uniqueness | Primary keys are unique (customer_id, order_id, payment_id) | 100 % |
| Validity | Values are in the allowed list or format (ISO dates, ISO country codes, amounts in euros with 2 decimals) | ≥ 99 % of rows |
| Timeliness | Each daily file is delivered before 06:00 Europe/Paris (SLA in the contract) | ≥ 95 % of days in a month |

## 5. Roles (RACI)
R = does the work · A = accountable (one per line) · C = consulted · I = informed

| Activity | Owner | Steward | Custodian | Data Council |
|---|---|---|---|---|
| Set the thresholds and allowed values | A | R | C | I |
| Write the tests and data contracts | C | A | R | I |
| Run the checks on every delivery (CI, GX) | I | C | A/R | I |
| Fix a data quality incident | A | R | R | I |
| Grant an exception to this policy | R | C | I | A |

## 6. Incident handling
We use the severity levels of CTP 2. The question is: does it break the money, the law or only a chart?

| Severity | Example | What we do | Who is alerted, how fast |
|---|---|---|---|
| Critical | duplicate payment_id, amount x100 | stop the load | Owner + Custodian within 1 h |
| High | order without a customer | load and put the rows in quarantine | Steward + Custodian within 1 day |
| Medium | date in the wrong format | fix it in the transform | Steward, next sprint |
| Low | missing phone number | count it in the scorecard | nobody, weekly scorecard |

## 7. Procedures (HOW — links)
- Data contract of payments: `05_CTP5/contracts/payments.yaml` (lint, test, breaking in CI)
- Great Expectations suites: `02_CTP2/gx_orders.py`, `02_CTP2/gx_payments.py`
- Quality scorecard: `02_CTP2/quality_scorecard.csv`
- Erasure runbook and retention policy: `04_CTP4/`

## 8. Exceptions and review
If a dataset can't reach a threshold, the Owner asks for an exception and the Data Council decides. It is written down and lasts 90 days max, after that the problem must be fixed or the exception asked again. The policy is reviewed every year.
