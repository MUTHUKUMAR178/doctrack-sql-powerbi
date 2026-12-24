CREATE DATABASE doctrack_db;
USE doctrack_db;
---- Table 1 for Merchant detilas 
CREATE TABLE merchants (
  merchant_id   INT PRIMARY KEY,
  merchant_name VARCHAR(100) NOT NULL
);
INSERT INTO merchants (merchant_id, merchant_name) VALUES
  (1, 'Demo Electronics'),
  (2, 'Sample Fashion'),
  (3, 'Test Travels'),
  (4, 'Relax Furnoture'),
  (5, 'Expo management');
SELECT * FROM merchants;
---- Table 2 for Merchant Merchant Tickets detilas  
CREATE TABLE tickets (
  ticket_id  VARCHAR(20) PRIMARY KEY,
  created_at DATETIME NOT NULL,
  tat_due_at DATETIME NOT NULL,
  closed_at  DATETIME NULL
);
INSERT INTO tickets VALUES
  ('TKT-001', '2026-12-14 09:30', '2026-12-17 09:30', '2026-12-16 11:00'),
  ('TKT-002', '2026-12-15 10:30', '2026-12-18 10:30', '2026-12-19 12:00'),
  ('TKT-003', '2026-12-16 08:30', '2026-12-21 08:30', NULL),
  ('TKT-004', '2026-12-13 04:45', '2026-12-21 08:30',NULL),
  ('TKT-005', '2026-12-13 04:45', '2026-12-16 04:45','2026-12-17 04:45');
SELECT ticket_id,
       TIMESTAMPDIFF(HOUR, created_at, closed_at) AS resolution_hours
FROM tickets;
SELECT * FROM tickets WHERE ticket_id = 'TKT-005';

SELECT ticket_id,
       CASE
         WHEN closed_at > tat_due_at THEN 'Breached'
         WHEN closed_at IS NOT NULL THEN 'Within TAT'
         WHEN NOW() > tat_due_at THEN 'Breached'
         ELSE 'Open'
       END AS tat_status
FROM tickets;

---- Table 3 for doc_request

CREATE TABLE doc_requests (
  request_id   INT PRIMARY KEY,
  ticket_id    VARCHAR(20) NOT NULL,
  merchant_id  INT NOT NULL,
  doc_type     VARCHAR(50) NOT NULL,
  investigator VARCHAR(50) NOT NULL,
  requested_at DATETIME NOT NULL,
  due_at       DATETIME NOT NULL,
  FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id),
  FOREIGN KEY (merchant_id) REFERENCES merchants(merchant_id)
); 

INSERT INTO doc_requests VALUES
  (101, 'TKT-001', 1, 'Invoice',        'Analyst A', '2026-12-14 10:00', '2026-12-16 10:00'),
  (102, 'TKT-002', 2, 'Delivery proof', 'Analyst B', '2026-12-15 11:00', '2026-12-17 11:00'),
  (103, 'TKT-003', 3, 'Invoice',        'Analyst A', '2026-12-16 09:00', '2026-12-18 09:00'),
  (104, 'TKT-004', 4, 'Bank statement', 'Analyst B', '2026-12-20 15:00', '2026-12-23 15:00'),
  (105, 'TKT-005', 5, 'Invoice',        'Analyst A', '2026-12-13 05:00', '2026-12-15 05:00');
  
SET SQL_SAFE_UPDATES = 0;
-- run your DELETE
SET SQL_SAFE_UPDATES = 1;

CREATE TABLE doc_submissions (
  submission_id INT AUTO_INCREMENT PRIMARY KEY,
  request_id    INT NOT NULL,
  shared_at     DATETIME NOT NULL,         
  reviewed_at   DATETIME NULL,             
  review_status VARCHAR(20) NOT NULL DEFAULT 'Pending', 
  reject_reason VARCHAR(200) NULL,
  FOREIGN KEY (request_id) REFERENCES doc_requests(request_id)
);

INSERT INTO doc_submissions (request_id, shared_at, reviewed_at, review_status, reject_reason) VALUES
  (101, '2026-12-15 14:00', '2026-12-15 17:00', 'Accepted', NULL),
  (102, '2026-12-18 09:00', '2026-12-18 15:00', 'Accepted', NULL),   -- shared after due_at (late)
  (103, '2026-12-17 10:00', '2026-12-17 16:00', 'Rejected', 'Blurry copy'),
  (105, '2026-12-14 06:00', '2026-12-16 09:00', 'Accepted', NULL);
  
  --- verify with joins which merchant responded with requested detilas 
  
  SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type,
       r.requested_at, s.shared_at, s.reviewed_at, s.review_status
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
LEFT JOIN doc_submissions s ON s.request_id = r.request_id
ORDER BY r.request_id;

