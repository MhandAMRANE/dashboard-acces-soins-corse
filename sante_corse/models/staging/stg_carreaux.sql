-- Nettoyage des carreaux 1 km : un seul code commune par carreau
select
    id_carreau_1km,
    split_part(code_commune, ',', 1)        as code_commune,
    len(string_split(code_commune, ','))    as nb_communes,
    cast(pop as double)                     as pop,
    cast(pop65p as double)                  as pop65p
from {{ source('raw', 'carreaux') }}