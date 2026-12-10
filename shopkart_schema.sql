-- =========================================================
-- ShopKart E-commerce Sales Analysis  |  Phase 1: Schema
-- Database: MySQL 8.0
-- =========================================================
DROP DATABASE IF EXISTS shopkart;
CREATE DATABASE shopkart;
USE shopkart;

CREATE TABLE categories (
    category_id    INT PRIMARY KEY AUTO_INCREMENT,
    category_name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE products (
    product_id     INT PRIMARY KEY AUTO_INCREMENT,
    product_name   VARCHAR(100) NOT NULL,
    category_id    INT NOT NULL,
    unit_price     DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
    cost_price     DECIMAL(10,2) NOT NULL CHECK (cost_price > 0),
    stock_qty      INT NOT NULL DEFAULT 0,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE customers (
    customer_id    INT PRIMARY KEY AUTO_INCREMENT,
    first_name     VARCHAR(50) NOT NULL,
    last_name      VARCHAR(50) NOT NULL,
    email          VARCHAR(100) NOT NULL UNIQUE,
    phone          VARCHAR(15),
    gender         CHAR(1) CHECK (gender IN ('M','F')),
    city           VARCHAR(50),
    state          VARCHAR(50),
    signup_date    DATE NOT NULL
);

CREATE TABLE orders (
    order_id       INT PRIMARY KEY AUTO_INCREMENT,
    customer_id    INT NOT NULL,
    order_date     DATE NOT NULL,
    status         VARCHAR(20) NOT NULL
                   CHECK (status IN ('Delivered','Shipped','Cancelled','Returned')),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_item_id  INT PRIMARY KEY AUTO_INCREMENT,
    order_id       INT NOT NULL,
    product_id     INT NOT NULL,
    quantity       INT NOT NULL CHECK (quantity > 0),
    unit_price     DECIMAL(10,2) NOT NULL,
    discount_pct   INT NOT NULL DEFAULT 0,
    FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE payments (
    payment_id     INT PRIMARY KEY AUTO_INCREMENT,
    order_id       INT NOT NULL UNIQUE,
    payment_date   DATE NOT NULL,
    payment_method VARCHAR(20) NOT NULL,
    amount         DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
