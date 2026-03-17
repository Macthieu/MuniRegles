# Contributing

Merci de contribuer à MuniRegles.

## Pré-requis

- Swift 6.x
- macOS 14+

## Règles de contribution

- Respecter SemVer.
- Préserver la compatibilité du contrat canonique OrchivisteKit.
- Éviter les changements destructifs par défaut.
- Ajouter ou ajuster les tests pour tout changement de comportement.

## Vérifications minimales avant commit

```bash
swift package resolve
swift build
swift test
./scripts/smoke_regles_v1.sh
```

## Sécurité

Pour les vulnérabilités, voir [SECURITY.md](SECURITY.md).
