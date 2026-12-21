# Cleaning log

Raw data profile: [`reports/data_quality_profile.txt`](../reports/data_quality_profile.txt) (from `scripts/01_profile_raw.py`).
Each decision is tagged in `sql/02_cleaning.sql`. Counts below come from the built database.

| ID | Issue found | Decision | Rows affected | Why |
|---|---|---|---|---|
| C1 | Sep–Dec 2016 has 329 orders in total (Nov 2016 has none); Sep–Oct 2018 has 20. Other months have 800–7,544. | Keep orders purchased 2017-01-01 to 2018-08-31. | 349 of 99,441 orders excluded | Sparse months at both ends distort trends and growth rates. |
| C2 | Only 96,211 of the 99,092 orders in the window were delivered; the rest are shipped, unavailable, canceled, processing, invoiced, created or approved. | Revenue metrics use delivered orders only. GMV = item price + freight from `order_items`. | 2,881 non-delivered orders excluded | Canceled/unavailable orders are not realised sales. Payments are not used for GMV because 2,961 orders have several payment rows (instalments, vouchers); in 241 delivered orders total payment differs from items + freight by more than 1 BRL. |
| C3 | 99,441 `customer_id` but 96,096 `customer_unique_id` in the raw data: `customer_id` is a new key per order. | Count customers with `customer_unique_id`. | 96,211 orders map to 93,104 customers | Using `customer_id` would make every customer look like a one-time buyer. |
| C4 | 547 orders have more than one review (523 of them in the analysis set); some `review_id` values repeat. | Keep the most recently answered review per order. | 523 orders de-duplicated; 643 delivered orders have no review and keep a NULL score | One score per order avoids double-counting in averages. |
| C5 | 610 products have no category; 2 categories have no English translation. | Label missing as `unknown`; translate the 2 categories manually. | 1,535 items (197,599.77 BRL GMV) labelled `unknown`; 22 items translated | Dropping them would remove GMV and break reconciliation with totals. |
| C6 | 8 delivered orders have no delivery date. | Keep them for GMV; leave delivery metrics NULL. | 8 orders | Their sale happened; only the delivery outcome is unknown. |
| C7 | Geolocation table has 261,831 exact duplicate rows out of 1,000,163. | Not used. Regions come from `customer_state` and `seller_state`. | whole table | State-level analysis does not need coordinates. |

## Data tests (`sql/checks.sql`, run on every build)
- `mart_orders` has one row per order
- every completed order in the window has items
- no items are lost when joining products and sellers
- GMV reconciles across order, item, category and seller tables
- one review per order
- no missing customer ids
