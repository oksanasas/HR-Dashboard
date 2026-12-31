-- salary pay gap

CREATE OR REPLACE TABLE `gen-project-517316.employees.salary_gender_gap` AS
SELECT
  dept_name,
  title,
  COUNTIF(gender = 'F') AS female_count,
  COUNTIF(gender = 'M') AS male_count,
  AVG(IF(gender = 'F', salary, NULL)) AS avg_salary_f,
  AVG(IF(gender = 'M', salary, NULL)) AS avg_salary_m,
  SAFE_DIVIDE(
    AVG(IF(gender = 'M', salary, NULL)) - AVG(IF(gender = 'F', salary, NULL)),
    AVG(IF(gender = 'M', salary, NULL))
  ) AS gap_pct
FROM `gen-project-517316.employees.employee_snapshot`
GROUP BY dept_name, title
HAVING COUNTIF(gender = 'F') >= 5 AND COUNTIF(gender = 'M') >= 5;
