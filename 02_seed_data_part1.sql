-- Dummy data: merchants 6-10, requests 106-120. Run once.
USE doctrack_db;
SET @now = NOW();

DROP TEMPORARY TABLE IF EXISTS seed;
CREATE TEMPORARY TABLE seed (
  n INT, mid INT, doc VARCHAR(50), inv VARCHAR(50),
  c INT, d INT, t INT, x INT, s INT, rv INT,
  st VARCHAR(20), why VARCHAR(200)
);

-- c..rv are hours from now (negative = past)
INSERT INTO seed VALUES
(106,6,'Invoice','Analyst A',-240,-192,-168,-180,-200,-190,'Accepted',NULL),
(107,7,'Bank Statement','Analyst B',-220,-172,-148,-160,-185,-170,'Accepted',NULL),
(108,8,'Delivery Proof','Analyst A',-200,-152,-128,-110,-160,-115,'Accepted',NULL),
(109,9,'Invoice','Analyst B',-180,-132,-108,-115,-140,-120,'Accepted',NULL),
(110,10,'Invoice','Analyst A',-160,-112,-88,-95,-130,-100,'Accepted',NULL),
(111,6,'Bank Statement','Analyst B',-96,-48,-24,-30,-60,-40,'Accepted',NULL),
(112,7,'Invoice','Analyst A',-72,-24,24,NULL,-30,NULL,'Pending',NULL),
(113,8,'Invoice','Analyst B',-150,-102,-78,-60,-90,-70,'Accepted',NULL),
(114,9,'Delivery Proof','Analyst A',-130,-82,-58,-40,-70,-50,'Accepted',NULL),
(115,10,'Bank Statement','Analyst B',-100,-52,-28,NULL,-60,-50,'Rejected','Blurred copy'),
(116,6,'Delivery Proof','Analyst A',-90,-42,-18,NULL,NULL,NULL,NULL,NULL),
(117,7,'Invoice','Analyst B',-60,-12,12,NULL,NULL,NULL,NULL,NULL),
(118,8,'Invoice','Analyst A',-30,18,42,NULL,NULL,NULL,NULL,NULL),
(119,9,'Bank Statement','Analyst B',-28,20,44,NULL,NULL,NULL,NULL,NULL),
(120,10,'Invoice','Analyst A',-2,70,94,NULL,NULL,NULL,NULL,NULL);

START TRANSACTION;

INSERT INTO merchants (merchant_id, merchant_name) VALUES
(6,'Demo Grocers'),(7,'Sample Pharmacy'),(8,'Test Gadgets'),
(9,'Mock Books'),(10,'Trial Fitness');

INSERT INTO tickets (ticket_id, created_at, tat_due_at, closed_at)
SELECT CONCAT('TKT-',LPAD(n-100,3,'0')), @now + INTERVAL c HOUR,
       @now + INTERVAL t HOUR, @now + INTERVAL x HOUR
FROM seed;

INSERT INTO doc_requests
  (request_id, ticket_id, merchant_id, doc_type, investigator, requested_at, due_at)
SELECT n, CONCAT('TKT-',LPAD(n-100,3,'0')), mid, doc, inv,
       @now + INTERVAL (c+1) HOUR, @now + INTERVAL d HOUR
FROM seed;

INSERT INTO doc_submissions
  (request_id, shared_at, reviewed_at, review_status, reject_reason)
SELECT n, @now + INTERVAL s HOUR, @now + INTERVAL rv HOUR, st, why
FROM seed WHERE s IS NOT NULL;

COMMIT;
