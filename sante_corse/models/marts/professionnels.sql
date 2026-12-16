{{ config(location='../data/clean/professionnels.csv') }}

select * from {{ ref('stg_professionnels') }}