# Erasure runbook — request DSAR-2026-014 (Camille Rousseau)

**Deadline:** one month from receipt (GDPR art. 12.3) → 2027-01-01 (request received on 2026-12-01)
**Owner of the decision:** Sara Martin (Head of Sales, owner of customer data)   **DPO informed on:** 2026-12-01   **Executed by (custodian):** Ayoub (data engineer)
**Steward (inventory):** Karim Benali (Analytics Engineer)

## 1. Identify the person (all accounts!)
| System / table | How we searched | IDs found |
|---|---|---|
| raw.customers | customer_id given in the request + same email (camille.rousseau@orange.fr) + same phone + same name | 10423 and 11233 (second account created on 2025-06-20 with the same email / phone / address) |
| raw.support_tickets | customer_id in (10423, 11233) + search of her name and phone in the message text | tickets 30421 and 30422 (both on 10423) |
| raw.marketing_campaign_export | customer_id + email | 10423 (campaign spring_2026) |

She has **2 accounts**. If we only erase 10423, all her data stays in 11233.

## 2. Inventory of her data (use lineage from CTP 3 + your inventory from the CM 2 lab)
| Where | What | Action: DELETE / ANONYMISE / KEEP | Legal reason if kept | Rows |
|---|---|---|---|---|
| raw.customers | her 2 accounts (name, email, phone, birth date, address) | DELETE | - | 2 |
| raw.orders | her 9 orders (dates, amounts, status) | KEEP but customer_id set to NULL (no more link to her) | invoices must be kept 10 years (accounting obligation, French Code de commerce L123-22) | 9 |
| raw.order_items | products of her orders | KEEP (no personal data once the order is not linked to her) | same as orders | 15 |
| raw.payments | 9 payments | KEEP but card_last4 set to NULL | accounting obligation (10 years) - the card digits are not needed for that | 9 |
| raw.support_tickets | 2 tickets with her name, address and birth date in the text | DELETE | - | 2 |
| raw.marketing_campaign_export | 1 line (email, first name, campaign spring_2026) | DELETE + stop all marketing (art. 21) | - | 1 |
| analytics.* / dbt DuckDB file | analytics.customers (2) and analytics.orders (9) in PostgreSQL / stg, fct and dim tables in DuckDB | analytics: same as raw (DELETE customers / customer_id NULL on orders). DuckDB: rebuild with dbt build after the CSV files are fixed | same as orders | 2 + 9 (+ DuckDB) |
| CSV files, exports, OpenRefine projects | shopfast-kit/data/*.csv (customers / orders / tickets / marketing), 02_CTP2/customers_clean.csv, 04_CTP4/support_tickets_redacted.csv and pii_findings.csv, OpenRefine project of customers | DELETE her lines / delete the OpenRefine project - planned with the file owners (dbt reads the CSV files, so if we skip them she comes back in DuckDB) | - | to do |
| Backups and logs | database backups / application logs | KEEP until normal rotation (30 days), never restored to use her data | backups cannot be edited line by line - if a backup is restored we run this runbook again | - |

## 3. Execution (SQL file name, date, who)
- **File:** `erase_10423.sql` (tested first with ROLLBACK, then run for real)
- **Date:** 2026-12-01 09:00 UTC · **Who:** Ayoub (custodian), with the user shopfast_admin · decision by Sara Martin, DPO informed
- **How:** one transaction (BEGIN ... COMMIT), so if one step fails nothing changes. Her accounts are found by id 10423 + same email, so the 2nd account 11233 is handled too. `raw.customers` is deleted last because the other steps use it to find her.
- **Log:** every action is written in `governance.erasure_log` (request id, date, who, table, action, number of rows, reason). No name, no email and no customer_id in the log.

| Table | Action | Rows |
|---|---|---|
| raw.payments | ANONYMISE (card_last4 = NULL) | 9 |
| raw.orders | ANONYMISE (customer_id = NULL) | 9 |
| raw.order_items | KEEP | 15 |
| raw.support_tickets | DELETE | 2 |
| raw.marketing_campaign_export | DELETE | 1 |
| analytics.orders | ANONYMISE (customer_id = NULL) | 9 |
| analytics.customers | DELETE | 2 |
| raw.customers | DELETE | 2 |

**Still to do (outside the database):** delete her lines in the CSV copies (shopfast-kit/data, customers_clean.csv, support_tickets_redacted.csv, pii_findings.csv) and the OpenRefine project, then run `dbt build` so she also disappears from DuckDB. Planned with the file owners before 2026-12-15.

## 4. Verification (queries proving nothing is left, Presidio re-scan)
- `verify_10423.sql` (output in `verify_10423_output.txt`): 10 checks, all at **0** - ids, email / phone / name, orders linked to her, tickets (ids and free text), marketing export, analytics tables, masked and marketing views, and no personal data in the log. What we kept: 9 orders linked to nobody and 0 payments with card digits.
- `verify_presidio_10423.py`: Presidio re-scan of the 420 tickets left in PostgreSQL → 934 findings, **0 about her**.
- Lesson: the first re-scan found "camille pascal" and "camille.fouquet@...". These are other customers with the same first name. We must identify a person with several fields (email + phone + name), never with the first name only, or we could erase the wrong person.

## 5. Answer to the customer (5 lines: what was deleted, what is kept and why, until when)
> Hello Mrs Rousseau,
> We have deleted your two customer accounts (10423 and 11233), your 2 messages to customer service and your email address from our marketing lists: you will not receive any promotional email from us anymore.
> We have to keep the accounting record of your 9 orders (date, products, amount) for 10 years because of French accounting law, but they are no longer linked to your name, email or card. They will be deleted at the end of this period (2036).
> Some internal working copies of our files will be cleaned by 2026-12-15, and our backups are deleted automatically within 30 days; we will never restore them to use your data.
> If you have any question you can contact our DPO at privacy@shopfast.example. Best regards, the ShopFast privacy team.
