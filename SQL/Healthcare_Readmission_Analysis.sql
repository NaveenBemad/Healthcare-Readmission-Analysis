CREATE DATABASE hospital_readmission;
USE hospital_readmission;

SELECT COUNT(*) FROM payers;
SELECT COUNT(*) FROM patients;
SELECT COUNT(*) FROM encounters;

ALTER TABLE encounters
MODIFY COLUMN START DATETIME,
MODIFY COLUMN STOP DATETIME;

SET SQL_SAFE_UPDATES = 0;

UPDATE patients
SET Deathdate = NULL
WHERE TRIM(Deathdate) = '';

ALTER TABLE patients
MODIFY COLUMN Birthdate DATE,
MODIFY COLUMN Deathdate DATE;

SET SQL_SAFE_UPDATES = 1;

-- Q1: How many records are available in each table,
-- and how many encounters are inpatient stays?

SELECT COUNT(*) FROM encounters;

SELECT COUNT(*) FROM patients;

SELECT COUNT(*) FROM payers;

SELECT COUNT(*) FROM encounters
WHERE ENCOUNTERCLASS = 'inpatient';

-- Q2: How many eligible inpatient stays resulted
-- in readmission within 30 days of discharge?

SELECT
    COUNT(*) AS Eligible_Stays,
    SUM(CASE WHEN EXISTS (
        SELECT 1
        FROM encounters e2
        WHERE e2.PATIENT = e1.PATIENT
        AND e2.ENCOUNTERCLASS = 'inpatient'
        AND e2.START > e1.STOP
        AND e2.START <= DATE_ADD(e1.STOP, INTERVAL 30 DAY)
    ) THEN 1 ELSE 0 END) AS Readmissions
FROM encounters e1
WHERE e1.ENCOUNTERCLASS = 'inpatient'
AND e1.STOP <= (
    SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
    FROM encounters
);

-- Q3: What are the age group, insurance payer,
-- previous admission count and length of stay
-- for each inpatient stay?

SELECT
    e.Id AS Encounter_ID,
    e.PATIENT AS Patient_ID,
    TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) AS Age,
    CASE
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 18 THEN '0-17'
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 35 THEN '18-34'
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 50 THEN '35-49'
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 65 THEN '50-64'
        ELSE '65+'
    END AS Age_Group,
    py.NAME AS Insurance_Payer,
    (
        SELECT COUNT(*)
        FROM encounters e2
        WHERE e2.PATIENT = e.PATIENT
        AND e2.ENCOUNTERCLASS = 'inpatient'
        AND e2.STOP < e.START
    ) AS Previous_Admissions,
    ROUND(TIMESTAMPDIFF(MINUTE, e.START, e.STOP) / 1440, 2)
        AS Length_of_Stay
FROM encounters e
JOIN patients p ON e.PATIENT = p.Id
JOIN payers py ON e.PAYER = py.Id
WHERE e.ENCOUNTERCLASS = 'inpatient';

-- Q4: Which admission reasons have the highest
-- 30-day readmission rates and counts?

WITH Readmission_Data AS (
    SELECT
        COALESCE(NULLIF(TRIM(e1.REASONDESCRIPTION), ''), 'Unknown')
            AS Admission_Reason,
        CASE WHEN EXISTS (
            SELECT 1
            FROM encounters e2
            WHERE e2.PATIENT = e1.PATIENT
            AND e2.ENCOUNTERCLASS = 'inpatient'
            AND e2.START > e1.STOP
            AND e2.START <= DATE_ADD(e1.STOP, INTERVAL 30 DAY)
        ) THEN 1 ELSE 0 END AS Readmitted
    FROM encounters e1
    WHERE e1.ENCOUNTERCLASS = 'inpatient'
    AND e1.STOP <= (
        SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
        FROM encounters
    )
)
SELECT
    Admission_Reason,
    COUNT(*) AS Eligible_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM Readmission_Data
GROUP BY Admission_Reason
ORDER BY Readmission_Rate DESC;


-- Q5: How does the 30-day readmission rate
-- vary across age groups?

