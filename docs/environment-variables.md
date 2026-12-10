# Environment variables controlling the performance test
A regular test uses `SCENARIO`, `USERS`, `DURATION`, and the population counts. A scalability run (`make test-scalability`) overwrites users, spawn rate, catalog size, replicas, resources, workers, and the RHDH image from the `SCALE_*` lists.

## Regular load test

| Variable | Default | Description |
| --- | --- | --- |
| `SCENARIO` | `mvp` | Locust scenario file `scenarios/<SCENARIO>.py`. Known scenarios: `mvp`, `mvp-1dot1`, `search-catalog`, `list-catalog`, `baseline-test`, `complex-rbac`, `orchestrator`, `mem-leak`, `ui-baseline`, `ui-browser-metrics`. Scalability uses `search-catalog` if this is unset. |
| `BASE_HOST` | *(empty)* | Locust `--host` (RHDH base URL). Empty means the route in `RHDH_NAMESPACE` is detected automatically. |
| `USERS` | `100` | Peak concurrent Locust users (`--users`). If this is not greater than `WORKERS`, the worker count is reduced to `USERS`. Scalability overwrites this from `SCALE_ACTIVE_USERS_SPAWN_RATES` or `SCALE_COMBINED`. |
| `WORKERS` | `5` | Number of Locust worker pods. Scalability overwrites this from `SCALE_WORKERS` (default `5` there as well). |
| `DURATION` | `1m` | Locust `--run-time` (`300s`, `20m`, `3h`, `1h30m`, and so on). Scalability uses `5m` if this is unset. |
| `SPAWN_RATE` | `20` | Locust `--spawn-rate` (users started per second). Scalability overwrites this from the scale matrix. |
| `WAIT_FOR_SEARCH_INDEX` | `true` | Scalability only. When `true`, each iteration waits until `/api/search/query` returns a non-empty catalog result (1 hour timeout). The commented example in `test.env` is `false`. |

## Catalog and identity population

| Variable | Default | Description |
| --- | --- | --- |
| `PRE_LOAD_DB` | `true` | Create Keycloak or LDAP users and groups and register catalog locations during install. |
| `BACKSTAGE_USER_COUNT` | `1` | Number of test users. `ci-scripts/setup.sh` uses `1000` if unset. |
| `GROUP_COUNT` | `1` | Number of test groups. `ci-scripts/setup.sh` uses `250` if unset. |
| `API_COUNT` | `1` | Number of API catalog entities. `ci-scripts/setup.sh` uses `1000` if unset. |
| `COMPONENT_COUNT` | `1` | Number of Component catalog entities. `ci-scripts/setup.sh` uses `1000` if unset. |
| `KEYCLOAK_USER_PASS` | `changeme` | Password assigned to every generated test user. |
| `AUTH_PROVIDER` | `keycloak` | `keycloak` installs oauth2-proxy in front of RHDH. Any other value enables guest auth. `deploy.sh` run on its own, without Make, treats an unset value as guest auth. |
| `POPULATION_CONCURRENCY` | `10` | How many user, group, and entity creation jobs run in parallel. |
| `COMPONENT_SHARD_SIZE` | `500` | How many components or APIs go into one catalog file before the next shard is started. |

## Dynamic plugins

| Variable | Default | Description |
| --- | --- | --- |
| `DYNAMIC_PLUGIN_BS_VERSION` | `1.54` | Backstage version segment in the synthetic plugin image tag (`bs_<version>_page-N` and `bs_<version>_catalog-tab-N` on `quay.io/backstage-performance/rhdh-loadtest-plugins`). |
| `PAGE_N_COUNT` | `0` | How many extra "page N" dynamic plugins to install. `0` installs none. Also passed to Locust as `--page-n-count` when greater than 0. |
| `CATALOG_TAB_N_COUNT` | `0` | How many extra catalog-tab dynamic plugins to install. `0` installs none. Also passed to Locust as `--catalog-tab-n-count` when greater than 0. |