--- excat results which ,erchant responded and which one not responded 

SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type,
       s.shared_at,
       CASE WHEN s.shared_at IS NULL THEN 'Not shared' ELSE s.review_status END AS doc_status
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
LEFT JOIN doc_submissions s ON s.request_id = r.request_id
ORDER BY r.request_id;

--- Merchant response time (request to document shared)

SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type,
       r.requested_at, s.shared_at,
       ROUND(TIMESTAMPDIFF(MINUTE, r.requested_at, s.shared_at) / 60, 1) AS merchant_response_hrs,
       CASE WHEN s.shared_at <= r.due_at THEN 'On time' ELSE 'Late' END AS doc_timeliness
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN doc_submissions s ON s.request_id = r.request_id
ORDER BY r.request_id;

--- Investigator review time (document shared to accept/reject)

SELECT r.request_id, r.ticket_id, r.investigator, s.review_status,
       s.shared_at, s.reviewed_at,
       ROUND(TIMESTAMPDIFF(MINUTE, s.shared_at, s.reviewed_at) / 60, 1) AS review_hrs
FROM doc_requests r
JOIN doc_submissions s ON s.request_id = r.request_id
WHERE s.reviewed_at IS NOT NULL
ORDER BY r.request_id;
---
SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       'Merchant has not shared' AS pending_reason,
       'Chase merchant' AS action_needed,
       r.due_at AS doc_due_at, t.tat_due_at,
       ROUND(TIMESTAMPDIFF(MINUTE, r.requested_at, NOW()) / 60, 1) AS hrs_waiting
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
LEFT JOIN doc_submissions s ON s.request_id = r.request_id
WHERE s.request_id IS NULL

UNION ALL

SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       'Shared, awaiting review', 'Review document',
       r.due_at, t.tat_due_at,
       ROUND(TIMESTAMPDIFF(MINUTE, s.shared_at, NOW()) / 60, 1)
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
JOIN doc_submissions s ON s.request_id = r.request_id
WHERE s.reviewed_at IS NULL

UNION ALL

SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       CONCAT('Rejected: ', s.reject_reason), 'Ask merchant to re-upload',
       r.due_at, t.tat_due_at,
       ROUND(TIMESTAMPDIFF(MINUTE, s.reviewed_at, NOW()) / 60, 1)
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
JOIN doc_submissions s ON s.request_id = r.request_id
WHERE s.review_status = 'Rejected'

ORDER BY tat_due_at;

--- one view for analyst 

CREATE OR REPLACE VIEW v_case_metrics AS
SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       r.requested_at, s.shared_at, s.reviewed_at, s.review_status,
       ROUND(TIMESTAMPDIFF(MINUTE, r.requested_at, s.shared_at) / 60, 1) AS merchant_response_hrs,
       ROUND(TIMESTAMPDIFF(MINUTE, s.shared_at, s.reviewed_at) / 60, 1)  AS review_hrs,
       ROUND(TIMESTAMPDIFF(MINUTE, t.created_at, t.closed_at) / 60, 1)   AS resolution_hrs,
       CASE WHEN s.request_id IS NULL THEN 'Not shared'
            ELSE s.review_status END AS doc_status,
       CASE WHEN s.shared_at <= r.due_at THEN 'On time'
            WHEN s.shared_at >  r.due_at THEN 'Late'
            ELSE NULL END AS doc_timeliness,
       CASE WHEN t.closed_at IS NOT NULL AND t.closed_at <= t.tat_due_at THEN 'Within TAT'
            WHEN t.closed_at IS NOT NULL THEN 'Breached'
            WHEN NOW() > t.tat_due_at THEN 'Open - Breached'
            ELSE 'Open - On track' END AS tat_status
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
LEFT JOIN doc_submissions s ON s.request_id = r.request_id;

SELECT * FROM v_case_metrics ORDER BY request_id;

SELECT investigator,
       COUNT(*) AS total_requests,
       ROUND(AVG(merchant_response_hrs), 1) AS avg_merchant_hrs,
       ROUND(AVG(review_hrs), 1)            AS avg_review_hrs,
       SUM(doc_status = 'Not shared')       AS awaiting_merchant,
       SUM(tat_status LIKE '%Breached')     AS tat_breaches
