-- Q1 Customer distribution by state
SELECT
    customer_state,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    ROUND(
        COUNT(DISTINCT customer_unique_id) * 100.0 /
        (SELECT COUNT(DISTINCT customer_unique_id)
         FROM olist_customers_dataset),
        2
    ) AS customer_percentage
FROM olist_customers_dataset
GROUP BY customer_state
ORDER BY unique_customers DESC;

-- Business Insight:
-- São Paulo represents Olists largest customer market, with 40,302 unique customers, accounting for 41.94% of the total customer base. São Paulo, Rio de Janeiro and Minas Gerais have a combined customer count equivalent to 66.54% of the total,

-- Q2. Top 5 cities by unique customer volume within each state
WITH city_customers AS (
    SELECT
        customer_state,
        customer_city,
        COUNT(DISTINCT customer_unique_id) AS unique_customers
    FROM olist_customers_dataset
    GROUP BY customer_state, customer_city
),

ranked_cities AS (
    SELECT
        customer_state,
        customer_city,
        unique_customers,
        ROW_NUMBER() OVER (
            PARTITION BY customer_state
            ORDER BY unique_customers DESC, customer_city
        ) AS city_rank
    FROM city_customers
)

SELECT *
FROM ranked_cities
WHERE city_rank <= 5 
AND customer_state IN ('SP', 'RJ', 'MG')
ORDER BY customer_state DESC, city_rank;

-- Q3) What percentage of customers are one-time versus repeat customers?
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT customer_id) AS order_count
    FROM olist_customers_dataset
    GROUP BY customer_unique_id
),

customer_segments AS (
    SELECT
        customer_unique_id,
        order_count,
        CASE
            WHEN order_count = 1 THEN 'One-time Customer'
            ELSE 'Repeat Customer'
        END AS customer_type
    FROM customer_orders
)

SELECT
    customer_type,
    COUNT(*) AS total_customers,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM customer_orders),
        2
    ) AS customer_percentage
FROM customer_segments
GROUP BY customer_type
ORDER BY total_customers DESC;

-- Business Insight: % 97 of customers are one time customers while only %3 of them are repeat customers

-- Q4)Which states have the highest and lowest repeat customer rates?
WITH customer_orders AS (
    SELECT
        customer_state,
        customer_unique_id,
        COUNT(DISTINCT customer_id) AS order_count
    FROM olist_customers_dataset
    GROUP BY customer_state, customer_unique_id
),

state_summary AS (
    SELECT
        customer_state,
        COUNT(*) AS total_customers,
        SUM(
            CASE
                WHEN order_count > 1 THEN 1
                ELSE 0
            END
        ) AS repeat_customers
    FROM customer_orders
    GROUP BY customer_state
)

SELECT
    customer_state,
    total_customers,
    repeat_customers,
    ROUND(
        repeat_customers * 100.0 / total_customers,
        2
    ) AS repeat_customer_rate
FROM state_summary
ORDER BY repeat_customer_rate DESC;

-- Q5) How concentrated is the customer base across states, and how many states account for 80% of all unique customers?
WITH state_customers AS (
    SELECT
        customer_state,
        COUNT(DISTINCT customer_unique_id) AS unique_customers
    FROM olist_customers_dataset
    GROUP BY customer_state
),

state_percentage AS (
    SELECT
        customer_state,
        unique_customers,
        unique_customers * 100.0 /
        (SELECT COUNT(DISTINCT customer_unique_id)
         FROM olist_customers_dataset) AS customer_percentage
    FROM state_customers
),

cumulative_summary AS (
    SELECT
        customer_state,
        unique_customers,
        customer_percentage,
        SUM(customer_percentage) OVER (
            ORDER BY unique_customers DESC, customer_state
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_percentage
    FROM state_percentage
)

SELECT
    customer_state,
    unique_customers,
    ROUND(customer_percentage, 2) AS customer_percentage,
    ROUND(cumulative_percentage, 2) AS cumulative_percentage
FROM cumulative_summary
ORDER BY unique_customers DESC, customer_state;

-- Business Insight: Total 6 of states in Brazil accounts for %80 of customers.


