DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    balance NUMERIC(12,2)
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    stock INT,
    price NUMERIC(10,2)
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    total_amount NUMERIC(12,2),
    created_at TIMESTAMP DEFAULT NOW(),
    status VARCHAR(20) DEFAULT 'PENDING'
);

CREATE TABLE order_items (
    item_id SERIAL PRIMARY KEY,
    order_id INT REFERENCES orders(order_id),
    product_id INT REFERENCES products(product_id),
    quantity INT,
    subtotal NUMERIC(10,2)
);

INSERT INTO customers (name, balance)
VALUES ('Tran Thi B', 2000.00);

INSERT INTO products (name, stock, price)
VALUES
('SP1', 5, 300.00),
('SP2', 10, 150.00),
('SP3', 2, 400.00);

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN;

INSERT INTO orders (customer_id, total_amount)
VALUES (1, 0)
RETURNING order_id INTO TEMP TABLE tmp_order;

SAVEPOINT sp_item1;
INSERT INTO order_items (order_id, product_id, quantity, subtotal)
SELECT order_id, 1, 1, 1 * price
FROM tmp_order, products
WHERE product_id = 1 AND stock >= 1;
UPDATE products SET stock = stock - 1 WHERE product_id = 1 AND stock >= 1;

SAVEPOINT sp_item2;
INSERT INTO order_items (order_id, product_id, quantity, subtotal)
SELECT order_id, 3, 2, 2 * price
FROM tmp_order, products
WHERE product_id = 3 AND stock >= 2;
UPDATE products SET stock = stock - 2 WHERE product_id = 3 AND stock >= 2;

UPDATE orders
SET total_amount = (
    SELECT COALESCE(SUM(subtotal),0)
    FROM order_items
    WHERE order_id = (SELECT order_id FROM tmp_order)
)
WHERE order_id = (SELECT order_id FROM tmp_order);

UPDATE customers
SET balance = balance - (
    SELECT total_amount FROM orders WHERE order_id = (SELECT order_id FROM tmp_order)
)
WHERE customer_id = 1
AND balance >= (
    SELECT total_amount FROM orders WHERE order_id = (SELECT order_id FROM tmp_order)
);

UPDATE orders SET status = 'COMPLETED'
WHERE order_id = (SELECT order_id FROM tmp_order);

COMMIT;

SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM order_items;
SELECT * FROM customers;

UPDATE products SET stock = 0 WHERE product_id = 3;

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN;

INSERT INTO orders (customer_id, total_amount)
VALUES (1, 0)
RETURNING order_id INTO TEMP TABLE tmp_order2;

SAVEPOINT sp_item1;
INSERT INTO order_items (order_id, product_id, quantity, subtotal)
SELECT order_id, 1, 1, 1 * price
FROM tmp_order2, products
WHERE product_id = 1 AND stock >= 1;
UPDATE products SET stock = stock - 1 WHERE product_id = 1 AND stock >= 1;

SAVEPOINT sp_item2;
INSERT INTO order_items (order_id, product_id, quantity, subtotal)
SELECT order_id, 3, 2, 2 * price
FROM tmp_order2, products
WHERE product_id = 3 AND stock >= 2;
ROLLBACK TO SAVEPOINT sp_item2;

UPDATE orders
SET total_amount = (
    SELECT COALESCE(SUM(subtotal),0)
    FROM order_items
    WHERE order_id = (SELECT order_id FROM tmp_order2)
)
WHERE order_id = (SELECT order_id FROM tmp_order2);

UPDATE customers
SET balance = balance - (
    SELECT total_amount FROM orders WHERE order_id = (SELECT order_id FROM tmp_order2)
)
WHERE customer_id = 1
AND balance >= (
    SELECT total_amount FROM orders WHERE order_id = (SELECT order_id FROM tmp_order2)
);

UPDATE orders SET status = 'COMPLETED'
WHERE order_id = (SELECT order_id FROM tmp_order2);

COMMIT;

SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM order_items;
SELECT * FROM customers;
