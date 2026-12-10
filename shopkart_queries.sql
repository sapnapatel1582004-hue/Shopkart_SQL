-- =========================================================
-- ShopKart E-commerce Sales Analysis  |  All queries (MySQL)
-- Run after shopkart_schema.sql and shopkart_data.sql
-- Query numbers match the PDF
-- To run this file again, first re-run the schema and data files
-- =========================================================
USE shopkart;

-- ---------------- Step 3: Check the records and clean the data ----------------

-- C1. How many records are in each table?
SELECT 'categories'  AS table_name, COUNT(*) AS total_records FROM categories
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'customers',   COUNT(*) FROM customers
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments',    COUNT(*) FROM payments;

-- C2. How many records are there in the whole database?
SELECT (SELECT COUNT(*) FROM categories)
     + (SELECT COUNT(*) FROM products)
     + (SELECT COUNT(*) FROM customers)
     + (SELECT COUNT(*) FROM orders)
     + (SELECT COUNT(*) FROM order_items)
     + (SELECT COUNT(*) FROM payments) AS all_records;

-- C3. Which customers have a missing phone number or city?
SELECT customer_id, first_name, phone, city
FROM customers
WHERE phone IS NULL OR city IS NULL;

-- C4. Fill the missing city and fix the emails.
SET SQL_SAFE_UPDATES = 0;

UPDATE customers
SET city = 'Unknown'
WHERE city IS NULL;

UPDATE customers
SET email = LOWER(TRIM(email));

SELECT customer_id, email, city
FROM customers
WHERE customer_id IN (4, 8, 11);

-- ---------------- Aggregate functions ----------------

-- 1. Which products cost more than Rs. 3,000? (warm-up)
SELECT product_name, unit_price
FROM products
WHERE unit_price > 3000
ORDER BY unit_price DESC;

-- 2. What are the total, average, smallest and biggest payments?
SELECT COUNT(*)              AS total_payments,
       SUM(amount)           AS total_collected,
       ROUND(AVG(amount), 2) AS average_payment,
       MIN(amount)           AS smallest_payment,
       MAX(amount)           AS biggest_payment
FROM payments;

-- ---------------- GROUP BY ----------------

-- 3. How many orders are there in each status?
SELECT status, COUNT(*) AS total_orders
FROM orders
GROUP BY status
ORDER BY total_orders DESC;

-- 4. How much money came from each payment method?
SELECT payment_method,
       COUNT(*)    AS times_used,
       SUM(amount) AS total_amount
FROM payments
GROUP BY payment_method
ORDER BY total_amount DESC;

-- ---------------- HAVING ----------------

-- 5. Which cities have 15 or more customers?
SELECT city, COUNT(*) AS total_customers
FROM customers
GROUP BY city
HAVING COUNT(*) >= 15
ORDER BY total_customers DESC;

-- 6. Which customers have placed more than 8 orders?
SELECT c.first_name, c.last_name, COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(o.order_id) > 8
ORDER BY total_orders DESC;

-- ---------------- JOINs (INNER, LEFT, RIGHT) ----------------

-- 7. What is the average product price in each category? (INNER JOIN)
SELECT c.category_name,
       COUNT(p.product_id)         AS products,
       ROUND(AVG(p.unit_price), 2) AS average_price
FROM products p
INNER JOIN categories c ON p.category_id = c.category_id
GROUP BY c.category_name
ORDER BY average_price DESC;

-- 8. Who are the top 5 customers by money paid? (3-table JOIN)
SELECT c.first_name, c.last_name, c.city,
       SUM(p.amount) AS total_paid
FROM customers c
JOIN orders o   ON c.customer_id = o.customer_id
JOIN payments p ON o.order_id    = p.order_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.city
ORDER BY total_paid DESC
LIMIT 5;

-- 9. Which customers have never placed an order? (LEFT JOIN)
SELECT c.customer_id, c.first_name, c.last_name
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- 10. Which products have never been sold? (RIGHT JOIN)
SELECT p.product_id, p.product_name
FROM order_items oi
RIGHT JOIN products p ON oi.product_id = p.product_id
WHERE oi.order_item_id IS NULL;

-- ---------------- Subquery ----------------

-- 11. Which products cost more than the average price?
SELECT product_name, unit_price
FROM products
WHERE unit_price > (SELECT AVG(unit_price) FROM products)
ORDER BY unit_price DESC;

