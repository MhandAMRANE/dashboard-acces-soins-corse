{{ config(location='../data/clean/etablissements.csv') }}

select * from {{ ref('stg_etablissements') }}