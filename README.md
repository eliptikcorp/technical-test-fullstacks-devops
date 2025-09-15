# Projet de Test Technique DevOps

Ce projet met en place une chaîne CI/CD complète pour une application Node.js, incluant la dockerisation, l'intégration continue, un déploiement simulé et une stack d'observabilité entièrement automatisée.

## Démarrage pour le Développement Local

1.  **Pré-requis** : Docker et Docker Compose doivent être installés sur votre machine.
2.  **Configuration** :
    - Copiez le fichier d'exemple `env.example` et renommez-le en `.env`.(assurez-vous d'être dans le répertoire devops/starter).
    - Remplissez les variables d'environnement dans `.env` avec les valeurs pour le développement (par exemple, `POSTGRES_PASSWORD=password`).
3.  **Lancement** : Exécutez la commande suivante à la racine du projet : (toujours dans le répertoire devops/starter).
    ```bash
    docker-compose up --build -d
    ```
4.  **Accès aux services** :
    - **API (via Nginx)** : [http://localhost:8080/ping](http://localhost:8080/ping)
    - **Grafana** : [http://localhost:4000](http://localhost:4000) (login: `admin`/`admin`)
    - **Prometheus** : [http://localhost:9090](http://localhost:9090)

---

## Chaîne CI/CD (GitHub Actions)

Le projet intègre un workflow d'intégration et de déploiement continus (`.github/workflows/ci.yml`) qui se déclenche à chaque Pull Request vers les branches `main` ou `develop`.

### Étapes du Pipeline

1.  **Lint & Test** : Le code est vérifié avec ESLint et les tests unitaires sont exécutés.
2.  **Build Docker Images** : Si les tests passent, les images Docker pour l'API et Nginx sont construites et poussées vers le GitHub Container Registry (ghcr.io).
3.  **Vulnerability Scan** : L'image de l'API est scannée avec Trivy pour détecter les vulnérabilités critiques ou hautes.
4.  **Simulate Deployment** : Le déploiement simulé est exécuté via le script `deploy_local.sh`.

### Configuration des Secrets pour le Déploiement

Pour que le pipeline puisse se déployer, vous devez configurer les secrets suivants dans les paramètres de votre dépôt GitHub (`Settings > Secrets and variables > Actions`) :

- `DATABASE_URL`: La chaîne de connexion complète (ex: `postgres://user:prod_password@db:5432/devopsdb`)
- `PORT`: Le port de l'API (ex: `3000`)
- `POSTGRES_USER`: L'utilisateur de la base de données de production.
- `POSTGRES_PASSWORD`: Le mot de passe de la base de données de production.
- `POSTGRES_DB`: Le nom de la base de données de production.

Le workflow utilise ces secrets pour générer un fichier `.env.prod` au moment du déploiement, garantissant qu'aucun secret n'est stocké en clair dans le code.

---

## Déploiement Simulé

La stratégie de déploiement imite les bonnes pratiques de production en utilisant des releases immuables et des bascules atomiques.

- **Script de Déploiement (`scripts/deploy_local.sh`)** :

  1.  Crée un répertoire de release unique (ex: `deploy/releases/20230915123000/`).
  2.  Génère un `manifest.json` avec les informations du build (commit SHA, date).
  3.  Démarre les conteneurs avec le `docker-compose.yml` de production.
  4.  Met à jour un lien symbolique `deploy/current` pour pointer vers la nouvelle release de manière instantanée.

- **Script de Rollback (`scripts/rollback.sh`)** :

  1.  Identifie la version précédente.
  2.  Met à jour le lien symbolique `deploy/current` pour pointer vers cette ancienne version.
  3.  Redémarre les services Docker avec la configuration de la version précédente.

---

## Observabilité (Prometheus & Grafana)

La stack d'observabilité est **entièrement automatisée** grâce au provisioning.

### Provisioning Automatique

Au premier `docker-compose up`, Grafana va automatiquement :

1.  **Configurer Prometheus comme source de données** (via `grafana/provisioning/datasources/datasource.yml`).
2.  **Importer un dashboard pré-configuré** pour Node.js (via `grafana/provisioning/dashboards/nodejs.json`).

**Aucune configuration manuelle n'est requise.** Vous pouvez directement accéder au dashboard sur [http://localhost:4000](http://localhost:4000).

### Alerting Automatique

Les règles d'alerte critiques sont définies en tant que code dans `prometheus/alert.rules.yml` et chargées automatiquement par Prometheus au démarrage.

### Playbook de Réaction (Procédure en cas d'alerte)

1.  **Alerte `ApiDown` reçue :**

    - **Diagnostic** :
      1.  Vérifier les logs du conteneur `devops-api-prod` : `docker logs devops-api-prod`.
      2.  Vérifier l'état des conteneurs : `docker-compose -f deploy/docker-compose.yml ps`.
    - **Résolution immédiate** :
      1.  Exécuter le script de **rollback** : `./scripts/rollback.sh`.
      2.  Notifier l'équipe de développement avec les logs de l'erreur.
    - **Post-mortem** : Analyser la cause racine (ex: fuite mémoire, crash de l'application) et créer un ticket pour un correctif.

2.  **Alerte `HighRequestLatency` reçue :**

    - **Diagnostic** :
      1.  Inspecter le dashboard Grafana pour corréler la hausse de latence avec d'autres métriques (CPU, mémoire).
      2.  Analyser les logs de l'API pour identifier des messages d'erreur spécifiques.
    - **Résolution** :
      1.  Si l'incident est lié à la dernière release, déclencher le **rollback**.
