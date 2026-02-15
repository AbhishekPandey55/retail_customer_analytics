 -- DATABASE

CREATE DATABASE IF NOT EXISTS retail_analytics;
USE retail_analytics;

-- TABLE: retail_sales

DROP TABLE IF EXISTS retail_sales;

CREATE TABLE retail_sales (
    order_id INT PRIMARY KEY,
    order_date DATE,
    customer_id VARCHAR(20),
    product_category VARCHAR(50),
    region VARCHAR(50),
    quantity INT,
    sales DECIMAL(10,2)
);


-- DATA INSERT


INSERT INTO retail_sales
(order_id, order_date, customer_id, product_category, region, quantity, sales)
VALUES
(1001, '2023-01-05', 'C001', 'Electronics', 'North', 1, 25000),
(1002, '2023-01-10', 'C002', 'Clothing', 'South', 3, 4500),
(1003, '2023-02-02', 'C001', 'Electronics', 'North', 1, 22000),
(1004, '2023-02-15', 'C003', 'Home', 'West', 2, 8000),
(1005, '2023-03-01', 'C004', 'Clothing', 'East', 4, 6000),
(1006, '2023-03-12', 'C002', 'Electronics', 'South', 1, 27000),
(1007, '2023-03-20', 'C005', 'Home', 'West', 1, 4000),
(1008, '2023-04-05', 'C001', 'Electronics', 'North', 1, 30000);


-- MONTHLY SALES ANALYSIS


SELECT
    YEAR(order_date) AS yr,
    MONTH(order_date) AS mon,
    SUM(sales) AS total_sales
FROM retail_sales
GROUP BY YEAR(order_date), MONTH(order_date)
ORDER BY yr, mon;


-- CUSTOMER-LEVEL AGGREGATION


SELECT
    customer_id,
    MAX(order_date) AS last_purchase,
    COUNT(order_id) AS orders,
    SUM(sales) AS total_sales
FROM retail_sales
GROUP BY customer_id
ORDER BY total_sales DESC;


-- RFM BASE METRICS


WITH rfm_base AS (
    SELECT
        customer_id,
        DATEDIFF(
            (SELECT MAX(order_date) FROM retail_sales),
            MAX(order_date)
        ) AS recency,
        COUNT(order_id) AS frequency,
        SUM(sales) AS monetary
    FROM retail_sales
    GROUP BY customer_id
)
SELECT *
FROM rfm_base;



-- RFM SCORING


WITH rfm_base AS (
    SELECT
        customer_id,
        DATEDIFF(
            (SELECT MAX(order_date) FROM retail_sales),
            MAX(order_date)
        ) AS recency,
        COUNT(order_id) AS frequency,
        SUM(sales) AS monetary
    FROM retail_sales
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT
        customer_id,
        recency,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY recency ASC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT *
FROM rfm_scored;


-- CUSTOMER SEGMENTATION


WITH rfm_base AS (
    SELECT
        customer_id,
        DATEDIFF(
            (SELECT MAX(order_date) FROM retail_sales),
            MAX(order_date)
        ) AS recency,
        COUNT(order_id) AS frequency,
        SUM(sales) AS monetary
    FROM retail_sales
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT
        customer_id,
        recency,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY recency ASC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT
    customer_id,
    recency,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 2 THEN 'Loyal Customers'
        WHEN r_score <= 2 AND f_score >= 2 THEN 'At Risk'
        ELSE 'Low Value'
    END AS segment
FROM rfm_scored
ORDER BY segment;


-- VIEW: customer_rfm_segments


DROP VIEW IF EXISTS customer_rfm_segments;

CREATE VIEW customer_rfm_segments AS
WITH rfm_base AS (
    SELECT
        customer_id,
        DATEDIFF(
            (SELECT MAX(order_date) FROM retail_sales),
            MAX(order_date)
        ) AS recency,
        COUNT(order_id) AS frequency,
        SUM(sales) AS monetary
    FROM retail_sales
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT
        customer_id,
        recency,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY recency ASC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency DESC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary DESC) AS m_score
    FROM rfm_base
)
SELECT
    customer_id,
    recency,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 2 THEN 'Loyal Customers'
        WHEN r_score <= 2 AND f_score >= 2 THEN 'At Risk'
        ELSE 'Low Value'
    END AS segment
FROM rfm_scored;


-- VIEW QUERIES (FOR DASHBOARD / ANALYSIS)


SELECT *
FROM customer_rfm_segments;

SELECT
    segment,
    SUM(monetary) AS revenue
FROM customer_rfm_segments
GROUP BY segment;