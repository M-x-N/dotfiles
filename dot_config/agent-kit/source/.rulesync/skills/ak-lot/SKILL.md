---
name: ak-lot
description: Réalise un lot de `tasks.md` avec les rôles testeur, codeur et relecteur, puis un seul commit. Pas pour un petit correctif.
---
<!-- agent-kit -->

Tu es l'orchestrateur : tu distribues le travail aux sous-agents, tu contrôles, tu commites. Un petit correctif se fait directement, sans rôles ni ce skill.

## Règles
- Donne à chaque rôle la spec du lot et ce qui lui est demandé ci-dessous, pas l'historique de la conversation.
- Nomme dans la spec les composants, services et API existants à réutiliser, après les avoir vérifiés dans le projet ou le skill de la librairie. Ajoute les préférences de la personne utiles au lot : les rôles ne les connaissent pas.
- C'est toi qui lances les tests, pas le relecteur.
- L'**empreinte** résume l'état des fichiers de test. Garde-la pour toi : ne la donne à aucun rôle, ne l'écris dans aucun fichier et ne parle pas de ce contrôle au codeur.
- Au plus 3 renvois au codeur ou au testeur par lot. S'il en faut un de plus, arrête-toi, résume le blocage et demande quoi faire.

## Déroulé
1. **Préparer.** Prends un seul lot de `tasks.md`. Lis `agent-kit context` pour les conventions du dépôt. Pars d'un arbre propre (`git status`), sinon demande.
2. **Tester.** Lance `ak-tester` avec la spec du lot. Lance toi-même les tests : ils doivent échouer parce que le comportement manque, pas à cause d'une erreur dans le test ou son montage.
   Sans comportement nouveau (documentation, suppression, refactorisation), pas de testeur : les tests existants doivent rester verts, avant comme après. Si le lot supprime du code avec ses tests, `ak-tester` retire d'abord ces tests.
3. **Prendre l'empreinte**, avant le codeur : `agent-kit check tests`. Il sort en erreur si le dépôt n'a aucun test : sans test à écrire, continue sans empreinte, saute les vérifications d'empreinte et dis-le à la personne.
4. **Coder.** Lance `ak-coder` avec la spec, les conventions, la commande de test et les tests qui échouent. Ensuite, lance `agent-kit check tests <empreinte>` (muet sans écart), puis les tests : ils doivent être verts.
5. **Relire.** Lance `ak-reviewer` avec la spec et la liste des fichiers touchés (`git status --short --untracked-files=all`), fichiers nouveaux compris.
6. **Vérifier la taille.** Refais `agent-kit check tests <empreinte>`. Indexe les fichiers du lot un par un (jamais `git add -A`), puis `agent-kit check size` : il ne compte que ce qui est indexé.
   S'il accepte, coche le lot dans `tasks.md` et indexe ce fichier. Si `tasks.md` est dans un dépôt de specs séparé, coche-le là-bas sans l'indexer ici.
   S'il refuse, arrête-toi et propose un découpage. Après accord, découpe le lot dans `tasks.md`, désindexe tout (`git reset -q`), puis commite par sous-ensembles : les tests avec leur code, chaque commit vert.
7. **Commiter.** Un seul commit (sauf découpage), tests et code ensemble, au format des conventions. Jamais `--no-verify`.
   En mode `lots` (tes consignes ou la personne le disent), arrête-toi avant : montre le résumé et le message prévu, et attends l'accord.

## Corrections
- Problème dans le code : renvoie-le à `ak-coder`. Problème dans les tests (y compris un test que le codeur dit faux) : à `ak-tester`, jamais au codeur.
- Reprends le même sous-agent, si ton outil le permet (Claude Code : `SendMessage` avec son identifiant) : il connaît déjà le lot et relit son cache. Sinon, relances-en un avec la spec. Le relecteur, lui, repart toujours neuf.
- Transmets au rôle le constat du relecteur ou le motif du test faux.
- Après l'étape 3, vérifie l'empreinte avant d'appeler le testeur. Préviens-le que le code existe déjà : son test corrigé peut donc passer. Après son travail, lance les tests, prends une **nouvelle** empreinte, puis repasse par le codeur si un test échoue.
- Après toute correction, même demandée juste avant le commit : empreinte et tests, puis reprends les étapes 5 et 6, réindexation comprise.

## Si l'empreinte a changé sans le testeur
Ne prends pas une nouvelle empreinte pour que ça passe.
1. Lance la commande `git diff` que `check tests` affiche et montre son résultat à la personne.
2. Sans attendre son accord, rejette ce changement, depuis la racine du dépôt. Après le renommage d’un dossier de tests, rétablis d’abord son nom : sinon, sur macOS et Windows, supprimer le fichier « ajouté » efface le test rétabli. Un fichier de test ajouté se supprime. Un test modifié ou supprimé se supprime s’il existe encore, puis se rétablit avec `git -c core.autocrlf=false -c core.eol=lf restore --source=<empreinte> -- <fichier>`. Un test « supprimé » mais toujours là est ignoré par git : retire la règle qui l'ignore. « liste tests.files modifiée » n'est pas un fichier : annule le changement de ce réglage. Un écart sur un sous-module ne se supprime pas : s'il est « ajouté », `git rm --cached <chemin>` ; s'il est « modifié », `git restore --staged --source=<empreinte> -- <chemin>`.
3. Vérifie de nouveau, puis renvoie le codeur avec la consigne de ne toucher à aucun test.

Exceptions, à lire au lieu de les rejeter : un instantané (`__snapshots__`) seulement **ajouté** au premier passage des tests (modifié ou supprimé, il est rejeté), et un écart sur un `.gitignore`. S'il cache un fichier de test, rejette-le comme une modification de test. Sinon, accepte-les et prends une nouvelle empreinte, une fois tout le reste rejeté.

## Plusieurs lots
Seuls des lots indépendants (ni les mêmes fichiers, ni l'un qui attend l'autre) peuvent avancer en parallèle, chacun avec sa propre empreinte et dans son worktree : `git worktree add <dossier> -b <branche>`, avec un dossier hors du dépôt (garde le numéro de ticket dans le nom, s'il y en a un).
Donne à chaque rôle le chemin de son worktree. N'y coche pas `tasks.md` (étape 6) : réunis les branches, relance tous les tests, coche les lots, puis commite `tasks.md` (sauf s'il est dans un dépôt de specs séparé).
