-- Check for duplicate customers

SELECT CustomerId, COUNT(*) AS count_customer
FROM churn
GROUP BY CustomerId
HAVING COUNT(*) > 1;

-- Check for missing values
SELECT
    SUM(CASE WHEN CustomerId IS NULL THEN 1 ELSE 0 END) AS null_customerid,
    SUM(CASE WHEN CreditScore IS NULL THEN 1 ELSE 0 END) AS null_creditscore,
    SUM(CASE WHEN Geography IS NULL THEN 1 ELSE 0 END) AS null_geography,
    SUM(CASE WHEN Gender IS NULL THEN 1 ELSE 0 END) AS null_gender,
    SUM(CASE WHEN Age IS NULL THEN 1 ELSE 0 END) AS null_age,
    SUM(CASE WHEN Tenure IS NULL THEN 1 ELSE 0 END) AS null_tenure
FROM churn;

-- Check for blank values
select sum(case when geography = '' then 1 else  0 end) as blank_geography,
sum(case when gender = '' then 1 else 0 end) as blank_gender
from churn;

-- Check for inconsistent categorical values
select geography, count(*) as customer_count
from churn
group by geography;

-- Validate column data types
SHOW COLUMNS FROM churn;

-- Check for invalid values
select CustomerId, Age, CreditScore, Tenure
from churn
where age < 18 or age > 100 
or creditscore < 300 or creditscore > 850
or tenure < 0;


-- Remove unnecessary columns
alter table churn 
drop column surname,
drop column rownumber;

-- Verify cleaned dataset

SELECT *
FROM churn;

SELECT COUNT(*)
FROM churn;
