-- DocTrack: a document due date cannot be later than the case deadline.
-- Run once, after the seed scripts.
USE doctrack_db;

-- Fix existing rows that break the rule
UPDATE doc_requests r
JOIN tickets t ON t.ticket_id = r.ticket_id
SET r.due_at = t.tat_due_at
WHERE r.due_at > t.tat_due_at;

DROP TRIGGER IF EXISTS trg_due_check_insert;
DROP TRIGGER IF EXISTS trg_due_check_update;

DELIMITER $$

CREATE TRIGGER trg_due_check_insert
BEFORE INSERT ON doc_requests
FOR EACH ROW
BEGIN
    IF NEW.due_at > (SELECT tat_due_at FROM tickets
                     WHERE ticket_id = NEW.ticket_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Document due date is after case deadline';
    END IF;
END$$

CREATE TRIGGER trg_due_check_update
BEFORE UPDATE ON doc_requests
FOR EACH ROW
BEGIN
    IF NEW.due_at > (SELECT tat_due_at FROM tickets
                     WHERE ticket_id = NEW.ticket_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Document due date is after case deadline';
    END IF;
END$$

DELIMITER ;
