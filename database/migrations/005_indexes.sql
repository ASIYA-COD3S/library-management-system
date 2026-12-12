USE kisii_library;

CREATE INDEX idx_books_title             ON books (title);
CREATE INDEX idx_authors_name            ON authors (name);
CREATE INDEX idx_copies_book_status      ON book_copies (book_id, status);
CREATE INDEX idx_loans_status_due        ON loans (status, due_date);
CREATE INDEX idx_fines_member_status     ON fines (member_id, status);
CREATE INDEX idx_reservations_book_status ON reservations (book_id, status);
CREATE INDEX idx_notifications_status    ON notifications (status);

-- check they exist
SELECT TABLE_NAME, INDEX_NAME, COLUMN_NAME
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'kisii_library' AND INDEX_NAME LIKE 'idx\_%'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;