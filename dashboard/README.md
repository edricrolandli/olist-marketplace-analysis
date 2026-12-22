# Dashboard: how it is built

[Open the dashboard](https://datastudio.google.com/reporting/83b1d82e-7728-4a74-8171-1d7667259934) (Looker Studio, now Data Studio). Three pages, one question each. Every number matches the SQL results in [`reports/results/`](../reports/results).

## Data sources
| Source | File | Grain | Used on |
|---|---|---|---|
| `olist_orders` | [`mart_dashboard_orders.csv`](../data/processed/mart_dashboard_orders.csv) | one row per delivered order | all pages |
| `olist_sellers` | [`mart_sellers.csv`](../data/processed/mart_sellers.csv) | one row per seller | page 2 |

## Metrics
| Metric | How it is calculated |
|---|---|
| GMV | Sum of `gmv` (item price + freight) |
| Orders | Record count (one row = one order) |
| AOV | GMV / Orders |
| Customers | Distinct count of `customer_key` |
| Late rate | Late orders / orders with a delivery date |
| Avg review | Average of `review_score` |
| Low rating share | Reviews of 1 or 2 stars / all reviews |

Full definitions: [`docs/metric_definitions.md`](../docs/metric_definitions.md).

## Pages
**1. Overview: is the business growing?**
GMV, orders, AOV, customers and average review, each with a monthly trend line, then monthly GMV and monthly AOV.
Check values: GMV R$ 15.37M · 96,211 orders · AOV R$ 159.79 · 93,104 customers · review 4.16.

**2. Categories & Sellers: where does GMV come from?**
Top 15 categories by GMV, and a ranking of the 625 sellers with 30 or more orders. Rows with a late rate of at least 2x the platform average (13.6%+) are highlighted: 53 sellers. The seller section always covers the full period and all states, because the seller table has one row per seller.

**3. Delivery & CX: what disappoints customers?**
Low rating share by days late, late rate by month, and late rate by state (states with 1,000+ orders).
Check values: late rate 6.8% · low rating share 12.8% overall, 9.2% on time vs 80.2% at 8–14 days late · March 2018 late rate 19.0%.

## Filters
Region, State, Year and Month apply to every page, and a selection stays when the viewer switches pages. Click the selected value again to clear one filter, or **Reset** to clear them all.

Each filter takes one value, and there is no date-range picker. Both choices keep the Customers count correct: with a date range or several values selected, the tool counts distinct customers per day or per value and adds the counts, so repeat customers are counted more than once.

| Selection | Shown | True count |
|---|---|---|
| Date range covering all dates | 95,323 | 93,104 |
| Every month except March 2018 | 88,016 | 86,409 |
| Year = 2017 | 42,136 | 42,136 |
| Year = 2018, Region = Northeast | 4,586 | 4,586 |

## Style
Blue is used for normal values and orange for the problem being highlighted (late orders, low ratings, at-risk sellers). Chart titles state the finding.
