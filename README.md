# MuniRegles

MuniRegles est l'outil Muni de gouvernance documentaire de la suite Orchiviste.

## Mission

Fournir un module autonome qui valide, regroupe et inspecte les règles documentaires:

- plan de classification
- règles de renommage et de classement
- guide de renommage interne

## Positionnement dans la suite

- `Orchiviste` reste la façade UI et le cockpit de pilotage.
- `MuniRegles` porte la logique métier de gouvernance documentaire.
- Les autres outils Muni consomment les artefacts canoniques produits par MuniRegles.

## CLI canonique V1

```bash
muni-regles-cli run --request /path/request.json --result /path/result.json
```

Actions supportées en V1:

- `validate`
- `bundle`
- `inspect`

## Version

Version initiale cible: `0.1.0`.

## Licence

Projet publié sous licence GPLv3. Voir [LICENSE](LICENSE).
