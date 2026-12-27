# Marketing Campaign Performance Analysis

An analysis of 200,000 marketing campaigns from 2021, using Excel, PostgreSQL and Power BI to compare performance across channels, campaign types, companies, customer segments and months.

## Project files

| File | Contents |
|---|---|
| `marketing_campaign_analysis.xlsx` | Cleaned data and formula-based summaries by campaign type, channel, company and month |
| `marketing_campaign_analysis.sql` | Data cleaning, calculated metrics, validation checks and business questions |
| `marketing_campaign_dashboard.pbix` | Interactive Power BI dashboard |

## Process

1. **Cleaning:** trimmed text fields, converted duration to number of days and turned acquisition cost into a numeric value.
2. **Metrics:** calculated CTR (clicks / impressions), CPC (cost / clicks) and estimated conversions (clicks × conversion rate).
3. **Validation:** checked for duplicate IDs, missing values and invalid values.
4. **Analysis:** answered business questions with aggregations, CTEs, window functions, subqueries, joins and CASE expressions.
5. **Dashboard:** built KPI cards, charts, a matrix and filters in Power BI.

## Business questions

- How do spend, CTR, CPC and estimated CPA compare by channel?
- Which campaigns have the highest ROI?
- Which campaigns get many clicks but convert poorly?
- How do spend and ROI change by month?
- Which channel has the highest ROI in each customer segment?
- Which high-ROI campaigns cost less than average?
- Which channels and ROI bands stand out?
- How does each campaign type compare with its channel average?

## Dashboard

- **KPIs:** total spend, overall CTR, overall CPC, estimated CPA, average ROI and average conversion rate
- **Charts:** average ROI by channel, estimated CPA by campaign type and monthly total spend
- **Matrix:** average ROI by customer segment and channel
- **Filters:** company, location and date

## Key results

| Metric | Value |
|---|---|
| Total spend | $2.50 billion |
| Overall CTR | 9.98% |
| Overall CPC | $22.74 |
| Estimated CPA | $284.04 |
| Average conversion rate | 8.01% |
| Average ROI | 5.00 |

## Findings

- No duplicate IDs or missing values were found.
- Channels perform almost identically: average ROI 4.99–5.02, CTR 9.9%–10.0% and estimated CPA $282–285.
- Campaign types are also very close, with average ROI between 4.99 and 5.01.
- The leading channel in each customer segment wins by a very small margin.

## Recommendation

Do not shift budget based on these results alone. First verify the data source and metric definitions, then test channel changes with a controlled experiment.

## How to run

1. **SQL:** in pgAdmin, run the `CREATE TABLE stg_campaigns` statement, import `marketing_campaign_dataset.csv` with the header option on, then run the rest of the script.
2. **Excel:** open the workbook.
3. **Power BI:** open the `.pbix` file in Power BI Desktop.
