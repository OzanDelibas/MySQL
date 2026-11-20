# Profile the dataset in a single query: total row count, distinct customer count, total revenue.
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customerID) AS distinct_customers,
    ROUND(SUM(TotalCharges), 2) AS total_charges
FROM telco

#Find customer_ids that appear more than once in a table that should contain unique customers.
SELECT
    customerID,
    COUNT(*) AS duplicate_count
FROM telco
GROUP BY customerID
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

#How does the average monthly charge change across customer tenure groups? Use LAG() to compare each tenure group's average MonthlyCharges with the previous group. Show the tenure group, average monthly charges, previous group's average monthly charges, and the percentage change
WITH tenure_revenue AS (
    SELECT
        CASE
            WHEN tenure BETWEEN 0 AND 12 THEN '0-12 months'
            WHEN tenure BETWEEN 13 AND 24 THEN '13-24 months'
            WHEN tenure BETWEEN 25 AND 36 THEN '25-36 months'
            WHEN tenure BETWEEN 37 AND 48 THEN '37-48 months'
            WHEN tenure BETWEEN 49 AND 60 THEN '49-60 months'
            ELSE '61+ months'
        END AS tenure_group,
        CASE
            WHEN tenure <= 12 THEN 1
            WHEN tenure <= 24 THEN 2
            WHEN tenure <= 36 THEN 3
            WHEN tenure <= 48 THEN 4
            WHEN tenure <= 60 THEN 5
            ELSE 6
        END AS group_order,
        AVG(MonthlyCharges) AS avg_monthly_charges
    FROM telco
    WHERE tenure IS NOT NULL
    GROUP BY tenure_group, group_order
),
revenue_comparison AS (
    SELECT
        tenure_group,
        avg_monthly_charges,
        LAG(avg_monthly_charges) OVER (
            ORDER BY group_order
        ) AS previous_group_charges
    FROM tenure_revenue
)
SELECT
    tenure_group,
    ROUND(avg_monthly_charges, 2) AS avg_monthly_charges,
    ROUND(previous_group_charges, 2) AS previous_group_charges,
    ROUND(
        (avg_monthly_charges - previous_group_charges)
        / NULLIF(previous_group_charges, 0) * 100,
        2
    ) AS percentage_change
FROM revenue_comparison;

#Segment customers by total lifetime spend: Under 500 = Low Value, 500–2000 = Mid Value, Over 2000 = High Value. Show count and total revenue per segment
WITH customer_segments AS (
    SELECT
        customerID,
        TotalCharges,
        CASE
            WHEN TotalCharges < 500 THEN 'Low Value'
            WHEN TotalCharges <= 2000 THEN 'Mid Value'
            ELSE 'High Value'
        END AS customer_segment
    FROM telco
    WHERE TotalCharges IS NOT NULL
)

SELECT
    customer_segment,
    COUNT(*) AS customer_count,
    ROUND(SUM(TotalCharges), 2) AS total_revenue
FROM customer_segments
GROUP BY customer_segment
ORDER BY total_revenue DESC;

#Which contract type generates the highest average monthly charges? Calculate the number of customers and average monthly charges for each contract type. Sort the results from highest to lowest
SELECT
    Contract,
    COUNT(customerID) AS total_customers,
    ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges
FROM telco
GROUP BY Contract
ORDER BY avg_monthly_charges DESC

#Which 3 contract types have the highest customer churn rates? Calculate the total number of customers, the number of customers who churned, and the churn rate
SELECT
    Contract,
    COUNT(*) AS total_customers,
    SUM(CASE
        WHEN Churn = 'Yes' THEN 1
        ELSE 0
    END) AS churned_customers,
    ROUND(
        SUM(CASE
            WHEN Churn = 'Yes' THEN 1
            ELSE 0
        END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate
FROM telco
GROUP BY Contract
ORDER BY churn_rate DESC

#For each Telco customer, identify their tenure in months and contract type. Flag customers with a tenure of 3 months or less who are on month-to-month contracts as **"At Risk"**, and classify all other customers as **"Not At Risk"**.
SELECT
    customerID,
    tenure,
    Contract,
    CASE
        WHEN tenure <= 3
             AND Contract = 'Month-to-month'
        THEN 'At Risk'
        ELSE 'Not At Risk'
    END AS risk_status
FROM telco
ORDER BY tenure ASC;

#Identify how average monthly charges differ between newer and longer-tenured customers. This may help the telecom company understand pricing patterns and identify opportunities for customer retention.
WITH tenure_charges AS (
    SELECT
        tenure,
        COUNT(*) AS total_customers,
        ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges
    FROM telco
    GROUP BY tenure
)

SELECT
    tenure,
    total_customers,
    avg_monthly_charges,
    ROUND(
        AVG(avg_monthly_charges) OVER (
            ORDER BY tenure
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ), 2
    ) AS rolling_7_month_avg
FROM tenure_charges
ORDER BY tenure;

#**:** Compare pricing and churn rates across tenure groups to determine whether customers with higher monthly charges are more likely to leave.
WITH customer_segments AS (
    SELECT
        customerID,
        MonthlyCharges,
        Churn,
        CASE
            WHEN tenure <= 12 THEN 'New Customers'
            WHEN tenure <= 36 THEN 'Mid-Tenure Customers'
            ELSE 'Long-Tenure Customers'
        END AS tenure_group
    FROM telco
)

SELECT
    tenure_group,
    COUNT(*) AS total_customers,
    ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges,
    SUM(CASE
        WHEN Churn = 'Yes' THEN 1
        ELSE 0
    END) AS churned_customers,
    ROUND(
        SUM(CASE
            WHEN Churn = 'Yes' THEN 1
            ELSE 0
        END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate
FROM customer_segments
GROUP BY tenure_group
ORDER BY churn_rate DESC;