## Install method, Helm, and images

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_BASE_VERSION` | `2.1` | RHDH release line used to choose the Helm chart tag, the OLM index image, the orchestrator-infra chart tag, and the must-gather image. |
| `RHDH_NAMESPACE` | `rhdh-performance` | Namespace where RHDH, its database, and Keycloak are installed. The `rhdh-performance-helm` / `rhdh-performance-olm` lines in `test.env` are examples, not the fallback. |
| `RHDH_IMAGE_REGISTRY` | *(empty)* | Registry for an override of the RHDH hub image. All three image parts must be set to override; empty keeps the chart or operator image. |
| `RHDH_IMAGE_REPO` | *(empty)* | Repository for the RHDH hub image override (for example `rhdh/rhdh-hub-rhel10`). |
| `RHDH_IMAGE_TAG` | *(empty)* | Tag for the RHDH hub image override. |
| `RHDH_CATALOG_INDEX_IMAGE_REGISTRY` | *(empty)* | Registry for an override of the dynamic-plugin catalog index image. Applied only when at least one of the three catalog-index parts is set. |
| `RHDH_CATALOG_INDEX_IMAGE_REPO` | *(empty)* | Repository for the catalog index image override. |
| `RHDH_CATALOG_INDEX_IMAGE_TAG` | *(empty)* | Tag for the catalog index image override. |
| `RHDH_INSTALL_METHOD` | `helm` | `helm` or `olm`. |

## Helm install method

Used when `RHDH_INSTALL_METHOD=helm` (default).

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_HELM_REPO` | `oci://quay.io/rhdh/chart` | OCI Helm repository for the RHDH chart. |
| `RHDH_HELM_CHART` | `redhat-developer-hub` | Helm chart name. The scalability script's own fallback, if this is still unset when it starts, is `developer-hub`. |
| `RHDH_HELM_CHART_VERSION` | *(empty)* | Chart tag. Empty selects the newest tag on the chart repo that matches `RHDH_BASE_VERSION`. |
| `RHDH_HELM_RELEASE_NAME` | `rhdh` | Helm release name. The RHDH deployment is `<release>-developer-hub`. |

## OLM install method

Used when `RHDH_INSTALL_METHOD=olm`.

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_OPERATOR_NAMESPACE` | `rhdh-operator` | Namespace for the RHDH operator subscription. |
| `RHDH_OLM_INDEX_IMAGE` | *(empty)* | Index image for the catalog source. Empty becomes `quay.io/rhdh/iib:<RHDH_BASE_VERSION>-v<OpenShift version>-x86_64`. |
| `RHDH_OLM_CHANNEL` | `fast` | Operator subscription channel. |
| `RHDH_OLM_OPERATOR_PACKAGE` | `rhdh` | Operator package name in the catalog. The commented example in `test.env` is `rhdh-operator`. |
| `RHDH_OLM_OPERATOR_VERSION` | *(empty)* | Operator version (`startingCSV` `rhdh-operator.v<version>`). Empty installs the latest version in the channel and keeps install plans automatic. A set value switches the subscription to manual approval. |
| `RHDH_OLM_WATCH_EXT_CONF` | `true` | Operator env `WATCH_EXT_CONF_backstage`. |
| `RHDH_OLM_ENABLE_CACHE_LABEL_FILTER` | `true` | Operator env `ENABLE_CACHE_LABEL_FILTER`. |
| `RHDH_OLM_OPERATOR_RESOURCES_CPU_REQUESTS` | *(empty)* | CPU request on the operator subscription. Empty leaves the operator default. |
| `RHDH_OLM_OPERATOR_RESOURCES_CPU_LIMITS` | *(empty)* | CPU limit on the operator subscription. Empty leaves the operator default. |
| `RHDH_OLM_OPERATOR_RESOURCES_MEMORY_REQUESTS` | *(empty)* | Memory request on the operator subscription. Empty leaves the operator default. |
| `RHDH_OLM_OPERATOR_RESOURCES_MEMORY_LIMITS` | *(empty)* | Memory limit on the operator subscription. Empty leaves the operator default. |
| `RHDH_OLM_OPERATOR_RESOURCES_EPHEMERAL_STORAGE_REQUESTS` | *(empty)* | Ephemeral-storage request on the operator subscription. Empty leaves the operator default. |
| `RHDH_OLM_OPERATOR_RESOURCES_EPHEMERAL_STORAGE_LIMITS` | *(empty)* | Listed in `test.env`. The install scripts do not apply it. |

## Developer Sandbox

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_WORKLOADS_TEMPLATE_NAME` | `default` | Developer Sandbox only (`ci-scripts/dev-sandbox/run.sh`). Selects `rhdh-perf-workloads.<name>.template.yaml`. |
| `ENABLE_DEV_SANDBOX_CATALOG_PLUGIN` | `false` | Install the Developer Sandbox catalog plugin (OLM path also mounts the Kubernetes API token and a service account). |
| `COLLECT_HEAP_PROFILE` | `false` | Dump the operator heap profile from the controller `pprof` endpoint. |
| `RHDH_WORKLOADS_TEMPLATE` | `rhdh-perf-workloads.<RHDH_WORKLOADS_TEMPLATE_NAME>.template.yaml` | Developer Sandbox workload template path. Overrides `RHDH_WORKLOADS_TEMPLATE_NAME` when set. |

