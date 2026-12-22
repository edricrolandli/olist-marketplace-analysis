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
| vs Jan–Aug 2017 | Jan–Aug 2018 against Jan–Aug 2017, the months both years have in full. Percent change, or point change for average review |

Full definitions: [`docs/metric_definitions.md`](../docs/metric_definitions.md).

## Pages
**1. Overview: is the business growing?**
GMV, orders, AOV, customers and average review, each with its change vs Jan–Aug 2017 and a monthly trend line, then monthly GMV and GMV by state (top 10).
Check values: GMV R$ 15.37M (+143.4%) · 96,211 orders (+139.9%) · AOV R$ 159.79 (+1.4%) · 93,104 customers (+141.1%) · review 4.16 (−0.09).

**2. Categories & Sellers: where does GMV come from?**
Top 15 categories by GMV, and the 53 at-risk sellers: 30 or more orders and a late rate of at least 2x the platform average (13.6%+), sorted by GMV. The seller section always covers the full period and all states, because the seller table has one row per seller, so its cards and table are labelled "all time".

**3. Delivery & CX: what disappoints customers?**
Low rating share by days late, late rate by month, and late rate by state (states with 1,000+ orders).
Check values: late rate 6.8% · low rating share 12.8% overall, 9.2% on time vs 80.2% at 8–14 days late · March 2018 late rate 19.0%.

## Filters
Region, State, Year and Month apply to every page, and a selection stays when the viewer switches pages. Click the selected value again to clear one filter, or **Reset** to clear them all. Cards and charts follow the filters, except the seller data on page 2. The change vs Jan–Aug 2017 needs both years, so it shows "-" when one year is selected.

Each filter takes one value, and there is no date-range picker. Both choices keep the Customers count correct: with a date range or several values selected, the tool counts distinct customers per day or per value and adds the counts, so repeat customers are counted more than once.

| Selection | Shown | True count |
|---|---|---|
| Date range covering all dates | 95,323 | 93,104 |
| Every month except March 2018 | 88,016 | 86,409 |
| Year = 2017 | 42,136 | 42,136 |
| Year = 2018, Region = Northeast | 4,586 | 4,586 |

## Visual design
Chart titles say what is shown, not what was found, so they stay correct under any filter. The findings are in the [main README](../README.md) and the [one-page summary](../reports/one_page_summary.pdf).

| Color | Meaning | Example |
|---|---|---|
| Blue | The value to look at first | Top state and top category (moves with the filters), 2018 on the monthly GMV chart |
| Grey | Everything it is compared with | Other states and categories, 2017 on the monthly GMV chart, late rates below 12% |
| Orange | A problem to act on | Late rates of 12% or more, late orders, at-risk sellers |
