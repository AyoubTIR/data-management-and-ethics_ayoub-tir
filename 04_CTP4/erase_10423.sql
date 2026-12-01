-- CTP 4 - Exercise 4: erase customer 10423 (request DSAR-2026-014) - GDPR art. 17
-- Run as shopfast_admin:  docker exec -i shopfast-db psql -U shopfast_admin -d shopfast -v ON_ERROR_STOP=1 < erase_10423.sql
-- Everything is in ONE transaction: if one step fails, nothing is changed.
-- The log has NO personal data: no name, no email, no customer_id. Only the request id, the table, the action and the number of rows.

BEGIN;

-- 0. Log table (created once)
CREATE SCHEMA IF NOT EXISTS governance;
CREATE TABLE IF NOT EXISTS governance.erasure_log (
    log_id        serial PRIMARY KEY,
    request_id    text        NOT NULL,
    executed_at   timestamptz NOT NULL DEFAULT now(),
    executed_by   text        NOT NULL DEFAULT current_user,
    table_name    text        NOT NULL,
    action        text        NOT NULL,     -- DELETE / ANONYMISE / KEEP
    rows_affected int         NOT NULL,
    reason        text
);
REVOKE ALL ON governance.erasure_log FROM PUBLIC;

-- 1. Find ALL her accounts: the id of the request + every account with the same email
CREATE TEMP TABLE erase_ids ON COMMIT DROP AS
SELECT customer_id
FROM raw.customers
WHERE customer_id = '10423'
   OR lower(trim(email)) = (SELECT lower(trim(email)) FROM raw.customers WHERE customer_id = '10423');

CREATE TEMP TABLE erase_orders ON COMMIT DROP AS
SELECT order_id FROM raw.orders WHERE customer_id IN (SELECT customer_id FROM erase_ids);

-- 2. raw.payments: KEEP for accounting but remove the card digits
WITH a AS (UPDATE raw.payments SET card_last4 = NULL
           WHERE order_id IN (SELECT order_id FROM erase_orders) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'raw.payments', 'ANONYMISE (card_last4 = NULL)', count(*), 'kept 10 years - accounting obligation' FROM a;

-- 3. raw.orders: KEEP for accounting but remove the link to her
WITH a AS (UPDATE raw.orders SET customer_id = NULL
           WHERE order_id IN (SELECT order_id FROM erase_orders) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'raw.orders', 'ANONYMISE (customer_id = NULL)', count(*), 'kept 10 years - accounting obligation' FROM a;

-- 4. raw.order_items: nothing to change (no personal data once the order is not linked to her)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'raw.order_items', 'KEEP', count(*), 'no personal data - linked to anonymised orders'
FROM raw.order_items WHERE order_id IN (SELECT order_id FROM erase_orders);

-- 5. raw.support_tickets: DELETE (her name, address and birth date are in the text)
WITH d AS (DELETE FROM raw.support_tickets
           WHERE customer_id IN (SELECT customer_id FROM erase_ids) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'raw.support_tickets', 'DELETE', count(*), 'art. 17 - no legal reason to keep' FROM d;

-- 6. raw.marketing_campaign_export: DELETE (and no more marketing - art. 21)
WITH d AS (DELETE FROM raw.marketing_campaign_export
           WHERE customer_id IN (SELECT customer_id FROM erase_ids) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'raw.marketing_campaign_export', 'DELETE', count(*), 'art. 17 + art. 21 objection to marketing' FROM d;

-- 7. analytics.orders: same as raw.orders
WITH a AS (UPDATE analytics.orders SET customer_id = NULL
           WHERE order_id::text IN (SELECT order_id FROM erase_orders) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'analytics.orders', 'ANONYMISE (customer_id = NULL)', count(*), 'kept 10 years - accounting obligation' FROM a;

-- 8. analytics.customers: DELETE
WITH d AS (DELETE FROM analytics.customers
           WHERE customer_id::text IN (SELECT customer_id FROM erase_ids) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'analytics.customers', 'DELETE', count(*), 'art. 17 - no legal reason to keep' FROM d;

-- 9. raw.customers: DELETE her accounts (last, because the steps above use it to find her)
WITH d AS (DELETE FROM raw.customers
           WHERE customer_id IN (SELECT customer_id FROM erase_ids) RETURNING 1)
INSERT INTO governance.erasure_log (request_id, table_name, action, rows_affected, reason)
SELECT 'DSAR-2026-014', 'raw.customers', 'DELETE', count(*), 'art. 17 - both accounts' FROM d;

-- 10. Show what was done
SELECT table_name, action, rows_affected, reason FROM governance.erasure_log
WHERE request_id = 'DSAR-2026-014' ORDER BY log_id;

COMMIT;
