# Olist Marketplace Analysis: Growth, Category Mix, Seller Risk and Delivery Experience

End-to-end analysis of **96,211 delivered orders (15.37M BRL GMV)** from Olist, a Brazilian online marketplace, written as if for a marketplace category-strategy team.

**Tools:** SQL (DuckDB) · Python (pandas, matplotlib) · Google Sheets (pivot tables, SUMIFS, XLOOKUP) · Looker Studio (now Data Studio)

**Dashboard:** [Olist Marketplace Performance 2017-2018](https://datastudio.google.com/reporting/83b1d82e-7728-4a74-8171-1d7667259934) (3 pages: Overview, Categories & Sellers, Delivery & CX; [how it is built](dashboard/README.md)) · **Sheets tracker:** [Category Performance Tracker](https://docs.google.com/spreadsheets/d/1ETblAlIo6cHWHTm3Af4upyvgNG_QJxBekgV-kBxC9KE/edit?usp=sharing) (pivot table, SUMIFS, XLOOKUP, reconciliation checks) · **Notebook:** [`notebooks/analysis.ipynb`](notebooks/analysis.ipynb) · **One-page summary:** [PDF](reports/one_page_summary.pdf)

---

## 1. Business problem
A marketplace grows by bringing in more buyers and sellers, but it keeps them only if orders arrive as promised. The questions:

1. **Trend:** how did GMV, orders and average order value (AOV) develop from Jan 2017 to Aug 2018?
2. **Categories:** which categories drive GMV, and which gained or lost share?
3. **Sellers:** how concentrated is GMV, and which sellers put the customer experience at risk?
4. **Customer experience:** how much does late delivery hurt review scores and repeat purchase?

## 2. Data
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle, CC BY-NC-SA 4.0): 9 tables, 99,441 orders from Sep 2016 to Oct 2018, with items, payments, reviews, products, sellers and customers.

**Analysis set after cleaning:** delivered orders purchased Jan 2017 – Aug 2018 → 96,211 orders, 93,104 customers, 2,945 sellers.

Main data-quality issues and how they were handled ([full cleaning log](docs/cleaning_log.md)):

| Issue | Decision |
|---|---|
| Sparse months at both ends (329 orders in Sep–Dec 2016, 20 in Sep–Oct 2018) | Analyse the 20 full months Jan 2017 – Aug 2018 |
| 2,961 orders split across several payment rows; 241 delivered orders where payment ≠ items + freight | GMV built from item price + freight, not payments |
| `customer_id` changes on every order (99,441 ids, 96,096 real customers) | Customers counted with `customer_unique_id` |
| 547 orders with more than one review | Keep the latest review per order |
| 610 products without a category; 2 untranslated categories | Label `unknown` / translate manually, so GMV still reconciles |

## 3. Method
```
raw CSV ─► sql/01_staging.sql ─► sql/02_cleaning.sql ─► sql/03_marts.sql ─► sql/checks.sql (data tests)
                                                              │
                     ┌────────────────────────────────────────┼─────────────────────────┐
                     ▼                                        ▼                         ▼
          sql/04_analysis.sql                     notebooks/analysis.ipynb      data/processed/*.csv
          (every headline number,                 (significance tests,           ─► Google Sheets tracker
           saved to reports/results/)              charts)                        ─► Looker Studio dashboard
```
- Metrics were defined **before** the analysis: [`docs/metric_definitions.md`](docs/metric_definitions.md).
- Six data tests run on every build, including **GMV reconciling across order, item, category and seller tables**.
- Differences are tested with a two-proportion z-test before being called findings.

## 4. Findings

**1. Growth came from more orders, not bigger baskets.** Jan–Aug 2018 GMV was **+143.4%** year over year (3.47M → 8.45M BRL) and orders were +139.9%, but AOV moved only **+1.4%** (157.87 → 160.12 BRL). Only **3.0%** of customers ordered more than once.
![Monthly GMV](reports/figures/fig1_monthly_gmv.png)

