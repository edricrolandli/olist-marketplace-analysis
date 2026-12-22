-- 03_marts.sql
-- Analysis-ready tables. The category, seller and dashboard marts are
-- exported to data/processed/ for Google Sheets and Looker Studio, so every tool
-- reads the same numbers.

-- One row per completed order.
CREATE OR REPLACE TABLE mart_orders AS
WITH item_totals AS (
    SELECT
        order_id,
        COUNT(*)                    AS items,
        COUNT(DISTINCT seller_id)   AS sellers,
        SUM(price)                  AS product_gmv,
        SUM(freight_value)          AS freight,
        SUM(item_gmv)               AS gmv,
        -- main category = category of the most expensive item
        arg_max(category, price)    AS main_category
    FROM clean_order_items
    GROUP BY order_id
),
customer_sequence AS (
    SELECT
        order_id,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchased_at, order_id) AS customer_order_number
    FROM clean_orders
)
SELECT
    o.order_id,
    o.customer_unique_id,
    o.customer_state,
    o.purchase_date,
    o.purchase_month,
    it.main_category,
    it.items,
    it.sellers,
    it.product_gmv,
    it.freight,
    it.gmv,
    o.delivery_days,
    o.days_vs_estimate,
    o.is_late,
    r.review_score,
    cs.customer_order_number
FROM clean_orders o
JOIN item_totals it USING (order_id)          -- every completed order has items (checked)
JOIN customer_sequence cs USING (order_id)
LEFT JOIN clean_reviews r USING (order_id);

-- Category x month, for the performance tracker and trend charts.
CREATE OR REPLACE TABLE mart_category_month AS
SELECT
    o.purchase_month,
    i.category,
    COUNT(DISTINCT i.order_id) AS orders,
    COUNT(*)                   AS items,
    SUM(i.price)               AS product_gmv,
    SUM(i.item_gmv)            AS gmv
FROM clean_order_items i
JOIN clean_orders o USING (order_id)
GROUP BY ALL;

-- One row per seller.
CREATE OR REPLACE TABLE mart_sellers AS
WITH seller_orders AS (
    SELECT
        i.seller_id,
        i.seller_state,
        i.order_id,
        SUM(i.item_gmv) AS gmv
    FROM clean_order_items i
    GROUP BY ALL
)
SELECT
    so.seller_id,
    so.seller_state,
    COUNT(*)                                        AS orders,
    SUM(so.gmv)                                     AS gmv,
    SUM(so.gmv) / SUM(SUM(so.gmv)) OVER ()          AS gmv_share,
    AVG(CASE WHEN o.is_late THEN 1.0 WHEN NOT o.is_late THEN 0.0 END) AS late_rate,
    AVG(r.review_score)                             AS avg_review_score,
    COUNT(r.review_score)                           AS reviews,
    MIN(o.purchase_date)                            AS first_sale_date,
    MAX(o.purchase_date)                            AS last_sale_date
FROM seller_orders so
JOIN clean_orders o USING (order_id)
LEFT JOIN clean_reviews r USING (order_id)
GROUP BY so.seller_id, so.seller_state;

-- Slim order table for the Looker Studio file upload (10 MB limit).
-- Same rows as mart_orders; the 32-character customer hash is replaced by an
-- integer key, and only the columns the dashboard uses are kept.
CREATE OR REPLACE TABLE mart_dashboard_orders AS
SELECT
    DENSE_RANK() OVER (ORDER BY customer_unique_id) AS customer_key,
    customer_state,
    purchase_date,
    purchase_month,
    main_category,
    ROUND(gmv, 2)        AS gmv,
    days_vs_estimate,
    is_late,
    review_score
FROM mart_orders;
