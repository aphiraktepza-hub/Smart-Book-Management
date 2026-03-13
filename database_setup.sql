-- 1. ตารางบทบาท
CREATE TABLE IF NOT EXISTS Roles (
    roleid INT PRIMARY KEY AUTO_INCREMENT,
    rolename VARCHAR(50) NOT NULL
);

-- 2. ตารางผู้ใช้งาน
CREATE TABLE IF NOT EXISTS Users (
    userid INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100),
    roleid INT,
    FOREIGN KEY (roleid) REFERENCES Roles(roleid)
);

-- 3. ตารางสมาชิก
CREATE TABLE IF NOT EXISTS Members (
    memberid INT PRIMARY KEY AUTO_INCREMENT,
    fullname VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    registerdate DATE,
    status VARCHAR(50)
);

-- 4. ตารางผู้แต่ง
CREATE TABLE IF NOT EXISTS Authors (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL
);

-- 5. ตารางหมวดหมู่
CREATE TABLE IF NOT EXISTS Categories (
    categoryid INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL
);

-- 6. ตารางหนังสือ
CREATE TABLE IF NOT EXISTS Books (
    bookid INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    isbn VARCHAR(20),
    publishyear INT,
    categoryid INT,
    authorid INT,
    FOREIGN KEY (categoryid) REFERENCES Categories(categoryid),
    FOREIGN KEY (authorid) REFERENCES Authors(id)
);

-- 7. ตารางสำเนาหนังสือ (เพราะหนังสือ 1 ชื่อเรื่อง อาจมีหลายเล่ม)
CREATE TABLE IF NOT EXISTS BookCopies (
    copyid INT PRIMARY KEY AUTO_INCREMENT,
    bookid INT,
    barcode VARCHAR(50) UNIQUE,
    status VARCHAR(50),
    FOREIGN KEY (bookid) REFERENCES Books(bookid)
);

-- 8. ตารางการจอง
CREATE TABLE IF NOT EXISTS Reservations (
    reservationid INT PRIMARY KEY AUTO_INCREMENT,
    memberid INT,
    bookid INT,
    reservationdate DATE,
    status VARCHAR(50),
    FOREIGN KEY (memberid) REFERENCES Members(memberid),
    FOREIGN KEY (bookid) REFERENCES Books(bookid)
);

-- 9. ตารางการยืม-คืน
CREATE TABLE IF NOT EXISTS BorrowRecords (
    borrowid INT PRIMARY KEY AUTO_INCREMENT,
    memberid INT,
    copyid INT,
    borrowdate DATE,
    duedate DATE,
    returndate DATE,
    fineamount DECIMAL(10,2),
    FOREIGN KEY (memberid) REFERENCES Members(memberid),
    FOREIGN KEY (copyid) REFERENCES BookCopies(copyid)
);

-- 10. ตารางการชำระค่าปรับ
CREATE TABLE IF NOT EXISTS FinePayments (
    paymentid INT PRIMARY KEY AUTO_INCREMENT,
    borrowid INT,
    paymentdate DATE,
    amount DECIMAL(10,2),
    paymentmethod VARCHAR(50),
    status VARCHAR(50),
    FOREIGN KEY (borrowid) REFERENCES BorrowRecords(borrowid)
);

USE SmartBook;
CREATE VIEW v_books_by_category AS
SELECT c.name AS category_name, COUNT(b.bookid) AS total_books
FROM Categories c
LEFT JOIN Books b ON c.categoryid = b.categoryid
GROUP BY c.name;

USE SmartBook;

-- 2. 10 อันดับหนังสือยอดฮิต
CREATE VIEW v_top_books AS
SELECT b.title, COUNT(br.borrowid) as borrow_count
FROM Books b
JOIN BookCopies bc ON b.bookid = bc.bookid
JOIN BorrowRecords br ON bc.copyid = br.copyid
GROUP BY b.title ORDER BY borrow_count DESC LIMIT 10;

-- 3. รายชื่อคนค้างส่งหนังสือ
CREATE VIEW v_overdue AS
SELECT m.fullname, b.title, br.duedate
FROM BorrowRecords br
JOIN Members m ON br.memberid = m.memberid
JOIN BookCopies bc ON br.copyid = bc.copyid
JOIN Books b ON bc.bookid = b.bookid
WHERE br.returndate IS NULL AND br.duedate < CURDATE();

USE SmartBook;

-- 4. สรุปยอดการยืมหนังสือรายเดือน
CREATE VIEW v_monthly_stats AS
SELECT DATE_FORMAT(borrowdate, '%Y-%m') AS month, COUNT(*) AS total_borrows
FROM BorrowRecords
GROUP BY month;

-- 5. รายชื่อสมาชิกที่ยืมหนังสือบ่อยที่สุด
CREATE VIEW v_active_members AS
SELECT m.fullname, COUNT(br.borrowid) AS total_borrowed
FROM Members m
JOIN BorrowRecords br ON m.memberid = br.memberid
GROUP BY m.fullname
ORDER BY total_borrowed DESC;

-- 6. ตรวจสอบสถานะและบาร์โค้ดของหนังสือทุกเล่ม
CREATE VIEW v_book_inventory AS
SELECT b.title, bc.barcode, bc.status
FROM Books b
JOIN BookCopies bc ON b.bookid = bc.bookid;

-- 7. สรุปรายได้จากค่าปรับแยกตามวิธีชำระเงิน
CREATE VIEW v_income_report AS
SELECT paymentmethod, SUM(amount) AS total_income
FROM FinePayments
WHERE status = 'Paid'
GROUP BY paymentmethod;

-- 8. รายชื่อการจองที่ยังรอดำเนินการ
CREATE VIEW v_pending_reservations AS
SELECT m.fullname, b.title, r.reservationdate
FROM Reservations r
JOIN Members m ON r.memberid = m.memberid
JOIN Books b ON r.bookid = b.bookid
WHERE r.status = 'Pending';

-- 9. รายชื่อผู้ใช้งานระบบและระดับสิทธิ์ (Role)
CREATE VIEW v_staff_list AS
SELECT u.username, u.email, r.rolename
FROM Users u
JOIN Roles r ON u.roleid = r.roleid;

-- 10. รายชื่อหนังสือที่ไม่เคยถูกยืมเลย (เพื่อวิเคราะห์การคัดออก)
CREATE VIEW v_stagnant_books AS
SELECT b.title
FROM Books b
LEFT JOIN BookCopies bc ON b.bookid = bc.bookid
LEFT JOIN BorrowRecords br ON bc.copyid = br.copyid
WHERE br.borrowid IS NULL;