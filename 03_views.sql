USE libranet;

CREATE OR REPLACE VIEW vw_active_loans AS
SELECT l.Loan_ID,
       CONCAT(m.First_Name, ' ', m.Last_Name) AS Borrower_Name,
       m.Membership_Type,
       b.ISBN,
       b.Title,
       l.Copy_Number,
       l.Issue_Date,
       l.Due_Date,
       l.Loan_Status
FROM Loan l
JOIN Member m ON m.Member_ID = l.Member_ID
JOIN Book b ON b.ISBN = l.Copy_ISBN
WHERE l.Loan_Status IN ('Active', 'Overdue');

CREATE OR REPLACE VIEW vw_book_availability AS
SELECT b.ISBN,
       b.Title,
       c.Category_Name,
       COUNT(bc.Copy_Number) AS Total_Copies,
       SUM(CASE WHEN bc.Copy_Status = 'Available' THEN 1 ELSE 0 END) AS Available_Copies,
       SUM(CASE WHEN bc.Copy_Status = 'Issued' THEN 1 ELSE 0 END) AS Issued_Copies
FROM Book b
JOIN Category c ON c.Category_ID = b.Category_ID
LEFT JOIN Book_Copy bc ON bc.ISBN = b.ISBN AND bc.Copy_Status <> 'Lost'
GROUP BY b.ISBN, b.Title, c.Category_Name;
