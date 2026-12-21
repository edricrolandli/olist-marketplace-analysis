"""Profile raw Olist tables: row counts, missing values, duplicates, key integrity.

Run from the project root:  python scripts/01_profile_raw.py
"""
from pathlib import Path

import duckdb

RAW = Path("data/raw")
con = duckdb.connect()

tables = {
    "customers": "olist_customers_dataset.csv",
    "geolocation": "olist_geolocation_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "payments": "olist_order_payments_dataset.csv",
    "reviews": "olist_order_reviews_dataset.csv",
    "orders": "olist_orders_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "category_translation": "product_category_name_translation.csv",
}

for name, file in tables.items():
    con.execute(
        f"CREATE VIEW {name} AS SELECT * FROM read_csv_auto('{(RAW / file).as_posix()}', header=true)"
    )

print("=== Row counts, missing values, full-row duplicates ===")
for name in tables:
    n = con.execute(f"SELECT COUNT(*) FROM {name}").fetchone()[0]
    dup = con.execute(
        f"SELECT COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM {name})) FROM {name}"
    ).fetchone()[0]
    print(f"\n{name}: {n:,} rows, {dup:,} exact duplicate rows")
    cols = con.execute(f"DESCRIBE {name}").fetchall()
    for col, dtype, *_ in cols:
        nulls = con.execute(f'SELECT COUNT(*) FROM {name} WHERE "{col}" IS NULL').fetchone()[0]
        flag = f"  <-- {nulls:,} null ({nulls / n:.1%})" if nulls else ""
        print(f"  {col:32s} {dtype:12s}{flag}")

q = lambda sql: con.execute(sql).fetchall()

print("\n=== Orders ===")
print("status:", q("SELECT order_status, COUNT(*) FROM orders GROUP BY 1 ORDER BY 2 DESC"))
print("purchase range:", q("SELECT MIN(order_purchase_timestamp), MAX(order_purchase_timestamp) FROM orders"))
print("orders per month:", q("""
    SELECT strftime(order_purchase_timestamp, '%Y-%m') m, COUNT(*) FROM orders GROUP BY 1 ORDER BY 1"""))
print("delivered but no delivery date:", q("""
    SELECT COUNT(*) FROM orders WHERE order_status='delivered' AND order_delivered_customer_date IS NULL"""))
print("delivered date before purchase:", q("""
    SELECT COUNT(*) FROM orders WHERE order_delivered_customer_date < order_purchase_timestamp"""))
print("orders without items:", q("""
    SELECT o.order_status, COUNT(*) FROM orders o
    LEFT JOIN (SELECT DISTINCT order_id FROM order_items) i USING(order_id)
    WHERE i.order_id IS NULL GROUP BY 1"""))
print("orders without payments:", q("""
    SELECT COUNT(*) FROM orders o WHERE order_id NOT IN (SELECT order_id FROM payments)"""))

print("\n=== Customers ===")
print("customer_id vs customer_unique_id:", q("""
    SELECT COUNT(DISTINCT customer_id), COUNT(DISTINCT customer_unique_id) FROM customers"""))

print("\n=== Order items ===")
print("price / freight stats:", q("""
    SELECT MIN(price), MEDIAN(price), MAX(price), MIN(freight_value), MAX(freight_value),
           SUM(CASE WHEN price<=0 THEN 1 ELSE 0 END) FROM order_items"""))
print("items per order distribution:", q("""
    SELECT n, COUNT(*) FROM (SELECT order_id, COUNT(*) n FROM order_items GROUP BY 1) GROUP BY 1 ORDER BY 1"""))
print("orders with >1 seller:", q("""
    SELECT COUNT(*) FROM (SELECT order_id FROM order_items GROUP BY 1 HAVING COUNT(DISTINCT seller_id)>1)"""))

print("\n=== Payments ===")
print("types:", q("SELECT payment_type, COUNT(*) FROM payments GROUP BY 1 ORDER BY 2 DESC"))
print("orders with >1 payment row:", q("""
    SELECT COUNT(*) FROM (SELECT order_id FROM payments GROUP BY 1 HAVING COUNT(*)>1)"""))
print("payment total vs items+freight (orders where |diff| > 1 BRL):", q("""
    WITH p AS (SELECT order_id, SUM(payment_value) pay FROM payments GROUP BY 1),
         i AS (SELECT order_id, SUM(price+freight_value) items FROM order_items GROUP BY 1)
    SELECT COUNT(*), SUM(CASE WHEN ABS(pay-items)>1 THEN 1 ELSE 0 END)
    FROM p JOIN i USING(order_id)"""))

print("\n=== Reviews ===")
print("rows / distinct review_id / distinct order_id:", q("""
    SELECT COUNT(*), COUNT(DISTINCT review_id), COUNT(DISTINCT order_id) FROM reviews"""))
print("orders with >1 review:", q("""
    SELECT COUNT(*) FROM (SELECT order_id FROM reviews GROUP BY 1 HAVING COUNT(*)>1)"""))
print("score distribution:", q("SELECT review_score, COUNT(*) FROM reviews GROUP BY 1 ORDER BY 1"))

print("\n=== Products ===")
print("products without category:", q("SELECT COUNT(*) FROM products WHERE product_category_name IS NULL"))
print("categories with no English translation:", q("""
    SELECT DISTINCT p.product_category_name FROM products p
    LEFT JOIN category_translation t USING(product_category_name)
    WHERE p.product_category_name IS NOT NULL AND t.product_category_name IS NULL"""))
print("distinct categories:", q("SELECT COUNT(DISTINCT product_category_name) FROM products"))
print("order items whose product has no category:", q("""
    SELECT COUNT(*), SUM(price) FROM order_items i JOIN products p USING(product_id)
    WHERE p.product_category_name IS NULL"""))

print("\n=== Sellers / geolocation ===")
print("sellers:", q("SELECT COUNT(*), COUNT(DISTINCT seller_state) FROM sellers"))
print("geolocation distinct zip prefixes:", q("SELECT COUNT(DISTINCT geolocation_zip_code_prefix) FROM geolocation"))
print("state name spelling variants of city (sample):", q("""
    SELECT COUNT(DISTINCT geolocation_city) FROM geolocation"""))
