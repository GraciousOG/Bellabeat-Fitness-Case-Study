-- =====================================================================
--  Bellabeat Case Study 2: How Can a Wellness Technology Company Play It Smart?
--  PostgreSQL script: import, clean and analyse the Fitbit Fitness Tracker data
--  Author: Grace Eneh Ogwuche, Marketing Analytics Team      Date: 30 September 2023
--
--  HOW TO RUN
--    1. Put the 11 CSV files in one folder (file names as in the \copy commands below).
--    2. Create an empty database:   createdb bellabeat
--    3. From that folder run:       psql -d bellabeat -f bellabeat_case_study_postgres.sql
--    (or run the sections one by one in pgAdmin, using Import/Export for the CSVs)
--
--  SECTIONS
--    Setup    00a-00b   create tables, import CSVs, convert text dates to real types
--    Prepare  01-02     inventory and feature adoption
--    Process  03-05     data-quality checks, clean views, integrity check
--    Analyze  06-22     activity, time-of-day, segments, sleep, heart rate, weight
-- =====================================================================


-- #####################################################################
-- SETUP
-- #####################################################################

-- ---------------------------------------------------------------------
-- Query 00a: Create tables and import the CSV files
-- Purpose: Creates one table per CSV file (timestamps arrive as text) and loads the data with psql's \copy command. Edit the file paths if the CSVs are not in psql's working folder.
-- ---------------------------------------------------------------------
-- Read the M/D/YYYY dates in the CSV files as month-first
SET datestyle = 'ISO, MDY';

CREATE TABLE daily_activity (
    Id BIGINT, ActivityDate TEXT, TotalSteps INT, TotalDistance NUMERIC,
    TrackerDistance NUMERIC, LoggedActivitiesDistance NUMERIC, VeryActiveDistance NUMERIC,
    ModeratelyActiveDistance NUMERIC, LightActiveDistance NUMERIC, SedentaryActiveDistance NUMERIC,
    VeryActiveMinutes INT, FairlyActiveMinutes INT, LightlyActiveMinutes INT,
    SedentaryMinutes INT, Calories INT
);
CREATE TABLE hourly_calories    (Id BIGINT, ActivityHour TEXT, Calories INT);
CREATE TABLE hourly_intensities (Id BIGINT, ActivityHour TEXT, TotalIntensity INT, AverageIntensity NUMERIC);
CREATE TABLE hourly_steps       (Id BIGINT, ActivityHour TEXT, StepTotal INT);
CREATE TABLE minute_sleep       (Id BIGINT, sleep_time TEXT, value INT, logId BIGINT);
CREATE TABLE weight_log (
    Id BIGINT, weigh_time TEXT, WeightKg NUMERIC, WeightPounds NUMERIC,
    Fat NUMERIC, BMI NUMERIC, IsManualReport BOOLEAN, LogId BIGINT
);
CREATE TABLE heartrate_seconds  (Id BIGINT, reading_time TEXT, Value INT);
CREATE TABLE minute_calories    (Id BIGINT, ActivityMinute TEXT, Calories NUMERIC);
CREATE TABLE minute_intensities (Id BIGINT, ActivityMinute TEXT, Intensity INT);
CREATE TABLE minute_mets        (Id BIGINT, ActivityMinute TEXT, METs INT);
CREATE TABLE minute_steps       (Id BIGINT, ActivityMinute TEXT, Steps INT);

-- Load the files (run from psql; the header row in each file is skipped)
\copy daily_activity      FROM 'dailyActivity_merged.csv'           WITH (FORMAT csv, HEADER true)
\copy hourly_calories     FROM 'hourlyCalories_merged.csv'          WITH (FORMAT csv, HEADER true)
\copy hourly_intensities  FROM 'hourlyIntensities_merged.csv'       WITH (FORMAT csv, HEADER true)
\copy hourly_steps        FROM 'hourlySteps_merged.csv'             WITH (FORMAT csv, HEADER true)
\copy minute_sleep        FROM 'minuteSleep_merged.csv'             WITH (FORMAT csv, HEADER true)
\copy weight_log          FROM 'weightLogInfo_merged.csv'           WITH (FORMAT csv, HEADER true)
\copy heartrate_seconds   FROM 'heartrate_seconds_merged.csv'       WITH (FORMAT csv, HEADER true)
\copy minute_calories     FROM 'minuteCaloriesNarrow_merged.csv'    WITH (FORMAT csv, HEADER true)
\copy minute_intensities  FROM 'minuteIntensitiesNarrow_merged.csv' WITH (FORMAT csv, HEADER true)
\copy minute_mets         FROM 'minuteMETsNarrow_merged.csv'        WITH (FORMAT csv, HEADER true)
\copy minute_steps        FROM 'minuteStepsNarrow_merged.csv'       WITH (FORMAT csv, HEADER true)

