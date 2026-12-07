# Vancouver Short-Term Rental Investment Dashboard

**PostgreSQL · SQL (joins, CTEs, window functions) · Power BI · DAX**

An interactive Power BI report that shows where a short-term rental condo or house in the City of Vancouver earns the best yield, how its revenue moves through the year, and how wrong a 4.1% forecast could be. It is built on the outputs of my team's 1st-place [DataJam 2026 pipeline](https://github.com/alexmdy/datajam2026). That pipeline recommends buying 12 Downtown 1–2 bedroom condos and running them as a **seasonal hybrid**: nightly guests May–Oct and furnished 30+ night stays Nov–Apr. In the 30+ night months a unit counts as occupied, so it avoids Vancouver's 3% Empty Homes Tax and BC's 1% Speculation and Vacancy Tax.

![Overview page](screenshots/01_overview.png)

## What the dashboard answers

1. **Which local areas give the best yield?** Median 2027 net yield of the comparables in each of Vancouver's 22 local areas, ranked within segment (1–2BR condo vs 3BR+ house). Areas with fewer than 20 units are greyed out as too few to judge.
2. **When does the money come in?** A typical unit's month-by-month revenue under the hybrid plan, compared with renting nightly all year.
3. **What if the nightly rate or occupancy changes?** Two sliders move the nightly rate and occupancy by up to ±10%, and the yield is recalculated for every unit.
4. **How wrong could 4.1% be?** The distribution of 10,000 simulated 2027 yields for the 12-condo plan, plus a one-driver-at-a-time sensitivity tornado.

## Key numbers

| Number | Value | Where it comes from |
|---|---|---|
| Downtown 1–2BR condo median net yield | **4.63%** (n = 475 units) | `v_area_summary`; rank 1 of 5 condo areas with 20+ units |
| 12-condo plan, simulated 2027 net yield | **P10 3.1% · P50 4.1% · P90 5.3%** | 10,000 Monte Carlo years (`sims`), DAX `PERCENTILE.INC` |
| Hybrid vs nightly all year, typical Downtown condo | **+$6.1K/yr** gross revenue ($70,353 vs $64,217) | `v_monthly_revenue`, 12 monthly medians summed with `SUMX` |
| Failing the 6-month 30-day rental test | yield falls to **−0.91%** (−5.02 points from 4.11%) | `sensitivity`: STR all year + Empty Homes Tax + SVT |
| Market drivers (nightly rate, occupancy ±10%) | ±0.36 points each | `sensitivity` |
| What-if: Downtown condo, nightly rate +10% and occupancy +10% | 4.63% → 5.40% | `What-if Yield` measure |

The six market and cost drivers each move the yield by less than half a point. The risk that matters is compliance: if the units fail the 30-day test, the plan loses money. The Monte Carlo does not include this case (its lowest simulated year is 1.65%), so the P10 of 3.1% assumes the plan is carried out as designed.

## Architecture

```mermaid
flowchart LR
    A["DataJam 2026 pipeline<br/>(Python, CSV outputs)"] --> B["00_trim_csvs.py<br/>pandas: 100 → 18 columns"]
    B --> C[("PostgreSQL<br/>6 tables")]
    A --> C
    C --> D["3 SQL views<br/>v_area_summary · v_unit_rank · v_monthly_revenue"]
    C --> E["Power BI (Import)<br/>Power Query: merge, types, dimensions"]
    D --> E
    E --> F["Star schema<br/>fact_unit · dim_area · dim_segment · dim_month"]
    F --> G["DAX measures"]
    G --> H["4 report pages<br/>Overview · Areas · Seasonality · Risk"]
```

### PostgreSQL: tables (`sql/01_create_tables.sql`, `sql/02_load.sql`)

