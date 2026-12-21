# Looker Studio dashboard: build spec

Three pages, one question each. Every number must match the SQL results in `reports/results/`; the expected values are listed per page so the dashboard can be checked after it is built.

## Data sources (Looker Studio → Add data → File Upload)
| Source name | File | Used on |
|---|---|---|
| `orders` | `data/processed/mart_orders.csv` | all pages |
| `sellers` | `data/processed/mart_sellers.csv` | page 2 |
| `category_tracker` | Google Sheets tracker, tab `Data` | page 2 (category trend) |

## Calculated fields on `orders`
| Field | Formula |
|---|---|
| GMV | `SUM(gmv)` |
| Orders | `COUNT_DISTINCT(order_id)` |
| AOV | `SUM(gmv) / COUNT_DISTINCT(order_id)` |
| Customers | `COUNT_DISTINCT(customer_unique_id)` |
| Late rate | `SUM(CASE WHEN is_late = true THEN 1 ELSE 0 END) / SUM(CASE WHEN is_late IS NULL THEN 0 ELSE 1 END)` |
| Avg review | `AVG(review_score)` |
| Low rating share | `SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END) / COUNT(review_score)` |
| Delivery status (dimension) | `CASE WHEN is_late = true THEN "Late" WHEN is_late = false THEN "On time" ELSE "No delivery date" END` |
| Days late bucket (dimension) | `CASE WHEN days_vs_estimate <= 0 THEN "0. On time or early" WHEN days_vs_estimate <= 3 THEN "1. 1-3 days late" WHEN days_vs_estimate <= 7 THEN "2. 4-7 days late" WHEN days_vs_estimate <= 14 THEN "3. 8-14 days late" ELSE "4. 15+ days late" END` |

If `is_late` is imported as text, replace `= true` with `= "true"` and `= false` with `= "false"`.

## Filter bar (report-level, shown on every page)
Four single-select drop-downs in one row at the top right. They are report-level controls, so a selection stays when the viewer switches pages. Click the selected value again to clear it.

| Control | Field | Values |
|---|---|---|
| Region | `CASE` on `customer_state` (North, Northeast, Central-West, Southeast, South) | 5 |
| State | `customer_state` | 27 |
| Year | `LEFT_TEXT(purchase_month, 4)` | 2017, 2018 |
| Month | `LEFT_TEXT(purchase_month, 7)`, sorted ascending | 2017-01 … 2018-08 |

Why single-select and no date-range picker: Customers is `COUNT_DISTINCT`. With a file-upload source, Looker Studio answers a date-range filter (on the calculated `PARSE_DATE` field) or a multi-value filter by counting distinct customers per day or per selected value and adding the counts. A customer who ordered on several days or months is then counted more than once. Tested: all dates with a date-range filter gave 95,323 customers, which equals the sum of daily distinct counts; the true count is 93,104. Single-value filters return the exact count (checked against Python: 2017 → 42,136; Northeast in 2018 → 4,586).

## Page 1. Overview: is the business growing?
- Scorecards: GMV, Orders, AOV, Customers, Avg review.
- Time series: GMV by `purchase_month` (bars).
- Time series: AOV by `purchase_month` (line), to show it stays flat while GMV grows.
- **Expected with no filter:** GMV R$15,373,120 · Orders 96,211 · AOV R$159.79 · Customers 93,104 · Avg review 4.16.

## Page 2. Categories & sellers: where does GMV come from?
- Bar chart: GMV by `main_category`, top 15, sorted descending.
- Table from `category_tracker`: category name, GMV per year, with a heatmap on GMV.
- Table from `sellers`: seller_id, seller_state, orders, GMV, late_rate, avg_review_score, sorted by GMV; filter `orders >= 30`.
- Scorecard text: "132 sellers (4.5%) generate 50% of GMV" (from `q3_seller_concentration.csv`).
- **Expected:** health_beauty is the largest category; 625 sellers have 30 or more orders.

## Page 3. Delivery & customer experience: what disappoints customers?
- Scorecards: Late rate, Low rating share.
- Bar chart: Low rating share by Days late bucket (excluding "No delivery date").
- Time series: Late rate by `purchase_month`.
- Bar chart: Late rate by `customer_state`, sorted descending; filter states with at least 1,000 orders.
- **Expected:** late rate 6.8%; low rating share 9.2% on time vs 62.4% late; Mar 2018 late rate 19.0%.

## Style
- Theme font Roboto; KPI values navy `#0f2742`; page subtitles 14 px.
- One accent colour (blue `#257de0`) for normal values and orange (`#f47230`) only for the problem being highlighted (late orders, at-risk sellers).
- Chart titles state the finding, as in the README.
- Each page has a one-line note at the bottom with the metric definitions link: `docs/metric_definitions.md`.
