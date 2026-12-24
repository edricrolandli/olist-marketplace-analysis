-- 04_analysis.sql
-- One named query per analysis. run_pipeline.py saves each result to
-- reports/results/<name>.csv, so every number in the README traces back here.
-- Analysis set: 96,211 delivered orders purchased 2017-01-01 to 2018-08-31.

-- name: q0_headline_kpis
SELECT
    COUNT(*)                               AS orders,
    ROUND(SUM(gmv), 2)                     AS gmv,
    ROUND(SUM(gmv) / COUNT(*), 2)          AS aov,
    COUNT(DISTINCT customer_unique_id)     AS customers,
    ROUND(AVG(is_late::INT), 4)            AS late_rate,
    ROUND(AVG(review_score), 2)            AS avg_review_score,
    (SELECT COUNT(*) FROM mart_sellers)    AS active_sellers,
    ROUND((SELECT COUNT(*) FROM (SELECT customer_unique_id FROM mart_orders
                                 GROUP BY 1 HAVING COUNT(*) >= 2))
          / COUNT(DISTINCT customer_unique_id), 4) AS repeat_customer_share
FROM mart_orders;

-- Q1. Trend: GMV, orders and AOV by month
-- name: q1_monthly_kpis
SELECT
    purchase_month,
    COUNT(*)                            AS orders,
    ROUND(SUM(gmv), 2)                  AS gmv,
    ROUND(SUM(gmv) / COUNT(*), 2)       AS aov,
    COUNT(DISTINCT customer_unique_id)  AS customers,
    ROUND(AVG(is_late::INT), 4)         AS late_rate,
    ROUND(AVG(review_score), 2)         AS avg_review_score
FROM mart_orders
GROUP BY purchase_month
ORDER BY purchase_month;

-- Q1. Same 8 months year over year (Jan-Aug 2018 vs Jan-Aug 2017)
-- name: q1_yoy_jan_aug
SELECT
    year(purchase_month)            AS year,
    COUNT(*)                        AS orders,
    ROUND(SUM(gmv), 2)              AS gmv,
    ROUND(SUM(gmv) / COUNT(*), 2)   AS aov,
    ROUND(AVG(is_late::INT), 4)     AS late_rate,
    ROUND(AVG(review_score), 2)     AS avg_review_score
FROM mart_orders
WHERE month(purchase_month) <= 8
GROUP BY 1
ORDER BY 1;

-- Q2. Category ranking over the whole window, with Pareto share
-- name: q2_category_ranking
WITH c AS (
    SELECT category, SUM(orders)::BIGINT AS orders, SUM(product_gmv) AS product_gmv, SUM(gmv) AS gmv
    FROM mart_category_month
    GROUP BY category
)
SELECT
    ROW_NUMBER() OVER (ORDER BY gmv DESC)                         AS rank,
    category,
    orders,
    ROUND(gmv, 2)                                                 AS gmv,
    ROUND(gmv / SUM(gmv) OVER (), 4)                              AS gmv_share,
    ROUND(SUM(gmv) OVER (ORDER BY gmv DESC) / SUM(gmv) OVER (), 4) AS cumulative_share
FROM c
ORDER BY rank;

-- Q2. Which categories gained or lost share (product GMV, Jan-Aug 2018 vs Jan-Aug 2017).
-- Share change is used instead of raw growth because the whole marketplace grew fast;
-- only categories with at least 1% share in either period are compared.
-- name: q2_category_share_shift
WITH p AS (
    SELECT
        category,
        SUM(product_gmv) FILTER (WHERE year(purchase_month) = 2017) AS gmv_2017,
        SUM(product_gmv) FILTER (WHERE year(purchase_month) = 2018) AS gmv_2018
    FROM mart_category_month
    WHERE month(purchase_month) <= 8
    GROUP BY category
),
s AS (
    SELECT
        category,
        COALESCE(gmv_2017, 0) AS gmv_2017,
        COALESCE(gmv_2018, 0) AS gmv_2018,
        COALESCE(gmv_2017, 0) / SUM(gmv_2017) OVER () AS share_2017,
        COALESCE(gmv_2018, 0) / SUM(gmv_2018) OVER () AS share_2018
    FROM p
)
SELECT
    category,
    ROUND(gmv_2017, 2)                          AS product_gmv_jan_aug_2017,
    ROUND(gmv_2018, 2)                          AS product_gmv_jan_aug_2018,
    ROUND(gmv_2018 / NULLIF(gmv_2017, 0) - 1, 4) AS growth,
    ROUND(share_2017, 4)                        AS share_2017,
    ROUND(share_2018, 4)                        AS share_2018,
    ROUND((share_2018 - share_2017) * 100, 2)   AS share_change_pp