FROM v_case_metrics
GROUP BY investigator;

CREATE OR REPLACE VIEW v_investigator_summary AS
SELECT investigator,
       COUNT(*) AS total_requests,
       ROUND(AVG(merchant_response_hrs), 1) AS avg_merchant_hrs,
       ROUND(AVG(review_hrs), 1)            AS avg_review_hrs,
       SUM(doc_status = 'Not shared')       AS awaiting_merchant,
       SUM(tat_status LIKE '%Breached')     AS tat_breaches
FROM v_case_metrics
GROUP BY investigator;

SELECT * FROM v_investigator_summary;

--- simple view for investigator

CREATE OR REPLACE VIEW v_latest_submission AS
SELECT submission_id, request_id, shared_at, reviewed_at,
       review_status, reject_reason, attempts
FROM (
  SELECT s.*,
         ROW_NUMBER() OVER (PARTITION BY s.request_id
                            ORDER BY s.shared_at DESC, s.submission_id DESC) AS rn,
         COUNT(*)     OVER (PARTITION BY s.request_id) AS attempts
  FROM doc_submissions s
) x
WHERE rn = 1;

SELECT * FROM v_latest_submission ORDER BY request_id;

--- rebuild v_case_metrics so it uses the new helper view

CREATE OR REPLACE VIEW v_case_metrics AS
SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       r.requested_at, s.shared_at, s.reviewed_at, s.review_status, s.attempts,
       ROUND(TIMESTAMPDIFF(MINUTE, r.requested_at, s.shared_at) / 60, 1) AS merchant_response_hrs,
       ROUND(TIMESTAMPDIFF(MINUTE, s.shared_at, s.reviewed_at) / 60, 1)  AS review_hrs,
       ROUND(TIMESTAMPDIFF(MINUTE, t.created_at, t.closed_at) / 60, 1)   AS resolution_hrs,
       CASE WHEN s.request_id IS NULL THEN 'Not shared'
            ELSE s.review_status END AS doc_status,
       CASE WHEN s.shared_at <= r.due_at THEN 'On time'
            WHEN s.shared_at >  r.due_at THEN 'Late'
            ELSE NULL END AS doc_timeliness,
       CASE WHEN t.closed_at IS NOT NULL AND t.closed_at <= t.tat_due_at THEN 'Within TAT'
            WHEN t.closed_at IS NOT NULL THEN 'Breached'
            WHEN NOW() > t.tat_due_at THEN 'Open - Breached'
            ELSE 'Open - On track' END AS tat_status
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
LEFT JOIN v_latest_submission s ON s.request_id = r.request_id;

SELECT request_id, doc_status, attempts, merchant_response_hrs, review_hrs, resolution_hrs, doc_timeliness, tat_status
FROM v_case_metrics
ORDER BY request_id;

SELECT * FROM v_investigator_summary;

--- the pending follow-up list as a view

CREATE OR REPLACE VIEW v_pending_followups AS
SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       'Merchant has not shared' AS pending_reason,
       'Chase merchant' AS action_needed,
       r.due_at AS doc_due_at, t.tat_due_at,
       ROUND(TIMESTAMPDIFF(MINUTE, r.requested_at, NOW()) / 60, 1) AS hrs_waiting
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
LEFT JOIN v_latest_submission s ON s.request_id = r.request_id
WHERE s.request_id IS NULL

UNION ALL

SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       'Shared, awaiting review', 'Review document',
       r.due_at, t.tat_due_at,
       ROUND(TIMESTAMPDIFF(MINUTE, s.shared_at, NOW()) / 60, 1)
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
JOIN v_latest_submission s ON s.request_id = r.request_id
WHERE s.reviewed_at IS NULL

UNION ALL

SELECT r.request_id, r.ticket_id, m.merchant_name, r.doc_type, r.investigator,
       CONCAT('Rejected: ', s.reject_reason), 'Ask merchant to re-upload',
       r.due_at, t.tat_due_at,
       ROUND(TIMESTAMPDIFF(MINUTE, s.reviewed_at, NOW()) / 60, 1)
FROM doc_requests r
JOIN merchants m ON m.merchant_id = r.merchant_id
JOIN tickets t   ON t.ticket_id = r.ticket_id
JOIN v_latest_submission s ON s.request_id = r.request_id
WHERE s.review_status = 'Rejected';