| Table | Rows | Contents |
|---|---|---|
| `units` | 930 | One row per comparable listing (706 condo 1–2BR, 224 house 3BR+): nightly rate, nights booked, revenue, purchase price, all-in capital, NOI and yield |
| `comparables` | 1,809 | Cleaned Inside Airbnb listings before the economics step |
| `area_costs` | 43 | Estimated purchase price by local area and segment (22 condo + 21 house) |
| `seasonality` | 12 | Share of nights and revenue by month |
| `sims` | 10,000 | Simulated 2027 NOI, capital and yield for the 12-condo plan |
| `sensitivity` | 7 | Yield at low / high / base for each driver (tornado) |

### PostgreSQL: views

| View | Rows | Technique |
|---|---|---|
| `v_area_summary` (`04_area_summary.sql`) | 41 | CTE + `GROUP BY` + `PERCENTILE_CONT` for median yield and price per area and segment; `RANK() OVER (PARTITION BY segment, n_with_yield >= 20 …)` ranks only areas with 20+ units (7 ranked, matching the DataJam area ranking) |
| `v_unit_rank` (`05_unit_rank.sql`) | 930 | `RANK() OVER (PARTITION BY segment, local_area ORDER BY yield_hybrid DESC)`; units with no yield get no rank |
| `v_monthly_revenue` (`06_monthly_revenue.sql`) | 492 | CTE of median revenue per area and segment, `CROSS JOIN` with the 12 months (41 × 12), `CASE` for nightly (May–Oct) vs furnished (Nov–Apr) |

`sql/03_explore_joins.sql` is the join check behind the model: `area_costs` has one row per area *and* segment. Joining on area alone duplicates units (1,795 rows); joining on both columns gives 925 rows with an inner join and 930 with a left join.

### Power BI model

- **fact_unit** (930 rows): the `units` table merged in Power Query with `yield_rank` from `v_unit_rank` (left outer join on `id`). `id` is stored as text so that the 19-digit listing ids stay exact.
- **dim_area** (22), **dim_segment** (2), **dim_month** (12): dimension tables. `area_summary` and `monthly_revenue` (from the views) are also related to them.
- 7 relationships, all many-to-one with single-direction filtering from the dimensions. Slicers use dimension columns so that one slicer filters every table.
- **sims** and **sensitivity** have no relationships. They describe the whole 12-condo portfolio, so area and segment filters correctly leave them unchanged.

### DAX measures (selection)

| Measure | Definition |
|---|---|
| Median Yield | `MEDIAN(fact_unit[yield_hybrid])` |
| Avg Nightly Rate | `AVERAGE(fact_unit[adr_2027])` |
| Occupancy | `AVERAGE(fact_unit[nights]) / 365` |
| P10 / P50 / P90 Yield | `PERCENTILE.INC(sims[yield], 0.1 / 0.5 / 0.9)` |
| What-if Yield | `MEDIANX` over units with a known capital cost of (hybrid NOI + extra May–Oct nightly revenue) / capital, where extra revenue = `rev_str × 0.7332 × (1 − 0.405) × ((1 + occupancy shock)(1 + rate shock) − 1)` |
| Yield vs City | `[Median Yield] − CALCULATE([Median Yield], REMOVEFILTERS(dim_area))` |
| Map Yield | Median yield only for areas with 20+ units (otherwise blank, shown grey) |
| Annual Hybrid / Nightly Revenue | `SUMX(VALUES(dim_month[month]), [Monthly Revenue])`: adds up 12 monthly medians |

In What-if Yield, 0.7332 is the May–Oct share of nightly revenue and 0.405 is the cost share of that revenue (Airbnb fee 15.5% + management 20% + maintenance 5%). The two sliders are what-if parameters from −10% to +10%. What-if Yield has to be a measure, not a calculated column, because calculated columns are computed at refresh and can't read a slider.

## Report pages

| | |
|---|---|
| **Overview**: KPI cards, segment/area slicers, what-if sliders, portfolio P10/P50/P90 | **Areas**: shape map of the 22 local areas + yield ranking table |
| ![Overview](screenshots/01_overview.png) | ![Areas](screenshots/02_areas.png) |
| **Seasonality**: hybrid plan by month vs nightly all year | **Risk**: 10,000-run yield histogram + sensitivity tornado |
| ![Seasonality](screenshots/03_seasonality.png) | ![Risk](screenshots/04_risk.png) |