-- ---------------------------------------------------------------------
-- Query 00b: Convert text dates to DATE and TIMESTAMP types
-- Purpose: Cleaning step 1: the CSV dates are text such as 3/12/2016 12:00:00 AM. Converting them to real date types lets us sort, group and filter by time.
-- ---------------------------------------------------------------------
-- Convert text columns to proper date / timestamp types
ALTER TABLE daily_activity ALTER COLUMN ActivityDate TYPE DATE USING ActivityDate::DATE;
ALTER TABLE hourly_calories ALTER COLUMN ActivityHour TYPE TIMESTAMP USING ActivityHour::TIMESTAMP;
ALTER TABLE hourly_intensities ALTER COLUMN ActivityHour TYPE TIMESTAMP USING ActivityHour::TIMESTAMP;
ALTER TABLE hourly_steps ALTER COLUMN ActivityHour TYPE TIMESTAMP USING ActivityHour::TIMESTAMP;
ALTER TABLE minute_sleep ALTER COLUMN sleep_time TYPE TIMESTAMP USING sleep_time::TIMESTAMP;
ALTER TABLE weight_log ALTER COLUMN weigh_time TYPE TIMESTAMP USING weigh_time::TIMESTAMP;
ALTER TABLE heartrate_seconds ALTER COLUMN reading_time TYPE TIMESTAMP USING reading_time::TIMESTAMP;
ALTER TABLE minute_calories ALTER COLUMN ActivityMinute TYPE TIMESTAMP USING ActivityMinute::TIMESTAMP;
ALTER TABLE minute_intensities ALTER COLUMN ActivityMinute TYPE TIMESTAMP USING ActivityMinute::TIMESTAMP;
ALTER TABLE minute_mets ALTER COLUMN ActivityMinute TYPE TIMESTAMP USING ActivityMinute::TIMESTAMP;
ALTER TABLE minute_steps ALTER COLUMN ActivityMinute TYPE TIMESTAMP USING ActivityMinute::TIMESTAMP;

-- #####################################################################
-- PREPARE
-- #####################################################################

-- ---------------------------------------------------------------------
-- Query 01: Dataset inventory
-- Purpose: Row count, distinct users and date range for every table, to understand what we are working with.
-- ---------------------------------------------------------------------
-- Inventory of every table: rows, distinct users (Id) and date coverage
WITH inventory AS (
SELECT 'daily_activity' AS table_name, COUNT(*) AS total_rows, COUNT(DISTINCT Id) AS users,
       MIN(ActivityDate)::TEXT AS first_date, MAX(ActivityDate)::TEXT AS last_date
FROM daily_activity
UNION ALL
SELECT 'hourly_calories', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityHour)::TEXT, MAX(ActivityHour)::TEXT
FROM hourly_calories
UNION ALL
SELECT 'hourly_intensities', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityHour)::TEXT, MAX(ActivityHour)::TEXT
FROM hourly_intensities
UNION ALL
SELECT 'hourly_steps', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityHour)::TEXT, MAX(ActivityHour)::TEXT
FROM hourly_steps
UNION ALL
SELECT 'minute_sleep', COUNT(*), COUNT(DISTINCT Id), MIN(sleep_time)::TEXT, MAX(sleep_time)::TEXT
FROM minute_sleep
UNION ALL
SELECT 'weight_log', COUNT(*), COUNT(DISTINCT Id), MIN(weigh_time)::TEXT, MAX(weigh_time)::TEXT
FROM weight_log
UNION ALL
SELECT 'heartrate_seconds', COUNT(*), COUNT(DISTINCT Id), MIN(reading_time)::TEXT, MAX(reading_time)::TEXT
FROM heartrate_seconds
UNION ALL
SELECT 'minute_steps', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityMinute)::TEXT, MAX(ActivityMinute)::TEXT
FROM minute_steps
UNION ALL
SELECT 'minute_calories', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityMinute)::TEXT, MAX(ActivityMinute)::TEXT
FROM minute_calories
UNION ALL
SELECT 'minute_intensities', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityMinute)::TEXT, MAX(ActivityMinute)::TEXT
FROM minute_intensities
UNION ALL
SELECT 'minute_mets', COUNT(*), COUNT(DISTINCT Id), MIN(ActivityMinute)::TEXT, MAX(ActivityMinute)::TEXT
FROM minute_mets
)
SELECT * FROM inventory
ORDER BY total_rows, table_name;

