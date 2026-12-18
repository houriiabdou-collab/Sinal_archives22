# SINAL ARCHIVES

Application Android hors ligne de gestion des archives (Flutter + SQLite).
Francais / Arabe. Code PIN protege par PBKDF2.

- lib/db : base SQLite et migrations
- lib/security : hachage du PIN
- lib/screens : ecrans
- lib/l10n : textes AR/FR

## Développement

Le développement actif se trouve sur `feature/sinal-archives-development`.
Une branche `backup/main-before-sinal-development-20261218` conserve l'état initial.

Modules disponibles :
boîtes, dossiers, inventaire, documents, services, mouvements,
propositions d'élimination, sauvegarde/restauration JSON et export CSV.