-- 12. Which customers have bought a Smartwatch?
SELECT first_name, last_name, city
FROM customers
WHERE customer_id IN (SELECT o.customer_id
                      FROM orders o
                      JOIN order_items oi ON o.order_id = oi.order_id
                      WHERE oi.product_id = 2)
ORDER BY first_name;

-- ---------------- WITH clause (CTE) ----------------

-- 13. What is the average order value in each city?
WITH order_values AS (
    SELECT o.order_id, c.city, p.amount
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN payments p  ON o.order_id    = p.order_id
)
SELECT city,
       COUNT(*)              AS paid_orders,
       ROUND(AVG(amount), 2) AS avg_order_value
FROM order_values
GROUP BY city
ORDER BY avg_order_value DESC;

-- ---------------- Window functions ----------------

-- 14. Rank customers by number of orders: ROW_NUMBER vs RANK vs DENSE_RANK.
SELECT c.first_name, c.last_name,
       COUNT(o.order_id) AS total_orders,
       ROW_NUMBER() OVER (ORDER BY COUNT(o.order_id) DESC) AS row_num,
       RANK()       OVER (ORDER BY COUNT(o.order_id) DESC) AS rank_no,
       DENSE_RANK() OVER (ORDER BY COUNT(o.order_id) DESC) AS dense_rank_no
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY row_num
LIMIT 10;

-- 15. What is the best-selling product in each category?
WITH product_sales AS (
    SELECT c.category_name, p.product_name,
           SUM(oi.quantity) AS units_sold,
           RANK() OVER (PARTITION BY c.category_name
                        ORDER BY SUM(oi.quantity) DESC) AS sales_rank
    FROM order_items oi
    JOIN products p   ON oi.product_id  = p.product_id
    JOIN categories c ON p.category_id  = c.category_id
    GROUP BY c.category_name, p.product_name
)
SELECT category_name, product_name, units_sold
FROM product_sales
WHERE sales_rank = 1
ORDER BY units_sold DESC;

-- 16. Show monthly sales with a running total.
SELECT MONTH(payment_date) AS month_no,
       SUM(amount)         AS monthly_sales,
       SUM(SUM(amount)) OVER (ORDER BY MONTH(payment_date)) AS running_total
FROM payments
WHERE YEAR(payment_date) = 2025
GROUP BY MONTH(payment_date)
ORDER BY month_no;

-- ---------------- LAG and LEAD ----------------

-- 17. Compare each month's orders with the previous and next month.
WITH monthly AS (
    SELECT MONTH(order_date) AS month_no, COUNT(*) AS total_orders
    FROM orders
    GROUP BY MONTH(order_date)
)
SELECT month_no,
       total_orders,
       LAG(total_orders)  OVER (ORDER BY month_no) AS previous_month,
       LEAD(total_orders) OVER (ORDER BY month_no) AS next_month,
       total_orders - LAG(total_orders) OVER (ORDER BY month_no) AS change_from_previous
FROM monthly
ORDER BY month_no;

-- ---------------- Step 5: Stored procedure ----------------

-- 18. Create a stored procedure that shows all orders of any customer.
DROP PROCEDURE IF EXISTS GetCustomerOrders;

DELIMITER $$
CREATE PROCEDURE GetCustomerOrders(IN p_customer_id INT)
BEGIN
    SELECT o.order_id, o.order_date, o.status, p.amount
    FROM orders o
    LEFT JOIN payments p ON o.order_id = p.order_id
    WHERE o.customer_id = p_customer_id
    ORDER BY o.order_date;
END $$
DELIMITER ;

CALL GetCustomerOrders(5);

-- ---------------- Step 6: Trigger ----------------

-- 19. Create a trigger that reduces stock automatically when a product is sold.
DROP TRIGGER IF EXISTS trg_reduce_stock;

DELIMITER $$
CREATE TRIGGER trg_reduce_stock
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_qty = stock_qty - NEW.quantity
    WHERE product_id = NEW.product_id;
END $$
DELIMITER ;

-- stock before the new sale
SELECT product_id, product_name, stock_qty
FROM products WHERE product_id = 1;

-- 20. Test the trigger: sell 2 Wireless Earbuds and check the stock again.
INSERT INTO orders (order_id, customer_id, order_date, status)
VALUES (351, 5, '2026-01-05', 'Shipped');

INSERT INTO order_items (order_item_id, order_id, product_id, quantity, unit_price, discount_pct)
VALUES (612, 351, 1, 2, 1999.00, 0);

-- stock after the sale
SELECT product_id, product_name, stock_qty
FROM products WHERE product_id = 1;