-- ---------------------------------------------------------------------
-- Query 02: Feature adoption: how many users use each tracker feature
-- Purpose: Counts users who logged activity, sleep, heart rate and weight, a proxy for how widely each feature is used.
-- ---------------------------------------------------------------------
-- Feature adoption funnel: out of all users, who used which feature?
SELECT 'Daily activity' AS feature, COUNT(DISTINCT Id) AS users,
       ROUND(100.0 * COUNT(DISTINCT Id) / (SELECT COUNT(DISTINCT Id) FROM daily_activity), 1) AS pct_of_users
FROM daily_activity
UNION ALL
SELECT 'Sleep', COUNT(DISTINCT Id),
       ROUND(100.0 * COUNT(DISTINCT Id) / (SELECT COUNT(DISTINCT Id) FROM daily_activity), 1)
FROM minute_sleep
UNION ALL
SELECT 'Heart rate', COUNT(DISTINCT Id),
       ROUND(100.0 * COUNT(DISTINCT Id) / (SELECT COUNT(DISTINCT Id) FROM daily_activity), 1)
FROM heartrate_seconds
UNION ALL
SELECT 'Weight log', COUNT(DISTINCT Id),
       ROUND(100.0 * COUNT(DISTINCT Id) / (SELECT COUNT(DISTINCT Id) FROM daily_activity), 1)
FROM weight_log;

-- #####################################################################
-- PROCESS
-- #####################################################################

-- ---------------------------------------------------------------------
-- Query 03: Data-quality checks
-- Purpose: Looks for duplicates, non-wear days, partial days and missing values before any analysis.
-- ---------------------------------------------------------------------
-- 1. Duplicate user-days in the daily table
SELECT 'Duplicate user-days (daily_activity)' AS check_name,
       COUNT(*) - COUNT(DISTINCT (Id, ActivityDate)) AS issue_count
FROM daily_activity
UNION ALL
-- 2. Exact duplicate rows in minute-level sleep
SELECT 'Duplicate rows (minute_sleep)',
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM minute_sleep) AS d)
FROM minute_sleep
UNION ALL
-- 3. Days where the tracker recorded zero steps (device not worn)
SELECT 'Zero-step days (non-wear)', COUNT(*)
FROM daily_activity
WHERE TotalSteps = 0
UNION ALL
-- 4. Partial last day: data stops mid-morning on 12 Apr 2016
SELECT 'Rows on partial final day (12 Apr)', COUNT(*)
FROM daily_activity
WHERE ActivityDate = DATE '2016-04-12'
UNION ALL
-- 5. Days where tracked minutes do not add up to 1,440 (partial wear)
SELECT 'Days with < 1,440 tracked minutes', COUNT(*)
FROM daily_activity
WHERE TotalSteps > 0
  AND VeryActiveMinutes + FairlyActiveMinutes + LightlyActiveMinutes + SedentaryMinutes < 1440
UNION ALL
-- 6. Missing values in the weight log
SELECT 'Weight rows with no body-fat value', COUNT(*)
FROM weight_log
WHERE Fat IS NULL;

-- ---------------------------------------------------------------------
-- Query 04: Create clean views
-- Purpose: Creates the cleaned tables used in every later query: valid days, de-duplicated sleep, nightly sleep and a combined hourly table.
-- ---------------------------------------------------------------------
-- Valid activity days: tracker worn (steps > 0), excluding the partial last day
CREATE OR REPLACE VIEW daily_clean AS
SELECT *,
       TRIM(TO_CHAR(ActivityDate, 'Day')) AS weekday,
       EXTRACT(DOW FROM ActivityDate)::INT AS weekday_num,   -- 0 = Sunday ... 6 = Saturday
       VeryActiveMinutes + FairlyActiveMinutes + LightlyActiveMinutes + SedentaryMinutes AS tracked_minutes
FROM daily_activity
WHERE TotalSteps > 0
  AND ActivityDate < DATE '2016-04-12';

