---
name: ak-onboard
description: Recueille tes préférences (code, commits, relecture, façon de travailler) et les note dans ton dossier de mémoire.
---
<!-- agent-kit -->

Le dossier est celui de la section « Mémoire » de tes consignes. Sans cette section, dis d'ajouter `memory: <dossier>` à `~/.config/agent-kit/config.yaml` (Windows : `%APPDATA%\agent-kit\config.yaml`), puis de lancer `agent-kit update` (`agent-kit setup` si le dossier n'existe pas), et arrête-toi.

## Regarder
- Lis `index.md`, puis les seuls fichiers utiles. Respecte l'organisation existante ; crée un fichier seulement si aucun ne convient.
- Dans le dépôt, regarde `git log --oneline -30` et les configs de linter pour proposer des réponses.

## Questions
- Seulement ce qui manque : code, commits, relecture, façon de travailler.
- Une seule question à la fois ; attends la réponse.
- Une règle propre à ce dépôt va dans son `AGENTS.md`, pas en mémoire.

## Écrire
- Après chaque thème, montre les lignes et leur fichier. N'écris rien sans accord.
- Suis `protocols/record.md` s'il existe ; sinon, une règle par ligne, sans doublon ni secret.
- Termine en disant ce qui a été écrit et où.