## RHDH deployment replicas and resources

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_DEPLOYMENT_REPLICAS` | `1` | RHDH pod replicas. Install starts at 1 replica, then scales up one replica at a time. More than one replica also adds pod affinity so replicas prefer the same node. |
| `RHDH_RESOURCES_CPU_REQUESTS` | *(empty)* | CPU request for the RHDH backend. Empty keeps the chart default. On OLM it is patched onto the `backstage-backend` container. |
| `RHDH_RESOURCES_CPU_LIMITS` | *(empty)* | CPU limit for the RHDH backend. Empty keeps the chart or operator default. |
| `RHDH_RESOURCES_MEMORY_REQUESTS` | *(empty)* | Memory request for the RHDH backend. Empty keeps the chart or operator default. |
| `RHDH_RESOURCES_MEMORY_LIMITS` | *(empty)* | Memory limit for the RHDH backend. Empty keeps the chart or operator default. |
| `RHDH_RESOURCES_EPHEMERAL_STORAGE_REQUESTS` | *(empty)* | Ephemeral-storage request for the RHDH pod. Applied on the Helm path only. |
| `RHDH_RESOURCES_EPHEMERAL_STORAGE_LIMITS` | *(empty)* | Ephemeral-storage limit for the RHDH pod. Applied on the Helm path only. |
| `RHDH_NODEJS_MAX_HEAP_SIZE` | *(empty)* | Node.js `--max-old-space-size` in megabytes (`NODE_OPTIONS`). Empty does not set `NODE_OPTIONS`. |
| `RHDH_KEYCLOAK_REPLICAS` | `1` | Keycloak replicas. Scalability uses this value if set, otherwise it matches the RHDH replica count for that iteration. |
| `KEYCLOAK_DB_STORAGE` | same as `RHDH_DB_STORAGE` | PVC size for the Keycloak PostgreSQL database. |

## DB Replicas and resources

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_DB_VENDOR` | `crunchy-postgres` | PostgreSQL operator for the RHDH database. `crunchy-postgres` installs Crunchy Postgres operator `postgresoperator.v5.8.9` and a PostgresCluster. The operand image is `registry.connect.redhat.com/crunchydata/crunchy-postgres@sha256:68cec14ba9e7ab7f5ecff2bba21f35b0ce7cf0f83aea8b1162bfcaeea98a340e` (PostgreSQL 18). RHDH connects as `rhdh` to `rhdh-postgresql-cluster-pgbouncer` when PgBouncer is enabled, and as `rhdh-postgresql-cluster` to `rhdh-postgresql-cluster-primary` otherwise. `cloudnative-pg` installs CloudNativePG operator `cloudnative-pg.v1.30.2` and a Cluster. The operand image is `ghcr.io/cloudnative-pg/postgresql@sha256:aa612272d7842711011a266d763111ff0ada3a61b7c040d1e6905654fdd5b0f5` (tag `18.7-system-trixie`). RHDH connects as `rhdh-postgresql-cluster` to `rhdh-postgresql-cluster-rw`. PgBouncer is not installed for CloudNativePG. |
| `RHDH_DB_REPLICAS` | `1` | Number of PostgreSQL pods. On Crunchy this is the primary instance set size. On CloudNativePG this is `spec.instances` (one primary, the rest standbys). The commented example in `test.env` is `0`. |
| `ENABLE_PGBOUNCER` | `false` | Deploy PgBouncer in front of the RHDH database when `RHDH_DB_VENDOR=crunchy-postgres`. Both this and `PGBOUNCER_REPLICAS > 0` are required. For `cloudnative-pg` the install forces this to `false`. The commented example in `test.env` is `true`. |
| `PGBOUNCER_REPLICAS` | `0` | PgBouncer replicas for `crunchy-postgres`. `0` removes `spec.proxy` from the PostgresCluster and connects RHDH to the primary service. Ignored for `cloudnative-pg`. The commented example in `test.env` is `2`. |
| `RHDH_DB_STORAGE` | `1Gi` | Persistent volume size for the RHDH PostgreSQL data volume. CloudNativePG also creates a WAL volume of this same size. Crunchy keeps WAL in the data volume. Keycloak's database uses the same size unless `KEYCLOAK_DB_STORAGE` is set. |
| `RHDH_DB_RESOURCES_CPU_REQUESTS` | *(empty)* | CPU request for the RHDH PostgreSQL instance. With `crunchy-postgres`, an empty value is written into the PostgresCluster manifest. With `cloudnative-pg`, an empty value leaves the operator default. |
| `RHDH_DB_RESOURCES_CPU_LIMITS` | *(empty)* | CPU limit for the RHDH PostgreSQL instance. With `crunchy-postgres`, an empty value is written into the PostgresCluster manifest. With `cloudnative-pg`, an empty value leaves the operator default. |
| `RHDH_DB_RESOURCES_MEMORY_REQUESTS` | *(empty)* | Memory request for the RHDH PostgreSQL instance. With `crunchy-postgres`, an empty value is written into the PostgresCluster manifest. With `cloudnative-pg`, an empty value leaves the operator default. |
| `RHDH_DB_RESOURCES_MEMORY_LIMITS` | *(empty)* | Memory limit for the RHDH PostgreSQL instance. With `crunchy-postgres`, an empty value is written into the PostgresCluster manifest. With `cloudnative-pg`, an empty value leaves the operator default. |
| `RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS` | *(empty)* | Ephemeral-storage request for the RHDH PostgreSQL instance. Empty leaves the field unset on both operators. |
| `RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS` | *(empty)* | Ephemeral-storage limit for the RHDH PostgreSQL instance. Empty leaves the field unset on both operators. |

