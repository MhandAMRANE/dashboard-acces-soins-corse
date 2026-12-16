{{ config(location='../data/clean/communes.csv') }}

select
    code_commune,
    commune,
    population,
    dep_code,
    epci_code,
    epci_name,
    latitude,
    longitude
from {{ ref('stg_population') }}