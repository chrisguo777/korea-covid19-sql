# South Korea COVID-19 Database Analysis (MySQL)

A MySQL database built from a public COVID-19 dataset, with five SQL views that answer simple epidemiology questions. Individual course project (DATA 521, Emory University), Dec 2025 – Jan 2026.

**SQL used:** self-join, window functions (`LAST_VALUE ... OVER`), CTEs, views, foreign keys, data cleaning.

## Questions and results

Data covers January 20 to June 30, 2020.

| # | Question | Main technique | Result |
|---|---|---|---|
| 1 | How many confirmed cases did each province have? | Join on an aggregated table | Daegu had 6,906, more than half of all cases with a province |
| 2 | Which 20 patients infected the most people? | Self-join on `infected_by` | The top patient infected 51 people |
| 3 | What share of cases did each age group have, month by month? | CTEs + window functions | People in their 20s were the largest group: 26% of cases by the end of June |
| 4 | When did each age group reach 50%, 75% and 90% of its final count? | CTEs + `UNION ALL` | The 20s and 40s reached 50% first, on March 5 |
| 5 | Which types of places had the most cases? | `CASE WHEN` on text | Churches: 5,536 cases |

Full outputs are in [`results/`](results).

## Files

```
sql/01_schema_and_load.sql     create tables and load the CSV files
sql/02_keys_and_cleaning.sql   add keys, clean province and city values
sql/03_queries.sql             the five views
results/                       output of each view (CSV)
```

## How to run

You need MySQL 8.0.

1. Download the dataset from Kaggle: [kimjihoo/coronavirusdataset](https://www.kaggle.com/datasets/kimjihoo/coronavirusdataset). Put the CSV files in `data/`. The raw data is not in this repo.
2. Turn on local file loading on the server: `SET GLOBAL local_infile = 1;`
3. Run the three files in order from the repo root:

```bash
mysql --local-infile=1 -u <user> -p < sql/01_schema_and_load.sql
mysql -u <user> -p < sql/02_keys_and_cleaning.sql
mysql -u <user> -p < sql/03_queries.sql
```

## Corrections (December 2026)

I checked the results against the raw CSV files and fixed these problems from the first version:

- **Cumulative counts were summed.** `timeprovince.confirmed` is a running total, so `SUM` over days gave more than 800,000 cases for Daegu. The view now uses the last day.
- **A third of the patients were missing.** Some patient IDs are larger than the `INT` limit, so only 3,420 of 5,165 rows were loaded. With `BIGINT`, three more patients enter the top 20.
- **Clusters without coordinates were missing.** Rows with `-` as latitude were dropped. They are now loaded with `NULL`.

## Limits

- Only about a quarter of patients have a recorded infector, so the top 20 list is based on incomplete contact tracing.
- In question 5, 4,542 cases are in "Other / Unspecified". Most of them are contacts of known patients, cases from overseas, or have no clear source.
