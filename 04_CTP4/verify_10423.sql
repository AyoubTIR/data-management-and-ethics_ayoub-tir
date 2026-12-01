-- CTP 4 - Exercise 4: proof that customer 10423 (and her 2nd account 11233) is erased. Read only.
-- docker exec -i shopfast-db psql -U shopfast_admin -d shopfast < verify_10423.sql
-- Every count must be 0 (except the kept accounting rows at the end).

SELECT 'raw.customers (ids)'               AS check_name, count(*) AS rows_left FROM raw.customers WHERE customer_id IN ('10423', '11233')
UNION ALL
SELECT 'raw.customers (email/phone/name)', count(*) FROM raw.customers
 WHERE lower(email) LIKE '%camille.rousseau%' OR phone LIKE '%12 48 93 27%' OR (lower(first_name) = 'camille' AND lower(last_name) = 'rousseau')
UNION ALL
SELECT 'raw.orders (linked to her)',        count(*) FROM raw.orders WHERE customer_id IN ('10423', '11233')
UNION ALL
SELECT 'raw.support_tickets (ids)',         count(*) FROM raw.support_tickets WHERE customer_id IN ('10423', '11233')
UNION ALL
SELECT 'raw.support_tickets (free text)',   count(*) FROM raw.support_tickets
 WHERE message ILIKE '%rousseau%' OR message ILIKE '%paul bert%' OR message LIKE '%12 48 93 27%' OR agent_notes LIKE '%1991-03-08%'
UNION ALL
SELECT 'raw.marketing_campaign_export',     count(*) FROM raw.marketing_campaign_export
 WHERE customer_id IN ('10423', '11233') OR lower(email) LIKE '%camille.rousseau%'
UNION ALL
SELECT 'analytics.customers',               count(*) FROM analytics.customers WHERE customer_id IN (10423, 11233)
UNION ALL
SELECT 'analytics.orders (linked to her)',  count(*) FROM analytics.orders WHERE customer_id IN (10423, 11233)
UNION ALL
SELECT 'views (masked / marketing)',        (SELECT count(*) FROM analytics.v_customers_masked WHERE customer_id IN (10423, 11233))
                                          + (SELECT count(*) FROM analytics.v_marketing_audience WHERE customer_id IN (10423, 11233))
UNION ALL
SELECT 'governance.erasure_log (PII in log)', count(*) FROM governance.erasure_log
 WHERE concat_ws(' ', table_name, action, reason) ~* '10423|11233|rousseau|camille|orange\.fr';

-- What we KEPT on purpose (accounting, 10 years): orders not linked to anybody, payments without card digits
SELECT 'kept: orders with customer_id NULL' AS kept, count(*) FROM raw.orders WHERE customer_id IS NULL
UNION ALL
SELECT 'kept: payments of those orders with card_last4', count(*) FROM raw.payments
 WHERE order_id IN (SELECT order_id FROM raw.orders WHERE customer_id IS NULL) AND card_last4 IS NOT NULL;

-- The log itself
SELECT log_id, request_id, executed_at, executed_by, table_name, action, rows_affected FROM governance.erasure_log ORDER BY log_id;
