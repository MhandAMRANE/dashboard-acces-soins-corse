-- Nettoyage des établissements : famille simplifiée, coordonnées
select
    numero_finess_et                                           as finess,
    nom_etablissement,
    libelle_categorie_etablissement                            as categorie,
    case
        when lower(libelle_categorie_etablissement) like '%pharmacie%'         then 'Pharmacie'
        when lower(libelle_categorie_etablissement) like '%hospitalier%'       then 'Hôpital'
        when libelle_categorie_etablissement in ('Maison de santé (L.6223-3)', 'Centre de Santé')
                                                                               then 'Maison / centre de santé'
        when lower(libelle_categorie_etablissement) like '%personnes âgées%'   then 'EHPAD'
        when lower(libelle_categorie_etablissement) like '%laboratoire%'       then 'Laboratoire'
        else 'Autre'
    end                                                        as famille,
    code_commune,
    cast(trim(split_part(coord, ',', 1)) as double)            as latitude,
    cast(trim(split_part(coord, ',', 2)) as double)            as longitude
from {{ source('raw', 'etablissements') }}