FROM s
WHERE share_2017 >= 0.01 OR share_2018 >= 0.01
ORDER BY share_change_pp DESC;

-- Q3. How concentrated is GMV among sellers?
-- name: q3_seller_concentration
WITH s AS (
    SELECT
        gmv,
        ROW_NUMBER() OVER (ORDER BY gmv DESC) AS rk,
        COUNT(*) OVER ()                      AS n,
        SUM(gmv) OVER (ORDER BY gmv DESC)     AS cum_gmv,
        SUM(gmv) OVER ()                      AS total_gmv
    FROM mart_sellers
)
SELECT
    MAX(n)                                                          AS sellers,
    MIN(rk) FILTER (WHERE cum_gmv >= 0.5 * total_gmv)               AS sellers_for_50pct_gmv,
    MIN(rk) FILTER (WHERE cum_gmv >= 0.8 * total_gmv)               AS sellers_for_80pct_gmv,
    ROUND(MIN(rk) FILTER (WHERE cum_gmv >= 0.8 * total_gmv) / MAX(n), 4) AS share_of_sellers_for_80pct,
    ROUND(SUM(gmv) FILTER (WHERE rk <= 0.1 * n) / MAX(total_gmv), 4) AS top_10pct_sellers_gmv_share
FROM s;

-- Q3. At-risk sellers: at least 30 orders and a late rate at least double the platform average.
-- name: q3_seller_risk_segments
WITH platform AS (SELECT AVG(is_late::INT) AS late_rate FROM mart_orders),
seg AS (
    SELECT
        s.*,
        CASE
            WHEN s.orders < 30 THEN 'small (<30 orders)'
            WHEN s.late_rate >= 2 * p.late_rate THEN 'at risk (late rate >= 2x platform)'
            ELSE 'established'
        END AS segment
    FROM mart_sellers s, platform p
)
SELECT
    segment,
    COUNT(*)                                 AS sellers,
    SUM(orders)::BIGINT                      AS orders,
    ROUND(SUM(gmv), 2)                       AS gmv,
    ROUND(SUM(gmv) / SUM(SUM(gmv)) OVER (), 4) AS gmv_share,
    ROUND(SUM(late_rate * orders) / SUM(orders), 4)              AS late_rate,
    ROUND(SUM(avg_review_score * reviews) / SUM(reviews), 2)     AS avg_review_score
FROM seg
GROUP BY segment
ORDER BY gmv DESC;

-- Q3. Named list of at-risk sellers, largest first (for the dashboard table)
-- name: q3_at_risk_sellers
WITH platform AS (SELECT AVG(is_late::INT) AS late_rate FROM mart_orders)
SELECT
    s.seller_id,
    s.seller_state,
    s.orders,
    ROUND(s.gmv, 2)              AS gmv,
    ROUND(s.late_rate, 4)        AS late_rate,
    ROUND(s.avg_review_score, 2) AS avg_review_score
FROM mart_sellers s, platform p
WHERE s.orders >= 30 AND s.late_rate >= 2 * p.late_rate
ORDER BY s.gmv DESC;

-- Q4. Review score: late vs on-time orders
-- name: q4_review_by_late
SELECT
    CASE WHEN is_late THEN 'late' ELSE 'on time' END     AS delivery,
    COUNT(*)                                             AS orders_with_review,
    ROUND(AVG(review_score), 2)                          AS avg_review_score,
    ROUND(AVG((review_score <= 2)::INT), 4)              AS low_rating_share,
    ROUND(AVG((review_score = 5)::INT), 4)               AS five_star_share
