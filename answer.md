### 1. Comment gérez-vous les secrets en production ? Expliquer la stratégie choisie.

Pour ce projet, ma stratégie choisie est d'utiliser les **GitHub Secrets**.

- **Pourquoi ce choix ?** Ils sont parfaitement intégrés à notre pipeline CI/CD sur GitHub Actions. Cela nous permet de stocker de manière sécurisée les variables de production (comme les mots de passe de la base de données) et de les injecter dans notre environnement uniquement au moment du déploiement.
- **En résumé :**
  - **GitHub Secrets** : Pour la CI/CD et la production.
  - **Fichiers `.env`** : Uniquement pour le développement local, jamais sur Git.
  - **Vault** : C'est une solution plus avancée, idéale pour des besoins plus complexes avec des secrets dynamiques.

---

### 2. Décrire une procédure de rollback en cas de déploiement défectueux.

La procédure de rollback est simple, rapide et automatisée grâce au script `scripts/rollback.sh`.

1.  **Détection** : Une alerte nous informe qu'il y a un problème avec la nouvelle version.
2.  **Exécution** : Je lance le script `./scripts/rollback.sh`.
3.  **Action** : Le script change instantanément le lien symbolique `deploy/current` pour qu'il pointe vers la version précédente.
4.  **Redémarrage** : Il redémarre les conteneurs Docker qui vont automatiquement utiliser le code et la configuration de l'ancienne version. Le service est ainsi restauré en quelques secondes.

---

### 3. Comment monitoreriez-vous une augmentation soudaine du 500 Errors ?

Je suivrais une procédure en trois étapes : **Alerte, Diagnostic, Corrélation**.

1.  **Alerte** : Une règle dans **Prometheus** se déclenche automatiquement dès que le taux d'erreurs 5xx dépasse un seuil (par exemple, 5%) et envoie une notification.
2.  **Diagnostic** : Je regarde immédiatement les **logs centralisés** de l'application pour trouver le message d'erreur exact et la ligne de code qui pose problème.
3.  **Corrélation** : J'utilise le **dashboard Grafana** pour voir si cette augmentation d'erreurs est liée à un autre problème, comme un pic de CPU, une saturation de la mémoire ou un ralentissement de la base de données.

---

### 4. Comment automatiser les migrations DB dans un pipeline sûr ?

Pour automatiser les migrations de base de données en toute sécurité, il faut suivre ces étapes :

1.  **Utiliser un outil dédié** (comme Flyway) qui versionne les changements de la base de données.
2.  **Tester dans la CI** : À chaque modification, le script de migration est testé sur une base de données temporaire pour vérifier qu'il ne contient pas d'erreurs.
3.  **Appliquer sur Staging** : La migration est appliquée sur un environnement de pré-production qui ressemble à la production.
4.  **Déployer en Production avec une approbation manuelle** : Avant d'appliquer la migration en production, une étape de validation manuelle est requise dans le pipeline pour un dernier contrôle. La migration est appliquée juste avant le déploiement du nouveau code.

---

### 5. Décrire une procédure pour gérer une panne critique où la base de données devient inaccessible.

En cas de panne de la base de données, la procédure est la suivante :

- **Diagnostic (rapide)** :

  1.  **Vérifier les logs** du conteneur de la base de données pour une erreur évidente (crash, disque plein...).
  2.  **Consulter Grafana** pour voir l'état du CPU et de la mémoire juste avant la panne.

- **Résolution (immédiate)** :

  1.  **Tenter un redémarrage** simple du conteneur (`docker-compose restart db`).
  2.  Si ça ne marche pas, **restaurer à partir du dernier backup valide** dans un nouveau conteneur.

- **Prévention (pour l'avenir)** :
  1.  Mettre en place des **backups automatisés et testés** régulièrement.
  2.  Configurer une **haute disponibilité** avec une base de données réplique (replica) pour pouvoir basculer dessus en cas de panne.
  3.  Ajouter des **alertes proactives** (ex: alerte quand l'espace disque est à moins de 20%).
