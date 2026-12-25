-- DocTrack: merchant SLA views
USE doctrack_db;

CREATE OR REPLACE VIEW v_sla_status AS
WITH latest AS (
    SELECT request_id, shared_at, review_status,
           ROW_NUMBER() OVER (
               PARTITION BY request_id
               ORDER BY shared_at DESC, submission_id DESC
           ) AS rn
    FROM doc_submissions
)
SELECT r.request_id, r.ticket_id, r.merchant_id, r.doc_type,
       r.investigator, r.requested_at, r.due_at,
       l.shared_at, l.review_status,
       CASE
           WHEN l.shared_at IS NOT NULL AND l.review_status <> 'Rejected' THEN
               IF(l.shared_at <= r.due_at, 'Met', 'Submitted late')
           WHEN r.due_at < NOW() THEN 'Breached'
           WHEN r.due_at <= NOW() + INTERVAL 24 HOUR THEN 'Due soon'
           ELSE 'Open'
       END AS sla_status
FROM doc_requests r
LEFT JOIN latest l
       ON l.request_id = r.request_id AND l.rn = 1;

-- On-time rate (Open and Due soon are not counted yet)
CREATE OR REPLACE VIEW v_sla_kpi AS
SELECT ROUND(100 * SUM(sla_status = 'Met') / COUNT(*), 1) AS sla_met_pct
FROM v_sla_status
WHERE sla_status IN ('Met', 'Submitted late', 'Breached');

GRANT SELECT ON doctrack_db.v_sla_status TO 'analyst_user'@'localhost';
GRANT SELECT ON doctrack_db.v_sla_kpi TO 'analyst_user'@'localhost';