-- De-duplicated minute-level sleep (value: 1 = asleep, 2 = restless, 3 = awake)
CREATE OR REPLACE VIEW sleep_clean AS
SELECT DISTINCT Id, sleep_time, value, logId
FROM minute_sleep;

-- One row per user per sleep log (night or nap), dated by the morning it ended
CREATE OR REPLACE VIEW sleep_night AS
SELECT Id,
       logId,
       MAX(sleep_time)::DATE AS sleep_date,
       COUNT(*) FILTER (WHERE value = 1) AS minutes_asleep,
       COUNT(*) AS minutes_in_bed
FROM sleep_clean
GROUP BY Id, logId;

-- Hourly steps, calories and intensity joined into one table
CREATE OR REPLACE VIEW hourly_all AS
SELECT S.Id,
       S.ActivityHour,
       EXTRACT(HOUR FROM S.ActivityHour)::INT AS hr,
       S.StepTotal,
       C.Calories,
       I.TotalIntensity
FROM hourly_steps AS S
INNER JOIN hourly_calories AS C
        ON S.Id = C.Id AND S.ActivityHour = C.ActivityHour
INNER JOIN hourly_intensities AS I
        ON S.Id = I.Id AND S.ActivityHour = I.ActivityHour
WHERE S.ActivityHour < TIMESTAMP '2016-04-12 00:00:00';

-- ---------------------------------------------------------------------
-- Query 05: Integrity check: minute-level vs daily totals
-- Purpose: Cross-checks that minute-level steps add up to the daily total, so the two sources agree.
-- ---------------------------------------------------------------------
-- Do minute-level steps add up to the daily step totals?
WITH minute_totals AS (
    SELECT Id, ActivityMinute::DATE AS activity_date, SUM(Steps) AS minute_steps
    FROM minute_steps
    GROUP BY Id, ActivityMinute::DATE
)
SELECT COUNT(*) AS days_compared,
       COUNT(*) FILTER (WHERE D.TotalSteps = M.minute_steps) AS exact_match,
       ROUND(100.0 * COUNT(*) FILTER (WHERE D.TotalSteps = M.minute_steps) / COUNT(*), 1) AS pct_match,
       ROUND(100.0 * COUNT(*) FILTER (WHERE ABS(D.TotalSteps - M.minute_steps) <= 0.01 * D.TotalSteps) / COUNT(*), 1) AS pct_within_1pct
FROM daily_clean AS D
INNER JOIN minute_totals AS M
        ON D.Id = M.Id AND D.ActivityDate = M.activity_date;

-- #####################################################################
-- ANALYZE
-- #####################################################################

-- ---------------------------------------------------------------------
-- Query 06: Overall activity summary
-- Purpose: Average daily steps, distance, calories and time in each activity level across valid days.
-- ---------------------------------------------------------------------
-- Summary statistics across all valid user-days
SELECT COUNT(*) AS valid_days,
       COUNT(DISTINCT Id) AS users,
       ROUND(AVG(TotalSteps)) AS avg_steps,
       ROUND(AVG(TotalDistance), 2) AS avg_km,
       ROUND(AVG(Calories)) AS avg_calories,
       ROUND(AVG(VeryActiveMinutes), 1) AS avg_very_active_min,
       ROUND(AVG(FairlyActiveMinutes), 1) AS avg_fairly_active_min,
       ROUND(AVG(LightlyActiveMinutes)) AS avg_lightly_active_min,
       ROUND(AVG(SedentaryMinutes)) AS avg_sedentary_min,
       MIN(TotalSteps) AS min_steps,
       MAX(TotalSteps) AS max_steps
FROM daily_clean;

-- ---------------------------------------------------------------------
-- Query 07: Where does tracked time go?
-- Purpose: Share of all tracked minutes spent in each activity level.
-- ---------------------------------------------------------------------
-- Share of tracked minutes by activity level
SELECT ROUND(100.0 * SUM(SedentaryMinutes) / SUM(tracked_minutes), 1)      AS pct_sedentary,
       ROUND(100.0 * SUM(LightlyActiveMinutes) / SUM(tracked_minutes), 1)  AS pct_lightly_active,
       ROUND(100.0 * SUM(FairlyActiveMinutes) / SUM(tracked_minutes), 1)   AS pct_fairly_active,
       ROUND(100.0 * SUM(VeryActiveMinutes) / SUM(tracked_minutes), 1)     AS pct_very_active
FROM daily_clean;

