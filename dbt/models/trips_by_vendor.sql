-- Capa "gold": agregación de los viajes demo creados en iceberg.demo.taxi
-- Materializa una tabla Iceberg en iceberg.analytics.trips_by_vendor
{{ config(materialized='table') }}

select
    vendor_id,
    count(*)          as num_trips,
    sum(total_amount) as total_revenue,
    avg(trip_distance) as avg_distance
from iceberg.demo.taxi
group by vendor_id
