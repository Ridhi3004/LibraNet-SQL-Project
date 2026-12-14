USE libranet;

DROP PROCEDURE IF EXISTS sp_issue_book_loan;
DROP PROCEDURE IF EXISTS sp_process_overdue_loans;
DROP PROCEDURE IF EXISTS sp_branch_operations_summary;
DROP PROCEDURE IF EXISTS reset_demo_data;
DROP PROCEDURE IF EXISTS menu;
DROP PROCEDURE IF EXISTS run;

DELIMITER //

CREATE PROCEDURE sp_issue_book_loan(
    IN p_member_id INT,
    IN p_isbn VARCHAR(13),
    IN p_copy_number INT,
    IN p_librarian_id INT,
    OUT p_status_msg VARCHAR(200)
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_expiry DATE;
    DECLARE v_fines INT DEFAULT 0;
    DECLARE v_loans INT DEFAULT 0;
    DECLARE v_copy_status VARCHAR(20);
    DECLARE v_days INT DEFAULT 14;
    DECLARE v_err TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_status_msg = CONCAT('Failed: ', v_err);
    END;

    START TRANSACTION;

    SELECT Member_Status, Membership_Expiry_Date INTO v_status, v_expiry
    FROM Member WHERE Member_ID = p_member_id FOR UPDATE;

    IF v_status IS NULL OR v_status <> 'Active' OR v_expiry < CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member inactive or expired.';
    END IF;

    SELECT COUNT(*) INTO v_fines FROM Fine f JOIN Loan l ON l.Loan_ID = f.Loan_ID
    WHERE l.Member_ID = p_member_id AND f.Payment_Status = 'Unpaid';
    IF v_fines > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member has unpaid fines.';
    END IF;

    SELECT COUNT(*) INTO v_loans FROM Loan
    WHERE Member_ID = p_member_id AND Loan_Status IN ('Active', 'Overdue');
    IF v_loans >= 5 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Maximum 5 active loans reached.';
    END IF;

    SELECT bc.Copy_Status, c.Max_Loan_Days INTO v_copy_status, v_days
    FROM Book_Copy bc JOIN Book b ON b.ISBN = bc.ISBN JOIN Category c ON c.Category_ID = b.Category_ID
    WHERE bc.ISBN = p_isbn AND bc.Copy_Number = p_copy_number FOR UPDATE;

    IF v_copy_status IS NULL OR v_copy_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Book copy is not available.';
    END IF;

    INSERT INTO Loan (Issue_Date, Due_Date, Loan_Status, Member_ID, Copy_ISBN, Copy_Number, Librarian_ID)
    VALUES (CURDATE(), DATE_ADD(CURDATE(), INTERVAL v_days DAY), 'Active', p_member_id, p_isbn, p_copy_number, p_librarian_id);

    UPDATE Book_Copy SET Copy_Status = 'Issued' WHERE ISBN = p_isbn AND Copy_Number = p_copy_number;

    COMMIT;
    SET p_status_msg = CONCAT('Issued copy #', p_copy_number, ' for ', v_days, ' days.');
END //

CREATE PROCEDURE sp_process_overdue_loans(
    IN p_audit_date DATE,
    OUT p_flagged_count INT,
    OUT p_total_fines DECIMAL(10,2)
)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_loan_id INT;
    DECLARE v_fine DECIMAL(8,2);
    DECLARE v_has_fine INT;

    DECLARE cur_overdue CURSOR FOR
        SELECT Loan_ID FROM Loan WHERE Loan_Status = 'Active' AND Due_Date < p_audit_date;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SET p_flagged_count = 0;
    SET p_total_fines = 0.00;

    OPEN cur_overdue;
    audit_loop: LOOP
        FETCH cur_overdue INTO v_loan_id;
        IF v_done = 1 THEN LEAVE audit_loop; END IF;

        UPDATE Loan SET Loan_Status = 'Overdue' WHERE Loan_ID = v_loan_id;
        SET v_fine = fn_calculate_loan_fine(v_loan_id, p_audit_date);

        SELECT COUNT(*) INTO v_has_fine FROM Fine WHERE Loan_ID = v_loan_id;
        IF v_has_fine = 0 AND v_fine > 0.00 THEN
            INSERT INTO Fine (Fine_Reason, Fine_Amount, Fine_Date, Payment_Status, Loan_ID)
            VALUES ('Overdue', v_fine, p_audit_date, 'Unpaid', v_loan_id);
        END IF;

        SET p_flagged_count = p_flagged_count + 1;
        SET p_total_fines = p_total_fines + v_fine;
    END LOOP;
    CLOSE cur_overdue;
END //

CREATE PROCEDURE sp_branch_operations_summary()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_br_id INT;
    DECLARE v_br_name VARCHAR(100);
    DECLARE v_staff INT;
    DECLARE v_copies INT;
    DECLARE v_loans INT;
    DECLARE v_val DECIMAL(12,2);

    DECLARE cur_branches CURSOR FOR SELECT Branch_ID, Branch_Name FROM Library_Branch ORDER BY Branch_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_branch_kpi;
    CREATE TEMPORARY TABLE tmp_branch_kpi (
        Branch_ID INT, Branch_Name VARCHAR(100), Active_Staff INT,
        Total_Copies INT, Active_Loans INT, Collection_Value DECIMAL(12,2)
    );

    OPEN cur_branches;
    br_loop: LOOP
        FETCH cur_branches INTO v_br_id, v_br_name;
        IF v_done = 1 THEN LEAVE br_loop; END IF;

        SELECT COUNT(*) INTO v_staff FROM Librarian WHERE Branch_ID = v_br_id AND Librarian_Status = 'Active';
        SELECT COUNT(*) INTO v_copies FROM Book_Copy bc JOIN Shelf s ON s.Shelf_ID = bc.Shelf_ID WHERE s.Branch_ID = v_br_id AND bc.Copy_Status <> 'Lost';
        SELECT COUNT(*) INTO v_loans FROM Loan l JOIN Librarian lib ON lib.Librarian_ID = l.Librarian_ID WHERE lib.Branch_ID = v_br_id AND l.Loan_Status IN ('Active', 'Overdue');
        SET v_val = fn_branch_collection_value(v_br_id);

        INSERT INTO tmp_branch_kpi VALUES (v_br_id, v_br_name, v_staff, v_copies, v_loans, v_val);
    END LOOP;
    CLOSE cur_branches;

    SELECT * FROM tmp_branch_kpi;
    DROP TEMPORARY TABLE IF EXISTS tmp_branch_kpi;
END //

CREATE PROCEDURE reset_demo_data()
BEGIN
    SET FOREIGN_KEY_CHECKS = 0;

    DELETE FROM Purchase;
    DELETE FROM Supplier;
    DELETE FROM Reservation;
    DELETE FROM Fine;
    DELETE FROM Loan;
    DELETE FROM Member_Phone;
    DELETE FROM Member;
    DELETE FROM Book_Author;
    DELETE FROM Book_Copy;
    DELETE FROM Book_Keyword;
    DELETE FROM Book;
    DELETE FROM Author;
    DELETE FROM Publisher;
    DELETE FROM Category;
    DELETE FROM Shelf;
    DELETE FROM Branch_Head;
    DELETE FROM Librarian;
    DELETE FROM Library_Branch;

    ALTER TABLE Library_Branch AUTO_INCREMENT = 1;
    ALTER TABLE Librarian AUTO_INCREMENT = 1;
    ALTER TABLE Shelf AUTO_INCREMENT = 1;
    ALTER TABLE Category AUTO_INCREMENT = 1;
    ALTER TABLE Publisher AUTO_INCREMENT = 1;
    ALTER TABLE Author AUTO_INCREMENT = 1;
    ALTER TABLE Member AUTO_INCREMENT = 1;
    ALTER TABLE Loan AUTO_INCREMENT = 1;
    ALTER TABLE Fine AUTO_INCREMENT = 1;
    ALTER TABLE Reservation AUTO_INCREMENT = 1;
    ALTER TABLE Supplier AUTO_INCREMENT = 1;
    ALTER TABLE Purchase AUTO_INCREMENT = 1;

    INSERT INTO Library_Branch (Branch_ID, Branch_Name, Branch_Street, Branch_Area, Branch_Pincode, City, Contact_Extension, Opening_Date, Branch_Status) VALUES
    (1, 'Central Library Chandigarh', 'Sector 14 Road', 'Sector 14', '160014', 'Chandigarh', '4101', '2012-08-01', 'Open'),
    (2, 'North Campus Branch', 'Block C, Highway 7', 'Rajpura', '140401', 'Patiala', '4205', '2018-07-15', 'Open');

    INSERT INTO Librarian (Librarian_ID, First_Name, Last_Name, Designation, Contact_Number, Email, Joining_Date, Shift_Type, Librarian_Status, Branch_ID) VALUES
    (1, 'Rajesh', 'Malhotra', 'Chief Librarian', '9814011001', 'rajesh@libranet.edu', '2015-03-10', 'Morning', 'Active', 1),
    (2, 'Simran', 'Kaur', 'Circulation Officer', '9814011002', 'simran@libranet.edu', '2019-06-01', 'Evening', 'Active', 1),
    (3, 'Anil', 'Deshmukh', 'Branch Librarian', '9814011003', 'anil@libranet.edu', '2018-09-12', 'Morning', 'Active', 2),
    (4, 'Priya', 'Nair', 'Library Assistant', '9814011004', 'priya@libranet.edu', '2021-01-20', 'Evening', 'Active', 2);

    INSERT INTO Branch_Head (Branch_ID, Librarian_ID, Head_Start_Date) VALUES
    (1, 1, '2016-04-01'),
    (2, 3, '2019-01-01');

    INSERT INTO Shelf (Shelf_ID, Floor_Number, Section_Label, Capacity, Shelf_Status, Branch_ID) VALUES
    (1, 1, 'CS-Core', 10, 'Active', 1),
    (2, 1, 'CS-Systems', 10, 'Active', 1),
    (3, 0, 'NC-Algorithms', 10, 'Active', 2),
    (4, 1, 'NC-Archive', 5, 'Under_Maintenance', 2);

    INSERT INTO Category (Category_ID, Category_Name, Description, Max_Loan_Days) VALUES
    (1, 'Algorithms', 'Algorithms and data structures', 14),
    (2, 'Database Systems', 'Relational databases and SQL', 14),
    (3, 'Operating Systems', 'OS architecture and kernels', 14),
    (4, 'Computer Networks', 'Networking protocols', 21);

    INSERT INTO Publisher (Publisher_ID, Publisher_Name, City, Contact_Email, Contact_Number) VALUES
    (1, 'MIT Press', 'Cambridge', 'orders@mitpress.edu', '01123450001'),
    (2, 'McGraw-Hill', 'New Delhi', 'support@mcgrawhill.in', '01123450002'),
    (3, 'Pearson India', 'Noida', 'sales@pearson.co.in', '01123450003'),
    (4, 'O''Reilly Media', 'Mumbai', 'info@oreilly.in', '01123450004');

    INSERT INTO Author (Author_ID, First_Name, Last_Name, Nationality, Birth_Year, Biography_Note) VALUES
    (1, 'Thomas', 'Cormen', 'American', 1956, 'Co-author of CLRS.'),
    (2, 'Abraham', 'Silberschatz', 'American', 1952, 'Database and OS author.'),
    (3, 'Andrew', 'Tanenbaum', 'American', 1944, 'Author of Modern Operating Systems.'),
    (4, 'Martin', 'Kleppmann', 'German', 1981, 'Distributed systems researcher.');

    INSERT INTO Book (ISBN, Title, Edition, Publication_Year, Language, Page_Count, Book_Status, Publisher_ID, Category_ID) VALUES
    ('9780262033848', 'Introduction to Algorithms', 3, 2009, 'English', 1312, 'Active', 1, 1),
    ('9780073523323', 'Database System Concepts', 6, 2010, 'English', 1376, 'Active', 2, 2),
    ('9780133591620', 'Modern Operating Systems', 4, 2014, 'English', 1136, 'Active', 3, 3),
    ('9780132126953', 'Computer Networks', 5, 2011, 'English', 960, 'Active', 3, 4);

    INSERT INTO Book_Keyword (ISBN, Keyword) VALUES
    ('9780262033848', 'Algorithms'),
    ('9780073523323', 'SQL'),
    ('9780133591620', 'Operating Systems'),
    ('9780132126953', 'TCP/IP');

    INSERT INTO Book_Copy (ISBN, Copy_Number, Copy_Status, Condition_Status, Acquisition_Date, Copy_Price, Shelf_ID) VALUES
    ('9780262033848', 1, 'Available', 'New', '2024-06-01', 950.00, 3),
    ('9780262033848', 2, 'Available', 'Good', '2024-06-01', 950.00, 3),
    ('9780073523323', 1, 'Available', 'Good', '2023-02-10', 1200.00, 1),
    ('9780133591620', 1, 'Available', 'Good', '2023-05-15', 950.00, 2),
    ('9780132126953', 1, 'Available', 'Worn', '2022-11-05', 1000.00, 2);

    INSERT INTO Book_Author (Author_ID, ISBN, Author_Role, Contribution_Order) VALUES
    (1, '9780262033848', 'Primary', 1),
    (2, '9780073523323', 'Primary', 1),
    (3, '9780133591620', 'Primary', 1),
    (3, '9780132126953', 'Primary', 1);

    INSERT INTO Member (Member_ID, First_Name, Middle_Name, Last_Name, Date_of_Birth, Gender, Email, Member_Street, Member_City, Member_State, Member_Pincode, Membership_Type, Registration_Date, Membership_Expiry_Date, Member_Status) VALUES
    (1, 'Aarav', NULL, 'Sharma', '2004-05-14', 'Male', 'aarav@chitkara.edu.in', 'Sector 15', 'Chandigarh', 'Punjab', '160015', 'Student', '2024-08-01', '2028-07-31', 'Active'),
    (2, 'Rohan', 'Kumar', 'Verma', '2003-11-22', 'Male', 'rohan@chitkara.edu.in', 'Model Town', 'Ludhiana', 'Punjab', '141002', 'Student', '2024-08-01', '2028-07-31', 'Active'),
    (3, 'Sneha', NULL, 'Patel', '1985-03-09', 'Female', 'sneha@chitkara.edu.in', 'Faculty Qtr B-14', 'Rajpura', 'Punjab', '140401', 'Faculty', '2020-07-15', '2029-07-14', 'Active'),
    (4, 'Meera', NULL, 'Singh', '2005-01-19', 'Female', 'meera@chitkara.edu.in', 'Hostel Block G', 'Rajpura', 'Punjab', '140401', 'Student', '2025-08-01', '2029-07-31', 'Active'),
    (5, 'Vikram', NULL, 'Joshi', '1990-09-27', 'Male', 'vikram@chitkara.edu.in', 'Staff Quarters 22', 'Chandigarh', 'Punjab', '160014', 'Staff', '2022-01-10', '2028-01-09', 'Active');

    INSERT INTO Member_Phone (Member_ID, Phone_Number) VALUES
    (1, '9876500001'),
    (2, '9876500002'),
    (3, '9876500003'),
    (4, '9876500004'),
    (5, '9876500005');

    INSERT INTO Loan (Loan_ID, Issue_Date, Due_Date, Return_Date, Renewal_Count, Loan_Status, Member_ID, Copy_ISBN, Copy_Number, Librarian_ID) VALUES
    (1, '2026-10-01', '2026-10-15', '2026-10-14', 0, 'Returned', 1, '9780262033848', 1, 1),
    (2, '2026-10-10', '2026-10-24', NULL, 0, 'Overdue', 1, '9780073523323', 1, 1),
    (3, '2026-11-05', '2026-11-19', NULL, 0, 'Overdue', 3, '9780133591620', 1, 2),
    (4, '2026-11-10', '2026-11-24', NULL, 0, 'Active', 4, '9780132126953', 1, 1),
    (5, '2026-11-01', '2026-11-15', '2026-11-18', 0, 'Returned', 2, '9780262033848', 2, 3);

    UPDATE Book_Copy SET Copy_Status = 'Issued'
    WHERE (ISBN = '9780073523323' AND Copy_Number = 1)
       OR (ISBN = '9780133591620' AND Copy_Number = 1)
       OR (ISBN = '9780132126953' AND Copy_Number = 1);

    INSERT INTO Fine (Fine_ID, Fine_Reason, Fine_Amount, Fine_Date, Payment_Status, Payment_Date, Payment_Mode, Payment_Reference, Loan_ID) VALUES
    (1, 'Overdue', 74.00, '2026-11-30', 'Unpaid', NULL, NULL, NULL, 2),
    (2, 'Overdue', 11.00, '2026-11-30', 'Paid', '2026-11-30', 'UPI', 'UPI-20261130', 3),
    (3, 'Overdue', 6.00, '2026-11-18', 'Paid', '2026-11-18', 'UPI', 'UPI-20261118', 5);

    INSERT INTO Reservation (Reservation_ID, Member_ID, ISBN, Reservation_Date, Queue_Position, Reservation_Status) VALUES
    (1, 2, '9780073523323', '2026-11-20', 1, 'Waiting'),
    (2, 5, '9780073523323', '2026-11-21', 2, 'Waiting'),
    (3, 4, '9780133591620', '2026-11-19', 1, 'Waiting');

    INSERT INTO Supplier (Supplier_ID, Supplier_Name, Contact_Person, Contact_Number, Sup_Street, Sup_City, Sup_State, Sup_Pincode, Rating, Supplier_Status) VALUES
    (1, 'Academic Book Distributors', 'Suresh Bansal', '9811022001', 'Ansari Road', 'New Delhi', 'Delhi', '110002', 5, 'Active'),
    (2, 'North India Text House', 'Kavita Mehra', '9815033002', 'Sector 17-E', 'Chandigarh', 'Punjab', '160017', 4, 'Active'),
    (3, 'Campus Technical Books', 'Deepak Garg', '9814044003', 'Industrial Area', 'Mohali', 'Punjab', '160055', 3, 'Active');

    INSERT INTO Purchase (Purchase_ID, Supplier_ID, ISBN, Purchase_Date, Quantity_Ordered, Unit_Cost) VALUES
    (1, 1, '9780262033848', '2024-05-20', 2, 880.00),
    (2, 1, '9780073523323', '2023-02-01', 1, 1050.00),
    (3, 2, '9780133591620', '2023-05-01', 1, 850.00);

    SET FOREIGN_KEY_CHECKS = 1;
    SELECT 'Demo data reset complete.' AS Status;
END //

CREATE PROCEDURE menu()
BEGIN
    SELECT 1 AS Option_No, 'View Book Availability & Active Loans' AS Action
    UNION ALL SELECT 2, 'UC1: Dynamic Fine & Branch Collection Value'
    UNION ALL SELECT 3, 'UC2: Transactional Book Issue'
    UNION ALL SELECT 4, 'UC3: Loan & Reservation Guard Triggers'
    UNION ALL SELECT 5, 'UC4: Return & Reservation Queue Sync'
    UNION ALL SELECT 6, 'UC5: Batch Overdue Loan Audit (Cursor)'
    UNION ALL SELECT 7, 'UC6: Shelf Guard & Branch KPI Summary'
    UNION ALL SELECT 8, 'Show Table Row Counts'
    UNION ALL SELECT 9, 'Reset Demo Data';
END //

CREATE PROCEDURE run(IN opt INT)
BEGIN
    DECLARE v_msg VARCHAR(200);
    DECLARE v_cnt INT DEFAULT 0;
    DECLARE v_tot DECIMAL(10,2) DEFAULT 0.00;

    IF opt = 1 THEN
        SELECT * FROM vw_book_availability;
        SELECT * FROM vw_active_loans;

    ELSEIF opt = 2 THEN
        SELECT l.Loan_ID, CONCAT(m.First_Name, ' ', m.Last_Name) AS Borrower,
               m.Membership_Type, l.Due_Date, l.Loan_Status,
               fn_calculate_loan_fine(l.Loan_ID, '2026-11-30') AS Computed_Fine
        FROM Loan l JOIN Member m ON m.Member_ID = l.Member_ID ORDER BY l.Loan_ID;

        SELECT Branch_ID, Branch_Name, fn_branch_collection_value(Branch_ID) AS Collection_Value
        FROM Library_Branch ORDER BY Branch_ID;

    ELSEIF opt = 3 THEN
        CALL sp_issue_book_loan(4, '9780262033848', 1, 3, v_msg);
        SELECT v_msg AS Valid_Issue_Result;
        CALL sp_issue_book_loan(1, '9780262033848', 2, 1, v_msg);
        SELECT v_msg AS Unpaid_Fine_Result;

    ELSEIF opt = 4 THEN
        BEGIN
            DECLARE v_err TEXT;
            DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            BEGIN
                GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
                SELECT v_err AS Trigger_Error_Caught;
            END;
            INSERT INTO Loan (Issue_Date, Due_Date, Member_ID, Copy_ISBN, Copy_Number, Librarian_ID)
            VALUES ('2026-11-25', '2026-12-09', 1, '9780073523323', 1, 1);
            INSERT INTO Reservation (Member_ID, ISBN, Reservation_Date)
            VALUES (2, '9780073523323', '2026-11-25');
        END;

    ELSEIF opt = 5 THEN
        UPDATE Loan SET Loan_Status = 'Returned', Return_Date = '2026-11-25' WHERE Loan_ID = 2;
        SELECT bc.ISBN, bc.Copy_Number, bc.Copy_Status, r.Reservation_ID, r.Reservation_Status
        FROM Book_Copy bc JOIN Reservation r ON r.ISBN = bc.ISBN
        WHERE bc.ISBN = '9780073523323' AND r.Reservation_ID = 1;

    ELSEIF opt = 6 THEN
        CALL sp_process_overdue_loans('2026-11-30', v_cnt, v_tot);
        SELECT v_cnt AS Flagged_Loans, v_tot AS Total_Fines;

    ELSEIF opt = 7 THEN
        BEGIN
            DECLARE v_err TEXT;
            DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
            BEGIN
                GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
                SELECT v_err AS Shelf_Trigger_Caught;
            END;
            INSERT INTO Book_Copy (ISBN, Copy_Number, Copy_Status, Condition_Status, Acquisition_Date, Copy_Price, Shelf_ID)
            VALUES ('9780262033848', 3, 'Available', 'New', '2026-11-25', 950.00, 4);
        END;
        CALL sp_branch_operations_summary();

    ELSEIF opt = 8 THEN
        SELECT 'Library_Branch' AS Table_Name, COUNT(*) AS Rows_Count FROM Library_Branch
        UNION ALL SELECT 'Librarian', COUNT(*) FROM Librarian
        UNION ALL SELECT 'Branch_Head', COUNT(*) FROM Branch_Head
        UNION ALL SELECT 'Shelf', COUNT(*) FROM Shelf
        UNION ALL SELECT 'Category', COUNT(*) FROM Category
        UNION ALL SELECT 'Publisher', COUNT(*) FROM Publisher
        UNION ALL SELECT 'Author', COUNT(*) FROM Author
        UNION ALL SELECT 'Book', COUNT(*) FROM Book
        UNION ALL SELECT 'Book_Keyword', COUNT(*) FROM Book_Keyword
        UNION ALL SELECT 'Book_Copy', COUNT(*) FROM Book_Copy
        UNION ALL SELECT 'Book_Author', COUNT(*) FROM Book_Author
        UNION ALL SELECT 'Member', COUNT(*) FROM Member
        UNION ALL SELECT 'Member_Phone', COUNT(*) FROM Member_Phone
        UNION ALL SELECT 'Loan', COUNT(*) FROM Loan
        UNION ALL SELECT 'Fine', COUNT(*) FROM Fine
        UNION ALL SELECT 'Reservation', COUNT(*) FROM Reservation
        UNION ALL SELECT 'Supplier', COUNT(*) FROM Supplier
        UNION ALL SELECT 'Purchase', COUNT(*) FROM Purchase;

    ELSEIF opt = 9 THEN
        CALL reset_demo_data();

    ELSE
        SELECT 'Invalid option. Use CALL menu();' AS Error;
    END IF;
END //

DELIMITER ;
