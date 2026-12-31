-- employee data, as of 2022-12-31

DECLARE as_of DATE DEFAULT DATE '2022-12-31';

CREATE OR REPLACE TABLE `gen-project-517316.employees.employee_snapshot` AS
SELECT
  e.emp_no,
  e.gender,
  e.hire_date,
  d.dept_no,
  d.dept_name,
  t.title,
  s.salary,
  DATE_DIFF(as_of, e.hire_date, YEAR) AS tenure_years,
  CASE
    WHEN DATE_DIFF(as_of, e.hire_date, YEAR) < 1  THEN '0-1'
    WHEN DATE_DIFF(as_of, e.hire_date, YEAR) < 3  THEN '1-3'
    WHEN DATE_DIFF(as_of, e.hire_date, YEAR) < 5  THEN '3-5'
    WHEN DATE_DIFF(as_of, e.hire_date, YEAR) < 10 THEN '5-10'
    ELSE '10+'
  END AS tenure_band,
  EXISTS (
    SELECT 1
    FROM `gen-project-517316.employees.dept_mng` m
    WHERE m.emp_no = e.emp_no
      AND m.from_date <= as_of AND m.to_date > as_of
  ) AS is_manager,
  as_of AS snapshot_date
FROM `gen-project-517316.employees.employees` e
JOIN `gen-project-517316.employees.dept_emp` de
  ON de.emp_no = e.emp_no AND de.from_date <= as_of AND de.to_date > as_of
JOIN `gen-project-517316.employees.departments` d
  ON d.dept_no = de.dept_no
LEFT JOIN `gen-project-517316.employees.titles` t
  ON t.emp_no = e.emp_no AND t.from_date <= as_of AND t.to_date > as_of
LEFT JOIN `gen-project-517316.employees.salaries` s
  ON s.emp_no = e.emp_no AND s.from_date <= as_of AND s.to_date > as_of;
