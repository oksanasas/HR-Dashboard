-- date range
SELECT
  MIN(hire_date) AS first_hire,
  MAX(hire_date) AS last_hire
FROM `gen-project-517316.employees.employees`;

SELECT
  MIN(from_date) AS first_salary_date,
  MAX(IF(to_date = DATE '9999-01-01', from_date, to_date)) AS last_salary_date
FROM `gen-project-517316.employees.salaries`;

-- max date
SELECT MAX(d) AS data_as_of FROM (
  SELECT MAX(from_date) d FROM `gen-project-517316.employees.dept_emp`
  UNION ALL SELECT MAX(IF(to_date = DATE '9999-01-01', from_date, to_date)) FROM `gen-project-517316.employees.dept_emp`
  UNION ALL SELECT MAX(from_date) FROM `gen-project-517316.employees.titles`
  UNION ALL SELECT MAX(IF(to_date = DATE '9999-01-01', from_date, to_date)) FROM `gen-project-517316.employees.titles`
  UNION ALL SELECT MAX(from_date) FROM `gen-project-517316.employees.salaries`
  UNION ALL SELECT MAX(IF(to_date = DATE '9999-01-01', from_date, to_date)) FROM `gen-project-517316.employees.salaries`
);

-- annual hires
SELECT EXTRACT(YEAR FROM hire_date) AS yr, COUNT(*) AS hires
FROM `gen-project-517316.employees.employees`
GROUP BY yr
ORDER BY yr;

-- employees with 2 departments at a time
SELECT emp_no, COUNT(*) AS depts
FROM `gen-project-517316.employees.dept_emp`
WHERE from_date <= DATE '2022-12-31' AND to_date > DATE '2022-12-31'
GROUP BY emp_no
HAVING depts > 1
LIMIT 10;

-- anomalies
SELECT 'dept_emp' AS tbl, COUNT(*) AS bad FROM `gen-project-517316.employees.dept_emp` WHERE from_date > to_date
UNION ALL
SELECT 'titles', COUNT(*) FROM `gen-project-517316.employees.titles` WHERE from_date > to_date
UNION ALL
SELECT 'salaries', COUNT(*) FROM `gen-project-517316.employees.salaries` WHERE from_date > to_date;

-- employees without departments
SELECT COUNT(*) AS no_dept
FROM `gen-project-517316.employees.employees` e
LEFT JOIN `gen-project-517316.employees.dept_emp` de USING (emp_no)
WHERE de.emp_no IS NULL;
