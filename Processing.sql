CREATE OR REPLACE DATABASE HOTEL_DB;

CREATE OR REPLACE FILE FORMAT FF_CSV
  TYPE = 'CSV'
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  SKIP_HEADER = 1
  NULL_IF = ('NULL', 'null', '');

CREATE OR REPLACE STAGE STG_HOTEL_BOOKINGS
  FILE_FORMAT = FF_CSV;

CREATE OR REPLACE TABLE BRONZE_HOTEL_BOOKINGS (
    booking_id STRING,
    hotel_id STRING,
    hotel_city STRING,
    customer_id STRING,
    customer_name STRING,
    customer_email STRING,
    check_in_date STRING,
    check_out_date STRING,
    room_type STRING,
    num_guests STRING,
    total_amount STRING,
    currency STRING,
    booking_status STRING
);


LIST @STG_HOTEL_BOOKINGS;


COPY INTO BRONZE_HOTEL_BOOKINGS
FROM @STG_HOTEL_BOOKINGS
FILE_FORMAT = (FORMAT_NAME = FF_CSV)
ON_ERROR = 'CONTINUE';

SELECT * FROM BRONZE_HOTEL_BOOKINGS LIMIT 50;

SELECT total_amount
FROM BRONZE_HOTEL_BOOKINGS
WHERE TRY_TO_NUMBER(total_amount) < 0;

SELECT customer_email
FROM BRONZE_HOTEL_BOOKINGS
WHERE NOT (customer_email LIKE '%@%.%')
   OR customer_email IS NULL;

SELECT check_out_date, check_in_date
FROM BRONZE_HOTEL_BOOKINGS
WHERE TRY_TO_DATE(check_out_date) < TRY_TO_DATE(check_in_date);

SELECT DISTINCT booking_status
FROM BRONZE_HOTEL_BOOKINGS;

CREATE OR REPLACE TABLE GOLD_BOOKINGS_CLEAN AS
SELECT
    booking_id,
    hotel_id,
    hotel_city,
    customer_id,
    customer_name,
    customer_email,
    check_in_date,
    check_out_date,
    DATEDIFF('day', check_in_date, check_out_date) AS stay_nights,
    room_type,
    num_guests,
    total_amount,
    currency,
    booking_status
FROM SILVER_HOTEL_BOOKINGS;


CREATE OR REPLACE TABLE SILVER_HOTEL_BOOKINGS (
    booking_id VARCHAR,
    hotel_id VARCHAR,
    hotel_city VARCHAR,
    customer_id VARCHAR,
    customer_name VARCHAR,
    customer_email VARCHAR,
    check_in_date DATE,
    check_out_date DATE,
    room_type VARCHAR,
    num_guests INTEGER,
    total_amount FLOAT,
    currency VARCHAR,
    booking_status VARCHAR
);

INSERT INTO SILVER_HOTEL_BOOKINGS
SELECT
    booking_id,
    hotel_id,
    INITCAP(TRIM(hotel_city)) AS hotel_city,
    customer_id,
    INITCAP(TRIM(customer_name)) AS customer_name,

    -- Email: trim + lowercase + validate + replace invalid with NULL
    CASE
        WHEN customer_email LIKE '%@%.%' THEN LOWER(TRIM(customer_email))
        ELSE NULL
    END AS customer_email,

    -- Date cleaning
    TRY_TO_DATE(NULLIF(check_in_date, '')) AS check_in_date,
    TRY_TO_DATE(NULLIF(check_out_date, '')) AS check_out_date,

    -- Room type is already clean
    room_type,
    num_guests,

    -- Fix missing & negative prices
    CASE
        WHEN TRY_TO_NUMBER(total_amount) < 0 THEN ABS(TRY_TO_NUMBER(total_amount))
        ELSE TRY_TO_NUMBER(total_amount)
    END AS total_amount,

    UPPER(currency) AS currency,

    -- Fix typos in booking status
    CASE 
        WHEN LOWER(booking_status) IN ('confirmed', 'confirmeeed', 'confirmd') THEN 'Confirmed'
        ELSE booking_status
    END AS booking_status
    
FROM BRONZE_HOTEL_BOOKINGS
WHERE 
    TRY_TO_DATE(check_in_date) IS NOT NULL
    AND TRY_TO_DATE(check_out_date) IS NOT NULL
    AND TRY_TO_DATE(check_out_date) >= TRY_TO_DATE(check_in_date);

SELECT * FROM SILVER_HOTEL_BOOKINGS LIMIT 30;

SELECT count(*) FROM SILVER_HOTEL_BOOKINGS;

CREATE OR REPLACE TABLE GOLD_BOOKINGS_CLEAN AS
SELECT
    booking_id,
    hotel_id,
    hotel_city,
    customer_id,
    customer_name,
    customer_email,
    check_in_date,
    check_out_date,
    DATEDIFF('day', check_in_date, check_out_date) AS stay_nights,
    room_type,
    num_guests,
    total_amount,
    currency,
    booking_status
FROM SILVER_HOTEL_BOOKINGS;

CREATE OR REPLACE TABLE GOLD_AGG_DAILY_BOOKINGS AS
SELECT
    check_in_date AS date,
    COUNT(*) AS total_bookings,
    SUM(total_amount) AS total_revenue,
    AVG(total_amount) AS avg_booking_value,
    SUM(num_guests) AS total_guests
FROM GOLD_BOOKINGS_CLEAN
GROUP BY check_in_date
ORDER BY date;

CREATE OR REPLACE TABLE GOLD_AGG_HOTEL_CITY_SALES AS
SELECT
    hotel_city,
    COUNT(*) AS total_bookings,
    SUM(total_amount) AS total_revenue,
    AVG(total_amount) AS avg_booking_value,
    SUM(num_guests) AS total_guests
FROM GOLD_BOOKINGS_CLEAN
GROUP BY hotel_city
ORDER BY total_revenue DESC;

SELECT * FROM GOLD_AGG_DAILY_BOOKINGS LIMIT 20;

SELECT * FROM GOLD_AGG_HOTEL_CITY_SALES LIMIT 20;

SELECT * FROM GOLD_BOOKINGS_CLEAN LIMIT 20;
