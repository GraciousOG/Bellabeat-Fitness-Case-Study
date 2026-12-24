# Bellabeat Case Study: How Can a Wellness Technology Company Play It Smart?

Google Data Analytics Capstone, Case Study 2. Analysis of Fitbit smart-device usage data to guide Bellabeat's marketing strategy, applied to the **Bellabeat app** (with Leaf and Membership).

**Author:** Grace Eneh Ogwuche, Marketing Analytics Team  
**Date:** 30 September 2023  
**Tools:** PostgreSQL (import, cleaning, analysis), Python/matplotlib (charts)

## Deliverables

| File | What it is |
|---|---|
| [`report/Bellabeat_Case_Study_Report.docx`](report/) | Full report: Ask, Prepare, Process, Analyze, Share, Act, plus a colour-coded SQL appendix |
| [`presentation/Bellabeat_Case_Study_Presentation.pptx`](presentation/) | 10-slide deck for the Bellabeat executive and fitness team |
| [`sql/bellabeat_case_study_postgres.sql`](sql/) | PostgreSQL script: create tables, import CSVs, clean data, run all 21 analysis queries |
| [`charts/`](charts/) | Chart images used in the report and deck |

## Business questions

1. What are some trends in smart-device usage?
2. How could these trends apply to Bellabeat customers?
3. How could these trends help influence Bellabeat's marketing strategy?

## Key findings

- Users average **7,824 steps/day**; only **34%** of days reach 10,000 steps.
- Movement peaks at **12 pm** and **7 pm**; 40% of steps happen between 12 pm and 6 pm.
- **80%** of tracked time is sedentary; more sitting goes with fewer steps (r = -0.65). Sunday is the quietest day.
- Sleep averages **7.4 hrs** (92% efficiency), but **41%** of nights are under 7 hours, and daytime activity does not predict sleep (r = -0.16).
- Feature use is uneven: sleep 66%, heart rate 40%, weight 31% of users; full-day wear on only 47% of days.

## Recommendations

Time-of-day nudges, goals matched to activity level, a Membership sleep wind-down programme, a Sunday reset campaign, onboarding that enables sleep and heart rate in week one, and marketing Leaf for all-day comfort.

## Reproduce the analysis

1. Download the data (see [`data/README.md`](data/README.md)) and put the 11 CSV files in `data/`.
2. `createdb bellabeat`
3. `cd data && psql -d bellabeat -f ../sql/bellabeat_case_study_postgres.sql`

Tested on PostgreSQL 16.

## Data and limitations

Source: FitBit Fitness Tracker Data (CC0), 12 March to 12 April 2016, 35 users, about 7.2 million rows. The sample is small, the data is from 2016, the devices are not Bellabeat's, and gender and age are not recorded, so findings describe general smart-device users rather than women specifically.
