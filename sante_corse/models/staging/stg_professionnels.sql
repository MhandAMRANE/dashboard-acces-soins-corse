-- Nettoyage des professionnels : colonnes utiles, identifiant unique, coordonnées
select
    row_number() over (order by nom_du_professionnel, adresse, profession) as id_professionnel,
    nom_du_professionnel                                       as nom,
    civilite,
    profession,
    nature_d_exercice                                          as nature_exercice,
    code_commune,
    cast(trim(split_part(coordonnees, ',', 1)) as double)      as latitude,
    cast(trim(split_part(coordonnees, ',', 2)) as double)      as longitude
from {{ source('raw', 'professionnels') }}