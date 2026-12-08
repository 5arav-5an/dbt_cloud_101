select 
    -- identifiers (standardized naming for consistency across yellow/green)
    cast(vendorid as int) as vendor_id,
    cast(ratecodeid as int) as rate_code_id,
    cast(pulocationid as int) as pickup_location_id,
    cast(dolocationid as int) as dropoff_location_id,
    
    -- timestamps
    cast(tpep_pickup_datetime as timestamp) as pickup_datetime,
    cast(tpep_dropoff_datetime as timestamp) as dropoff_datetime,

    -- trip info
    store_and_fwd_flag,
    cast(passenger_count as int) as passenger_count,
    cast(trip_distance as numeric) as trip_distance,
    cast(1 as int) as trip_type, -- yellow taxis can only be street-hailed (trip_type = 1)
    
    -- payment info
    cast(fare_amount as numeric) as fare_amount,
    cast(extra as numeric) as extra,
    cast(mta_tax as numeric) as mta_tax,
    cast(tip_amount as numeric) as tip_amount,
    cast(tolls_amount as numeric) as tolls_amount,
    cast(0 as int) as ehail_fee, -- yellow taxis have no e-hail fee
    cast(improvement_surcharge as numeric) as improvement_surcharge,
    --cast(congestion_surcharge as numeric) as congestion_surcharge, -- not present in green trip data
    --cast(airport_fee as numeric) as airport_fee, -- not present in green trip data
    --cast(cbd_congestion_fee as numeric) as cbd_congestion_fee, -- not present in green trip data
    cast(total_amount as int) as total_amount,
    cast(payment_type as int) as payment_type,
    'Yellow' as service_type

from {{ source('bigquery_data', 'yellow_external_partitioned_clustered')}}

-- Filter out records with null vendor_id (data quality requirement)
where vendorid is not null