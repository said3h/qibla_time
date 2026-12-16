# Duas : premier lot de traductions francaises

## Perimetre

Traductions propres du sens des textes arabes presents dans le dataset,
comparees aux traductions anglaises et espagnoles existantes. Elles ne sont
pas des traductions officielles certifiees : relecture linguistique et
religieuse independante recommandee avant publication.

| ID | Titre francais | Reference conservee |
| --- | --- | --- |
| hisn_waking_up_2 | Dhikr au réveil | Hisn al-Muslim 2 |
| hisn_clothing_5 | En mettant un vêtement | Hisn al-Muslim 5 |
| hisn_clothing_6 | En mettant un vêtement neuf | Hisn al-Muslim 6 |
| hisn_home_16 | En sortant de chez soi | Hisn al-Muslim 16 |
| hisn_home_17 | Protection en sortant de chez soi | Hisn al-Muslim 17 |

Seuls translations.fr.title et translations.fr.translation changent.
Arabe, transliteration, references, compteurs, categories, tags, autres
langues et IDs restent intacts. Aucune instruction ni note editoriale
n'est ajoutee dans le contenu visible. Les references sont conservees,
pas reauditees dans ce lot de traduction.

## Controle du sens

- Reveil : unicite, souverainete, louange, puissance, dhikr et demande
  finale de pardon conserves, y compris les deux attributs finaux.
- Vetements : don sans force propre ; bien et mal du vetement et de sa
  destination conserves dans la seconde invocation.
- Sortie : confiance en Allah puis quatre couples actif/passif de la
  demande de protection conserves.

## Validation

Tests de resolution du modele en fr et du service en fr-FR (qui normalise
le code regional avant de consulter le modele), preservation des metadonnees
et du texte arabe, absence de substitution par l'anglais. Le controle du
patch compare les cinq entrees avant/apres en excluant uniquement les deux
champs francais autorises. Aucun test ne certifie la qualite religieuse.
Pas de test manuel sur appareil dans ce lot.

Total inchange : 200 Duas. Corps francais identiques a l'anglais : 75 -> 70.
Les autres langues attendent leurs lots respectifs. Aucun commit/push.
