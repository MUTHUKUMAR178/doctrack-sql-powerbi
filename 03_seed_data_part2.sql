-- Dummy data: merchants 11-50, requests 121-160. Run once.
USE doctrack_db;
SET @now = NOW();

DROP TEMPORARY TABLE IF EXISTS seed2;
CREATE TEMPORARY TABLE seed2 AS
WITH RECURSIVE nums AS (
    SELECT 11 AS mid
    UNION ALL
    SELECT mid + 1 FROM nums WHERE mid < 50
),
base AS (
    SELECT mid, mid % 10 AS k,
           CAST(IF(mid % 10 = 9,
                   @now - INTERVAL 10 HOUR,
                   @now - INTERVAL (100 + mid * 3) HOUR) AS DATETIME) AS req
    FROM nums
),
dues AS (
    SELECT mid, k, req,
           CAST(IF(k = 9,
                   @now + INTERVAL IF(mid % 20 = 19, 12, 72) HOUR,
                   req + INTERVAL 48 HOUR) AS DATETIME) AS due
    FROM base
)
SELECT mid, k, req, due,
       CAST(CASE
              WHEN k <= 5 THEN due - INTERVAL 6 HOUR
              WHEN k = 6 THEN due + INTERVAL 10 HOUR
              WHEN k = 7 THEN due + INTERVAL 30 HOUR
            END AS DATETIME) AS shared
FROM dues;

START TRANSACTION;

INSERT INTO merchants (merchant_id, merchant_name)
SELECT mid, CONCAT('Demo Merchant ', mid) FROM seed2;

INSERT INTO tickets (ticket_id, created_at, tat_due_at, closed_at)
SELECT CONCAT('TKT-', LPAD(mid + 10, 3, '0')),
       req - INTERVAL 1 HOUR,
       due + INTERVAL 24 HOUR,
       shared + INTERVAL 8 HOUR
FROM seed2;

INSERT INTO doc_requests
  (request_id, ticket_id, merchant_id, doc_type, investigator, requested_at, due_at)
SELECT mid + 110, CONCAT('TKT-', LPAD(mid + 10, 3, '0')), mid,
       ELT(1 + mid % 3, 'Invoice', 'Bank Statement', 'Delivery Proof'),
       IF(mid % 2 = 0, 'Analyst A', 'Analyst B'),
       req, due
FROM seed2;

INSERT INTO doc_submissions
  (request_id, shared_at, reviewed_at, review_status)
SELECT mid + 110, shared, shared + INTERVAL 5 HOUR, 'Accepted'
FROM seed2 WHERE shared IS NOT NULL;

COMMIT;
