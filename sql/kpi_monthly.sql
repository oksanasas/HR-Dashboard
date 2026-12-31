CREATE OR REPLACE TABLE `gen-project-517316.employees.kpi_monthly` AS

-- calendar
WITH months AS (
  SELECT month_start, LAST_DAY(month_start, MONTH) AS month_end
  FROM UNNEST(GENERATE_DATE_ARRAY(DATE '2008-01-01', DATE '2022-12-01', INTERVAL 1 MONTH)) AS month_start
),

-- list of active employees for each month
active AS (
  SELECT DISTINCT m.month_start, m.month_end, de.emp_no
  FROM months m
  JOIN `gen-project-517316.employees.dept_emp` de
    ON de.from_date <= m.month_end
   AND de.to_date   >  m.month_end
),

-- latest to_date is termination date, for employees who is still at the company it is 9999-01-01
last_assignment AS (
  SELECT emp_no, MAX(to_date) AS end_date
  FROM `gen-project-517316.employees.dept_emp`
  GROUP BY emp_no
),

-- number of terminated employees by the end of each month
terminations AS (
  SELECT DATE_TRUNC(end_date, MONTH) AS month_start, COUNT(*) AS terminations
  FROM last_assignment
  WHERE end_date < DATE '9999-01-01'
  GROUP BY month_start
),

-- tenure, gender distribution
emp_monthly AS (
  SELECT
    a.month_start,
    COUNT(*) AS headcount_end,
    AVG(GREATEST(DATE_DIFF(a.month_end, e.hire_date, DAY), 0) / 365.25) AS avg_tenure_years,
    SAFE_DIVIDE(
      COUNTIF(DATE_DIFF(a.month_end, e.hire_date, DAY) / 365.25 >= 10),
      COUNT(*)
    ) AS share_10plus_years,
    COUNTIF(e.gender = 'F') AS female_count,
    SAFE_DIVIDE(COUNTIF(e.gender = 'F'), COUNT(*)) AS female_share
  FROM active a
  JOIN `gen-project-517316.employees.employees` e USING (emp_no)
  GROUP BY a.month_start
),

-- avg salary, payroll
payroll AS (
  SELECT
    m.month_start,
    SUM(s.salary) AS annualized_payroll,
    AVG(s.salary) AS avg_salary
  FROM months m
  JOIN `gen-project-517316.employees.salaries` s
    ON s.from_date <= m.month_end AND s.to_date > m.month_end
  GROUP BY m.month_start
)

-- all KPI
SELECT 
  e.month_start,
  e.headcount_end,
  COALESCE(t.terminations, 0) AS terminations,
  e.headcount_end - LAG(e.headcount_end, 12) OVER w AS net_change_12m,
  SAFE_DIVIDE(
    e.headcount_end - LAG(e.headcount_end, 12) OVER w,
    LAG(e.headcount_end, 12) OVER w
  ) AS headcount_growth_12m,
  IF(
    ROW_NUMBER() OVER (ORDER BY e.month_start) >= 12,
    SAFE_DIVIDE(SUM(COALESCE(t.terminations, 0)) OVER w2, AVG(e.headcount_end) OVER w2),
    NULL
) AS turnover_rate_12m,
  e.avg_tenure_years,
  e.avg_tenure_years - LAG(e.avg_tenure_years, 12) OVER w AS avg_tenure_change_12m,
  e.share_10plus_years,
  e.female_count,
  e.female_share,
  e.female_share - LAG(e.female_share, 12) OVER w AS female_share_change_12m,
  p.annualized_payroll,
  SAFE_DIVIDE(
    p.annualized_payroll - LAG(p.annualized_payroll, 12) OVER w,
    LAG(p.annualized_payroll, 12) OVER w
  ) AS payroll_growth_12m,
  p.avg_salary
FROM emp_monthly e
LEFT JOIN terminations t USING (month_start)
JOIN payroll p USING (month_start)
WINDOW w AS (ORDER BY month_start), w2 AS (ORDER BY month_start ROWS BETWEEN 11 PRECEDING AND CURRENT ROW);
