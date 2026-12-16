{{ config(location='../data/clean/age_par_commune.csv') }}

select
    code_commune,
    cast(round(sum(pop)) as integer)       as pop,
    cast(round(sum(pop65p)) as integer)    as pop65p
from {{ ref('stg_carreaux') }}
group by code_commune