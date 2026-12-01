# ShopFast — Data Retention Policy (draft)

**Version:** 0.1 · **Owner:** CDO · **Approved by DPO on:** 2026-12-01 · **Review:** every 12 months

## 1. Purpose and scope
GDPR art. 5.1.e (storage limitation) says we cannot keep personal data longer than we need it for its purpose. Today ShopFast keeps everything forever, which is a legal risk and makes every leak worse. This policy says how long each type of data is kept and what happens at the end.

It covers all ShopFast systems that hold customer data: the PostgreSQL database (schemas raw, analytics, governance), the dbt / DuckDB project, CSV exports and working files, OpenRefine projects, backups and logs.

## 2. Retention schedule
| Data category | Example tables | Retention period | Starts from | Legal or business reason | Action at the end (delete / anonymise / archive) |
|---|---|---|---|---|---|
| Customer account | raw.customers | 3 years | last activity of the customer (last order or last login) | no reason to keep an inactive customer (CNIL recommendation for customer data) | delete the account (same runbook as the erasure of 10423) |
| Orders & invoices | raw.orders, raw.payments | 10 years | end of the financial year of the order | accounting obligation (French Code de commerce L123-22) | delete. card_last4 is removed as soon as the refund period is over (13 months) |
| Support tickets | raw.support_tickets | 3 years | ticket closed | needed to follow a complaint or a dispute, after that no reason | delete (the free text can contain birth dates or bank details) |
| Marketing lists | raw.marketing_campaign_export | until consent is withdrawn, max 3 years | last contact with the customer (last click / order) | consent (art. 6.1.a) - an export is only for one campaign | delete the export 30 days after the campaign / stop sending at once if consent is withdrawn |
| Analytics aggregates | marts (fct_orders, dim_customers) | pseudonymised marts: same as the source tables / anonymised aggregates (groups of 5+ people): no limit | source data | business reporting - anonymised data is no longer personal data | rebuilt by dbt from the sources, so they follow the source deletions. Only aggregates with k >= 5 are kept long term |
| Logs & backups | database backups, application logs, governance.erasure_log | backups 30 days / logs 1 year / erasure log 5 years | creation date | backups for recovery / logs for security / erasure log to prove we did it (accountability) | backups and logs deleted automatically (rotation). The erasure log has no personal data so it can be kept as proof |

## 3. Legal hold
A legal hold stops a deletion when the data is needed for a dispute with a customer, a tax or audit control, or a police / court request.
- **Who decides:** only the DPO, after a request from the legal team or the management. A data engineer can never decide a hold alone, the engineer only records it in the table.
- **How it is recorded:** a line in a table `governance.legal_hold` (hold id, table, reason, who asked, start date, end date to review). No personal data in the reason, only a case number.
- **How it works:** the purge job reads this table and skips the rows that are on hold, and it writes in the log that rows were skipped because of the hold.
- **End:** every hold is reviewed every 3 months. When the case is closed the DPO removes the hold and the data is deleted at the next purge.

## 4. Roles (RACI)
R = does the work · A = accountable (only one per line) · C = consulted · I = informed

| Activity | Data Owner (ex. Sara Martin / Paul Girard) | DPO | Data Steward (Karim Benali) | Data Custodian (data engineer) | CDO |
|---|---|---|---|---|---|
| Define the retention periods | A | C | R | C | I |
| Approve the policy | C | A | I | I | R |
| Run the purge job (every month) | I | I | C | R | A |
| Check that the purge was done (audit) | I | A | R | C | I |
| Decide a legal hold | C | A | I | R | I |

## 5. Evidence
- Every purge and every erasure writes a line in `governance.erasure_log` (date, who, table, action, number of rows, reason). No name, no email and no customer_id in the log.
- Holds are recorded in `governance.legal_hold`, and the rows skipped because of a hold are also logged.
- Every month the Steward runs a check query: number of rows older than the retention period in each table must be 0, except the rows on hold.
- Once a year the DPO reviews the log and this policy and signs the new version.
