USE libranet;

SELECT b.ISBN, b.Title, CONCAT(a.First_Name, ' ', a.Last_Name) AS Author, c.Category_Name
FROM Book b
JOIN Book_Author ba ON ba.ISBN = b.ISBN
JOIN Author a ON a.Author_ID = ba.Author_ID
JOIN Category c ON c.Category_ID = b.Category_ID;

SELECT Payment_Status, COUNT(*) AS Fine_Count, SUM(Fine_Amount) AS Total_Amount
FROM Fine
GROUP BY Payment_Status;

SELECT * FROM vw_book_availability;
SELECT * FROM vw_active_loans;

CALL menu();

CALL run(1);
CALL run(2);
CALL run(3);
CALL run(4);
CALL run(5);
CALL run(6);
CALL run(7);
CALL run(8);
CALL run(9);
