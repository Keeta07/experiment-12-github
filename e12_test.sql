-- Experiment 12 Task 4 test file
SELECT book_id, title, price, stock FROM books ORDER BY book_id ASC;

-- Revised for Task 4
SELECT COUNT(*) AS titles, SUM(stock) AS total_copies FROM books;
