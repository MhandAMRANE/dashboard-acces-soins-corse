-- Nettoyage de la démographie : format large -> format long, puis corrections
with format_long as (

    unpivot {{ source('raw', 'demographie') }}
    on columns('effectif_.*')
    into
        name annee
        value effectif

)

select
    departement,
    substr(departement, 2, 2)                                      as dep_code,
    replace(specialites, '18-Othoponistes', '18-Orthophonistes')   as specialites,
    replace(tranche_age, '- ', '-')                                as tranche_age,
    cast(replace(annee, 'effectif_', '') as integer)               as annee,
    try_cast(effectif as integer)                                  as effectif,
    tranche_age like '00-%'                                        as est_total
from format_long