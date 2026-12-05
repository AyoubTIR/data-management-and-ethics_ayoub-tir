The v2 proposal cannot be merged: removing `amount` breaks the queries of fct_orders and Finance, the CI shows 1 ERROR, and it is a 2.0.0 change, not a 1.1.0.
In version 1.1.0 (15/12/2026), the payments team adds `amount_cents` as an optional field and keeps filling `amount` in euros, so nothing breaks.
Until 31/01/2027, `amount` is marked as deprecated and the consumers move their queries to `amount_cents`.
In version 2.0.0 (01/02/2027), `amount` is removed, `amount_cents` becomes required and the quality rules are rewritten in cents (max 200000, average 5000 to 100000).
Each step is a PR on the contract with the CI green and the approval of payments-team and finance-data (CODEOWNERS).
