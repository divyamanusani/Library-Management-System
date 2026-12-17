CREATE DATABASE IF NOT EXISTS library_management;
USE library_management;

-- 1. Users Table
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(15),
    role ENUM('Member', 'Librarian') DEFAULT 'Member',
    joined_date DATE DEFAULT (CURRENT_DATE),
    is_active BOOLEAN DEFAULT TRUE
);

-- 2. Authors Table
CREATE TABLE Authors (
    author_id INT AUTO_INCREMENT PRIMARY KEY,
    author_name VARCHAR(100) NOT NULL
);

-- 3. Categories Table
CREATE TABLE Categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(50) UNIQUE NOT NULL
);

-- 4. Books Table 
CREATE TABLE Books (
    book_id INT AUTO_INCREMENT PRIMARY KEY,
    isbn VARCHAR(20) UNIQUE NOT NULL,
    title VARCHAR(200) NOT NULL,
    author_id INT NOT NULL,
    category_id INT NOT NULL,
    published_year YEAR,
    FOREIGN KEY (author_id) REFERENCES Authors(author_id) ON DELETE RESTRICT,
    FOREIGN KEY (category_id) REFERENCES Categories(category_id) ON DELETE RESTRICT
);

-- 5. Book Copies Table 
CREATE TABLE Book_Copies (
    copy_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    status ENUM('Available', 'Issued', 'Damaged', 'Lost') DEFAULT 'Available',
    shelf_location VARCHAR(20),
    FOREIGN KEY (book_id) REFERENCES Books(book_id) ON DELETE CASCADE
);

-- 6. Transactions Table (Issuing & Returning)
CREATE TABLE Transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    copy_id INT NOT NULL,
    user_id INT NOT NULL,
    issue_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE NOT NULL,
    return_date DATE NULL,
    fine_amount DECIMAL(8, 2) DEFAULT 0.00,
    status ENUM('Active', 'Returned', 'Overdue') DEFAULT 'Active',
    FOREIGN KEY (copy_id) REFERENCES Book_Copies(copy_id) ON DELETE RESTRICT,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE RESTRICT
);

INSERT INTO Users (full_name, email, phone, role) VALUES
('Aarav Sharma', 'aarav@example.com', '9876543210', 'Member'),
('Priya Nair', 'priya@example.com', '9123456789', 'Member'),
('Vikram Rao', 'librarian@example.com', '9988776655', 'Librarian');

INSERT INTO Authors (author_name) VALUES
('Robert C. Martin'), ('R.K. Narayan'), ('Frank Herbert');

INSERT INTO Categories (category_name) VALUES
('Computer Science'), ('Fiction'), ('Sci-Fi');

INSERT INTO Books (isbn, title, author_id, category_id, published_year) VALUES
('9780132350884', 'Clean Code', 1, 1, 2008),
('9788185986173', 'Malgudi Days', 2, 2, 1943),
('9780441172719', 'Dune', 3, 3, 1965);

INSERT INTO Book_Copies (book_id, status, shelf_location) VALUES
(1, 'Available', 'CS-A1'),
(1, 'Available', 'CS-A2'),
(2, 'Available', 'FIC-B4'),
(3, 'Available', 'SF-C1');

START TRANSACTION;

-- 1. Create the transaction record (Copy ID 1 issued to User ID 1)
INSERT INTO Transactions (copy_id, user_id, issue_date, due_date, status)
VALUES (1, 1, CURRENT_DATE, DATE_ADD(CURRENT_DATE, INTERVAL 14 DAY), 'Active');

-- 2. Update the copy status
UPDATE Book_Copies 
SET status = 'Issued' 
WHERE copy_id = 1 AND status = 'Available';

COMMIT;

START TRANSACTION;

-- 1. Update transaction with return date and fine
UPDATE Transactions
SET 
    return_date = CURRENT_DATE,
    fine_amount = CASE 
        WHEN CURRENT_DATE > due_date THEN DATEDIFF(CURRENT_DATE, due_date) * 10.00
        ELSE 0.00 
    END,
    status = 'Returned'
WHERE transaction_id = 1 AND return_date IS NULL;

-- 2. Make the physical copy available again
UPDATE Book_Copies
SET status = 'Available'
WHERE copy_id = (SELECT copy_id FROM Transactions WHERE transaction_id = 1);

COMMIT;

SELECT 
    b.book_id,
    b.title,
    a.author_name,
    c.category_name,
    COUNT(bc.copy_id) AS total_copies,
    SUM(CASE WHEN bc.status = 'Available' THEN 1 ELSE 0 END) AS available_copies
FROM Books b
JOIN Authors a ON b.author_id = a.author_id
JOIN Categories c ON b.category_id = c.category_id
LEFT JOIN Book_Copies bc ON b.book_id = bc.book_id
GROUP BY b.book_id, b.title, a.author_name, c.category_name;


SELECT 
    t.transaction_id,
    u.full_name AS borrower,
    u.phone,
    b.title AS book_title,
    bc.copy_id,
    t.issue_date,
    t.due_date,
    DATEDIFF(CURRENT_DATE, t.due_date) AS days_overdue,
    (DATEDIFF(CURRENT_DATE, t.due_date) * 10.00) AS accrued_fine
FROM Transactions t
JOIN Users u ON t.user_id = u.user_id
JOIN Book_Copies bc ON t.copy_id = bc.copy_id
JOIN Books b ON bc.book_id = b.book_id
WHERE t.return_date IS NULL 
  AND t.due_date < CURRENT_DATE;