## RBAC, plugins, and artifacts

| Variable | Default | Description |
| --- | --- | --- |
| `ENABLE_RBAC` | `false` | Install the RBAC dynamic plugin and a permission policy. |
| `RBAC_POLICY` | `all_groups_admin_inherited` | Policy shape used when RBAC is enabled. Supported values: `all_groups_admin`, `all_groups_admin_inherited`, `static`, `complex`, `nested_groups`, `user_in_multiple_groups`. The commented example in `test.env` is `all_groups_admin`. |
| `RBAC_POLICY_SIZE` | `GROUP_COUNT` | How many groups the selected RBAC policy covers. |
| `RBAC_POLICY_UPLOAD_TO_GITHUB` | `true` | Generate the RBAC CSV and upload it to `GITHUB_REPO`, then mount it from that URL. Needs `GITHUB_USER`, `GITHUB_TOKEN`, and `GITHUB_REPO`. If `false` and `RBAC_POLICY_FILE_URL` is empty, the policy is stored in a ConfigMap. |
| `RBAC_POLICY_FILE_URL` | *(empty)* | URL of an existing RBAC policy CSV. Used when upload is off, or set automatically after a GitHub upload. Non-empty uses a PVC instead of a ConfigMap. |
| `RBAC_POLICY_PVC_STORAGE` | `100Mi` | Size of the PVC that holds a policy downloaded from `RBAC_POLICY_FILE_URL`. |

## Artifacts and results

| Variable | Default | Description |
| --- | --- | --- |
| `ARTIFACT_DIR` | `.artifacts` | Directory for collected logs, `benchmark.json`, and other results. Stored as an absolute path. |
| `TMP_DIR` | `.tmp` | Working directory for rendered manifests, tokens, and intermediate logs. |

## Locust (load generator)

