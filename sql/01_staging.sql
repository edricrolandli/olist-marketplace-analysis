-- 01_staging.sql
-- Load the 8 raw CSV files used in this project with explicit types.
-- No business logic here: only typing and renaming, one staging table per source file.
-- (The geolocation file is not used; regions come from customer and seller state.)

CREATE OR REPLACE TABLE stg_orders AS
SELECT
    order_id,
    customer_id,
    order_status,
    CAST(order_purchase_timestamp      AS TIMESTAMP) AS purchased_at,
    CAST(order_approved_at             AS TIMESTAMP) AS approved_at,
    CAST(order_delivered_carrier_date  AS TIMESTAMP) AS shipped_at,
    CAST(order_delivered_customer_date AS TIMESTAMP) AS delivered_at,
    CAST(order_estimated_delivery_date AS TIMESTAMP) AS estimated_delivery_at
FROM read_csv('data/raw/olist_orders_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_customers AS
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM read_csv('data/raw/olist_customers_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_order_items AS
SELECT
    order_id,
    CAST(order_item_id AS INTEGER)       AS order_item_id,
    product_id,
    seller_id,
    CAST(shipping_limit_date AS TIMESTAMP) AS shipping_limit_at,
    CAST(price AS DECIMAL(10, 2))          AS price,
    CAST(freight_value AS DECIMAL(10, 2))  AS freight_value
FROM read_csv('data/raw/olist_order_items_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_payments AS
SELECT
    order_id,
    CAST(payment_sequential AS INTEGER)   AS payment_sequential,
    payment_type,
    CAST(payment_installments AS INTEGER) AS payment_installments,
    CAST(payment_value AS DECIMAL(10, 2)) AS payment_value
FROM read_csv('data/raw/olist_order_payments_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_reviews AS
SELECT
    review_id,
    order_id,
    CAST(review_score AS INTEGER)              AS review_score,
    review_comment_title,
    review_comment_message,
    CAST(review_creation_date AS TIMESTAMP)    AS review_created_at,
    CAST(review_answer_timestamp AS TIMESTAMP) AS review_answered_at
FROM read_csv('data/raw/olist_order_reviews_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_products AS
SELECT
    product_id,
    product_category_name,
    CAST(product_photos_qty AS INTEGER) AS photos_qty,
    CAST(product_weight_g AS INTEGER)   AS weight_g
FROM read_csv('data/raw/olist_products_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_sellers AS
SELECT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM read_csv('data/raw/olist_sellers_dataset.csv', header = true, all_varchar = true);

CREATE OR REPLACE TABLE stg_category_translation AS
SELECT
    product_category_name,
    product_category_name_english
FROM read_csv('data/raw/product_category_name_translation.csv', header = true, all_varchar = true);
