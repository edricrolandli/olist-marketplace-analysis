-- checks.sql
-- Data tests run after every build. Each row is one check; the pipeline stops if any fails.

WITH
items_in_window AS (
    SELECT COUNT(*) AS n FROM stg_order_items WHERE order_id IN (SELECT order_id FROM clean_orders)
),
totals AS (
    SELECT
        (SELECT SUM(gmv)      FROM mart_orders)          AS orders_gmv,
        (SELECT SUM(item_gmv) FROM clean_order_items)    AS items_gmv,
        (SELECT SUM(gmv)      FROM mart_category_month)  AS category_gmv,
        (SELECT SUM(gmv)      FROM mart_sellers)         AS seller_gmv
)
SELECT 'mart_orders has one row per order' AS check_name,
       COUNT(*) = COUNT(DISTINCT order_id) AS passed,
       COUNT(*) || ' rows' AS detail
FROM mart_orders
UNION ALL
SELECT 'every completed order in window has items',
       (SELECT COUNT(*) FROM mart_orders) = (SELECT COUNT(*) FROM clean_orders),
       (SELECT COUNT(*) FROM clean_orders) - (SELECT COUNT(*) FROM mart_orders) || ' orders without items'
UNION ALL
SELECT 'no items lost when joining products and sellers',
       (SELECT COUNT(*) FROM clean_order_items) = (SELECT n FROM items_in_window),
       (SELECT n FROM items_in_window) - (SELECT COUNT(*) FROM clean_order_items) || ' items lost'
UNION ALL
SELECT 'GMV reconciles: orders = items = category mart = seller mart',
       orders_gmv = items_gmv AND items_gmv = category_gmv AND ABS(items_gmv - seller_gmv) < 0.01,
       'GMV ' || items_gmv
FROM totals
UNION ALL
SELECT 'one review per order',
       COUNT(*) = COUNT(DISTINCT order_id),
       COUNT(*) || ' reviews'
FROM clean_reviews
UNION ALL
SELECT 'no missing customer ids',
       COUNT(*) FILTER (WHERE customer_unique_id IS NULL) = 0,
       COUNT(*) FILTER (WHERE customer_unique_id IS NULL) || ' missing'
FROM mart_orders;
