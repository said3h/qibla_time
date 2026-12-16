# Duas : traductions francaises, lot 2

## Portee

Seuls les champs translations.fr.title et translations.fr.translation
de cinq entrees sont modifies. Traductions propres du sens arabe fourni
dans le dataset, non officielles et non certifiees. Une relecture
linguistique et religieuse independante reste recommandee.

| ID | Titre | Reference conservee |
| --- | --- | --- |
| hisn_after_prayer_27 | Invocation d'ouverture pour la purification | Hisn al-Muslim 27 |
| hisn_after_prayer_28 | Louange à l'ouverture de la prière | Hisn al-Muslim 28 |
| hisn_stress_120 | Face à l'inquiétude et à la tristesse | Hisn al-Muslim 120 |
| hisn_stress_122 | Dans la détresse | Hisn al-Muslim 122 |
| hisn_stress_125 | Allah est mon Seigneur | Hisn al-Muslim 125 |

## Controle du sens et limites

- 27 : eloignement, purification du vetement, neige/eau/grele conserves.
- 28 : glorification, louange, Nom, majeste et unicite conserves.
- 120 : la traduction francaise suit le texte arabe complet. L'anglais
  et l'espagnol existants omettent les quatre propositions relatives aux
  Noms (nomme par Lui, revele dans le Livre, enseigne a une creature,
  reserve dans la connaissance de l'invisible). Ne pas recopier cette
  omission. Ces autres langues restent inchangees dans ce lot et doivent
  etre completees dans une revision separee.
- 122 : trois affirmations d'unicite et leurs attributs conserves.
- 125 : repetition initiale du Nom et absence d'association conservees.

Les categories after_prayer des entrees 27/28 ne correspondent pas a leur
contexte d'ouverture indique par les textes/titres existants. Elles restent
inchangees pour ne pas melanger traduction et revision des categories.
References conservees, pas reauditees ici. Aucune note dans le texte visible.
Arabe, transliteration, compteurs, IDs, tags et autres langues inchanges.

## Validation

Tests existants etendus aux cinq entrees : corps/titres complets, reference,
compteur, arabe, resolution par le service en fr-FR. Verification du patch
limitant les modifications aux deux champs autorises dans ces entrees.
Tests Support, audit Node, analyzer, JSON et diff --check. Pas de test
manuel sur appareil ni de certification religieuse par les tests.

Total : 200 Duas. Corps francais copies de l'anglais : 70 -> 65.
Aucun commit/push.