WITH Readmission_Data AS (
    SELECT
        CASE
            WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e1.START) < 18 THEN '0-17'
            WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e1.START) < 35 THEN '18-34'
            WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e1.START) < 50 THEN '35-49'
            WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e1.START) < 65 THEN '50-64'
            ELSE '65+'
        END AS Age_Group,
        CASE WHEN EXISTS (
            SELECT 1
            FROM encounters e2
            WHERE e2.PATIENT = e1.PATIENT
            AND e2.ENCOUNTERCLASS = 'inpatient'
            AND e2.START > e1.STOP
            AND e2.START <= DATE_ADD(e1.STOP, INTERVAL 30 DAY)
        ) THEN 1 ELSE 0 END AS Readmitted
    FROM encounters e1
    JOIN patients p ON e1.PATIENT = p.Id
    WHERE e1.ENCOUNTERCLASS = 'inpatient'
    AND e1.STOP <= (
        SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
        FROM encounters
    )
)
SELECT
    Age_Group,
    COUNT(*) AS Eligible_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM Readmission_Data
GROUP BY Age_Group
ORDER BY Readmission_Rate DESC;

-- Q6: How does the 30-day readmission rate
-- vary across insurance payers?

WITH Readmission_Data AS (
    SELECT
        py.NAME AS Insurance_Payer,
        CASE WHEN EXISTS (
            SELECT 1
            FROM encounters e2
            WHERE e2.PATIENT = e1.PATIENT
            AND e2.ENCOUNTERCLASS = 'inpatient'
            AND e2.START > e1.STOP
            AND e2.START <= DATE_ADD(e1.STOP, INTERVAL 30 DAY)
        ) THEN 1 ELSE 0 END AS Readmitted
    FROM encounters e1
    JOIN payers py ON e1.PAYER = py.Id
    WHERE e1.ENCOUNTERCLASS = 'inpatient'
    AND e1.STOP <= (
        SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
        FROM encounters
    )
)
SELECT
    Insurance_Payer,
    COUNT(*) AS Eligible_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM Readmission_Data
GROUP BY Insurance_Payer
ORDER BY Readmission_Rate DESC;


-- Q7: How does the readmission rate vary
-- with the number of previous inpatient admissions?

WITH Readmission_Data AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM encounters e2
            WHERE e2.PATIENT = e1.PATIENT
            AND e2.ENCOUNTERCLASS = 'inpatient'
            AND e2.STOP < e1.START
        ) AS Previous_Admissions,

        CASE WHEN EXISTS (
            SELECT 1
            FROM encounters e3
            WHERE e3.PATIENT = e1.PATIENT
            AND e3.ENCOUNTERCLASS = 'inpatient'
            AND e3.START > e1.STOP
            AND e3.START <= DATE_ADD(e1.STOP, INTERVAL 30 DAY)
        ) THEN 1 ELSE 0 END AS Readmitted

    FROM encounters e1
    WHERE e1.ENCOUNTERCLASS = 'inpatient'
    AND e1.STOP <= (
        SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
        FROM encounters
    )
)
SELECT
    Previous_Admissions,
    COUNT(*) AS Eligible_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM Readmission_Data
GROUP BY Previous_Admissions
ORDER BY Previous_Admissions;


-- Q8: Which patients have the highest number of
-- historical readmissions and should be considered
-- for follow-up review?

WITH Readmission_Data AS (
    SELECT
        e1.PATIENT AS Patient_ID,
        CASE WHEN EXISTS (
            SELECT 1
            FROM encounters e2
            WHERE e2.PATIENT = e1.PATIENT
            AND e2.ENCOUNTERCLASS = 'inpatient'
            AND e2.START > e1.STOP
            AND e2.START <= DATE_ADD(e1.STOP, INTERVAL 30 DAY)
        ) THEN 1 ELSE 0 END AS Readmitted
    FROM encounters e1
    WHERE e1.ENCOUNTERCLASS = 'inpatient'
    AND e1.STOP <= (
        SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
        FROM encounters
    )
)
SELECT
    Patient_ID,
    COUNT(*) AS Eligible_Stays,
    SUM(Readmitted) AS Total_Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM Readmission_Data
GROUP BY Patient_ID
HAVING SUM(Readmitted) > 0
ORDER BY Total_Readmissions DESC
LIMIT 10;