-- ---------------------------------------------------------------------
-- Query 08: Activity by day of the week
-- Purpose: Average steps, calories and sedentary time for each weekday.
-- ---------------------------------------------------------------------
-- Average activity by day of the week (Monday first)
SELECT weekday,
       COUNT(*) AS days_logged,
       ROUND(AVG(TotalSteps)) AS avg_steps,
       ROUND(AVG(Calories)) AS avg_calories,
       ROUND(AVG(VeryActiveMinutes + FairlyActiveMinutes), 1) AS avg_active_min,
       ROUND(AVG(SedentaryMinutes)) AS avg_sedentary_min
FROM daily_clean
GROUP BY weekday, weekday_num
ORDER BY (weekday_num + 6) % 7;

-- ---------------------------------------------------------------------
-- Query 09: Activity by hour of the day
-- Purpose: Average steps, calories and intensity for each hour, to find when users move.
-- ---------------------------------------------------------------------
-- Average steps, calories and intensity per hour of the day
SELECT hr AS hour_of_day,
       ROUND(AVG(StepTotal), 1) AS avg_steps,
       ROUND(AVG(Calories), 1) AS avg_calories,
       ROUND(AVG(TotalIntensity), 2) AS avg_intensity
FROM hourly_all
GROUP BY hr
ORDER BY hr;

-- ---------------------------------------------------------------------
-- Query 10: Activity by time of day
-- Purpose: Groups hours into Morning / Afternoon / Evening / Night and shares total steps.
-- ---------------------------------------------------------------------
-- Group hours into parts of the day (same boundaries as the course sample script)
WITH day_parts AS (
    SELECT StepTotal, TotalIntensity,
           CASE WHEN hr >= 6  AND hr < 12 THEN '1 Morning (6-12)'
                WHEN hr >= 12 AND hr < 18 THEN '2 Afternoon (12-18)'
                WHEN hr >= 18 AND hr < 21 THEN '3 Evening (18-21)'
                ELSE '4 Night (21-6)' END AS day_part
    FROM hourly_all
)
SELECT day_part,
       SUM(StepTotal) AS total_steps,
       ROUND(100.0 * SUM(StepTotal) / (SELECT SUM(StepTotal) FROM day_parts), 1) AS pct_of_steps,
       ROUND(AVG(TotalIntensity), 2) AS avg_intensity
FROM day_parts
GROUP BY day_part
ORDER BY day_part;

-- ---------------------------------------------------------------------
-- Query 11: User segments by daily steps
-- Purpose: Classifies each user by average daily steps using widely used pedometer benchmarks.
-- ---------------------------------------------------------------------
-- Average steps per user (at least 5 valid days), then classified into segments
WITH user_avg AS (
    SELECT Id, COUNT(*) AS days, AVG(TotalSteps) AS avg_steps, AVG(Calories) AS avg_calories,
           AVG(SedentaryMinutes) AS avg_sedentary, AVG(VeryActiveMinutes + FairlyActiveMinutes) AS avg_active_min
    FROM daily_clean
    GROUP BY Id
    HAVING COUNT(*) >= 5
),
segments AS (
    SELECT *,
           CASE WHEN avg_steps < 5000  THEN '1 Sedentary (<5,000)'
                WHEN avg_steps < 7500  THEN '2 Low active (5,000-7,499)'
                WHEN avg_steps < 10000 THEN '3 Somewhat active (7,500-9,999)'
                ELSE '4 Active (10,000+)' END AS segment
    FROM user_avg
)
SELECT segment,
       COUNT(*) AS users,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM segments), 1) AS pct_of_users,
       ROUND(AVG(avg_steps)) AS avg_steps,
       ROUND(AVG(avg_calories)) AS avg_calories,
       ROUND(AVG(avg_sedentary)) AS avg_sedentary_min,
       ROUND(AVG(avg_active_min), 1) AS avg_active_min
FROM segments
GROUP BY segment
ORDER BY segment;

-- ---------------------------------------------------------------------
-- Query 12: Daily step goals
-- Purpose: How often do users reach common daily step targets?
-- ---------------------------------------------------------------------
-- Share of valid days reaching common step goals
SELECT COUNT(*) AS valid_days,
       ROUND(100.0 * COUNT(*) FILTER (WHERE TotalSteps >= 10000) / COUNT(*), 1) AS pct_days_10k,
       ROUND(100.0 * COUNT(*) FILTER (WHERE TotalSteps >= 7500)  / COUNT(*), 1) AS pct_days_7500,
       ROUND(100.0 * COUNT(*) FILTER (WHERE TotalSteps < 5000)   / COUNT(*), 1) AS pct_days_under_5k
