USE library_lab;
SELECT book_id, title, price, stock FROM books ORDER BY book_id ASC;   


SET @book_id = 1;
SET @title = NULL, @price = NULL, @stock = NULL;

SELECT title, price, stock INTO @title, @price, @stock
FROM books WHERE book_id = @book_id;

SELECT @book_id AS book_id, @title AS title, @price AS price, @stock AS stock;


SET @book_id = 999;
SELECT title, price, stock INTO @title, @price, @stock
FROM books WHERE book_id = @book_id;
SHOW WARNINGS;
SELECT @book_id AS requested_id, @title AS old_title, @price AS old_price, @stock AS old_stock;


DELIMITER //
CREATE PROCEDURE e12_book_lookup(IN p_book_id INT)
BEGIN
    DECLARE v_title VARCHAR(200);
    DECLARE v_price DECIMAL(8,2);
    DECLARE v_stock INT;
    DECLARE v_found BOOLEAN DEFAULT TRUE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = FALSE;

    SELECT title, price, stock INTO v_title, v_price, v_stock
    FROM books WHERE book_id = p_book_id;

    IF v_found THEN
        SELECT p_book_id AS book_id, v_title AS title, v_price AS price, v_stock AS stock;
    ELSE
        SELECT p_book_id AS book_id, 'Book not found' AS message;
    END IF;
END //
DELIMITER ;

CALL e12_book_lookup(1);       
CALL e12_book_lookup(999);     

SELECT book_id, stock FROM books ORDER BY book_id;

DELIMITER //
CREATE PROCEDURE e12_book_totals()
BEGIN
    DECLARE done BOOLEAN DEFAULT FALSE;
    DECLARE v_stock INT;
    DECLARE n INT DEFAULT 0;
    DECLARE total_copies INT DEFAULT 0;
    DECLARE cur CURSOR FOR SELECT stock FROM books ORDER BY book_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    OPEN cur;
    read_books: LOOP
        FETCH cur INTO v_stock;
        IF done THEN
            LEAVE read_books;
        END IF;
        SET n = n + 1;
        SET total_copies = total_copies + v_stock;
    END LOOP;
    CLOSE cur;

    SELECT n AS titles, total_copies AS total_copies;
END //
DELIMITER ;

CALL e12_book_totals();                                              
SELECT COUNT(*) AS titles, SUM(stock) AS total_copies FROM books;    


DELIMITER //
CREATE PROCEDURE e12_stock_change(IN p_book_id INT, IN p_change INT)
BEGIN
    DECLARE v_old INT;
    DECLARE v_new INT;
    DECLARE v_rows INT DEFAULT 0;
    DECLARE v_msg VARCHAR(60);
    DECLARE v_found BOOLEAN DEFAULT TRUE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = FALSE;

    SELECT stock INTO v_old FROM books WHERE book_id = p_book_id;

    IF NOT v_found THEN
        SET v_msg = 'Book not found';
    ELSEIF v_old + p_change < 0 THEN
        SET v_new = v_old;
        SET v_msg = 'Change refused: stock would be negative';
    ELSE
        UPDATE books SET stock = v_old + p_change WHERE book_id = p_book_id;
        SET v_rows = ROW_COUNT();
        SET v_new = v_old + p_change;
        SET v_msg = 'Stock changed';
    END IF;

    SELECT p_book_id AS book_id, v_old AS old_stock, p_change AS requested_change,
           v_new AS new_stock, v_rows AS affected_rows, v_msg AS message;
END //
DELIMITER ;

SELECT book_id, title, stock FROM books WHERE book_id = 3;           


START TRANSACTION;
CALL e12_stock_change(3, 3);       
CALL e12_stock_change(3, -10);     -- excessive decrease: refused, 0 rows affected
SELECT book_id, stock FROM books WHERE book_id = 3;                  -- 5 inside the transaction
ROLLBACK;

SELECT book_id, title, stock FROM books WHERE book_id = 3;           -- back to 2


DELIMITER //
CREATE PROCEDURE e12_price_split(IN p_threshold DECIMAL(8,2))
BEGIN
    DECLARE done BOOLEAN DEFAULT FALSE;
    DECLARE v_price DECIMAL(8,2);
    DECLARE below_cnt INT DEFAULT 0;
    DECLARE at_or_above_cnt INT DEFAULT 0;
    DECLARE cur CURSOR FOR SELECT price FROM books ORDER BY book_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    OPEN cur;
    read_prices: LOOP
        FETCH cur INTO v_price;
        IF done THEN
            LEAVE read_prices;
        END IF;
        IF v_price IS NOT NULL THEN
            IF v_price < p_threshold THEN
                SET below_cnt = below_cnt + 1;
            ELSE
                SET at_or_above_cnt = at_or_above_cnt + 1;
            END IF;
        END IF;
    END LOOP;
    CLOSE cur;

    SELECT p_threshold AS threshold, below_cnt AS below, at_or_above_cnt AS at_or_above;
END //
DELIMITER ;

CALL e12_price_split(45.99);       

SELECT SUM(price < 45.99) AS below, SUM(price >= 45.99) AS at_or_above FROM books;
