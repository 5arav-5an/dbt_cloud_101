{{
    config(
        materialized = 'table'
    )
}}

with unioned as (
    select * from {{ ref('int_trips_unioned') }}
),

-- Select only the columns as we need so there is no leakage into the mart
payment_types as (
    select 
        payment_type,
        description
    from {{ ref('payment_type_lookup') }}
),

-- Deduplicate BEFORE the join: we don't pay to enrich rows we'll throw away.
-- The partition columns are identical to the surrogate key inputs, so trip_id is guaranteed unique afterwards.
-- The order by is a full tie-break chain so the surviving row is deterministic across runs
-- (the original only ordered by dropoff_datetime, which can tie).
deduplicated as (
    select * 
    from unioned
    qualify row_number() over(
        partition by vendor_id, pickup_datetime, pickup_location_id, service_type
        order by
            dropoff_datetime,
            dropoff_location_id,
            total_amount desc,
            trip_distance desc,
            passenger_count desc
    ) = 1
),

cleaned_and_enriched as (
    select
       -- Surrogate key: same inputs as the dedupe partition above
       {{ dbt_utils.generate_surrogate_key([
           'd.vendor_id',
           'd.pickup_datetime',
           'd.pickup_location_id',
           'd.service_type'
       ]) }} as trip_id,

       -- Identifiers
       d.vendor_id,
       d.service_type,
       d.rate_code_id,

       -- Locations
       d.pickup_location_id,
       d.dropoff_location_id,

       -- Timestamps
       d.pickup_datetime,
       d.dropoff_datetime,

       -- Trip details
       d.store_and_fwd_flag,
       d.passenger_count,
       d.trip_distance,
       d.trip_type,

       -- Payment breakdown
       d.fare_amount,
       d.extra,
       d.mta_tax,
       d.tip_amount,
       d.tolls_amount,
       d.ehail_fee,
       d.improvement_surcharge,
       d.total_amount,

       -- Payment enrichment: NULL code -> 0, missing description -> 'Unknown'
       coalesce(d.payment_type, 0) as payment_type,
       coalesce(pt.description, 'Unknown') as payment_type_description

    from deduplicated d
    left join payment_types pt
        on coalesce(d.payment_type, 0) = pt.payment_type
)

select * from cleaned_and_enriched