| Variable | Default | Description |
| --- | --- | --- |
| `LOCUST_EXTRA_CMD` | *(empty)* | Extra arguments appended to the Locust command line. The commented example in `test.env` is `--debug=true`. Quotes are stripped by the Makefile. |
| `LOCUST_WORKER_MEMORY_LIMIT` | `2Gi` | Memory limit for Locust worker pods, substituted into the Locust operator Helm values. |
| `LOCUST_NAMESPACE` | `locust-operator` | Namespace for the Locust operator and the master and worker pods. |

## Metrics and logging

| Variable | Default | Description |
| --- | --- | --- |
| `RHDH_LOG_LEVEL` | `warn` | RHDH log level written into the Helm values. |
| `KEYCLOAK_LOG_LEVEL` | `WARN` | Keycloak log level. |
| `RHDH_METRIC` | `true` | Enable the RHDH metrics configuration and collect metrics with the results. |
| `PSQL_LOG` | `true` | Turn on PostgreSQL slow-statement logging (`log_min_duration_statement=65`, `log_min_duration_sample=50`, `log_statement_sample_rate=0.7` unless those variables are set). |
| `LOG_MIN_DURATION_STATEMENT` | `65` | PostgreSQL `log_min_duration_statement` (milliseconds), applied when `PSQL_LOG=true`. |
| `LOG_MIN_DURATION_SAMPLE` | `50` | PostgreSQL `log_min_duration_sample` (milliseconds), applied when `PSQL_LOG=true`. |
| `LOG_STATEMENT_SAMPLE_RATE` | `0.7` | PostgreSQL `log_statement_sample_rate`, applied when `PSQL_LOG=true`. |
| `PSQL_EXPORT` | `false` | Enable Postgres I/O and statement statistics (`track_io_timing`, `pg_stat_statements`, and related settings) and export them while collecting results. |

## Orchestrator plugin

Unly available for `RHDH_INSTALL_METHOD=helm`.

| Variable | Default | Description |
| --- | --- | --- |
| `ENABLE_ORCHESTRATOR` | `false` | Install orchestrator infrastructure and enable the orchestrator plugins. For the `complex-rbac` scenario this also passes `--enable-orchestrator true` to Locust. |
| `FORCE_ORCHESTRATOR_INFRA_UNINSTALL` | `false` | When orchestrator is enabled, uninstall any existing orchestrator-infra Helm release before installing it again. |
| `RHDH_HELM_ORCHESTRATOR_REPO` | `oci://quay.io/rhdh/orchestrator-infra-chart` | Helm repo for orchestrator infrastructure, used when `ENABLE_ORCHESTRATOR=true`. |
| `RHDH_HELM_ORCHESTRATOR_CHART` | `redhat-developer-hub-orchestrator-infra` | Orchestrator-infra chart name. |
| `RHDH_HELM_ORCHESTRATOR_CHART_VERSION` | *(empty)* | Orchestrator-infra chart tag. Empty selects the newest tag matching `RHDH_BASE_VERSION`. |

## CPU and memory profiling
| Variable | Default | Description |
| --- | --- | --- |
| `ENABLE_PROFILING` | `false` | Helm path: starts the backend with Node `--prof` and a heap snapshot on `SIGUSR2`. Result collection also gathers profiles when this is `true`. |
| `GATHER_MEMORY_PROFILE` | `true` | `make collect-nodejs-profiling`: collect a heap profile. |
| `GATHER_CPU_PROFILE` | `true` | `make collect-nodejs-profiling`: collect a CPU profile. |
| `DOWNLOAD_ONLY` | `false` | `make collect-nodejs-profiling`: download existing profiles without taking new ones. |

## Waits and timeouts
| Variable | Default | Description |
| --- | --- | --- |
| `ENSURE_CATALOG_POPULATION_TIMEOUT` | `3600` | Seconds to wait until User, Group, Component, and API entity counts match the configured population. |
| `CATALOG_REFRESH_INTERVAL_MINUTES` | `50` | Catalog processing interval and LDAP provider schedule frequency, in minutes. |
| `LDAP_SCHEDULE_TIMEOUT_MINUTES` | `50` | LDAP catalog-provider schedule timeout, in minutes. |
| `RHDH_STARTUP_TIMEOUT_SECONDS` | *(empty)* | Seconds to wait for the RHDH deployment to become ready. Empty uses `600 × replica count`. On OLM a set value is also written to `progressDeadlineSeconds`. |