FROM daily_clean;

-- ---------------------------------------------------------------------
-- Query 13: Steps vs calories relationship
-- Purpose: Pearson correlation and a simple regression slope (calories per 1,000 steps), using PostgreSQL's built-in CORR and REGR_SLOPE.
-- ---------------------------------------------------------------------
-- Pearson correlation and least-squares slope between daily steps and calories
SELECT COUNT(*) AS n,
       ROUND(CORR(TotalSteps, Calories)::NUMERIC, 3) AS corr_steps_calories,
       ROUND((1000 * REGR_SLOPE(Calories, TotalSteps))::NUMERIC, 1) AS calories_per_1000_steps
FROM daily_clean;

-- ---------------------------------------------------------------------
-- Query 14: Sedentary time vs steps
-- Purpose: Correlation between sedentary minutes and steps, restricted to days with a full 24 hours tracked.
-- ---------------------------------------------------------------------
-- Correlation between sedentary minutes and steps on full-wear days (1,440 minutes tracked)
SELECT COUNT(*) AS n,
       ROUND(CORR(TotalSteps, SedentaryMinutes)::NUMERIC, 3) AS corr_steps_sedentary
FROM daily_clean
WHERE tracked_minutes = 1440;

-- ---------------------------------------------------------------------
-- Query 15: Sleep summary
-- Purpose: Average sleep per night and time in bed for sleep logs of at least 3 hours (naps excluded).
-- ---------------------------------------------------------------------
-- Sleep per night per user (logs of 3+ hours in bed; shorter logs are treated as naps)
WITH nightly AS (
    SELECT Id, sleep_date, SUM(minutes_asleep) AS asleep, SUM(minutes_in_bed) AS in_bed
    FROM sleep_night
    GROUP BY Id, sleep_date
    HAVING SUM(minutes_in_bed) >= 180
)
SELECT COUNT(*) AS nights,
       COUNT(DISTINCT Id) AS users,
       ROUND(AVG(asleep) / 60.0, 2) AS avg_hours_asleep,
       ROUND(AVG(in_bed) / 60.0, 2) AS avg_hours_in_bed,
       ROUND(100.0 * SUM(asleep) / SUM(in_bed), 1) AS sleep_efficiency_pct,
       ROUND(AVG(in_bed - asleep)) AS avg_min_awake_in_bed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE asleep >= 420) / COUNT(*), 1) AS pct_nights_7h_plus,
       ROUND(100.0 * COUNT(*) FILTER (WHERE asleep < 360) / COUNT(*), 1) AS pct_nights_under_6h
FROM nightly;

-- ---------------------------------------------------------------------
-- Query 16: Sleep vs next-day activity
-- Purpose: Joins nightly sleep with that day's activity to test whether more active days go with better sleep.
-- ---------------------------------------------------------------------
-- Join the steps of a day with sleep that night, per user
-- (sleep is dated by the morning it ended, so we join to the previous day's activity)
WITH nightly AS (
    SELECT Id, sleep_date, SUM(minutes_asleep) AS asleep, SUM(minutes_in_bed) AS in_bed
    FROM sleep_night
    GROUP BY Id, sleep_date
    HAVING SUM(minutes_in_bed) >= 180
),
joined AS (
    SELECT D.TotalSteps, D.SedentaryMinutes, D.VeryActiveMinutes + D.FairlyActiveMinutes AS active_min,
           N.asleep, N.in_bed
    FROM nightly AS N
    INNER JOIN daily_clean AS D
            ON N.Id = D.Id
           AND N.sleep_date - 1 = D.ActivityDate
)
SELECT COUNT(*) AS n,
       ROUND(CORR(TotalSteps, asleep)::NUMERIC, 3) AS corr_steps_asleep,
       ROUND(CORR(active_min, asleep)::NUMERIC, 3) AS corr_active_min_asleep
FROM joined;

-- ---------------------------------------------------------------------
-- Query 17: Time in bed vs time asleep
-- Purpose: Distribution of how long users stay in bed awake, a driver of poor sleep efficiency.
-- ---------------------------------------------------------------------
-- How much time in bed is spent awake? Bucketed by minutes awake in bed
WITH nightly AS (
    SELECT Id, sleep_date, SUM(minutes_asleep) AS asleep, SUM(minutes_in_bed) AS in_bed
    FROM sleep_night
    GROUP BY Id, sleep_date
    HAVING SUM(minutes_in_bed) >= 180
)
SELECT CASE WHEN in_bed - asleep < 30  THEN '1 Under 30 min'
            WHEN in_bed - asleep < 60  THEN '2 30-59 min'
            ELSE '3 60+ min' END AS awake_in_bed,
       COUNT(*) AS nights,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM nightly), 1) AS pct_of_nights