**2. Category mix is shifting.** The top 7 of 74 categories (incl. `unknown`) make up 49.9% of GMV, led by health & beauty (9.2%). Comparing product-GMV share Jan–Aug 2018 vs 2017, **watches & gifts (+2.81 pp)** and **health & beauty (+2.33 pp)** gained the most; **cool stuff (−3.74 pp)**, garden tools (−1.67 pp), perfumery (−1.66 pp) and toys (−1.63 pp) lost the most.
![Category share shift](reports/figures/fig2_category_share_shift.png)

**3. GMV depends on a small group of sellers.** **132 sellers (4.5%) generate 50% of GMV** and 549 (18.6%) generate 80%.
![Seller Pareto](reports/figures/fig3_seller_pareto.png)

**4. 53 established sellers are late twice as often as the platform.** Among sellers with ≥30 orders, 53 have a late rate at least 2× the platform average: **17.0% late vs 6.2%** for other established sellers, average review **3.81 vs 4.15**. They hold 4.4% of GMV (680K BRL). [Seller list](reports/results/q3_at_risk_sellers.csv)

**5. Late orders get far more bad reviews, mostly from customers who are still waiting.** **62.4%** of late orders got a 1–2 star review vs **9.2%** of on-time orders (z = 122.8, p < 0.001). Even among orders 1–3 days late it is 32.1%. Timing matters: 70% of the late-order reviews (4,471 of 6,378) were answered **before the order arrived**, and 80.7% of those were 1–2 stars. Among late orders reviewed after arrival, it was 19.5% ([breakdown](reports/results/q4_review_by_answer_time.csv)). A late first order was followed by a lower 180-day repeat rate (2.67% vs 3.16%), but that gap is **not statistically significant** (p = 0.09).
![Low ratings by days late](reports/figures/fig4_low_rating_by_days_late.png)

**6. Lateness clusters in peak months and in distant states.** The late rate jumped to 12.4% in Nov 2017 (Black Friday month), then 14.1% in Feb 2018 and 19.0% in Mar 2018, when the average review fell to 3.81. By state, CE (13.8%), BA (12.2%) and RJ (12.1%) receive late orders 2.7–3× as often as SP (4.5%). RJ alone has 12,310 orders.
![Late rate by month](reports/figures/fig5_late_rate_by_month.png)
![Late rate by state](reports/figures/fig6_late_rate_by_state.png)

## 5. Recommendations
1. **Protect delivery promises before peak season**: add carrier capacity or widen estimated dates for orders to RJ and the Northeast in Nov–Mar, since even 1–3 days late triples low ratings.
2. **Put the 53 at-risk sellers on a delivery scorecard** with an SLA target and coaching, before removing them; they still bring 4.4% of GMV.
3. **Manage the top ~130 sellers as key accounts**, because they carry half of GMV.
4. **Shift campaign slots toward gaining categories** (watches & gifts, health & beauty, baby, housewares) and review why cool stuff, garden tools, perfumery and toys are losing share.
5. **Test retention levers** (second-order voucher, bundles): repeat purchase (3.0%) and AOV growth (+1.4%) are the weakest parts of growth.

## 6. Limitations
- Only delivered orders are analysed, so late rates for the last months are likely **understated** (orders still in transit are excluded).
- Observational data: late orders may differ in distance or product size, so the link with reviews is strong evidence but not proof of cause.
- Reviews answered before and after arrival come from different customers and different delays, so the 19.5% is not the "true" effect of a late delivery.
- Values are 2017–2018 BRL, not converted or inflation-adjusted.

## 7. How to run
```bash
pip install -r requirements.txt
# download the Kaggle archive and put the 9 CSV files in data/raw/
python scripts/run_pipeline.py          # builds data/olist.duckdb, runs tests, writes data/processed and reports/results
jupyter nbconvert --to notebook --execute --inplace notebooks/analysis.ipynb
```

## Repository structure
```
sql/            staging, cleaning, marts, analysis queries and data tests
scripts/        raw-data profiling and the pipeline runner
notebooks/      significance tests and charts
dashboard/      data model, metrics and filter design of the dashboard
docs/           metric definitions, cleaning log
data/processed/ marts used by Google Sheets and Looker Studio
reports/        one-page summary, figures, query results, data-quality profile
```
