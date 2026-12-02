-- =====================================================================
-- DAY 3: DATA MODELS TO MYSQL PHYSICAL SCHEMA TRANSLATION
-- Topic: Conceptual -> Logical -> Physical Modeling Patterns
-- =====================================================================

DROP DATABASE IF EXISTS ecommerce_modeling;
CREATE DATABASE ecommerce_modeling
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ecommerce_modeling;

-- =====================================================================
-- 1. STRONG ENTITIES & COMPOSITE / DERIVED ATTRIBUTE DESIGN
-- =====================================================================

-- Composite attribute 'full_name' decomposed into atomic columns: first_name, last_name
-- Derived attribute 'age' is NOT stored directly; date_of_birth is stored instead!
CREATE TABLE customers (
  customer_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(60) NOT NULL,
  last_name VARCHAR(60) NOT NULL,
  email VARCHAR(120) NOT NULL UNIQUE,
  date_of_birth DATE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- =====================================================================
-- 2. MULTI-VALUED ATTRIBUTES (Normalized 1:N Child Table)
-- =====================================================================

-- Modeling multi-valued attribute 'phone_numbers' cleanly (avoiding CSV strings)
CREATE TABLE customer_phones (
  phone_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  customer_id BIGINT UNSIGNED NOT NULL,
  phone_number VARCHAR(20) NOT NULL,
  label ENUM('MOBILE', 'WORK', 'HOME') NOT NULL DEFAULT 'MOBILE',
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT fk_phone_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE,
  UNIQUE KEY uq_customer_phone (customer_id, phone_number)
) ENGINE=InnoDB;

-- =====================================================================
-- 3. HYBRID RELATIONAL + DOCUMENT MODEL (JSON Specifications)
-- =====================================================================

-- Strict relational columns for pricing/inventory + flexible JSON for varying product specs
CREATE TABLE products (
  product_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  sku VARCHAR(40) NOT NULL UNIQUE,
  product_name VARCHAR(150) NOT NULL,
  category ENUM('ELECTRONICS', 'APPAREL', 'BOOKS') NOT NULL,
  unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
  attributes JSON NOT NULL
) ENGINE=InnoDB;

-- =====================================================================
-- 4. STRONG ENTITY + WEAK ENTITY (1:N Identifying Relationship)
-- =====================================================================

-- Strong Entity: Orders
CREATE TABLE orders (
  order_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  customer_id BIGINT UNSIGNED NOT NULL,
  order_status ENUM('PENDING', 'PAID', 'SHIPPED', 'CANCELLED') DEFAULT 'PENDING',
  ordered_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_order_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Weak Entity: OrderItems
-- Dependent on Orders; uses composite PK (order_id, line_number)
CREATE TABLE order_items (
  order_id BIGINT UNSIGNED NOT NULL,
  line_number SMALLINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  quantity INT UNSIGNED NOT NULL CHECK (quantity > 0),
  snapshot_price DECIMAL(10, 2) NOT NULL,
  PRIMARY KEY (order_id, line_number),
  CONSTRAINT fk_item_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE,
  CONSTRAINT fk_item_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =====================================================================
-- 5. SUPERTYPE / SUBTYPE INHERITANCE MODEL (Class Table Inheritance)
-- =====================================================================

-- Supertype: Payments
CREATE TABLE payments (
  payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL UNIQUE, -- 1:1 with Order
  amount DECIMAL(10, 2) NOT NULL,
  payment_method ENUM('CARD', 'UPI') NOT NULL,
  paid_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_payment_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- Subtype A: Credit Card Payments (PK is also FK to Supertype)
CREATE TABLE card_payments (
  payment_id BIGINT UNSIGNED PRIMARY KEY,
  card_network ENUM('VISA', 'MASTERCARD', 'AMEX') NOT NULL,
  last_four CHAR(4) NOT NULL,
  auth_code VARCHAR(32) NOT NULL,
  CONSTRAINT fk_card_payment
    FOREIGN KEY (payment_id) REFERENCES payments(payment_id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- Subtype B: UPI Payments (PK is also FK to Supertype)
CREATE TABLE upi_payments (
  payment_id BIGINT UNSIGNED PRIMARY KEY,
  vpa_address VARCHAR(100) NOT NULL,
  upi_ref_id VARCHAR(64) NOT NULL UNIQUE,
  CONSTRAINT fk_upi_payment
    FOREIGN KEY (payment_id) REFERENCES payments(payment_id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- 6. SEED DATA & QUERY VERIFICATION
-- =====================================================================

INSERT INTO customers (first_name, last_name, email, date_of_birth) VALUES
('Sameer', 'Mohammed', 'sameer@example.com', '1999-05-14'),
('Elena', 'Rostova', 'elena.r@example.com', '1995-11-02');

INSERT INTO customer_phones (customer_id, phone_number, label, is_primary) VALUES
(1, '+91-9876543210', 'MOBILE', TRUE),
(1, '+91-4023456789', 'WORK', FALSE),
(2, '+1-415-555-0199', 'MOBILE', TRUE);

INSERT INTO products (sku, product_name, category, unit_price, attributes) VALUES
('LAP-PRO-16', 'Developer Pro Laptop', 'ELECTRONICS', 1899.00, '{"cpu": "12-Core", "ram_gb": 32, "storage": "1TB NVMe"}'),
('TSH-DEV-BLK', 'Minimalist Tech Tee', 'APPAREL', 29.99, '{"size": "L", "material": "100% Organic Cotton", "color": "Obsidian"}');

INSERT INTO orders (customer_id, order_status) VALUES (1, 'PAID');

INSERT INTO order_items (order_id, line_number, product_id, quantity, snapshot_price) VALUES
(1, 1, 1, 1, 1899.00),
(1, 2, 2, 2, 29.99);

INSERT INTO payments (order_id, amount, payment_method) VALUES (1, 1958.98, 'UPI');
INSERT INTO upi_payments (payment_id, vpa_address, upi_ref_id) VALUES (1, 'sameer@okaxis', 'UPI_TXN_9981203');

-- Query 1: Compute Derived Age & Order Line Totals dynamically
SELECT 
  c.customer_id,
  CONCAT(c.first_name, ' ', c.last_name) AS full_name,
  TIMESTAMPDIFF(YEAR, c.date_of_birth, CURDATE()) AS derived_age,
  o.order_id,
  SUM(oi.quantity * oi.snapshot_price) AS derived_order_total
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_id, o.order_id;

-- Query 2: Query Hybrid JSON Attributes in MySQL 8
SELECT 
  sku,
  product_name,
  category,
  JSON_UNQUOTE(JSON_EXTRACT(attributes, '$.cpu')) AS cpu_spec,
  JSON_UNQUOTE(JSON_EXTRACT(attributes, '$.material')) AS apparel_fabric
FROM products;