FROM mart_orders
WHERE is_late IS NOT NULL AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- Q4. Review score by how late the order arrived
-- name: q4_review_by_days_late
SELECT
    CASE
        WHEN days_vs_estimate <= 0  THEN '0. on time or early'
        WHEN days_vs_estimate <= 3  THEN '1. 1-3 days late'
        WHEN days_vs_estimate <= 7  THEN '2. 4-7 days late'
        WHEN days_vs_estimate <= 14 THEN '3. 8-14 days late'
        ELSE '4. 15+ days late'
    END                                     AS lateness,
    COUNT(*)                                AS orders_with_review,
    ROUND(AVG(review_score), 2)             AS avg_review_score,
    ROUND(AVG((review_score <= 2)::INT), 4) AS low_rating_share
FROM mart_orders
WHERE days_vs_estimate IS NOT NULL AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- Q4. Was the review answered before or after the order arrived?
-- Uses the answer time, because review_created_at can be earlier than the customer's answer.
-- name: q4_review_by_answer_time
SELECT
    CASE WHEN o.is_late THEN 'late' ELSE 'on time' END      AS delivery,
    CASE WHEN s.review_answered_at < o.delivered_at
         THEN 'before arrival' ELSE 'after arrival' END     AS review_answered,
    COUNT(*)                                                AS orders_with_review,
    ROUND(AVG(r.review_score), 2)                           AS avg_review_score,
    ROUND(AVG((r.review_score <= 2)::INT), 4)               AS low_rating_share
FROM clean_orders o
JOIN clean_reviews r USING (order_id)
JOIN stg_reviews s ON s.order_id = r.order_id AND s.review_id = r.review_id
WHERE o.is_late IS NOT NULL
GROUP BY 1, 2
ORDER BY 1, 2;

-- Q4. Does a late first order reduce repeat purchase?
-- Customers whose first order was placed by 2018-03-04 have at least 180 days of
-- follow-up before the window ends (2018-08-31), so every customer gets the same chance.
-- name: q4_repeat_by_first_order_late
WITH first_orders AS (
    SELECT customer_unique_id, purchase_date AS first_date, is_late
    FROM mart_orders
    WHERE customer_order_number = 1
      AND purchase_date <= DATE '2018-03-04'
      AND is_late IS NOT NULL
),
repeat AS (
    SELECT DISTINCT f.customer_unique_id
    FROM first_orders f
    JOIN mart_orders m
      ON m.customer_unique_id = f.customer_unique_id
     AND m.customer_order_number > 1
     AND m.purchase_date <= f.first_date + INTERVAL 180 DAY
)
SELECT
    CASE WHEN f.is_late THEN 'first order late' ELSE 'first order on time' END AS first_order,
    COUNT(*)                                       AS customers,
    COUNT(r.customer_unique_id)                    AS repeat_within_180d,
    ROUND(COUNT(r.customer_unique_id) / COUNT(*), 4) AS repeat_rate
FROM first_orders f
LEFT JOIN repeat r USING (customer_unique_id)
GROUP BY 1
ORDER BY 1;

-- Q4. Late rate by customer state (states with at least 1,000 orders)
-- name: q4_late_by_state
SELECT
    customer_state,
    COUNT(*)                         AS orders,
    ROUND(AVG(is_late::INT), 4)      AS late_rate,
    ROUND(AVG(delivery_days), 1)     AS avg_delivery_days,
    ROUND(AVG(review_score), 2)      AS avg_review_score
FROM mart_orders
GROUP BY customer_state
HAVING COUNT(*) >= 1000
ORDER BY late_rate DESC;

-- Q4. Late rate by month (is delivery getting better or worse?)
-- name: q4_late_by_month
SELECT
    purchase_month,
    COUNT(*)                     AS orders,
    ROUND(AVG(is_late::INT), 4)  AS late_rate,
    ROUND(AVG(review_score), 2)  AS avg_review_score
FROM mart_orders
GROUP BY 1
ORDER BY 1;
