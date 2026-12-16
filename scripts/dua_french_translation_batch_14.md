# Duas : traductions francaises, lot 14

Traductions propres du sens arabe existant, non officielles et non certifiees.
Relecture linguistique et religieuse independante recommandee.

| ID | Titre francais | Reference conservee | Count |
| --- | --- | --- | ---: |
| hisn_morning_evening_79 | Invocation du matin et du soir | Hisn al-Muslim 78 | 1 |
| hisn_morning_evening_80 | Demander pardon matin et soir | Hisn al-Muslim 79 | 1 |
| hisn_morning_evening_81 | Attester l'unicité d'Allah au matin | Hisn al-Muslim 80 | 4 |
| hisn_morning_evening_82 | Remercier Allah pour les bienfaits du matin | Hisn al-Muslim 81 | 1 |
| hisn_morning_evening_83 | Demander la santé et la protection matin et soir | Hisn al-Muslim 82 | 3 |

Seuls translations.fr.title et translations.fr.translation changent.
Arabe, transliteration, autres langues, sources, references, compteurs,
categories, tags et IDs restent intacts. Aucun commentaire dans les corps.

## Controle du sens

- 79 : deux paragraphes comme dans l'arabe ; matin/soir puis soir/matin.
  Resurrection dans la premiere conclusion, retour dans la seconde.
  Ce sont des variantes, pas une instruction de reciter les deux ensemble.
  L'absence d'une UI de selection de variante reste le point deja documente.
- 80 : seigneurie, creation, pacte/promesse, refuge, bienfaits, peche, pardon.
- 81 : matin, quatre groupes de temoins, unicite et messager conserves.
  Le titre ne promet pas une variante du soir absente du texte actuel.
- 82 : matin, bienfaits envers soi ou une creature, origine divine exclusive,
  louange et gratitude conserves.
- 83 : corps, ouie, vue, unicite, mecreance/pauvrete, tombe, unicite.

References et compteurs conserves sans nouvel audit des sources. Pas de
modification de logique Flutter. Tests de compteurs explicites regroupes
dans une table locale au test, sans changer les valeurs du dataset.

## Validation

Tests modele fr et service fr-FR etendus. Controle avant/apres des cinq
objets excluant seulement les deux champs fr. Tests Support et audit Node,
analyzer, JSON et diff --check. Pas de test visuel ni de certification.

Total : 200 Duas. Corps francais copies de l'anglais : 10 -> 5.
Soixante-dix entrees traduites sur quatorze lots. Aucun commit/push.