## OpenSearch

| Variable | Default | Description |
| --- | --- | --- |
| `UPLOAD_TO_OPENSEARCH` | `false` | Upload `benchmark.json` to OpenSearch after the run. Also requires `OPENSEARCH_URL`, `OPENSEARCH_USER`, and `OPENSEARCH_PASSWORD` (those are not given defaults in `test.env`). |
| `PERFORM_REGRESSION` | `false` | After a successful upload, run Orion regression and anomaly checks. This runs only when `SCENARIO=mvp`. |
| `OPENSEARCH_INDEX` | `rhdh-performance.default` | OpenSearch index used for the upload and for regression queries. |
| `OPENSEARCH_URL` | *(empty)* | OpenSearch endpoint. Required, together with `OPENSEARCH_USER` and `OPENSEARCH_PASSWORD`, when `UPLOAD_TO_OPENSEARCH=true`. |
| `OPENSEARCH_USER` | *(empty)* | OpenSearch user for the upload. |
| `OPENSEARCH_PASSWORD` | *(empty)* | OpenSearch password for the upload. |

## Scalability matrix

Space-separated lists. A colon pair is `left:right`; if the right side is omitted it is empty. `SCALE_COMBINED` replaces the inner loops only. Workers, images, CPU, memory, replicas, database storage, RBAC policy size, and dynamic-plugin counts still form the outer loops.

| Variable | Default | Description |
| --- | --- | --- |
| `SCALE_WORKERS` | `5` | Locust worker counts to iterate. The commented example in `test.env` is `1 2`. |
| `SCALE_ACTIVE_USERS_SPAWN_RATES` | `1:1 200:40` | Pairs of `active_users:spawn_rate`. Ignored when `SCALE_COMBINED` is set. |
| `SCALE_BS_USERS_GROUPS` | `1:1 10000:2500` | Pairs of `backstage_users:groups`. The commented example in `test.env` is `1:1 1000:250`. Ignored when `SCALE_COMBINED` is set. |
| `SCALE_RBAC_POLICY_SIZE` | `10000` | RBAC policy sizes to iterate. The commented example in `test.env` is `1 10000`. |
| `SCALE_CATALOG_SIZES` | `1:1 10000:10000` | Pairs of `api_count:component_count`. The commented example in `test.env` is `1:1 2500:2500`. Ignored when `SCALE_COMBINED` is set. |
| `SCALE_REPLICAS` | `1:1` | Pairs of `rhdh_replicas:db_replicas`. |
| `SCALE_DB_STORAGES` | `1Gi 2Gi` | RHDH database PVC sizes to iterate. |
| `SCALE_CPU_REQUESTS_LIMITS` | `:` | Pairs of `cpu_request:cpu_limit`. `:` leaves both empty (chart defaults). The commented example in `test.env` is `: 1:1`. |
| `SCALE_MEMORY_REQUESTS_LIMITS` | `:` | Pairs of `memory_request:memory_limit`. `:` leaves both empty. The commented example in `test.env` is `: 1Gi:1Gi`. |
| `SCALE_RHDH_IMAGES` | `/:` | Images to iterate, each `registry/repo:tag` (the repo may contain `/`). The default is whatever `RHDH_IMAGE_REGISTRY`, `RHDH_IMAGE_REPO`, and `RHDH_IMAGE_TAG` expand to, which is `/:` when all three are empty (no image override). |
| `SCALE_COMBINED` | *(empty)* | Turns off the nested user, group, and catalog loops. Each entry is `active_users:spawn_rate:backstage_users:groups:apis:components`. Empty keeps nested-loop mode. The `1:1:1:1:1:1` line in `test.env` is an example, not the fallback. |
| `SCALE_PAGE_N_CATALOG_TAB_N_COUNTS` | `0:0` | Scalability pairs of `page_n_count:catalog_tab_n_count`. |
| `ALWAYS_CLEANUP` | `false` | `false` reinstalls RHDH once per configuration, then runs every active-user step against that install. Any other value reinstalls before every iteration. |
