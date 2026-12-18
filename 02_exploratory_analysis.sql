-- Customer demographic and financial overview

SELECT COUNT(*) AS total_customers,
       ROUND(AVG(Age), 2) AS avg_age,
       ROUND(AVG(CreditScore), 2) AS avg_credit_score,
       ROUND(AVG(Tenure), 2) AS avg_tenure,
       ROUND(AVG(Balance), 2) AS avg_balance,
       ROUND(AVG(EstimatedSalary), 2) AS avg_salary
FROM churn;

-- Customer distribution by age group

select geography, count(*) as customers, 
round(count(*)*100.0/(select count(*) as total_customers from churn),2) as customer_percentage
from churn
group by geography
order by customers desc;

with g as (select 
(case when age between 18 and 29 then 'Young Adults'
when age between 30 and 44 then 'Adults'
when age between 45 and 59 then 'Middle-Aged' 
when age >= 60 then 'Seniors' 
else 'unknown' end) as age_group
from churn)

select age_group, count(*) as customer_count, 
round(count(*) * 100.0 /(select count(*) from churn),2) as customer_percentage
from g
group by age_group
order by customer_count desc;

-- Customer distribution by tenure
with new as (select (case 
when tenure between 0 and 2 then 'New Customer'
when tenure between 3 and 5 then 'Established Customers'
when tenure between 6 and 10 then 'Long-Term Customers'
else 'unknown'
end) as tenure_group, balance
from churn)

select tenure_group, count(*) as customer_count, 
round(count(*)*100.0/(select count(*) from churn),2) as customer_percentage,
round(avg(balance),2) as avg_balance
from new
group by tenure_group
order by customer_count desc;

-- Overall customer churn and retention
select count(*) as total_customers,
count(case when exited = 1 then 1 end) as churned_customers,
count(case when exited = 0 then 1 end) as retained_customers,
round(count(case when exited = 1 then 1 end) *100.0/ count(*),2) as churn_rate,
round(count(case when exited = 0 then 1 end)  * 100.0 / count(*),2) as retention_rate
from churn;

-- Country churn rates compared to overall churn rate
select geography, 
count(*) as customers,
count(case when exited = 1 then 1 end) as churned_customers,
round(count(case when exited = 1 then 1 end) *100.0/ count(*),2) as churn_rate,
(select round(count(case when exited = 1 then 1 end) *100.0/count(*),2)from churn) as overall_churn_rate,
round(count(case when exited = 1 then 1 end) *100.0/ count(*),2)-(select round(count(case when exited = 1 then 1 end) *100.0/count(*),2)from churn)
as difference
from churn
group by geography
ORDER BY churn_rate DESC;

with rate as(select geography, gender, count(*) as total_customers, 
round(sum(case when exited = 1 then 1 end) * 100.0 / count(*),2) as churn_rate,
round(avg(balance),2) as avg_balance
from churn
group by geography,gender)

-- Identify high-risk and high-balance customer segments
select geography,gender,total_customers,churn_rate,avg_balance,
row_number() over (order by churn_rate desc) as risk_rank
from rate
where churn_rate > (select sum(case when exited = 1 then 1 end) * 100.0 / count(*) from churn)
and 
avg_balance > (select avg(balance) from churn);

-- Identify customers for a targeted retention campaign
with seg as (select geography, gender,
sum(case when exited = 1 then 1 end) * 100.0 / count(*) as segment_churn_rate
from churn
group by geography,gender)

select c.customerid,s.geography,s.gender,c.balance,s.segment_churn_rate
from seg s
join churn c
on s.geography = c.geography
and s.gender = c.gender
where segment_churn_rate > (select sum(case when exited = 1 then 1 end) * 100.0 / count(*) from churn)
and balance > (select avg(balance) from churn)
and exited = 0;

-- Estimate the financial benefit of reducing customer churn
select '5%' as churn_reduction,
round(count(case when exited = 1 then 1 end)*0.05,0) as customers_saved,
sum(case when exited = 1 then balance end) *0.05 as balance_retained,
count(case when exited = 1 then 1 end) * 100.0 / count(*) * 0.95 as projected_churn_rate
from churn 

union all
 select '10%',
round(count(case when exited = 1 then 1 end)*0.10,0) as customers_saved,
sum(case when exited = 1 then balance end) *0.10 as balance_retained,
count(case when exited = 1 then 1 end) * 100.0 / count(*) * 0.90 as projected_churn_rate
from churn

union all
select '15%',
round(count(case when exited = 1 then 1 end)*0.15,0) as customers_saved,
sum(case when exited = 1 then balance end) *0.15 as balance_retained,
count(case when exited = 1 then 1 end) * 100.0 / count(*) * 0.85 as projected_churn_rate
from churn;


with bal as (select balance,exited, NTILE(4) OVER (order by balance) as balance_group
from churn)

select balance_group, count(*) as total_customers,
min(balance) as min_balance, max(balance) as max_balance, avg(balance) as avg_balance,
count(case when exited = 1 then 1 end) * 100.0 / count(*) as churn_rate
from bal
group by balance_group;

-- Customer balance segmentation using quartiles
with score as (select 
customerid, geography,balance,avg(balance) over () as avg_balance, stddev(balance) OVER () as std_dev, 
(balance-avg(balance) over()) / stddev(balance) over () as z_score,exited
from churn)

select * 
from score
where z_score > 2;

-- Cumulative contribution to customer churn
with par as (select geography,gender,count(case when exited = 1 then 1 end) as churned_customers,
count(case when exited = 1 then 1 end) * 100.0 / (select count(*) from churn where exited = 1) as churn_percentage
from churn 
group by geography,gender
order by churned_customers desc)

select geography, gender, churned_customers,churn_percentage,sum(churned_customers) over (order by churned_customers desc),
sum(churned_customers) over (order by churned_customers desc) * 100.0 / 
sum(churned_customers) over () as cumaltive_percentage
from par;

-- Identify the top 5 retained customers by account balance in each country

with cus as (select 
customerid, geography,balance,row_number() over (partition by geography order by balance desc) as rn,
sum(balance) over (partition by geography) as total_balance
from churn
where exited = 0)

select customerid,geography,balance, balance * 100.0 / total_balance as percent
, rn
from cus
where rn <= 5
order by geography, rn;

-- Compare active and inactive customer churn rates and relative risk by country
with active as (select geography, count(case when IsActiveMember = '1' and exited = '1' then 1 end) * 100.0/  count(case when isactivemember = '1' then 1 end)  as active, 
count(case when IsActiveMember = '0' and exited = '1' then 1 end) * 100.0 / count(case when isactivemember = '0' then 1 end) as inactive
from churn
group by geography)

select geography, active, inactive, inactive-active as difference, inactive/active as relative_risk
from active;

-- Measure the correlation between credit score and account balance by country
select geography, count(*) as total_customers, avg(creditscore) as avg_credit
,avg(balance) as avg_balance,
(avg(creditscore * balance) - avg(creditscore) * avg(balance)) /
 nullif(stddev(creditscore) * stddev(balance),0) as correlation
 from churn 
 group by geography;
 
 select * from churn

















