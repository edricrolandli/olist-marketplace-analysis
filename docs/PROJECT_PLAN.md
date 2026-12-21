# Project plan

## Goal
Show, with one end-to-end analysis, the skills a Data Analyst / BI intern uses every day: SQL for cleaning and metrics, Python for checks and charts, a spreadsheet performance tracker (pivot, SUMIFS, XLOOKUP), and a Looker Studio dashboard. The write-up is aimed at a category-strategy team in a marketplace.

## Business questions
1. **Trend:** how did GMV, orders and AOV develop from Jan 2017 to Aug 2018?
2. **Categories:** which categories drive GMV, and which grow or shrink fastest?
3. **Sellers:** how concentrated is GMV among top sellers, and what do at-risk sellers (late, low-rated) look like?
4. **Customer experience:** how much does late delivery lower review scores and repeat purchases?

## Tools and their role
| Tool | Role |
|---|---|
| SQL (DuckDB) | Staging, cleaning, data marts and every headline metric |
| Python (pandas, matplotlib) | Data quality profiling, supporting analysis, charts |
| Google Sheets | Category × month performance tracker with pivot tables, SUMIFS and XLOOKUP |
| Looker Studio | 3-page dashboard (Overview, Categories & Sellers, Delivery & Customer Experience) |

## Dashboard pages
1. **Overview:** is the business healthy? 5 KPI cards, monthly GMV trend, filters.
2. **Categories & Sellers:** where does GMV come from and who needs support? Category GMV and growth, seller Pareto, seller ranking table.
3. **Delivery & Customer Experience:** what disappoints customers? Late rate by region and category, rating late vs on time, effect on repeat purchase.

One page answers one question; each number appears in one place; chart titles state the finding.

## Definition of done
- Total GMV matches across SQL, Sheets and Looker.
- Every number in the README and CV comes from a query or notebook in this repo.
- A fresh clone rebuilds every output with `python scripts/run_pipeline.py`.
- Every cleaning decision is logged with its reason and the rows it affects.

## Commit convention
[Conventional Commits](https://www.conventionalcommits.org/): `feat:` new analysis or output, `fix:` corrected logic, `docs:` documentation, `refactor:` restructuring without changing results, `chore:` setup and tooling.