--
CREATE VIEW readmission_dashboard AS
SELECT
    e.Id AS Encounter_ID,
    e.PATIENT AS Patient_ID,
    e.START AS Admission_Date,
    e.STOP AS Discharge_Date,
    p.GENDER,
    TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) AS Age,

    CASE
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 18 THEN '0-17'
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 35 THEN '18-34'
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 50 THEN '35-49'
        WHEN TIMESTAMPDIFF(YEAR, p.Birthdate, e.START) < 65 THEN '50-64'
        ELSE '65+'
    END AS Age_Group,

    py.NAME AS Insurance_Payer,

    COALESCE(NULLIF(TRIM(e.REASONDESCRIPTION), ''), 'Unknown')
        AS Admission_Reason,

    ROUND(TIMESTAMPDIFF(MINUTE, e.START, e.STOP) / 1440, 2)
        AS Length_of_Stay,

    (
        SELECT COUNT(*)
        FROM encounters e2
        WHERE e2.PATIENT = e.PATIENT
        AND e2.ENCOUNTERCLASS = 'inpatient'
        AND e2.STOP < e.START
    ) AS Previous_Admissions,

    CASE WHEN EXISTS (
        SELECT 1
        FROM encounters e3
        WHERE e3.PATIENT = e.PATIENT
        AND e3.ENCOUNTERCLASS = 'inpatient'
        AND e3.START > e.STOP
        AND e3.START <= DATE_ADD(e.STOP, INTERVAL 30 DAY)
    ) THEN 1 ELSE 0 END AS Readmitted

FROM encounters e
JOIN patients p ON e.PATIENT = p.Id
JOIN payers py ON e.PAYER = py.Id

WHERE e.ENCOUNTERCLASS = 'inpatient'
AND e.STOP <= (
    SELECT DATE_SUB(MAX(START), INTERVAL 30 DAY)
    FROM encounters
);

SELECT
    COUNT(*) AS Eligible_Stays,
    SUM(Readmitted) AS Readmissions,
    COUNT(*) - SUM(Readmitted) AS Non_Readmissions
FROM readmission_dashboard;

SELECT * FROM readmission_dashboard;

SELECT
    MIN(Admission_Date) AS First_Admission,
    MAX(Admission_Date) AS Last_Admission
FROM readmission_dashboard;

SELECT
    YEAR(Discharge_Date) AS Year,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM readmission_dashboard
GROUP BY YEAR(Discharge_Date)
ORDER BY Year;
    
    
    
    SELECT
    YEAR(Discharge_Date) AS Year,
    Admission_Reason,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted) * 100, 2) AS Readmission_Rate
FROM readmission_dashboard
WHERE YEAR(Discharge_Date) >= 2019
GROUP BY YEAR(Discharge_Date), Admission_Reason
ORDER BY Year, Total_Stays DESC;


SELECT
    CASE
        WHEN Previous_Admissions = 0 THEN '0'
        WHEN Previous_Admissions <= 2 THEN '1-2'
        WHEN Previous_Admissions <= 4 THEN '3-4'
        ELSE '5+'
    END AS Admission_Group,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted)*100, 2) AS Risk_Rate
FROM readmission_dashboard
WHERE DATE_ADD(Discharge_Date, INTERVAL 30 DAY)
      < '2020-01-01'
GROUP BY Admission_Group;

SELECT
    Age_Group,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted)*100, 2) AS Risk_Rate
FROM readmission_dashboard
WHERE DATE_ADD(Discharge_Date, INTERVAL 30 DAY)
      < '2020-01-01'
GROUP BY Age_Group
ORDER BY Risk_Rate DESC;

SELECT
    Insurance_Payer,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted)*100, 2) AS Risk_Rate
FROM readmission_dashboard
WHERE DATE_ADD(Discharge_Date, INTERVAL 30 DAY)
      < '2020-01-01'
GROUP BY Insurance_Payer
ORDER BY Risk_Rate DESC;
   
   SELECT
    Admission_Reason,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted)*100, 2) AS Risk_Rate
FROM readmission_dashboard
WHERE DATE_ADD(Discharge_Date, INTERVAL 30 DAY)
      < '2020-01-01'
GROUP BY Admission_Reason
ORDER BY Risk_Rate DESC;



CREATE VIEW readmission_risk_dashboard AS
SELECT *,
    CASE
        WHEN Previous_Admissions >= 5 THEN 3
        WHEN Previous_Admissions >= 3 THEN 2
        WHEN Previous_Admissions >= 0 THEN 1
    END AS Risk_Score,
    CASE
        WHEN Previous_Admissions >= 5 THEN 'High'
        WHEN Previous_Admissions >= 3 THEN 'Medium'
        WHEN Previous_Admissions >= 0 THEN 'Low'
        ELSE 'Unknown'
    END AS Risk_Segment
FROM readmission_dashboard;


SELECT
    Risk_Segment,
    COUNT(*) AS Total_Stays,
    SUM(Readmitted) AS Readmissions,
    ROUND(AVG(Readmitted)*100, 2) AS Readmission_Rate
FROM readmission_risk_dashboard
WHERE Discharge_Date >= '2020-01-01'
GROUP BY Risk_Segment
ORDER BY MAX(Risk_Score);

select * from
readmission_risk_dashboard;
