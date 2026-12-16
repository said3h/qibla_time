# Duas : traductions francaises, lot 3

## Perimetre

Traductions propres du sens arabe deja present dans le dataset, comparees
aux textes anglais et espagnols. Ce ne sont pas des traductions officielles
certifiees : une relecture linguistique et religieuse reste recommandee.

| ID | Titre francais | Reference conservee |
| --- | --- | --- |
| hisn_protection_126 | Face à des personnes hostiles | Hisn al-Muslim 126 |
| hisn_stress_193 | En cas de colère | Hisn al-Muslim 193 |
| hisn_social_194 | En voyant une personne éprouvée | Hisn al-Muslim 194 |
| hisn_gathering_195 | Demander pardon lors d'une assemblée | Hisn al-Muslim 195 |
| hisn_social_197 | Répondre à une invocation de pardon | Hisn al-Muslim 197 |

Seuls translations.fr.title et translations.fr.translation changent.
Arabe, transliteration, sources, references, compteurs, categories, tags,
IDs et autres langues sont conserves. Aucune note editoriale ni consigne
de recitation n'est ajoutee au contenu visible. References et compteurs
ne sont pas reaudites dans ce lot limite a la traduction.

## Controle du sens

- 126 : pluriel nous, demande de protection face a eux et contre leur mal.
- 193 : refuge en Allah contre Satan, sans ajouter d'instruction.
- 194 : preservation face a l'epreuve et faveur par rapport a beaucoup
  de creatures, sans remplacer beaucoup par toutes.
- 195 : pardon, acceptation du repentir et les deux attributs finaux.
- 197 : reponse breve, sans incorporer le contexte du titre au texte recite.

## Validation

Tests du modele et du service fr-FR etendus a ces cinq entrees. Verification
du patch avant/apres sur les cinq objets : seuls les deux champs francais
autorises different. Tests Support, audit Node, analyzer, JSON et diff --check.
Pas de test manuel sur appareil. Les tests ne certifient pas l'authenticite.

Total : 200 Duas. Corps francais copies de l'anglais : 65 -> 60.
Quinze entrees francaises traduites sur les trois lots. Aucun commit/push.
