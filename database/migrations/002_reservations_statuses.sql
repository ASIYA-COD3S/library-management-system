USE kisii_library;
SET SQL_SAFE_UPDATES = 0;

-- 1. remove the old duplicate guard
ALTER TABLE reservations DROP INDEX pending_key;
ALTER TABLE reservations DROP COLUMN pending_key;

-- 2. temporarily allow old and new statuses together
ALTER TABLE reservations
  MODIFY status ENUM('pending','waiting','ready','fulfilled','expired','cancelled')
  NOT NULL DEFAULT 'waiting';

-- 3. convert existing rows
UPDATE reservations SET status = 'waiting'   WHERE status = 'pending';
UPDATE reservations SET status = 'cancelled' WHERE status = 'expired';

-- 4. final statuses, and allow an empty expiry date
ALTER TABLE reservations
  MODIFY status ENUM('waiting','ready','fulfilled','cancelled')
  NOT NULL DEFAULT 'waiting',
  MODIFY expires_at DATETIME NULL;

-- 5. new duplicate guard: one active reservation per member per book
ALTER TABLE reservations
  ADD COLUMN active_key VARCHAR(50)
    GENERATED ALWAYS AS (
      IF(status IN ('waiting','ready'), CONCAT(book_id,'-',member_id), NULL)
    ) STORED,
  ADD UNIQUE KEY active_key (active_key);

SELECT id, book_id, member_id, status, expires_at, active_key FROM reservations;