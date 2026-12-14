DROP DATABASE IF EXISTS libranet;
CREATE DATABASE libranet CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE libranet;

CREATE TABLE Library_Branch (
    Branch_ID INT AUTO_INCREMENT,
    Branch_Name VARCHAR(100) NOT NULL,
    Branch_Street VARCHAR(150) NOT NULL,
    Branch_Area VARCHAR(100) NOT NULL,
    Branch_Pincode VARCHAR(10) NOT NULL,
    City VARCHAR(50) NOT NULL DEFAULT 'Chandigarh',
    Contact_Extension VARCHAR(10) NULL,
    Opening_Date DATE NOT NULL,
    Branch_Status VARCHAR(20) NOT NULL DEFAULT 'Open',
    CONSTRAINT pk_branch PRIMARY KEY (Branch_ID),
    CONSTRAINT uq_branch_name UNIQUE (Branch_Name),
    CONSTRAINT chk_branch_status CHECK (Branch_Status IN ('Open','Temporarily_Closed','Closed'))
) ENGINE=InnoDB;

CREATE TABLE Librarian (
    Librarian_ID INT AUTO_INCREMENT,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Designation VARCHAR(50) NOT NULL,
    Contact_Number VARCHAR(15) NOT NULL,
    Email VARCHAR(100) NOT NULL,
    Joining_Date DATE NOT NULL,
    Shift_Type VARCHAR(20) NOT NULL,
    Librarian_Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    Branch_ID INT NOT NULL,
    CONSTRAINT pk_librarian PRIMARY KEY (Librarian_ID),
    CONSTRAINT uq_lib_contact UNIQUE (Contact_Number),
    CONSTRAINT uq_lib_email UNIQUE (Email),
    CONSTRAINT fk_lib_branch FOREIGN KEY (Branch_ID)
        REFERENCES Library_Branch(Branch_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_lib_shift CHECK (Shift_Type IN ('Morning','Evening')),
    CONSTRAINT chk_lib_status CHECK (Librarian_Status IN ('Active','On_Leave','Resigned'))
) ENGINE=InnoDB;

CREATE TABLE Branch_Head (
    Branch_ID INT NOT NULL,
    Librarian_ID INT NOT NULL,
    Head_Start_Date DATE NOT NULL,
    CONSTRAINT pk_branch_head PRIMARY KEY (Branch_ID),
    CONSTRAINT uq_head_librarian UNIQUE (Librarian_ID),
    CONSTRAINT fk_bh_branch FOREIGN KEY (Branch_ID)
        REFERENCES Library_Branch(Branch_ID) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_bh_librarian FOREIGN KEY (Librarian_ID)
        REFERENCES Librarian(Librarian_ID) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Shelf (
    Shelf_ID INT AUTO_INCREMENT,
    Floor_Number INT NOT NULL,
    Section_Label VARCHAR(50) NOT NULL,
    Capacity INT NOT NULL,
    Shelf_Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    Branch_ID INT NOT NULL,
    CONSTRAINT pk_shelf PRIMARY KEY (Shelf_ID),
    CONSTRAINT uq_shelf_location UNIQUE (Branch_ID, Section_Label, Floor_Number),
    CONSTRAINT fk_shelf_branch FOREIGN KEY (Branch_ID)
        REFERENCES Library_Branch(Branch_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_shelf_floor CHECK (Floor_Number >= 0),
    CONSTRAINT chk_shelf_capacity CHECK (Capacity > 0),
    CONSTRAINT chk_shelf_status CHECK (Shelf_Status IN ('Active','Under_Maintenance'))
) ENGINE=InnoDB;

CREATE TABLE Category (
    Category_ID INT AUTO_INCREMENT,
    Category_Name VARCHAR(50) NOT NULL,
    Description VARCHAR(255) NULL,
    Max_Loan_Days INT NOT NULL DEFAULT 14,
    CONSTRAINT pk_category PRIMARY KEY (Category_ID),
    CONSTRAINT uq_category_name UNIQUE (Category_Name),
    CONSTRAINT chk_cat_loandays CHECK (Max_Loan_Days BETWEEN 1 AND 60)
) ENGINE=InnoDB;

CREATE TABLE Publisher (
    Publisher_ID INT AUTO_INCREMENT,
    Publisher_Name VARCHAR(100) NOT NULL,
    City VARCHAR(50) NULL,
    Contact_Email VARCHAR(100) NULL,
    Contact_Number VARCHAR(15) NULL,
    CONSTRAINT pk_publisher PRIMARY KEY (Publisher_ID),
    CONSTRAINT uq_publisher_name UNIQUE (Publisher_Name)
) ENGINE=InnoDB;

CREATE TABLE Author (
    Author_ID INT AUTO_INCREMENT,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NULL,
    Nationality VARCHAR(50) NULL,
    Birth_Year INT NULL,
    Biography_Note TEXT NULL,
    CONSTRAINT pk_author PRIMARY KEY (Author_ID),
    CONSTRAINT chk_author_birthyear CHECK (Birth_Year IS NULL OR Birth_Year > 1000)
) ENGINE=InnoDB;

CREATE TABLE Book (
    ISBN VARCHAR(13) NOT NULL,
    Title VARCHAR(150) NOT NULL,
    Edition INT NOT NULL DEFAULT 1,
    Publication_Year INT NOT NULL,
    Language VARCHAR(30) NOT NULL DEFAULT 'English',
    Page_Count INT NOT NULL,
    Book_Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    Publisher_ID INT NOT NULL,
    Category_ID INT NOT NULL,
    CONSTRAINT pk_book PRIMARY KEY (ISBN),
    CONSTRAINT fk_book_publisher FOREIGN KEY (Publisher_ID)
        REFERENCES Publisher(Publisher_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_book_category FOREIGN KEY (Category_ID)
        REFERENCES Category(Category_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_book_edition CHECK (Edition > 0),
    CONSTRAINT chk_book_pubyear CHECK (Publication_Year >= 1800),
    CONSTRAINT chk_book_pages CHECK (Page_Count > 0),
    CONSTRAINT chk_book_status CHECK (Book_Status IN ('Active','Withdrawn'))
) ENGINE=InnoDB;

CREATE TABLE Book_Keyword (
    ISBN VARCHAR(13) NOT NULL,
    Keyword VARCHAR(50) NOT NULL,
    CONSTRAINT pk_book_keyword PRIMARY KEY (ISBN, Keyword),
    CONSTRAINT fk_bk_book FOREIGN KEY (ISBN)
        REFERENCES Book(ISBN) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Book_Copy (
    ISBN VARCHAR(13) NOT NULL,
    Copy_Number INT NOT NULL,
    Copy_Status VARCHAR(20) NOT NULL DEFAULT 'Available',
    Condition_Status VARCHAR(20) NOT NULL DEFAULT 'Good',
    Acquisition_Date DATE NOT NULL,
    Copy_Price DECIMAL(8,2) NOT NULL,
    Shelf_ID INT NOT NULL,
    CONSTRAINT pk_book_copy PRIMARY KEY (ISBN, Copy_Number),
    CONSTRAINT fk_copy_book FOREIGN KEY (ISBN)
        REFERENCES Book(ISBN) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_copy_shelf FOREIGN KEY (Shelf_ID)
        REFERENCES Shelf(Shelf_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_copy_status CHECK (Copy_Status IN ('Available','Issued','Reserved','Under_Repair','Lost')),
    CONSTRAINT chk_copy_condition CHECK (Condition_Status IN ('New','Good','Worn','Damaged')),
    CONSTRAINT chk_copy_price CHECK (Copy_Price > 0.00)
) ENGINE=InnoDB;

CREATE TABLE Book_Author (
    Author_ID INT NOT NULL,
    ISBN VARCHAR(13) NOT NULL,
    Author_Role VARCHAR(30) NOT NULL DEFAULT 'Primary',
    Contribution_Order INT NOT NULL DEFAULT 1,
    CONSTRAINT pk_book_author PRIMARY KEY (Author_ID, ISBN),
    CONSTRAINT fk_ba_author FOREIGN KEY (Author_ID)
        REFERENCES Author(Author_ID) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ba_book FOREIGN KEY (ISBN)
        REFERENCES Book(ISBN) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_ba_role CHECK (Author_Role IN ('Primary','Co-author','Editor')),
    CONSTRAINT chk_ba_order CHECK (Contribution_Order >= 1)
) ENGINE=InnoDB;

CREATE TABLE Member (
    Member_ID INT AUTO_INCREMENT,
    First_Name VARCHAR(50) NOT NULL,
    Middle_Name VARCHAR(50) NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Date_of_Birth DATE NOT NULL,
    Gender VARCHAR(10) NOT NULL,
    Email VARCHAR(100) NOT NULL,
    Member_Street VARCHAR(150) NOT NULL,
    Member_City VARCHAR(50) NOT NULL DEFAULT 'Chandigarh',
    Member_State VARCHAR(50) NOT NULL DEFAULT 'Punjab',
    Member_Pincode VARCHAR(10) NOT NULL,
    Membership_Type VARCHAR(20) NOT NULL DEFAULT 'Student',
    Registration_Date DATE NOT NULL,
    Membership_Expiry_Date DATE NOT NULL,
    Member_Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_member PRIMARY KEY (Member_ID),
    CONSTRAINT uq_member_email UNIQUE (Email),
    CONSTRAINT chk_member_gender CHECK (Gender IN ('Male','Female','Other')),
    CONSTRAINT chk_member_type CHECK (Membership_Type IN ('Student','Faculty','Staff')),
    CONSTRAINT chk_member_status CHECK (Member_Status IN ('Active','Suspended','Expired')),
    CONSTRAINT chk_member_expiry CHECK (Membership_Expiry_Date > Registration_Date)
) ENGINE=InnoDB;

CREATE TABLE Member_Phone (
    Member_ID INT NOT NULL,
    Phone_Number VARCHAR(15) NOT NULL,
    CONSTRAINT pk_member_phone PRIMARY KEY (Member_ID, Phone_Number),
    CONSTRAINT fk_mp_member FOREIGN KEY (Member_ID)
        REFERENCES Member(Member_ID) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Loan (
    Loan_ID INT AUTO_INCREMENT,
    Issue_Date DATE NOT NULL,
    Due_Date DATE NOT NULL,
    Return_Date DATE NULL,
    Renewal_Count INT NOT NULL DEFAULT 0,
    Loan_Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    Member_ID INT NOT NULL,
    Copy_ISBN VARCHAR(13) NOT NULL,
    Copy_Number INT NOT NULL,
    Librarian_ID INT NOT NULL,
    CONSTRAINT pk_loan PRIMARY KEY (Loan_ID),
    CONSTRAINT fk_loan_member FOREIGN KEY (Member_ID)
        REFERENCES Member(Member_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loan_copy FOREIGN KEY (Copy_ISBN, Copy_Number)
        REFERENCES Book_Copy(ISBN, Copy_Number) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_loan_librarian FOREIGN KEY (Librarian_ID)
        REFERENCES Librarian(Librarian_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_loan_due CHECK (Due_Date > Issue_Date),
    CONSTRAINT chk_loan_return CHECK (Return_Date IS NULL OR Return_Date >= Issue_Date),
    CONSTRAINT chk_loan_renewal CHECK (Renewal_Count BETWEEN 0 AND 2),
    CONSTRAINT chk_loan_status CHECK (Loan_Status IN ('Active','Returned','Overdue','Lost'))
) ENGINE=InnoDB;

CREATE TABLE Fine (
    Fine_ID INT AUTO_INCREMENT,
    Fine_Reason VARCHAR(20) NOT NULL DEFAULT 'Overdue',
    Fine_Amount DECIMAL(8,2) NOT NULL,
    Fine_Date DATE NOT NULL,
    Payment_Status VARCHAR(20) NOT NULL DEFAULT 'Unpaid',
    Payment_Date DATE NULL,
    Payment_Mode VARCHAR(20) NULL,
    Payment_Reference VARCHAR(50) NULL,
    Loan_ID INT NOT NULL,
    CONSTRAINT pk_fine PRIMARY KEY (Fine_ID),
    CONSTRAINT uq_fine_loan UNIQUE (Loan_ID),
    CONSTRAINT uq_fine_payref UNIQUE (Payment_Reference),
    CONSTRAINT fk_fine_loan FOREIGN KEY (Loan_ID)
        REFERENCES Loan(Loan_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_fine_reason CHECK (Fine_Reason IN ('Overdue','Damage','Loss')),
    CONSTRAINT chk_fine_amount CHECK (Fine_Amount > 0.00),
    CONSTRAINT chk_fine_status CHECK (Payment_Status IN ('Unpaid','Paid','Waived'))
) ENGINE=InnoDB;

CREATE TABLE Reservation (
    Reservation_ID INT AUTO_INCREMENT,
    Member_ID INT NOT NULL,
    ISBN VARCHAR(13) NOT NULL,
    Reservation_Date DATE NOT NULL,
    Queue_Position INT NOT NULL DEFAULT 1,
    Reservation_Status VARCHAR(20) NOT NULL DEFAULT 'Waiting',
    CONSTRAINT pk_reservation PRIMARY KEY (Reservation_ID),
    CONSTRAINT uq_res_member_book UNIQUE (Member_ID, ISBN, Reservation_Date),
    CONSTRAINT fk_res_member FOREIGN KEY (Member_ID)
        REFERENCES Member(Member_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_res_book FOREIGN KEY (ISBN)
        REFERENCES Book(ISBN) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_res_queue CHECK (Queue_Position >= 1),
    CONSTRAINT chk_res_status CHECK (Reservation_Status IN ('Waiting','Fulfilled','Expired'))
) ENGINE=InnoDB;

CREATE TABLE Supplier (
    Supplier_ID INT AUTO_INCREMENT,
    Supplier_Name VARCHAR(100) NOT NULL,
    Contact_Person VARCHAR(100) NULL,
    Contact_Number VARCHAR(15) NOT NULL,
    Sup_Street VARCHAR(150) NULL,
    Sup_City VARCHAR(50) NULL,
    Sup_State VARCHAR(50) NULL,
    Sup_Pincode VARCHAR(10) NULL,
    Rating INT NOT NULL DEFAULT 3,
    Supplier_Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_supplier PRIMARY KEY (Supplier_ID),
    CONSTRAINT uq_sup_name UNIQUE (Supplier_Name),
    CONSTRAINT chk_sup_rating CHECK (Rating BETWEEN 1 AND 5),
    CONSTRAINT chk_sup_status CHECK (Supplier_Status IN ('Active','Blacklisted','Inactive'))
) ENGINE=InnoDB;

CREATE TABLE Purchase (
    Purchase_ID INT AUTO_INCREMENT,
    Supplier_ID INT NOT NULL,
    ISBN VARCHAR(13) NOT NULL,
    Purchase_Date DATE NOT NULL,
    Quantity_Ordered INT NOT NULL,
    Unit_Cost DECIMAL(8,2) NOT NULL,
    CONSTRAINT pk_purchase PRIMARY KEY (Purchase_ID),
    CONSTRAINT fk_purchase_supplier FOREIGN KEY (Supplier_ID)
        REFERENCES Supplier(Supplier_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_purchase_book FOREIGN KEY (ISBN)
        REFERENCES Book(ISBN) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_purchase_qty CHECK (Quantity_Ordered > 0),
    CONSTRAINT chk_purchase_cost CHECK (Unit_Cost > 0.00)
) ENGINE=InnoDB;
