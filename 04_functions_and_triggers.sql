USE libranet;

DROP FUNCTION IF EXISTS fn_calculate_loan_fine;
DROP FUNCTION IF EXISTS fn_branch_collection_value;

DROP TRIGGER IF EXISTS trg_loan_max_limit;
DROP TRIGGER IF EXISTS trg_loan_copy_available;
DROP TRIGGER IF EXISTS trg_res_no_duplicate;
DROP TRIGGER IF EXISTS trg_sync_copy_on_return;
DROP TRIGGER IF EXISTS trg_check_shelf_capacity;

DELIMITER //

CREATE FUNCTION fn_calculate_loan_fine(p_loan_id INT, p_as_of_date DATE)
RETURNS DECIMAL(8,2) DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_due DATE;
    DECLARE v_ret DATE;
    DECLARE v_type VARCHAR(20);
    DECLARE v_days INT DEFAULT 0;
    DECLARE v_rate DECIMAL(5,2) DEFAULT 2.00;

    SELECT l.Due_Date, l.Return_Date, m.Membership_Type
      INTO v_due, v_ret, v_type
    FROM Loan l
    JOIN Member m ON m.Member_ID = l.Member_ID
    WHERE l.Loan_ID = p_loan_id;

    SET v_days = GREATEST(0, DATEDIFF(COALESCE(v_ret, p_as_of_date), v_due));

    CASE v_type
        WHEN 'Faculty' THEN SET v_rate = 1.00;
        WHEN 'Staff'   THEN SET v_rate = 1.50;
        ELSE                SET v_rate = 2.00;
    END CASE;

    RETURN ROUND(v_days * v_rate, 2);
END //

CREATE FUNCTION fn_branch_collection_value(p_branch_id INT)
RETURNS DECIMAL(12,2) DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2) DEFAULT 0.00;

    SELECT COALESCE(SUM(bc.Copy_Price), 0.00) INTO v_total
    FROM Book_Copy bc
    JOIN Shelf s ON s.Shelf_ID = bc.Shelf_ID
    WHERE s.Branch_ID = p_branch_id AND bc.Copy_Status <> 'Lost';

    RETURN v_total;
END //

CREATE TRIGGER trg_loan_max_limit BEFORE INSERT ON Loan FOR EACH ROW
BEGIN
    DECLARE v_count INT;
    SELECT COUNT(*) INTO v_count FROM Loan
    WHERE Member_ID = NEW.Member_ID AND Loan_Status IN ('Active', 'Overdue');
    IF v_count >= 5 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member has reached maximum limit of 5 active loans.';
    END IF;
END //

CREATE TRIGGER trg_loan_copy_available BEFORE INSERT ON Loan FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT Copy_Status INTO v_status FROM Book_Copy
    WHERE ISBN = NEW.Copy_ISBN AND Copy_Number = NEW.Copy_Number;
    IF v_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Selected book copy is not available.';
    END IF;
END //

CREATE TRIGGER trg_res_no_duplicate BEFORE INSERT ON Reservation FOR EACH ROW
BEGIN
    DECLARE v_count INT;
    SELECT COUNT(*) INTO v_count FROM Reservation
    WHERE Member_ID = NEW.Member_ID AND ISBN = NEW.ISBN AND Reservation_Status = 'Waiting';
    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member already has a Waiting reservation for this book.';
    END IF;
END //

CREATE TRIGGER trg_sync_copy_on_return AFTER UPDATE ON Loan FOR EACH ROW
BEGIN
    DECLARE v_res_id INT DEFAULT NULL;
    IF NEW.Loan_Status = 'Returned' AND OLD.Loan_Status <> 'Returned' THEN
        SELECT Reservation_ID INTO v_res_id FROM Reservation
        WHERE ISBN = NEW.Copy_ISBN AND Reservation_Status = 'Waiting'
        ORDER BY Queue_Position ASC, Reservation_Date ASC LIMIT 1;

        IF v_res_id IS NOT NULL THEN
            UPDATE Book_Copy SET Copy_Status = 'Reserved'
            WHERE ISBN = NEW.Copy_ISBN AND Copy_Number = NEW.Copy_Number;
            UPDATE Reservation SET Reservation_Status = 'Fulfilled'
            WHERE Reservation_ID = v_res_id;
        ELSE
            UPDATE Book_Copy SET Copy_Status = 'Available'
            WHERE ISBN = NEW.Copy_ISBN AND Copy_Number = NEW.Copy_Number;
        END IF;
    END IF;
END //

CREATE TRIGGER trg_check_shelf_capacity BEFORE INSERT ON Book_Copy FOR EACH ROW
BEGIN
    DECLARE v_cap INT DEFAULT 0;
    DECLARE v_used INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);

    SELECT Capacity, Shelf_Status INTO v_cap, v_status FROM Shelf WHERE Shelf_ID = NEW.Shelf_ID;
    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot place copy on a shelf Under_Maintenance.';
    END IF;

    SELECT COUNT(*) INTO v_used FROM Book_Copy WHERE Shelf_ID = NEW.Shelf_ID;
    IF v_used >= v_cap THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Shelf has reached maximum capacity.';
    END IF;
END //

DELIMITER ;
