--Standard, Suite, Deluxe, Total bookings

SELECT count(*) as total_bookings
from GOLD_BOOKINGS_CLEAN
WHERE room_type = 'Standard'

--Total Revenue

SELECT SUM(total_amount) AS total_revenue
FROM GOLD_BOOKINGS_CLEAN;

--Revenue per Month

SELECT date, total_bookings
FROM GOLD_AGG_DAILY_BOOKINGS
ORDER BY date;

--Bookings per month

SELECT date, total_revenue
FROM GOLD_AGG_DAILY_BOOKINGS
ORDER BY date;

--Top Cities by Revenue

SELECT hotel_city, total_revenue
FROM GOLD_AGG_HOTEL_CITY_SALES
WHERE total_revenue is NOT NULL
ORDER BY total_revenue DESC
LIMIT 5;

--Bookings per type

SELECT room_type, COUNT(*) AS total_bookings
FROM GOLD_BOOKINGS_CLEAN
GROUP BY room_type
ORDER BY total_bookings DESC;

--Status of Booking

SELECT booking_status, COUNT(*) AS total
FROM GOLD_BOOKINGS_CLEAN
GROUP BY booking_status;