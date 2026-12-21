# Metric definitions

Every number in this project is computed from these definitions. They were written before the analysis.

| Metric | Definition | Source |
|---|---|---|
| **Analysis window** | Orders purchased from 2017-01-01 to 2018-08-31 (20 full months). Sep–Dec 2016 and Sep–Oct 2018 have too few orders to compare (see `docs/cleaning_log.md`). | `orders.order_purchase_timestamp` |
| **Completed order** | Order with `order_status = 'delivered'`. | `orders` |
| **GMV** (Gross Merchandise Value) | Sum of item `price + freight_value` over completed orders. Items are used instead of payments because one order can have several payment rows (instalments, vouchers). | `order_items` |
| **Product GMV** | Sum of item `price` only (no freight). Used when comparing categories, because freight depends on distance rather than on the category. | `order_items` |
| **Orders** | Count of distinct completed `order_id`. | `orders` |
| **AOV** (Average Order Value) | GMV / Orders. | derived |
| **Customer** | Distinct `customer_unique_id`. `customer_id` is a per-order key and overcounts customers. | `customers` |
| **Repeat customer** | Customer with 2 or more completed orders in the analysis window. | derived |
| **Late delivery** | Completed order whose `order_delivered_customer_date` falls on a later calendar day than `order_estimated_delivery_date`. Orders with no delivery date are excluded from delivery metrics only. | `orders` |
| **Days late** | Calendar days between estimated and actual delivery date, for late orders. | `orders` |
| **Review score** | 1–5 score of the latest review per order. | `reviews` |
| **Low rating** | Review score of 1 or 2. | derived |
| **Category** | English category name from the translation table; products without a category are labelled `unknown`. | `products`, `category_translation` |
| **Seller GMV share** | A seller's GMV / total GMV. Used for the concentration (Pareto) analysis. | derived |

Currency is Brazilian real (BRL). Values are not converted, because the data is from 2017–2018 and conversion would add an assumption.