SELECT * FROM v_pending_followups ORDER BY tat_due_at;

--- creating user id for analyst 

SELECT user, host FROM mysql.user WHERE user = 'analyst_user';

CREATE USER 'analyst_user'@'%' IDENTIFIED BY '<your_password>';
GRANT SELECT ON doctrack_db.v_investigator_summary TO 'analyst_user'@'%';
GRANT SELECT ON doctrack_db.v_case_metrics         TO 'analyst_user'@'%';
GRANT SELECT ON doctrack_db.v_latest_submission    TO 'analyst_user'@'%';
GRANT SELECT ON doctrack_db.v_pending_followups    TO 'analyst_user'@'%';

SELECT user, host FROM mysql.user WHERE user = 'analyst_user';

CREATE USER 'analyst_user'@'localhost' IDENTIFIED BY '<your_password>';

GRANT SELECT ON doctrack_db.v_investigator_summary TO 'analyst_user'@'localhost';
GRANT SELECT ON doctrack_db.v_case_metrics         TO 'analyst_user'@'localhost';
GRANT SELECT ON doctrack_db.v_latest_submission    TO 'analyst_user'@'localhost';
GRANT SELECT ON doctrack_db.v_pending_followups    TO 'analyst_user'@'localhost';

SHOW GRANTS FOR 'analyst_user'@'localhost';

---- test run 

DELIMITER $$

CREATE PROCEDURE sp_share_document(IN p_request_id INT)
BEGIN
  DECLARE v_exists INT DEFAULT 0;
  DECLARE v_status VARCHAR(20);

  SELECT COUNT(*) INTO v_exists
  FROM doc_requests WHERE request_id = p_request_id;

  IF v_exists = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Request not found';
  END IF;

  SET v_status = (SELECT review_status FROM v_latest_submission
                  WHERE request_id = p_request_id);

  IF v_status IS NOT NULL AND v_status <> 'Rejected' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Document already shared and not rejected';
  END IF;

  INSERT INTO doc_submissions (request_id, shared_at, review_status)
  VALUES (p_request_id, NOW(), 'Pending');
END$$

DELIMITER ;

CALL sp_share_document(104);
SELECT request_id, doc_status, attempts, merchant_response_hrs FROM v_case_metrics WHERE request_id = 104;

CALL sp_share_document(101);

CALL sp_share_document(999);

CALL sp_share_document(103);
SELECT request_id, doc_status, attempts FROM v_case_metrics WHERE request_id = 103;

SELECT submission_id, request_id, shared_at, review_status
FROM doc_submissions WHERE review_status = 'Pending';

DELETE FROM doc_submissions
WHERE submission_id = 104;

SELECT *
FROM doc_submissions
WHERE submission_id = 104;

SELECT * FROM doc_submissions
WHERE submission_id = 103;

---- review document procedure

DELIMITER $$

CREATE PROCEDURE sp_review_document(
  IN p_request_id INT,
  IN p_status     VARCHAR(20),
  IN p_reason     VARCHAR(200)
)
BEGIN
  DECLARE v_id INT DEFAULT NULL;
  DECLARE v_status VARCHAR(20) DEFAULT NULL;

  IF p_status IS NULL OR p_status NOT IN ('Accepted', 'Rejected') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status must be Accepted or Rejected';
  END IF;

  IF p_status = 'Rejected' AND (p_reason IS NULL OR TRIM(p_reason) = '') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reject reason is required';
  END IF;

  SET v_id = (SELECT submission_id FROM v_latest_submission
              WHERE request_id = p_request_id);
  SET v_status = (SELECT review_status FROM v_latest_submission
                  WHERE request_id = p_request_id);

  IF v_id IS NULL OR v_status <> 'Pending' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No pending document to review';
  END IF;

  UPDATE doc_submissions
  SET reviewed_at   = NOW(),
      review_status = p_status,
      reject_reason = IF(p_status = 'Rejected', p_reason, NULL)
  WHERE submission_id = v_id;
END$$

DELIMITER ;

CALL sp_review_document(104, 'Accepted', NULL);

CALL sp_review_document(103, 'Rejected', NULL);

CALL sp_review_document(103, 'Rejected', 'Wrong month');

CALL sp_review_document(101, 'Accepted', NULL);

SELECT request_id, doc_status, attempts, review_hrs
FROM v_case_metrics
WHERE request_id IN (103, 104);

SELECT request_id, merchant_name, pending_reason, action_needed, hrs_waiting
FROM v_pending_followups;
