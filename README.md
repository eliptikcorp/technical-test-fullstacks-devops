# Projet de Test Technique DevOps

Ce projet met en place une chaîne CI/CD complète pour une application Node.js, incluant la dockerisation, l'intégration continue, un déploiement simulé et une stack d'observabilité.

## Démarrage Local

1.  **Pré-requis** : Docker et Docker Compose doivent être installés.
2.  **Configuration** : Copiez `env.example` vers `.env` et remplissez les variables d'environnement.
3.  **Lancement** : Exécutez la commande suivante à la racine du projet :
    ```bash
    docker-compose up --build -d
    ```
4.  **Accès aux services** :
    - **API (via Nginx)** : [http://localhost:8080](http://localhost:8080)
    - **Grafana** : [http://localhost:4000](http://localhost:4000) (login: `admin`/`admin`)
    - **Prometheus** : [http://localhost:9090](http://localhost:9090)

---

## Section Observabilité

Notre stack d'observabilité est composée de **Prometheus** pour la collecte de métriques et de **Grafana** pour la visualisation et l'alerting.

### Configuration du Dashboard Grafana

Pour visualiser l'état de notre application, suivez ces étapes pour créer un dashboard minimal :

1.  **Accédez à Grafana** sur [http://localhost:4000](http://localhost:4000).
2.  **Ajoutez la source de données Prometheus** :

    - Allez dans `Configuration (roue crantée) > Data Sources > Add data source`.
    - Choisissez **Prometheus**.
    - Dans le champ URL, entrez `http://prometheus:9090`.
    - Cliquez sur `Save & Test`.

3.  **Créez un nouveau Dashboard** :

    - Allez dans `Dashboards > New > New Dashboard > Add a new panel`.
    - Voici quelques requêtes PromQL (Prometheus Query Language) utiles pour surveiller l'application :

      - **CPU Usage (Container)** :
        `rate(container_cpu_usage_seconds_total{container_label_com_docker_compose_service="api"}[1m]) * 100`

      - **Memory Usage (Container)** :
        `container_memory_usage_bytes{container_label_com_docker_compose_service="api"}`

      - **API Uptime** :
        `up{job="api-metrics"}` (affiche 1 si l'instance est UP, 0 si DOWN).

      - **Taux de requêtes HTTP (par seconde)** :
        `rate(http_requests_total[5m])` _(Nécessiterait d'instrumenter le code de l'API avec un compteur custom, mais `prom-client` le fait implicitement pour certaines métriques)_.

### Règles d'Alerte Critiques

Les alertes seraient configurées dans Prometheus (via des fichiers de règles) ou directement dans Grafana. Voici les règles essentielles à mettre en place :

- **`ApiDown`**

  - **Condition** : `up{job="api-metrics"} == 0`
  - **Description** : L'API ne répond plus au scraping de Prometheus. C'est une alerte de haute criticité.

- **`HighErrorRate`**

  - **Condition** : `(sum(rate(http_requests_total{status_code=~"5.."}[5m])) / sum(rate(http_requests_total[5m]))) > 0.05`
  - **Description** : Plus de 5% des requêtes sur les 5 dernières minutes résultent en une erreur 5xx.

- **`HighRequestLatency`**
  - **Condition** : `histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket[5m])) by (le)) > 0.5`
  - **Description** : Le 95ème percentile du temps de réponse des requêtes dépasse 500ms.

### Playbook de Réaction (Procédure en cas d'alerte)

1.  **Alerte `ApiDown` reçue :**

    - **Diagnostic** :
      1.  Vérifier les logs du conteneur `devops-api-prod` : `docker logs devops-api-prod`.
      2.  Vérifier l'état des conteneurs : `docker-compose -f deploy/docker-compose.yml ps`.
    - **Résolution immédiate** :
      1.  Exécuter le script de **rollback** : `./scripts/rollback.sh`.
      2.  Notifier l'équipe de développement avec les logs de l'erreur.
    - **Post-mortem** : Analyser la cause racine (ex: fuite mémoire, crash de l'application) et créer un ticket pour un correctif.

2.  **Alerte `HighErrorRate` ou `HighRequestLatency` reçue :**
    - **Diagnostic** :
      1.  Inspecter les dashboards Grafana pour corréler la hausse d'erreurs/latence avec d'autres métriques (CPU, mémoire).
      2.  Analyser les logs de l'API pour identifier des messages d'erreur spécifiques.
    - **Résolution** :
      1.  Si l'incident est lié à la dernière release, déclencher le **rollback** : `./scripts/rollback.sh`.
      2.  Si c'est un problème de charge, envisager un scaling horizontal (non applicable dans ce setup, mais c'est la procédure standard).
