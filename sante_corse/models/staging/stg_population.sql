-- Nettoyage du fichier population : une ligne par commune
select
    code_commune,
    commune,
    cast(population as integer)                              as population,
    dep_code,
    epci_code,
    epci_name,
    cast(trim(split_part(centroid_com, ',', 1)) as double)   as latitude,
    cast(trim(split_part(centroid_com, ',', 2)) as double)   as longitude
from {{ source('raw', 'population') }}