CREATE OR REPLACE TABLE `gen-project-517316.employees.fact_movements_dept_monthly` AS

-- monthly calendar
WITH months AS (
  SELECT month_start, LAST_DAY(month_start, MONTH) AS month_end
  FROM UNNEST(GENERATE_DATE_ARRAY(DATE '2008-01-01', DATE '2022-12-01', INTERVAL 1 MONTH)) AS month_start
),

-- months combined with departments
spine AS (
  SELECT m.month_start, m.month_end, d.dept_no, d.dept_name
  FROM months m
  CROSS JOIN `gen-project-517316.employees.departments` d
),

-- employee count at each department by the end of each month
headcount AS (
  SELECT s.month_start, s.dept_no, COUNT(DISTINCT de.emp_no) AS headcount_end
  FROM spine s
  JOIN `gen-project-517316.employees.dept_emp` de
    ON de.dept_no = s.dept_no
   AND de.from_date <= s.month_end
   AND de.to_date   >  s.month_end
  GROUP BY s.month_start, s.dept_no
),

-- first department for each employee
first_assignment AS (
  SELECT emp_no, dept_no
  FROM `gen-project-517316.employees.dept_emp`
  WHERE TRUE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY emp_no ORDER BY from_date, dept_no) = 1
),

-- hired people at each department by the end of each month
hires AS (
  SELECT DATE_TRUNC(e.hire_date, MONTH) AS month_start, fa.dept_no, COUNT(*) AS hires
  FROM `gen-project-517316.employees.employees` e
  JOIN first_assignment fa USING (emp_no)
  GROUP BY month_start, fa.dept_no
),

-- last department for each employee
last_assignment AS (
  SELECT emp_no, dept_no, to_date AS end_date
  FROM `gen-project-517316.employees.dept_emp`
  WHERE TRUE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY emp_no ORDER BY to_date DESC, from_date DESC) = 1
),

-- terminated employees at each department
terminations AS (
  SELECT DATE_TRUNC(end_date, MONTH) AS month_start, dept_no, COUNT(*) AS terminations
  FROM last_assignment
  WHERE end_date < DATE '9999-01-01'
  GROUP BY month_start, dept_no
),

-- combining all the data together
base AS (
  SELECT
    s.month_start,
    s.dept_no,
    s.dept_name,
    COALESCE(h.hires, 0)          AS hires,
    COALESCE(t.terminations, 0)   AS terminations,
    COALESCE(hc.headcount_end, 0) AS headcount_end,
    LAG(COALESCE(hc.headcount_end, 0)) OVER (PARTITION BY s.dept_no ORDER BY s.month_start) AS headcount_start
  FROM spine s
  LEFT JOIN headcount hc   USING (month_start, dept_no)
  LEFT JOIN hires h        USING (month_start, dept_no)
  LEFT JOIN terminations t USING (month_start, dept_no)
)

-- turnover
SELECT
  *,
  SAFE_DIVIDE(terminations, (headcount_start + headcount_end) / 2) AS turnover_rate_month,
  IF(
    ROW_NUMBER() OVER (PARTITION BY dept_no ORDER BY month_start) >= 12,
    SAFE_DIVIDE(SUM(terminations) OVER w, AVG(headcount_end) OVER w),
    NULL
  ) AS turnover_rate_12m,
  IF(
    ROW_NUMBER() OVER (PARTITION BY dept_no ORDER BY month_start) >= 12,
    SUM(terminations) OVER w,
    NULL
  ) AS terminations_12m,
  IF(
    ROW_NUMBER() OVER (PARTITION BY dept_no ORDER BY month_start) >= 12,
    SUM(hires) OVER w,
    NULL
  ) AS hires_12m,
  IF(
    ROW_NUMBER() OVER (PARTITION BY dept_no ORDER BY month_start) >= 12,
    AVG(headcount_end) OVER w,
    NULL
  ) AS avg_headcount_12m
FROM base
WINDOW w AS (PARTITION BY dept_no ORDER BY month_start ROWS BETWEEN 11 PRECEDING AND CURRENT ROW);
