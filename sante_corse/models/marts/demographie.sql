{{ config(location='../data/clean/demographie.csv') }}

select * from {{ ref('stg_demographie') }}