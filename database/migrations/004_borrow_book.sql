USE kisii_library;

DROP PROCEDURE IF EXISTS borrow_book;

DELIMITER $$
CREATE PROCEDURE borrow_book(IN p_book_id INT, IN p_member_id INT)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_limit INT;
  DECLARE v_open INT DEFAULT 0;
  DECLARE v_unpaid INT DEFAULT 0;
  DECLARE v_book INT;
  DECLARE v_copy_id INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT status, borrowing_limit INTO v_status, v_limit
    FROM members WHERE id = p_member_id FOR UPDATE;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MEMBER_NOT_FOUND';
  END IF;
  IF v_status <> 'active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MEMBER_NOT_ACTIVE';
  END IF;

  SELECT COUNT(*) INTO v_unpaid FROM fines
    WHERE member_id = p_member_id AND status = 'unpaid';
  IF v_unpaid > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'UNPAID_FINES';
  END IF;

  SELECT COUNT(*) INTO v_open FROM loans
    WHERE member_id = p_member_id AND returned_at IS NULL;
  IF v_open >= v_limit THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BORROWING_LIMIT_REACHED';
  END IF;

  SELECT id INTO v_book FROM books WHERE id = p_book_id;
  IF v_book IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'BOOK_NOT_FOUND';
  END IF;

  SELECT id INTO v_copy_id FROM book_copies
    WHERE book_id = p_book_id AND status = 'available'
    ORDER BY copy_number LIMIT 1 FOR UPDATE;
  IF v_copy_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'NO_COPIES_AVAILABLE';
  END IF;

  INSERT INTO loans (copy_id, member_id, borrowed_at, due_date, status, renewals, max_renewals, fine)
  VALUES (v_copy_id, p_member_id, NOW(), NOW() + INTERVAL 14 DAY, 'active', 0, 2, 0.00);
  SET @new_loan = LAST_INSERT_ID();

  UPDATE book_copies SET status = 'borrowed' WHERE id = v_copy_id;

  COMMIT;
  SELECT @new_loan AS loan_id, v_copy_id AS copy_id;
END$$
DELIMITER ;

-- test: Student Three (member 4) borrows Kenyan History (book 1). Copy 3 is the free one.
CALL borrow_book(1, 4);
SELECT id, copy_id, member_id, status, open_copy_id FROM loans;

-- clean up the test so your seed data stays as it was
SET @last = (SELECT MAX(id) FROM loans);
DELETE FROM loans WHERE id = @last;
UPDATE book_copies SET status = 'available' WHERE id = 3;