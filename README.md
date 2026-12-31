# Workforce & Compensation: HR Dashboard

HR analytics dashboard built on the classic MySQL **Employees** sample database, modeled in **BigQuery** and visualized in **Looker Studio**.

**[View the live dashboard](https://datastudio.google.com/reporting/acf04b83-4ccc-47e6-b17c-44c5cc8f3cd3)**

![Overview page](images/overview.png)

![Hiring & turnover page](images/hiring.png)

![Compensation page](images/compensation.png)

---

## Brief

The (fictional) HR Director and CFO want to see every month what is happening with the company's people and payroll. The dashboard has to answer two groups of questions.

**Workforce size and dynamics**
- How many people work here now, and how has headcount changed over time?
- How many people were hired and how many left each year?
- What is turnover in each department?
- What is the split by department, title and gender?
- What is the average tenure, and what share of people have 10+ years?

**Compensation**
- What are the average and median salary by department and title?
- How has total payroll changed over time?
- Is there a gender pay gap within the same department and title?

## Dashboard structure

| Page | Purpose | Filters |
|---|---|---|
| **Overview** | Snapshot as of Dec 31, 2022. Cards: headcount, 12-month turnover, female share, average tenure, annualized payroll, each compared with Dec 2021. Headcount and payroll over time; headcount by department, title and tenure band. | None (static) |
| **Hiring & turnover** | Headcount, hires, terminations and 12-month turnover by department, with hiring vs. termination and turnover trends. | Department, date range |
| **Compensation** | Salary level and spread (average, median, min, max), salary distribution, average salary by department and title, gender pay gap by department and title. | Department, title, gender |

## Key findings (as of Dec 31, 2022)

**Workforce**
- Headcount is **85.9K**, up **5.1%** year over year. In the last 12 months there were 6,492 hires and 2,323 terminations. About 40% of employees are women, and the share is stable.
- **Turnover is rising.** The 12-month turnover rate grew from about 1.5% in 2014 to **2.77%** in 2022. Hiring stayed flat at roughly 6.5–7K people a year, while terminations grew about fourfold, from roughly 600 to 2,323. Headcount still grows, but net growth is slowing. Part of this is mechanical: terminations grow with a larger workforce.
- Department turnover is similar everywhere: Marketing (3.18%) and Finance (3.17%) are highest, Sales (2.58%) and Human Resources (2.61%) lowest.
- Development (22.6K) and Production (19.1K) are the largest departments; Senior Engineer (24.8K) and Senior Staff (23.5K) are the largest titles.
- Average tenure is **7.3 years** (+7.5% YoY). About 32% of employees have 10+ years of tenure, and about 7% have less than one year.

**Compensation**
- Average salary is **$66.6K**, median **$64.3K**. Annualized payroll is **$5.7B** (+6.7% YoY), while average salary grew only +1.6%, so payroll growth comes mostly from hiring, not from raises.
- Most employees earn $40–80K, with the peak at $60–70K. About 4% earn $100K+.
- Sales has the highest average salary (about $83.6K) and Human Resources the lowest (about $58K). Among titles, Senior Staff earns the most (about $76.8K) and Assistant Engineer the least (about $55K).
- **Gender pay gap:** within the same department and title there is no consistent gap. Differences range from about −3.8% to +9.0% and go in both directions, and most large groups are within ±1%. The largest deviations come from small groups, where averages are less reliable.

## Data model

Source: the Employees sample database (6 tables, loaded into BigQuery from CSV).

```
employees ─┬─ dept_emp ─── departments
           ├─ dept_mng ─── departments
           ├─ titles
           └─ salaries
```

Analytical tables and views built on top of the raw tables:

| Object | Grain | Used for |
|---|---|---|
| `employee_snapshot` | employee, as of 2022-12-31 | Salary, title, tenure and gender breakdowns |
| `kpi_monthly` | month | KPI cards with year-over-year comparison |
| `fact_movements_dept_monthly` | month × department | Department hires, terminations, turnover |
| `salary_gender_gap` | department × title | Salary pay gap |

## Metric definitions

- **Active on date X:** a record with `from_date <= X AND to_date > X`. A `to_date` of `9999-01-01` means "still current".
- **Headcount:** employees with an active department assignment on the last day of the month.
- **Hire:** the month of an employee's first department assignment, counted in that department.
- **Termination:** the month an employee's last department assignment ended (when its `to_date` is below `9999-01-01`), counted in that department. Transfers between departments are not hires or terminations.
- **Turnover rate (monthly):** terminations ÷ average of start and end headcount.
- **Turnover rate (12 months):** terminations over the last 12 months ÷ average month-end headcount over the same 12 months. Empty for the first 11 months of a series.
- **Turnover, not attrition:** the data has no reason for leaving, so all separations are counted.
- **Annualized payroll:** sum of annual salaries of active employees at month end.
- **Tenure:** years from `hire_date` to the reporting date.
- **Female share:** female employees ÷ headcount at month end.
- **Gender pay gap:** `(avg male salary − avg female salary) ÷ avg male salary`, calculated within the same department and title. Groups need at least 5 men and 5 women. A positive value means men earn more.
- **Changes vs Dec 2021** on the Overview cards are relative changes.

## Design decisions

- **Reporting period: 2008–2022**, with a reporting date of Dec 31, 2022. The source data runs to 2025 and the final months are incomplete, so I cut the period to avoid distorted trends.
- **Stocks and flows are treated differently.** Headcount and 12-month turnover are point-in-time values, so cards use a single month (Dec 2022). Hires and terminations are flows and follow the date filter.
- **Rates are never summed or averaged.** Aggregated rates are calculated as a ratio of sums (for example `SUM(terminations_12m) / SUM(avg_headcount_12m)`), so department filters give correct results.
- **Overview is static, other pages are filterable.** The first page answers "where do we stand" at a glance, and the detail pages let HR slice by department, title and gender.
- **Gender is shown where it matters.** Gender breakdowns live on the Compensation page, where pay equity is the question. The Overview shows a single female-share card.
- **Pay gap table highlights only gaps above ±3%,** so attention goes to the groups that deviate rather than to every non-zero value.

## Assumptions and limitations

- **This is a training dataset.** Turnover (1–3% per year) is unrealistically low, salaries look independent of gender, and birth dates are unrealistic, so **age is not analyzed**. Findings describe this dataset, not a real company.
- **Salary currency is not specified.** Salaries are treated as **annual amounts in USD**.
- **The 2008 start is a ramp-up artifact:** the company is "built" from zero in the data, so early-period trends (and the rise in tenure) are partly an artifact of how the data was generated.
- **Hiring in the data ends around Feb 2023.**
