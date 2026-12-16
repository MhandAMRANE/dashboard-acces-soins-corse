-- Test personnalisé : dans chaque commune, les 65 ans et plus
-- ne peuvent pas être plus nombreux que la population totale.
-- Le test RÉUSSIT si cette requête ne renvoie AUCUNE ligne.
select *
from {{ ref('age_par_commune') }}
where pop65p > pop