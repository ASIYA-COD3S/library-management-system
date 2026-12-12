USE kisii_library;
SET SQL_SAFE_UPDATES = 0;

-- 1. M-Pesa payments (POST /payments/mpesa/initiate returns a checkoutRequestId
--    that the M-Pesa callback must be matched to a fine)
CREATE TABLE IF NOT EXISTS payments (
  id                  INT NOT NULL AUTO_INCREMENT,
  fine_id             INT NOT NULL,
  phone               VARCHAR(20)  NOT NULL,
  amount              DECIMAL(10,2) NOT NULL,
  payment_method      VARCHAR(30)  NOT NULL DEFAULT 'M-Pesa',
  checkout_request_id VARCHAR(150) NULL,
  mpesa_receipt       VARCHAR(100) NULL,
  status              ENUM('pending','successful','failed') NOT NULL DEFAULT 'pending',
  paid_at             DATETIME NULL,
  created_at          TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_payments_checkout (checkout_request_id),
  KEY idx_payments_fine_status (fine_id, status),
  CONSTRAINT fk_payments_fine FOREIGN KEY (fine_id) REFERENCES fines (id),
  CONSTRAINT chk_payment_amount CHECK (amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. The spec only requires "title" when adding a book, so isbn and the
--    author text column must be allowed to be empty.
--    (UNIQUE on isbn still works: MySQL allows many NULLs.)
ALTER TABLE books
  MODIFY isbn   VARCHAR(20)  NULL,
  MODIFY author VARCHAR(150) NULL;

-- 3. The spec gives each book one categoryId
ALTER TABLE books
  ADD COLUMN category_id INT NULL AFTER publication_year,
  ADD CONSTRAINT fk_books_category
    FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL;

-- fill it from the existing book_categories links (lowest category id wins)
UPDATE books b
JOIN (SELECT book_id, MIN(category_id) AS category_id
      FROM book_categories GROUP BY book_id) bc ON bc.book_id = b.id
SET b.category_id = bc.category_id;

-- then from the old text column where a category with that name exists
UPDATE books b
JOIN categories c ON c.name = b.category
SET b.category_id = c.id
WHERE b.category_id IS NULL;

-- checks
SELECT id, title, isbn, author, category, category_id FROM books;
SELECT COUNT(*) AS payments_rows FROM payments;
