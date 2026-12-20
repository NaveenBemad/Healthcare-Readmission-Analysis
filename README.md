# Healthcare Readmission Analysis

## Project Overview

An end-to-end healthcare data analytics project using MySQL and Power BI to identify patient groups with higher 30-day hospital readmission rates and prioritize patients for post-discharge follow-up review.

## Business Problem

Which patient profiles have the highest 30-day readmission risk, and who should the hospital flag for intensive follow-up after discharge?

## Tools & Technologies

- Microsoft Excel – Initial data inspection
- MySQL – Data cleaning, transformation and analysis
- Power BI – Interactive dashboard and reporting
- DAX – KPI calculations and risk segmentation

## Dataset

The project uses synthetic healthcare data generated using Synthea.

| Dataset | Records |
|---|---:|
| Encounters | 27,891 |
| Patients | 974 |
| Payers | 10 |

The three datasets were integrated using SQL to create an analytical dataset for Power BI.

## Project Workflow

1. Data inspection and cleaning
2. Data type conversion and missing value handling
3. Identification of eligible inpatient stays
4. Calculation of 30-day readmission flags
5. Analysis of patient characteristics and admission history
6. Creation of an SQL view for dashboard reporting
7. Risk segmentation and patient prioritization
8. Interactive dashboard development in Power BI

## Key Performance Indicators

| KPI | Value |
|---|---:|
| Eligible Inpatient Stays | 1,132 |
| Unique Patients | 153 |
| 30-Day Readmissions | 408 |
| Readmission Rate | 36.04% |
| High-Risk Patients | 37 |
| Medium-Risk Patients | 5 |
| Low-Risk Patients | 111 |

## Dashboard

### Page 1 – Readmission Risk Analysis

Analyzes readmission patterns across:

- Admission reasons
- Patient age groups
- Insurance payers
- Previous admission history

![Readmission Risk Analysis](Readmission_Risk_Analysis.png.png)

### Page 2 – Patient Risk & Follow-up Prioritization

Focuses on:

- Patient risk segmentation
- Historical readmission rates by risk group
- Patients flagged for follow-up review
- Individual patient admission history

![Patient Prioritization](Patient_Prioritization.png.png)

## Risk Segmentation

Patients are categorized using previous admission history.

| Risk Category | Previous Admissions | Historical Readmission Rate |
|---|---:|---:|
| Low | 0–2 | 14.78% |
| Medium | 3–4 | 30.38% |
| High | 5+ | 44.75% |

## Key Insights

- The overall 30-day readmission rate was 36.04%.
- Patients aged 50–64 recorded the highest age-group readmission rate at 41.43%.
- UnitedHealthcare recorded the highest payer-level readmission rate at 73.47%.
- Patients without insurance accounted for 155 readmissions.
- Stays with five or more previous admissions accounted for 341 readmissions, approximately 83.6% of all observed readmissions.
- Historical readmission rates increased across admission-based risk categories.

## Business Recommendations

- Prioritize high-risk patients for post-discharge follow-up review.
- Review recurring admission patterns to identify opportunities for improved care coordination.
- Evaluate additional support requirements for uninsured patients.
- Investigate admission reasons associated with elevated readmission rates.
- Monitor readmission trends and patient outcomes regularly.

## Project Limitations

- The dataset contains synthetic patient records.
- Readmission calculations include both planned and unplanned admissions because planned admission status is not explicitly available.
- Risk segmentation is rule-based and is not a clinically validated predictive model.
- Historical associations do not establish causation.
- Length of stay is capped at 30 days in selected dashboard metrics and visuals to reduce the impact of extreme values.

## Repository Contents

- `SQL/` – SQL cleaning and analytical queries
- `dataset/` – Source datasets, citation and final analytical dataset
- `.pbix` file – Interactive Power BI dashboard
- Dashboard screenshots – Visual previews of both report pages

## Data Source & Citation

Synthea – Synthetic Patient Population Simulator.

[Research Paper](https://doi.org/10.1093/jamia/ocx079)

## Author

**Naveen Bemad**

Data Analytics | SQL | Power BI | Python | Excel
