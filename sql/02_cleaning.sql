-- 02_cleaning.sql
-- Apply the cleaning decisions documented in docs/cleaning_log.md.
-- Each decision is tagged [C1]..[C7] so it can be traced back to the log.

-- [C5] Category names in English. Two Portuguese categories have no row in the
-- translation table, so they are translated here. Products with no category -> 'unknown'.
CREATE OR REPLACE TABLE clean_products AS
SELECT
    p.product_id,
    COALESCE(
        t.product_category_name_english,
        CASE p.product_category_name
            WHEN 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable_kitchen_food_preparers'
            WHEN 'pc_gamer' THEN 'pc_gamer'
        END,
        'unknown'
    ) AS category,
    p.photos_qty,
    p.weight_g
FROM stg_products p
LEFT JOIN stg_category_translation t USING (product_category_name);

-- [C1] Analysis window: 2017-01-01 to 2018-08-31 (20 full months).
-- [C2] Completed orders only (status = 'delivered').
-- [C3] Customers identified by customer_unique_id.
-- [C6] Late = delivered on a later calendar day than the estimate; orders without
--      a delivery date keep their GMV but get NULL delivery metrics.
CREATE OR REPLACE TABLE clean_orders AS
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    o.purchased_at,
    CAST(o.purchased_at AS DATE)                       AS purchase_date,
    CAST(date_trunc('month', o.purchased_at) AS DATE)  AS purchase_month,
    o.delivered_at,
    o.estimated_delivery_at,
    date_diff('day', CAST(o.purchased_at AS DATE), CAST(o.delivered_at AS DATE))          AS delivery_days,
    date_diff('day', CAST(o.estimated_delivery_at AS DATE), CAST(o.delivered_at AS DATE)) AS days_vs_estimate,
    CASE
        WHEN o.delivered_at IS NULL THEN NULL
        WHEN CAST(o.delivered_at AS DATE) > CAST(o.estimated_delivery_at AS DATE) THEN TRUE
        ELSE FALSE
    END AS is_late
FROM stg_orders o
JOIN stg_customers c USING (customer_id)
WHERE o.order_status = 'delivered'
  AND o.purchased_at >= TIMESTAMP '2017-01-01'
  AND o.purchased_at <  TIMESTAMP '2018-09-01';

-- Items of completed orders, enriched with category and seller state.
-- [C2] GMV is built from items (price + freight), not from payments.
CREATE OR REPLACE TABLE clean_order_items AS
SELECT
    i.order_id,
    i.order_item_id,
    i.product_id,
    p.category,
    i.seller_id,
    s.seller_state,
    i.price,
    i.freight_value,
    i.price + i.freight_value AS item_gmv
FROM stg_order_items i
JOIN clean_orders o USING (order_id)
JOIN clean_products p USING (product_id)
JOIN stg_sellers s USING (seller_id);

-- [C4] One review per order: keep the most recent one.
CREATE OR REPLACE TABLE clean_reviews AS
SELECT order_id, review_id, review_score, review_created_at
FROM (
    SELECT
        r.*,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY review_answered_at DESC, review_created_at DESC, review_id
        ) AS rn
    FROM stg_reviews r
)
WHERE rn = 1;
