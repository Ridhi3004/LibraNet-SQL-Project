USE libranet;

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
('9780073523323', 1, 'Issued', 'Good', '2023-02-10', 1200.00, 1),
('9780133591620', 1, 'Issued', 'Good', '2023-05-15', 950.00, 2),
('9780132126953', 1, 'Issued', 'Worn', '2022-11-05', 1000.00, 2);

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
