USE kisii_library;

ALTER TABLE authors ADD COLUMN bio TEXT NULL;

ALTER TABLE categories
  MODIFY name VARCHAR(100) NOT NULL,
  ADD COLUMN description TEXT NULL;

ALTER TABLE notifications
  ADD COLUMN subject VARCHAR(200) NULL AFTER channel;

ALTER TABLE books MODIFY title VARCHAR(255) NOT NULL;

ALTER TABLE members
  MODIFY registration_number VARCHAR(30) NULL,
  ADD COLUMN member_type ENUM('student','staff') NOT NULL DEFAULT 'student' AFTER role;