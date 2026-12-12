USE kisii_library;
START TRANSACTION;

-- 1. third book with a single copy (the "all copies out" case)
INSERT INTO books (title, isbn, author, publisher, publication_year, category)
VALUES ('Introduction to Algorithms', '9780000000003', 'Thomas H. Cormen', 'MIT Press', 2022, 'Computer Science');
SET @book3 = LAST_INSERT_ID();

INSERT INTO authors (name) VALUES ('Thomas H. Cormen');
INSERT INTO book_authors (book_id, author_id) VALUES (@book3, LAST_INSERT_ID());

INSERT INTO book_copies (book_id, library_id, copy_number, barcode, status)
VALUES (@book3, (SELECT MIN(id) FROM libraries), 1, 'KU-ALG-0001', 'borrowed');
SET @copy4 = LAST_INSERT_ID();

UPDATE book_copies SET status = 'borrowed' WHERE id IN (1, 2);

-- 2. loans: two active, one overdue, one returned late
INSERT INTO loans (copy_id, member_id, borrowed_at, due_date, returned_at, status, renewals, max_renewals, fine) VALUES
(1,      2, NOW() - INTERVAL 3 DAY,  NOW() + INTERVAL 11 DAY, NULL,                  'active',   0, 2, 0.00),
(@copy4, 5, NOW() - INTERVAL 5 DAY,  NOW() + INTERVAL 9 DAY,  NULL,                  'active',   0, 2, 0.00),
(2,      3, NOW() - INTERVAL 30 DAY, NOW() - INTERVAL 16 DAY, NULL,                  'overdue',  1, 2, 160.00),
(3,      4, NOW() - INTERVAL 40 DAY, NOW() - INTERVAL 26 DAY, NOW() - INTERVAL 20 DAY, 'returned', 0, 2, 60.00);

-- 3. fines: one unpaid, one paid
INSERT INTO fines (member_id, loan_id, type, amount, currency, status, due_date, paid_at, payment_method, payment_reference) VALUES
(3, (SELECT id FROM loans WHERE copy_id = 2 AND member_id = 3 ORDER BY id DESC LIMIT 1),
    'overdue', 160.00, 'KES', 'unpaid', NOW() + INTERVAL 7 DAY, NULL, NULL, NULL),
(4, (SELECT id FROM loans WHERE copy_id = 3 AND member_id = 4 ORDER BY id DESC LIMIT 1),
    'overdue', 60.00, 'KES', 'paid', NOW() - INTERVAL 19 DAY, NOW() - INTERVAL 18 DAY, 'M-Pesa', 'QJK1ABC234');

-- 4. reservation on the book that has no copy available
INSERT INTO reservations (book_id, member_id, expires_at) VALUES (@book3, 2, NULL);

-- 5. notifications: one pending, one sent
INSERT INTO notifications (member_id, channel, subject, message, status, sent_at) VALUES
(3, 'email', 'Overdue book reminder', 'Your loan is overdue. Please return the book and pay the fine.', 'pending', NULL),
(4, 'sms',   NULL,                    'We received your fine payment. Thank you.',                        'sent',    NOW() - INTERVAL 18 DAY);

COMMIT;

-- check
SELECT id, copy_id, member_id, status, open_copy_id FROM loans;
SELECT id, title, total_copies, available_copies FROM book_availability;