The screenshots show the report with no filters and both sliders at 0. The Seasonality page with no filters shows the median across all areas and both segments; choose condo + Downtown to see the $70,353 vs $64,217 example.

## How to rebuild

Requirements: Windows, Python 3.9+ with pandas, PostgreSQL (built with 19) and Power BI Desktop.

1. Clone [datajam2026](https://github.com/alexmdy/datajam2026) and run `python run_all.py` there. This creates `data/processed/`, which is not committed in that repo.
2. In this repo, set the folder paths at the top of `sql/00_trim_csvs.py` and in the `\copy` lines of `sql/02_load.sql` to your two folders, then run `python sql/00_trim_csvs.py`. It writes `data/units.csv` and `data/comparables.csv` (both already included here).
3. Create an empty database called `vancouver_str` and double-click `sql/rebuild.bat`. If your `psql.exe` is not in `C:\Program Files\PostgreSQL\19\bin\`, edit that path first. It asks for your Postgres password, drops and recreates the 6 tables, loads them, creates the 3 views and runs checks. The output goes to `sql/build_log.txt` (expected row counts: 930 / 1,809 / 43 / 12 / 10,000 / 7).
4. Open `powerbi/vancouver_str.pbix` and click **Home → Refresh**. Power BI connects to `localhost` / `vancouver_str` in Import mode. When asked, choose Database credentials and enter your Postgres user and password. The file stores no credentials.

The shape map's boundary file is embedded in the .pbix. `data/local_areas_topo.json` is the source copy: a TopoJSON of the City of Vancouver local area boundaries whose 22 names match `units.local_area` exactly. `powerbi/str_theme.json` is the report theme.

## Repository layout

```
sql/          00_trim_csvs.py, table/load/view scripts, rebuild.bat
powerbi/      vancouver_str.pbix, str_theme.json
data/         units.csv, comparables.csv, local_areas_topo.json
screenshots/  one PNG per report page
```

## Data sources and attribution

All data comes from the DataJam 2026 pipeline, which uses only public downloads. See its [README](https://github.com/alexmdy/datajam2026#data-sources-all-public-free-no-login) for full details.

- **Inside Airbnb**, Vancouver, 15 June 2026 snapshot, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). `data/units.csv` and `data/comparables.csv` are modified, derived copies: selected columns only, with no host names, URLs or licence numbers.
- **City of Vancouver Open Data**: local area boundaries, property tax report 2026, parcels and short-term rental business licences. Contains information licensed under the Open Government Licence – Vancouver.
- **CMHC** Rental Market Survey (Housing Market Information Portal): city vacancy rates, used by the pipeline's validation step.
- **Statistics Canada**, table 46-10-0092-01, Quarterly Rent Statistics (Statistics Canada Open Licence): long-term rent benchmark.
- **Greater Vancouver REALTORS** MLS HPI, June 2026: used by the pipeline to roll assessed values forward.

## Limitations

- Nights booked and revenue are Inside Airbnb estimates based on reviews, not actual bookings.
- Purchase prices are area medians, not prices for each unit.
- Furnished rents are asking rents by bedroom count, assumed fully let for six months.
- Whether furnished 30+ night stays satisfy the Empty Homes Tax, the SVT and tenancy law needs a legal opinion. That question is the −0.91% scenario above.

## AI use

I built this project with Claude (Anthropic) as a tutor to learn and improve on some skills like SQL and Power BI. I wrote the SQL views (joins, CTEs, window functions), the Power Query steps, the data model and relationships, and the DAX measures, using hints and skeletons where I got stuck. I chose what each report page shows (which visuals and fields). Claude wrote boilerplate (table DDL, `\copy` load lines, `rebuild.bat`), the report theme and the visual layout and formatting, and converted the boundary GeoJSON to TopoJSON. I checked every number in this README against the source data.