FROM nightly
GROUP BY awake_in_bed
ORDER BY awake_in_bed;

-- ---------------------------------------------------------------------
-- Query 18: Weight logging behaviour
-- Purpose: How many users log weight, how often, and whether entries are manual or automatic.
-- ---------------------------------------------------------------------
-- Weight log: who uses it, how, and what it records
SELECT COUNT(*) AS entries,
       COUNT(DISTINCT Id) AS users,
       COUNT(*) FILTER (WHERE IsManualReport) AS manual_entries,
       ROUND(100.0 * COUNT(*) FILTER (WHERE IsManualReport) / COUNT(*), 1) AS pct_manual,
       COUNT(Fat) AS entries_with_body_fat,
       ROUND(AVG(BMI), 1) AS avg_bmi,
       ROUND(AVG(WeightKg), 1) AS avg_weight_kg
FROM weight_log;

-- ---------------------------------------------------------------------
-- Query 19: Heart rate by hour of the day
-- Purpose: Average heart rate for every hour, for the 14 users who wore a heart-rate sensor.
-- ---------------------------------------------------------------------
-- Average heart rate by hour of the day (14 users with heart-rate data)
SELECT EXTRACT(HOUR FROM reading_time)::INT AS hour_of_day,
       ROUND(AVG(Value), 1) AS avg_bpm,
       COUNT(*) AS readings
FROM heartrate_seconds
GROUP BY hour_of_day
ORDER BY hour_of_day;

-- ---------------------------------------------------------------------
-- Query 20: Heart rate per user
-- Purpose: Average and resting-style (lowest hourly average) heart rate for each user.
-- ---------------------------------------------------------------------
-- Per-user average heart rate and lowest hourly average (a proxy for resting heart rate)
WITH hourly_hr AS (
    SELECT Id, DATE_TRUNC('hour', reading_time) AS hr_bucket, AVG(Value) AS avg_bpm
    FROM heartrate_seconds
    GROUP BY Id, DATE_TRUNC('hour', reading_time)
)
SELECT Id,
       COUNT(*) AS hours_tracked,
       ROUND(AVG(avg_bpm), 1) AS overall_avg_bpm,
       ROUND(MIN(avg_bpm), 1) AS lowest_hourly_avg_bpm
FROM hourly_hr
GROUP BY Id
ORDER BY overall_avg_bpm;

-- ---------------------------------------------------------------------
-- Query 21: Tracker wear-time coverage
-- Purpose: How much of each day the tracker was actually worn, a signal of how comfortable and habitual wearing is.
-- ---------------------------------------------------------------------
-- Wear-time coverage: how many of the 1,440 daily minutes were tracked?
SELECT CASE WHEN tracked_minutes = 1440 THEN '1 Full day (24 hrs)'
            WHEN tracked_minutes >= 1000 THEN '2 Most of the day (16-24 hrs)'
            ELSE '3 Part of the day (under 16 hrs)' END AS wear_level,
       COUNT(*) AS user_days,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM daily_clean), 1) AS pct_of_days,
       ROUND(AVG(TotalSteps)) AS avg_steps
FROM daily_clean
GROUP BY wear_level
ORDER BY wear_level;

-- ---------------------------------------------------------------------
-- Query 22: Weekday vs weekend
-- Purpose: Compares weekday and weekend averages.
-- ---------------------------------------------------------------------
-- Weekday vs weekend behaviour
SELECT CASE WHEN weekday_num IN (0, 6) THEN 'Weekend' ELSE 'Weekday' END AS day_type,
       COUNT(*) AS days,
       ROUND(AVG(TotalSteps)) AS avg_steps,
       ROUND(AVG(Calories)) AS avg_calories,
       ROUND(AVG(SedentaryMinutes)) AS avg_sedentary_min
FROM daily_clean
GROUP BY day_type
ORDER BY day_type;
