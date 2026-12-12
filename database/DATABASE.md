# Database Handoff: Kisii University Library API

- **Database:** MySQL 8.0, schema name `kisii_library`
- **Contract:** `library-openapi-spec.yaml` (canonical API contract)

This document is the database handoff for the backend and frontend groups.

## 1. Configuration names (no secret values in Git)

The backend reads these from environment variables or from a `.env` file that is listed in `.gitignore`. Only `.env.example`, with empty values, is committed.

| Name | Meaning |
|---|---|
| `DB_HOST` | Database server address (`localhost` for development) |
| `DB_PORT` | Database port (3306 by default) |
| `DB_NAME` | `kisii_library` |
| `DB_USER` | Database user for the API (not root) |
| `DB_PASSWORD` | Password for that user (never committed) |

## 2. Tables

| Table | Purpose | Key columns |
|---|---|---|
| `libraries` | Library locations | id, university, name, location |
| `members` | Students, staff and librarians | id, registration_number, first_name, last_name, email, password_hash, role, member_type, status, borrowing_limit |
| `authors` | Authors | id, name, bio |
| `categories` | Book categories | id, name, description |
| `books` | Catalogue records | id, title, isbn (optional), author (optional text), publisher, publication_year, category_id, description, shelf_location |
| `book_authors` | Links books to authors | book_id, author_id |
| `book_categories` | Older many-to-many link, kept for history. The API uses `books.category_id`. | book_id, category_id |
| `book_copies` | Each physical copy (copy 1 and copy 2 stay separate) | id, book_id, library_id, copy_number, barcode, status |
| `loans` | Borrowing records | id, copy_id, member_id, borrowed_at, due_date, returned_at, status, renewals, max_renewals |
| `reservations` | Holds on books | id, book_id, member_id, reserved_at, expires_at, status |
| `fines` | Money owed by members | id, member_id, loan_id, type, amount, currency, status, paid_at, payment_reference |
| `payments` | M-Pesa payment attempts for a fine | id, fine_id, phone, amount, payment_method, checkout_request_id, mpesa_receipt, status, paid_at |
| `notifications` | Email and SMS messages | id, member_id, channel, subject, message, status, sent_at |
| `book_availability` (view) | Books with total and available copy counts | id, title, total_copies, available_copies |

## 3. Integrity rules

1. These values are unique: book ISBN, copy barcode, member email, member registration number, category name and payment `checkout_request_id`.
2. A copy can have only one open loan at a time. `loans.open_copy_id` is unique and is filled automatically while a loan is open.
3. A member can have only one active (waiting or ready) reservation per book. `reservations.active_key` is unique.
4. Reservations, loans, fines and payments link to real records through foreign keys. A payment must belong to a fine.
5. A book has at most one category (`books.category_id`). Deleting a category leaves the book without one.
6. Allowed values:
   - `loans.status`: active, returned, overdue, lost
   - `reservations.status`: waiting, ready, fulfilled, cancelled
   - `fines.status`: unpaid, paid, waived
   - `payments.status`: pending, successful, failed
   - `notifications.status`: pending, sent, failed, and `channel`: email, sms
   - `book_copies.status`: available, borrowed, reserved, lost, damaged

### Borrowing a copy: `CALL borrow_book(book_id, member_id)`

It runs as one transaction, so if any step fails nothing is saved. It checks that the member exists and is active, has no unpaid fines and is under the borrowing limit, and that the book exists. It then locks one available copy, creates the loan (due in 14 days) and marks the copy as borrowed. On success it returns `loan_id` and `copy_id`. On failure it raises an error whose message is one of these codes:

| Error message | Suggested HTTP status |
|---|---|
| `MEMBER_NOT_FOUND`, `BOOK_NOT_FOUND` | 404 |
| `MEMBER_NOT_ACTIVE` | 403 |
| `UNPAID_FINES`, `BORROWING_LIMIT_REACHED`, `NO_COPIES_AVAILABLE` | 409 |

## 4. Known differences from the OpenAPI contract

These are open points for the backend group to map, or for the group to settle by changing the contract.

| Area | Database | Contract | Needed |
|---|---|---|---|
| Member role | student, librarian | member, librarian | Backend maps student to member |
| Member name | first_name and last_name | fullName | Backend joins and splits |
| Fine type | overdue, lost, damaged | reason: overdue, damage | Backend maps names; decide on lost |
| Fine status | unpaid, paid, waived | unpaid, paid | Decide whether to add waived to the contract |
| Loan status | active, returned, overdue, lost | active, returned, overdue | Decide whether to add lost to the contract |
| Loans | copy_id | bookId | Backend picks an available copy (use `borrow_book`) |
| Loans | renewals | renewalCount | Backend maps the name |
| Loans | due_date is a datetime | dueDate is a date | Backend formats the date |
| Fines | payment_reference | mpesaReceipt | Backend maps the name |
| Fines | created_at | issuedAt | Backend maps the name |
| Members | status: active, suspended, expired | isActive | Backend maps (active means true) |
| Members | registration_number may be empty | regNo is required | Give staff a number, or relax the contract |
| Payments | `payments.checkout_request_id` | `checkoutRequestId` | Backend stores it when the payment starts and matches the M-Pesa callback to it |
| Book copies | one row per copy in `book_copies` | `totalCopies` on a book | Backend adds or removes copy rows when `totalCopies` changes |

Resolved in migration 006: a book now has one `category_id`, and `isbn` and `author` are optional, so a book can be created with only a title, as the contract allows.

No database change will alter what the API returns without telling the backend group first.

## 5. Backup, restore and health

Back up (includes the stored procedure):

```bash
mysqldump -u <DB_USER> -p --routines --triggers kisii_library > backup_YYYY-MM-DD.sql
```

Restore into an empty schema:

```bash
mysql -u <DB_USER> -p kisii_library < backup_YYYY-MM-DD.sql
```

**Restore check:** after restoring, run `SELECT COUNT(*) FROM members;` (expect 5) and `CALL borrow_book(1, 4);` (it should create a loan, which you then delete).

**Health check:** for the API's `/health` operation, run `SELECT 1;`. The database field is "connected" when it succeeds.

**Logging:** never log `password_hash`, tokens or full member records. Log ids and error codes only.

## 6. Test data

All data is synthetic. The members are one librarian (Test Librarian) and four students (Student One to Student Four), with `example.com` email addresses. It covers these cases:

| Case | Example |
|---|---|
| Normal | Kenyan History: 3 copies, some available |
| Empty | Database System Concepts: no copies |
| Conflict | Introduction to Algorithms: the only copy is out, with a waiting reservation |
| Overdue | Student Two's loan with an unpaid fine |
| Paid fine | Student Three's returned loan with a paid fine |
| Notifications | One pending email and one sent SMS |
