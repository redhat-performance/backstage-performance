#!/bin/bash
set -uo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1090,SC1091
source "$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$SCRIPT_DIR"/../../test.env)"

# shellcheck disable=SC1091
source "${SCRIPT_DIR}/common.sh"

# shellcheck disable=SC1091
source "${SCRIPT_DIR}/create_resource.sh"

[ -n "${QUAY_TOKEN}" ]
[ -n "${GITHUB_TOKEN}" ]
[ -n "${GITHUB_USER}" ]
[ -n "${GITHUB_REPO}" ]

export RHDH_NAMESPACE=${RHDH_NAMESPACE:-rhdh-performance}
export RHDH_HELM_RELEASE_NAME=${RHDH_HELM_RELEASE_NAME:-rhdh}

export RHDH_OPERATOR_NAMESPACE=${RHDH_OPERATOR_NAMESPACE:-rhdh-operator}

cli="oc"
clin="$cli -n $RHDH_NAMESPACE"

# shellcheck disable=SC1091
source "${SCRIPT_DIR}/http2-proxy.sh"

export RHDH_DEPLOYMENT_REPLICAS=${RHDH_DEPLOYMENT_REPLICAS:-1}
export RHDH_DB_REPLICAS=${RHDH_DB_REPLICAS:-1}
export RHDH_DB_STORAGE=${RHDH_DB_STORAGE:-1Gi}
export RHDH_RESOURCES_CPU_REQUESTS=${RHDH_RESOURCES_CPU_REQUESTS:-}
export RHDH_RESOURCES_CPU_LIMITS=${RHDH_RESOURCES_CPU_LIMITS:-}
export RHDH_RESOURCES_MEMORY_REQUESTS=${RHDH_RESOURCES_MEMORY_REQUESTS:-}
export RHDH_RESOURCES_MEMORY_LIMITS=${RHDH_RESOURCES_MEMORY_LIMITS:-}
export RHDH_RESOURCES_EPHEMERAL_STORAGE_REQUESTS=${RHDH_RESOURCES_EPHEMERAL_STORAGE_REQUESTS:-}
export RHDH_RESOURCES_EPHEMERAL_STORAGE_LIMITS=${RHDH_RESOURCES_EPHEMERAL_STORAGE_LIMITS:-}
export RHDH_NODEJS_MAX_HEAP_SIZE=${RHDH_NODEJS_MAX_HEAP_SIZE:-}
export RHDH_DB_RESOURCES_CPU_REQUESTS=${RHDH_DB_RESOURCES_CPU_REQUESTS:-}
export RHDH_DB_RESOURCES_CPU_LIMITS=${RHDH_DB_RESOURCES_CPU_LIMITS:-}
export RHDH_DB_RESOURCES_MEMORY_REQUESTS=${RHDH_DB_RESOURCES_MEMORY_REQUESTS:-}
export RHDH_DB_RESOURCES_MEMORY_LIMITS=${RHDH_DB_RESOURCES_MEMORY_LIMITS:-}
export RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS=${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS:-}
export RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS=${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS:-}
export RHDH_DB_VENDOR=${RHDH_DB_VENDOR:-crunchy-postgres}
case "$RHDH_DB_VENDOR" in
crunchy-postgres | cloudnative-pg) ;;
*)
    log_error "Invalid RHDH_DB_VENDOR: ${RHDH_DB_VENDOR}. Allowed values are crunchy-postgres or cloudnative-pg"
    exit 1
    ;;
esac
export RHDH_KEYCLOAK_REPLICAS=${RHDH_KEYCLOAK_REPLICAS:-1}

export RHDH_IMAGE_REGISTRY=${RHDH_IMAGE_REGISTRY:-}
export RHDH_IMAGE_REPO=${RHDH_IMAGE_REPO:-}
export RHDH_IMAGE_TAG=${RHDH_IMAGE_TAG:-}

export RHDH_CATALOG_INDEX_IMAGE=${RHDH_CATALOG_INDEX_IMAGE:-}

export RHDH_BASE_VERSION=${RHDH_BASE_VERSION:-2.1}

export RHDH_HELM_REPO=${RHDH_HELM_REPO:-oci://quay.io/rhdh/chart}
export RHDH_HELM_CHART=${RHDH_HELM_CHART:-redhat-developer-hub}
export RHDH_HELM_CHART_VERSION=${RHDH_HELM_CHART_VERSION:-$(skopeo list-tags docker://quay.io/rhdh/chart | jq -rc '.Tags[]' | grep "${RHDH_BASE_VERSION//./\\.}"'-.*' | sort -V | tail -n1)}

export RHDH_HELM_ORCHESTRATOR_REPO=${RHDH_HELM_ORCHESTRATOR_REPO:-oci://quay.io/rhdh/orchestrator-infra-chart}
export RHDH_HELM_ORCHESTRATOR_CHART=${RHDH_HELM_ORCHESTRATOR_CHART:-redhat-developer-hub-orchestrator-infra}
export RHDH_HELM_ORCHESTRATOR_CHART_VERSION=${RHDH_HELM_ORCHESTRATOR_CHART_VERSION:-$(skopeo list-tags docker://quay.io/rhdh/orchestrator-infra-chart | jq -rc '.Tags[]' | grep "${RHDH_BASE_VERSION//./\\.}"'-.*' | sort -V | tail -n1)}

OCP_VER="$(oc version -o json | jq -r '.openshiftVersion' | sed -r -e "s#([0-9]+\.[0-9]+)\..+#\1#")"
export RHDH_OLM_INDEX_IMAGE="${RHDH_OLM_INDEX_IMAGE:-quay.io/rhdh/iib:${RHDH_BASE_VERSION}-v${OCP_VER}-x86_64}"
export RHDH_OLM_CHANNEL=${RHDH_OLM_CHANNEL:-fast}
export RHDH_OLM_OPERATOR_PACKAGE=${RHDH_OLM_OPERATOR_PACKAGE:-rhdh}
export RHDH_OLM_WATCH_EXT_CONF=${RHDH_OLM_WATCH_EXT_CONF:-true}
export RHDH_OLM_ENABLE_CACHE_LABEL_FILTER=${RHDH_OLM_ENABLE_CACHE_LABEL_FILTER:-true}
export RHDH_OLM_OPERATOR_RESOURCES_CPU_REQUESTS=${RHDH_OLM_OPERATOR_RESOURCES_CPU_REQUESTS:-}
export RHDH_OLM_OPERATOR_RESOURCES_CPU_LIMITS=${RHDH_OLM_OPERATOR_RESOURCES_CPU_LIMITS:-}
export RHDH_OLM_OPERATOR_RESOURCES_MEMORY_REQUESTS=${RHDH_OLM_OPERATOR_RESOURCES_MEMORY_REQUESTS:-}
export RHDH_OLM_OPERATOR_RESOURCES_MEMORY_LIMITS=${RHDH_OLM_OPERATOR_RESOURCES_MEMORY_LIMITS:-}
export RHDH_OLM_OPERATOR_RESOURCES_EPHEMERAL_STORAGE_REQUESTS=${RHDH_OLM_OPERATOR_RESOURCES_EPHEMERAL_STORAGE_REQUESTS:-}

export PRE_LOAD_DB="${PRE_LOAD_DB:-true}"
export ENSURE_CATALOG_POPULATION_TIMEOUT=${ENSURE_CATALOG_POPULATION_TIMEOUT:-3600}
export CATALOG_REFRESH_INTERVAL=${CATALOG_REFRESH_INTERVAL_MINUTES:-50}
export LDAP_SCHEDULE_TIMEOUT_MINUTES=${LDAP_SCHEDULE_TIMEOUT_MINUTES:-50}
export BACKSTAGE_USER_COUNT="${BACKSTAGE_USER_COUNT:-1}"
export GROUP_COUNT="${GROUP_COUNT:-1}"
export API_COUNT="${API_COUNT:-1}"
export COMPONENT_COUNT="${COMPONENT_COUNT:-1}"
export KEYCLOAK_USER_PASS=${KEYCLOAK_USER_PASS:-changeme}
export AUTH_PROVIDER="${AUTH_PROVIDER:-''}"
export ENABLE_RBAC="${ENABLE_RBAC:-false}"
export ENABLE_ORCHESTRATOR="${ENABLE_ORCHESTRATOR:-false}"
export FORCE_ORCHESTRATOR_INFRA_UNINSTALL="${FORCE_ORCHESTRATOR_INFRA_UNINSTALL:-false}"
export ENABLE_DEV_SANDBOX_CATALOG_PLUGIN="${ENABLE_DEV_SANDBOX_CATALOG_PLUGIN:-false}"
export ENABLE_PROFILING="${ENABLE_PROFILING:-false}"
export RBAC_POLICY="${RBAC_POLICY:-all_groups_admin_inherited}"
export RBAC_POLICY_FILE_URL="${RBAC_POLICY_FILE_URL:-}"
export RBAC_POLICY_PVC_STORAGE="${RBAC_POLICY_PVC_STORAGE:-100Mi}"
export RBAC_POLICY_UPLOAD_TO_GITHUB="${RBAC_POLICY_UPLOAD_TO_GITHUB:-true}"
export RHDH_LOG_LEVEL="${RHDH_LOG_LEVEL:-warn}"
export KEYCLOAK_LOG_LEVEL="${KEYCLOAK_LOG_LEVEL:-WARN}"

export DYNAMIC_PLUGIN_BS_VERSION="${DYNAMIC_PLUGIN_BS_VERSION:-1.54}"
export PAGE_N_COUNT="${PAGE_N_COUNT:-0}"
export CATALOG_TAB_N_COUNT="${CATALOG_TAB_N_COUNT:-0}"

export PSQL_LOG="${PSQL_LOG:-true}"
export RHDH_METRIC="${RHDH_METRIC:-true}"
export PSQL_EXPORT="${PSQL_EXPORT:-false}"
export ENABLE_PGBOUNCER="${ENABLE_PGBOUNCER:-false}"
export PGBOUNCER_REPLICAS="${PGBOUNCER_REPLICAS:-0}"
if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ] && [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
    log_warn "PgBouncer is only supported for RHDH_DB_VENDOR=crunchy-postgres. Overriding ENABLE_PGBOUNCER and PGBOUNCER_REPLICAS to false and 0."
    export ENABLE_PGBOUNCER=false
    export PGBOUNCER_REPLICAS=0
fi
export LOG_MIN_DURATION_STATEMENT="${LOG_MIN_DURATION_STATEMENT:-65}"
export LOG_MIN_DURATION_SAMPLE="${LOG_MIN_DURATION_SAMPLE:-50}"
export LOG_STATEMENT_SAMPLE_RATE="${LOG_STATEMENT_SAMPLE_RATE:-0.7}"

export LOCUST_NAMESPACE=${LOCUST_NAMESPACE:-locust-operator}

export INSTALL_METHOD=helm
export ENABLE_HTTP2_PROXY=${ENABLE_HTTP2_PROXY:-false}
export CADDY_TLS_CERT=${CADDY_TLS_CERT:-}
export CADDY_TLS_KEY=${CADDY_TLS_KEY:-}

TMP_DIR=$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "${TMP_DIR:-.tmp}")
mkdir -p "${TMP_DIR}"

###############################################################################
# Section 1: Namespace and Operator Setup
###############################################################################

setup_rhdh_namespace() {
    log_info "Setting up RHDH namespace"
    if ! $cli get namespace "${RHDH_NAMESPACE}" >/dev/null 2>&1; then
        $cli create namespace "${RHDH_NAMESPACE}"
    else
        log_info "RHDH namespace already exists, skipping..."
    fi
}

setup_operator_group() {
    if $clin get operatorgroup -o name 2>/dev/null | grep -q .; then
        log_info "OperatorGroup already exists in $RHDH_NAMESPACE namespace, skipping..."
    else
        log_info "Creating OperatorGroup in $RHDH_NAMESPACE namespace"
        envsubst <template/backstage/operator-group.yaml | $clin apply -f -
    fi
}

###############################################################################
# Section 2: Orchestrator Infrastructure
###############################################################################

is_orchestrator_infra_installed() {
    helm list -n "${RHDH_NAMESPACE}" -q | grep -q "^${RHDH_HELM_RELEASE_NAME}-orchestrator-infra$"
    return $?
}

is_serverless_operator_installed() {
    namespace=$1
    # Check if namespace exists first
    if ! $cli get namespace "$namespace" >/dev/null 2>&1; then
        return 1
    fi
    # Check for subscriptions or CSVs
    $cli get subscription -n "$namespace" -o name 2>/dev/null | grep -qE "serverless-operator|logic-operator" ||
        $cli get csv -n "$namespace" -o name 2>/dev/null | grep -qE "serverless|logic-operator"
    return $?
}

install_orchestrator_infra() {
    if is_orchestrator_infra_installed || is_serverless_operator_installed openshift-serverless || is_serverless_operator_installed openshift-serverless-logic; then
        log_info "Orchestrator infra is already installed, skipping installation"
        return 0
    fi

    orchestrator_version_arg=""
    orchestrator_chart_origin="$RHDH_HELM_ORCHESTRATOR_REPO"
    if [ -n "${RHDH_HELM_ORCHESTRATOR_CHART_VERSION}" ]; then
        orchestrator_version_arg="--version $RHDH_HELM_ORCHESTRATOR_CHART_VERSION"
        orchestrator_chart_origin="$orchestrator_chart_origin@$RHDH_HELM_ORCHESTRATOR_CHART_VERSION"
    fi
    log_info "Installing RHDH Orchestrator infra from $orchestrator_chart_origin"
    # shellcheck disable=SC2086
    helm upgrade "${RHDH_HELM_RELEASE_NAME}-orchestrator-infra" -i "${RHDH_HELM_ORCHESTRATOR_REPO}" ${orchestrator_version_arg} -n "${RHDH_NAMESPACE}"

    wait_and_approve_install_plans openshift-serverless
    wait_and_approve_install_plans openshift-serverless-logic
}

delete_orchestrator_infra() {
    log_info "Deleting RHDH Orchestrator infra"
    helm uninstall "${RHDH_HELM_RELEASE_NAME}-orchestrator-infra" --namespace "${RHDH_NAMESPACE}" --ignore-not-found=true --wait

    # Delete KnativeEventing custom resources first
    log_info "Deleting KnativeEventing custom resources"
    for ns in knative-eventing openshift-serverless; do
        if $cli get ns "$ns" >/dev/null 2>&1; then
            for res in $($cli get knativeeventings.operator.knative.dev -n "$ns" -o name 2>/dev/null); do
                log_info "Removing finalizers from $res in namespace $ns"
                $cli patch "$res" -n "$ns" -p '{"metadata":{"finalizers":[]}}' --type=merge
                $cli delete "$res" -n "$ns" --ignore-not-found=true --wait
            done
        fi
    done

    # Delete KnativeServing custom resources
    log_info "Deleting KnativeServing custom resources"
    for ns in knative-serving openshift-serverless; do
        if $cli get ns "$ns" >/dev/null 2>&1; then
            for res in $($cli get knativeservings.operator.knative.dev -n "$ns" -o name 2>/dev/null); do
                log_info "Removing finalizers from $res in namespace $ns"
                $cli patch "$res" -n "$ns" -p '{"metadata":{"finalizers":[]}}' --type=merge
                $cli delete "$res" -n "$ns" --ignore-not-found=true --wait
            done
        fi
    done

    # Delete subscriptions
    $cli delete subscription.operators.coreos.com serverless-operator -n openshift-serverless --ignore-not-found=true --wait
    $cli delete subscription.operators.coreos.com logic-operator-rhel8 -n openshift-serverless-logic --ignore-not-found=true --wait

    # Delete CSVs (ClusterServiceVersions) to remove operators
    log_info "Deleting ClusterServiceVersions for Knative operators"
    for ns in openshift-serverless openshift-serverless-logic knative-eventing knative-serving; do
        if $cli get ns "$ns" >/dev/null 2>&1; then
            for csv in $($cli get csv -n "$ns" -o name 2>/dev/null | grep -E 'serverless|knative|logic-operator'); do
                $cli delete "$csv" -n "$ns" --ignore-not-found=true --wait
            done
        fi
    done

    # Remove Knative webhook configurations to prevent validation errors during cleanup
    log_info "Removing Knative webhook configurations"
    $cli delete validatingwebhookconfiguration config.webhook.serving.knative.dev --ignore-not-found=true --wait
    $cli delete validatingwebhookconfiguration validation.webhook.serving.knative.dev --ignore-not-found=true --wait
    $cli delete validatingwebhookconfiguration validation.webhook.eventing.knative.dev --ignore-not-found=true --wait
    $cli delete mutatingwebhookconfiguration webhook.serving.knative.dev --ignore-not-found=true --wait
    $cli delete mutatingwebhookconfiguration webhook.eventing.knative.dev --ignore-not-found=true --wait

    # Force delete any remaining pods in Knative namespaces
    log_info "Force deleting remaining pods in Knative namespaces"
    for ns in knative-eventing knative-eventing-ingress knative-serving knative-serving-ingress openshift-serverless openshift-serverless-logic; do
        if $cli get ns "$ns" >/dev/null 2>&1; then
            for pod in $($cli get pods -n "$ns" -o name 2>/dev/null); do
                $cli delete "$pod" -n "$ns" --force --grace-period=0 --ignore-not-found=true --wait
            done
        fi
    done

    # Now delete the namespaces
    log_info "Deleting Knative and Serverless namespaces"
    $cli delete ns openshift-serverless --ignore-not-found=true --wait
    $cli delete ns openshift-serverless-logic --ignore-not-found=true --wait
    $cli delete ns knative-eventing --ignore-not-found=true --wait
    $cli delete ns knative-eventing-ingress --ignore-not-found=true --wait
    $cli delete ns knative-serving --ignore-not-found=true --wait
    $cli delete ns knative-serving-ingress --ignore-not-found=true --wait
}

install_workflows() {
    export POSTGRES_HOST POSTGRES_PORT SONATAFLOW_DB_SECRET
    if [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
        SONATAFLOW_DB_SECRET="rhdh-db-sonataflow-credentials"
    else
        SONATAFLOW_DB_SECRET="rhdh-db-credentials"
    fi
    POSTGRES_HOST="$($clin get secret "$SONATAFLOW_DB_SECRET" -o json | jq -r '.data.POSTGRES_HOST' | base64 -d)"
    POSTGRES_PORT="$($clin get secret "$SONATAFLOW_DB_SECRET" -o json | jq -r '.data.POSTGRES_PORT' | base64 -d)"
    log_info "Installing Orchestrator workflows"
    mkdir -p "$TMP_DIR/workflows"
    while IFS= read -r -d '' i; do
        # shellcheck disable=SC2094
        envsubst <"$i" >"$TMP_DIR/workflows/$(basename "$i")"
        $clin apply -f "$TMP_DIR/workflows/$(basename "$i")"
    done < <(find template/workflows/basic -type f -print0)
}

patch_sonataflow_flyway() {
    # Patch SonataFlowPlatform CR to use separate Flyway schema history tables
    # This prevents conflicts when data-index-service and jobs-service share the same database
    log_info "Patching SonataFlowPlatform CR for Flyway compatibility"

    # Patch dataIndex service with Flyway env vars
    log_info "Adding Flyway env vars to dataIndex service"
    $clin patch sonataflowplatform sonataflow-platform --type='merge' -p='{
        "spec": {
            "services": {
                "dataIndex": {
                    "podTemplate": {
                        "container": {
                            "env": [
                                {"name": "QUARKUS_FLYWAY_TABLE", "value": "flyway_schema_history_data_index"},
                                {"name": "QUARKUS_FLYWAY_SCHEMAS", "value": "data-index-service"},
                                {"name": "QUARKUS_FLYWAY_BASELINE_ON_MIGRATE", "value": "true"}
                            ]
                        }
                    }
                },
                "jobService": {
                    "podTemplate": {
                        "container": {
                            "env": [
                                {"name": "QUARKUS_FLYWAY_TABLE", "value": "flyway_schema_history_jobs"}
                            ]
                        }
                    }
                }
            }
        }
    }'

    log_info "Waiting for SonataFlow deployments to be ready"
    wait_to_start deployment "sonataflow-platform-data-index-service" 300 300
    wait_to_start deployment "sonataflow-platform-jobs-service" 300 300
}

uninstall_workflows() {
    log_info "Uninstalling Orchestrator workflows"
    $clin delete -f template/workflows/basic --ignore-not-found=true || true
}

###############################################################################
# Section 3: Keycloak Authentication
###############################################################################

assign_roles_to_client() {
    ADMIN_TOKEN=$(get_token "keycloak")
    SA_USER_ID=$(curl -s -k "$(keycloak_url)/admin/realms/backstage/users?username=service-account-backstage" -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[0].id')
    REALM_MGMT_ID=$(curl -s -k "$(keycloak_url)/admin/realms/backstage/clients?clientId=realm-management" -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[0].id')

    ROLE_NAMES=$(curl -s -k "$(keycloak_url)/admin/realms/backstage/clients/$REALM_MGMT_ID/roles" -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[].name')

    while IFS= read -r role_name; do
        [ -z "$role_name" ] && continue

        ROLE_JSON=$(curl -s -k "$(keycloak_url)/admin/realms/backstage/clients/$REALM_MGMT_ID/roles/$role_name" \
            -H "Authorization: Bearer $ADMIN_TOKEN")

        curl -s -k -X POST \
            "$(keycloak_url)/admin/realms/backstage/users/$SA_USER_ID/role-mappings/clients/$REALM_MGMT_ID" \
            -H "Authorization: Bearer $ADMIN_TOKEN" \
            -H "Content-Type: application/json" \
            -d "[$ROLE_JSON]"
    done <<<"$ROLE_NAMES"
}

ldap_install() {
    envsubst <template/ldap/ldap-deployment.yaml | $clin apply -f -
    wait_to_start deployment rhdh-ldap 300 300
}

keycloak_install() {
    export KEYCLOAK_CLIENT_SECRET
    export COOKIE_SECRET
    KEYCLOAK_CLIENT_SECRET=$(mktemp -u XXXXXXXXXX)
    COOKIE_SECRET=$(
        dd if=/dev/urandom bs=32 count=1 2>/dev/null | base64 | tr -d -- '\n' | tr -- '+/' '-_'
        echo
    )
    envsubst <template/keycloak/keycloak-op.yaml | $clin apply -f -
    envsubst <template/backstage/perf-test-secrets.yaml | $clin apply -f -
    grep -m 1 "rhbk-operator" <($clin get pods -w)
    wait_to_start deployment rhbk-operator 300 300

    export KEYCLOAK_DB_PASSWORD
    KEYCLOAK_DB_PASSWORD=$(mktemp -u XXXXXXXXXX)
    export KEYCLOAK_DB_STORAGE
    KEYCLOAK_DB_STORAGE=${KEYCLOAK_DB_STORAGE:-${RHDH_DB_STORAGE:-1Gi}}

    log_info "Creating Keycloak PostgreSQL database with storage: $KEYCLOAK_DB_STORAGE"
    envsubst <template/keycloak/keycloak-postgresql.yaml | $clin apply -f -
    wait_to_start statefulset keycloak-postgresql 300 300

    $clin create secret generic keycloak-db-user --from-literal=keycloak-db-user=keycloak --dry-run=client -o yaml | $clin apply -f -

    envsubst <template/keycloak/keycloak.yaml | $clin apply -f -
    wait_to_start statefulset rhdh-keycloak 450 600

    $clin create route edge keycloak \
        --service=rhdh-keycloak-service \
        --port=8080 \
        --dry-run=client -o yaml | $clin apply -f -

    if [ "${ENABLE_HTTP2_PROXY}" == "true" ]; then
        http2_set_oauth2_redirect_uri
    elif [ "$INSTALL_METHOD" == "helm" ]; then
        export OAUTH2_REDIRECT_URI="https://${RHDH_HELM_RELEASE_NAME}-developer-hub-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
    elif [ "$INSTALL_METHOD" == "olm" ]; then
        if [ "$AUTH_PROVIDER" == "keycloak" ]; then
            export OAUTH2_REDIRECT_URI="https://rhdh-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
        else
            export OAUTH2_REDIRECT_URI="https://backstage-developer-hub-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
        fi
    fi
    # shellcheck disable=SC2016
    envsubst '${KEYCLOAK_CLIENT_SECRET} ${OAUTH2_REDIRECT_URI} ${KEYCLOAK_USER_PASS} ${RHDH_NAMESPACE}' <template/keycloak/keycloakRealmImport.yaml | $clin apply -f -
    $clin create secret generic keycloak-client-secret-backstage --from-literal=CLIENT_ID=backstage --from-literal=CLIENT_SECRET="$KEYCLOAK_CLIENT_SECRET" --dry-run=client -o yaml | oc apply -f -
    # Wait up to 1 minute for completion realm generation
    $clin wait --for=condition=Done keycloakrealmimport/backstage-realm-import --timeout=60s
    assign_roles_to_client
}

###############################################################################
# Section 4: Catalog Population
###############################################################################

create_objs() {
    if [[ ${GITHUB_USER} ]] && [[ ${GITHUB_REPO} ]]; then
        date -u -Ins >"${TMP_DIR}/populate-catalog-before"
        create_per_grp create_cmp COMPONENT_COUNT
        create_per_grp create_api API_COUNT
        date -u -Ins >"${TMP_DIR}/populate-catalog-after"
    else
        log_warn "skipping component creating. GITHUB_REPO and GITHUB_USER not set"
        exit 1
    fi
}

rhdh_token_timeout=$(bc -l <<<"scale=0; v = (${BACKSTAGE_USER_COUNT} + ${GROUP_COUNT}) / 20; if (v < 3600) 3600 else v")

get_catalog_entity_count() {
    local entity_type=$1
    ACCESS_TOKEN=$(get_token "rhdh" "$rhdh_token_timeout")
    log_file="$TMP_DIR/get_$(echo "$entity_type" | tr '[:upper:]' '[:lower:]')_count.log"
    curl -s -k "$(backstage_url)/api/catalog/entities/by-query?limit=0&filter=kind%3D${entity_type}" --cookie "$COOKIE" --cookie-jar "$COOKIE" -H 'Content-Type: application/json' -H 'Authorization: Bearer '"$ACCESS_TOKEN" | tee -a "$log_file" | jq -r 'if has("items") then .totalItems else -1 end'
    echo "" >>"$log_file"
}

###############################################################################
# Section 5: Database
###############################################################################

wait_for_cnpg_primary() {
    local timeout_timestamp
    timeout_timestamp=$(python3 -c "from datetime import datetime, timedelta; t_add=int('300'); print(int((datetime.now() + timedelta(seconds=t_add)).timestamp()))")
    log_info "Waiting for CloudNativePG primary pod to exist for up to 300 seconds..."
    while [ -z "$($clin get pod -l cnpg.io/instanceRole=primary -o name)" ]; do
        if [ "$(date "+%s")" -gt "$timeout_timestamp" ]; then
            log_error "Timeout waiting for CloudNativePG primary pod to exist"
            exit 1
        fi
        log_info "Waiting 10s for CloudNativePG primary pod to exist..."
        sleep 10s
    done
    $clin wait --for=condition=Ready pod -l cnpg.io/instanceRole=primary --timeout=300s
}

wait_for_rhdh_db_to_start() {
    if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
        wait_for_cnpg_primary
    else
        wait_to_exist "$RHDH_NAMESPACE" "statefulset" "rhdh-postgresql-cluster-primary" 300
        $clin wait --for=condition=Ready pod -l postgres-operator.crunchydata.com/instance-set=primary --timeout=300s
    fi
    if [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
        wait_to_start deployment "rhdh-postgresql-cluster-pgbouncer" 300 300
    fi
}

setup_rhdh_db() {
    log_info "Setting up RHDH database (vendor: ${RHDH_DB_VENDOR})"
    setup_rhdh_namespace
    setup_operator_group
    if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
        envsubst <template/backstage/rhdh-db/cloudnative-pg-op.yaml | $clin apply -f -
        wait_to_start deployment cnpg-controller-manager 300 300
    else
        envsubst <template/backstage/rhdh-db/crunchy-postgres-op.yaml | $clin apply -f -
        wait_to_start deployment pgo 300 300
    fi
    export RHDH_DB_MAX_CONNECTIONS PGBOUNCER_MAX_CLIENT_CONNECTIONS PGBOUNCER_DEFAULT_POOL_SIZE PGBOUNCER_MAX_DB_CONNECTIONS PGBOUNCER_MAX_USER_CONNECTIONS

    # PgBouncer is optional: disabled when ENABLE_PGBOUNCER is false or PGBOUNCER_REPLICAS is 0
    if [[ "${ENABLE_PGBOUNCER}" != "true" || "${PGBOUNCER_REPLICAS}" -eq 0 ]]; then
        log_info "PgBouncer disabled (ENABLE_PGBOUNCER=${ENABLE_PGBOUNCER}, PGBOUNCER_REPLICAS=${PGBOUNCER_REPLICAS}); using primary instance directly"
        PGBOUNCER_REPLICAS=0
        PGBOUNCER_MAX_CLIENT_CONNECTIONS=1
        PGBOUNCER_DEFAULT_POOL_SIZE=1
        PGBOUNCER_MAX_DB_CONNECTIONS=1
        PGBOUNCER_MAX_USER_CONNECTIONS=1
        # Sizing: Backstage uses knex pool (e.g. max 50) + many plugin DB connections; allow headroom for startup burst (~30 plugins)
        CLIENT_CONNECTIONS_PER_RHDH_INSTANCE=100
        DB_CONNECTIONS_HEADROOM_PER_RHDH_INSTANCE=30
        MIN_RHDH_DB_MAX_CONNECTIONS=300
        _rhdh_db_max_conn=$(bc <<<"$RHDH_DEPLOYMENT_REPLICAS * ($CLIENT_CONNECTIONS_PER_RHDH_INSTANCE + $DB_CONNECTIONS_HEADROOM_PER_RHDH_INSTANCE)")
        RHDH_DB_MAX_CONNECTIONS=$(bc <<<"if ($_rhdh_db_max_conn < $MIN_RHDH_DB_MAX_CONNECTIONS) $MIN_RHDH_DB_MAX_CONNECTIONS else $_rhdh_db_max_conn")
    else
        # Connection sizing parameters (PgBouncer enabled)
        CLIENT_CONNECTIONS_PER_RHDH_INSTANCE=100     # Expected DB connections per RHDH replica (knex pool + plugin DBs)
        DB_CONNECTIONS_HEADROOM_PER_RHDH_INSTANCE=30 # Extra headroom per RHDH replica (startup burst)
        DB_CONNECTIONS_ADMIN_HEADROOM=30             # Reserved for admin/monitoring connections
        RHDH_DATABASE_COUNT=50                       # Approximate number of RHDH plugin databases (~20 current + ~10 future)

        # Minimum values to handle Backstage startup burst (concurrent plugin initialization)
        # During startup, ~30 plugins create schemas concurrently regardless of replica count
        MIN_RHDH_DB_MAX_CONNECTIONS=300
        MIN_PGBOUNCER_MAX_CLIENT_CONNECTIONS=150
        MIN_PGBOUNCER_MAX_DB_CONNECTIONS=80
        # Pool size minimum equals database count to ensure each plugin can connect during startup burst
        MIN_PGBOUNCER_DEFAULT_POOL_SIZE=$RHDH_DATABASE_COUNT

        # Calculate based on replicas
        _rhdh_db_max_conn=$(bc <<<"$RHDH_DEPLOYMENT_REPLICAS * ($CLIENT_CONNECTIONS_PER_RHDH_INSTANCE + $DB_CONNECTIONS_HEADROOM_PER_RHDH_INSTANCE)")
        RHDH_DB_MAX_CONNECTIONS=$(bc <<<"if ($_rhdh_db_max_conn < $MIN_RHDH_DB_MAX_CONNECTIONS) $MIN_RHDH_DB_MAX_CONNECTIONS else $_rhdh_db_max_conn")

        # Each PgBouncer instance is sized to handle ALL client connections (for HA/failover)
        _pgb_max_client=$(bc <<<"scale=0; $RHDH_DEPLOYMENT_REPLICAS * $CLIENT_CONNECTIONS_PER_RHDH_INSTANCE" | sed 's,\..*,,')
        PGBOUNCER_MAX_CLIENT_CONNECTIONS=$(bc <<<"if ($_pgb_max_client < $MIN_PGBOUNCER_MAX_CLIENT_CONNECTIONS) $MIN_PGBOUNCER_MAX_CLIENT_CONNECTIONS else $_pgb_max_client")

        # Backend connections per PgBouncer instance - divided by PGBOUNCER_REPLICAS
        # to ensure total across all PgBouncer instances doesn't exceed the primary's max_connections.
        # Note: PgBouncer connects only to the primary instance; DB replicas are standby for HA failover.
        _pgb_max_db=$(bc <<<"scale=0; ($RHDH_DB_MAX_CONNECTIONS - $DB_CONNECTIONS_ADMIN_HEADROOM) / $PGBOUNCER_REPLICAS" | sed 's,\..*,,')
        PGBOUNCER_MAX_DB_CONNECTIONS=$(bc <<<"if ($_pgb_max_db < $MIN_PGBOUNCER_MAX_DB_CONNECTIONS) $MIN_PGBOUNCER_MAX_DB_CONNECTIONS else $_pgb_max_db")

        # Pool size per database - ensures all databases can use their share without exceeding max_db_connections
        _pgb_pool_size=$(bc <<<"scale=0; $PGBOUNCER_MAX_DB_CONNECTIONS / $RHDH_DATABASE_COUNT" | sed 's,\..*,,')
        PGBOUNCER_DEFAULT_POOL_SIZE=$(bc <<<"if ($_pgb_pool_size < $MIN_PGBOUNCER_DEFAULT_POOL_SIZE) $MIN_PGBOUNCER_DEFAULT_POOL_SIZE else $_pgb_pool_size")

        PGBOUNCER_MAX_USER_CONNECTIONS=$(bc <<<"scale=0; $PGBOUNCER_MAX_DB_CONNECTIONS * 1.2" | sed 's,\..*,,')

        # Note: With pool_mode=transaction, connections are quickly returned to the pool after each transaction.
        # This allows efficient sharing even when pool_size * databases > max_db_connections,
        # as long as concurrent transactions don't exceed the limit simultaneously.
        # The reserve_pool provides additional burst capacity for ~30 plugins (reserve_pool_size=10, reserve_pool_timeout=5s).

        log_info "Database connection sizing (RHDH_DEPLOYMENT_REPLICAS=$RHDH_DEPLOYMENT_REPLICAS, RHDH_DB_REPLICAS=$RHDH_DB_REPLICAS, PGBOUNCER_REPLICAS=$PGBOUNCER_REPLICAS): RHDH_DB_MAX_CONNECTIONS=$RHDH_DB_MAX_CONNECTIONS, PGBOUNCER_MAX_CLIENT_CONNECTIONS=$PGBOUNCER_MAX_CLIENT_CONNECTIONS, PGBOUNCER_MAX_DB_CONNECTIONS=$PGBOUNCER_MAX_DB_CONNECTIONS, PGBOUNCER_DEFAULT_POOL_SIZE=$PGBOUNCER_DEFAULT_POOL_SIZE, PGBOUNCER_MAX_USER_CONNECTIONS=$PGBOUNCER_MAX_USER_CONNECTIONS"
    fi

    export POSTGRES_USER POSTGRES_PASSWORD POSTGRES_DATABASE_NAME POSTGRES_HOST POSTGRES_PORT

    if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
        # CloudNativePG has one app role. Crunchy uses "rhdh" when PgBouncer is enabled.
        POSTGRES_USER="rhdh-postgresql-cluster"
        POSTGRES_HOST="rhdh-postgresql-cluster-rw"
    elif [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
        POSTGRES_HOST="rhdh-postgresql-cluster-pgbouncer"
        POSTGRES_USER=rhdh
    else
        POSTGRES_HOST="rhdh-postgresql-cluster-primary"
        POSTGRES_USER="rhdh-postgresql-cluster"
    fi
    POSTGRES_DATABASE_NAME="${POSTGRES_USER}"
    POSTGRES_PORT=5432

    if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
        envsubst <template/backstage/rhdh-db/cloudnative-pg-cluster.yaml >|"$TMP_DIR/postgres-cluster.yaml"

        if [ -n "${RHDH_DB_RESOURCES_CPU_LIMITS}" ]; then yq -i '.spec.resources.limits.cpu = "'"${RHDH_DB_RESOURCES_CPU_LIMITS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi
        if [ -n "${RHDH_DB_RESOURCES_MEMORY_LIMITS}" ]; then yq -i '.spec.resources.limits.memory = "'"${RHDH_DB_RESOURCES_MEMORY_LIMITS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi
        if [ -n "${RHDH_DB_RESOURCES_CPU_REQUESTS}" ]; then yq -i '.spec.resources.requests.cpu = "'"${RHDH_DB_RESOURCES_CPU_REQUESTS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi
        if [ -n "${RHDH_DB_RESOURCES_MEMORY_REQUESTS}" ]; then yq -i '.spec.resources.requests.memory = "'"${RHDH_DB_RESOURCES_MEMORY_REQUESTS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi
        if [ -n "${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS}" ]; then yq -i '.spec.resources.limits.ephemeral-storage = "'"${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi
        if [ -n "${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS}" ]; then yq -i '.spec.resources.requests.ephemeral-storage = "'"${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi

        if ${PSQL_LOG}; then
            log_info "Setting up PostgreSQL logging via CloudNativePG Cluster"
            yq -i '.spec.postgresql.parameters |= . + {"log_min_duration_statement": "'"${LOG_MIN_DURATION_STATEMENT}"'"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.postgresql.parameters |= . + {"log_min_duration_sample": "'"${LOG_MIN_DURATION_SAMPLE}"'"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.postgresql.parameters |= . + {"log_statement_sample_rate": "'"${LOG_STATEMENT_SAMPLE_RATE}"'"}' "$TMP_DIR/postgres-cluster.yaml"
        fi
        if ${PSQL_EXPORT}; then
            log_info "Setting up PostgreSQL tracking via CloudNativePG Cluster"
            yq -i '.spec.postgresql.parameters |= . + {"track_io_timing": "on"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.postgresql.parameters |= . + {"track_wal_io_timing": "on"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.postgresql.parameters |= . + {"track_functions": "all"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.postgresql.parameters |= . + {"stats_fetch_consistency": "cache"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.postgresql.parameters |= . + {"shared_preload_libraries": "pgaudit,auto_explain,pg_stat_statements"}' "$TMP_DIR/postgres-cluster.yaml"
        fi
    else
        # Create ConfigMap with SQL to grant permissions to rhdh user on public schema
        # Required for PostgreSQL 15+ where public schema CREATE is not granted by default
        #$clin create configmap rhdh-db-init-sql --from-literal=init.sql="ALTER SCHEMA public OWNER TO ${POSTGRES_USER}; GRANT ALL ON SCHEMA public TO ${POSTGRES_USER};" --dry-run=client -o yaml | $clin apply -f -

        envsubst <template/backstage/rhdh-db/postgres-cluster.yaml >|"$TMP_DIR/postgres-cluster.yaml"

        # Build the patch for PostgresCluster CR to persist config across restarts
        if ${PSQL_LOG}; then
            log_info "Setting up PostgreSQL logging via PostgresCluster CR"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"log_min_duration_statement": "'"${LOG_MIN_DURATION_STATEMENT}"'"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"log_min_duration_sample": "'"${LOG_MIN_DURATION_SAMPLE}"'"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"log_statement_sample_rate": "'"${LOG_STATEMENT_SAMPLE_RATE}"'"}' "$TMP_DIR/postgres-cluster.yaml"
        fi
        if ${PSQL_EXPORT}; then
            log_info "Setting up PostgreSQL tracking via PostgresCluster CR"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"track_io_timing": "on"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"track_wal_io_timing": "on"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"track_functions": "all"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"stats_fetch_consistency": "cache"}' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.patroni.dynamicConfiguration.postgresql.parameters |= . + {"shared_preload_libraries": "pgaudit,auto_explain,pg_stat_statements"}' "$TMP_DIR/postgres-cluster.yaml"
        fi

        if [ -n "${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS}" ]; then yq -i '.spec.instances[0].resources.limits.ephemeral-storage = "'"${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi
        if [ -n "${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS}" ]; then yq -i '.spec.instances[0].resources.requests.ephemeral-storage = "'"${RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS}"'"' "$TMP_DIR/postgres-cluster.yaml"; fi

        if [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
            yq -i '.spec.users |= . + [{"name": "'"$POSTGRES_USER"'", "databases": ["'"$POSTGRES_DATABASE_NAME"'"], "options": "NOSUPERUSER CREATEDB"}]' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.users |= . + [{"name": "sonataflow", "databases": [], "options": "NOSUPERUSER CREATEDB"}]' "$TMP_DIR/postgres-cluster.yaml"
        else
            yq -i 'del(.spec.proxy)' "$TMP_DIR/postgres-cluster.yaml"
            yq -i '.spec.users |= . + [{"name": "'"$POSTGRES_USER"'", "databases": ["'"$POSTGRES_DATABASE_NAME"'"], "options": "SUPERUSER"}]' "$TMP_DIR/postgres-cluster.yaml"
        fi
    fi

    $clin apply -f "$TMP_DIR/postgres-cluster.yaml"
    wait_for_rhdh_db_to_start

    if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
        POSTGRES_PASSWORD=$($clin get secret "rhdh-postgresql-cluster-app" -o jsonpath='{.data.password}' | base64 -d)
    else
        POSTGRES_PASSWORD=$($clin get secret "rhdh-postgresql-cluster-pguser-$POSTGRES_USER" -o jsonpath='{.data.password}' | base64 -d)
    fi

    $clin create secret generic rhdh-db-credentials --from-literal=POSTGRES_USER="$POSTGRES_USER" --from-literal=POSTGRES_PASSWORD="$POSTGRES_PASSWORD" --from-literal=POSTGRES_DATABASE_NAME="$POSTGRES_DATABASE_NAME" --from-literal=POSTGRES_HOST="$POSTGRES_HOST" --from-literal=POSTGRES_PORT="$POSTGRES_PORT" --dry-run=client -o yaml | $clin apply -f -

    # The sonataflow role exists only on Crunchy when PgBouncer is enabled.
    if ${ENABLE_ORCHESTRATOR} && [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
        POSTGRES_SONATAFLOW_PASSWORD=$($clin get secret "rhdh-postgresql-cluster-pguser-sonataflow" -o jsonpath='{.data.password}' | base64 -d)
        $clin create secret generic rhdh-db-sonataflow-credentials --from-literal=POSTGRES_USER="sonataflow" --from-literal=POSTGRES_PASSWORD="$POSTGRES_SONATAFLOW_PASSWORD" --from-literal=POSTGRES_DATABASE_NAME="sonataflow" --from-literal=POSTGRES_HOST="$POSTGRES_HOST" --from-literal=POSTGRES_PORT="$POSTGRES_PORT" --dry-run=client -o yaml | $clin apply -f -
    fi
}

delete_rhdh_db_objects() {
    # Remove both vendors. Test runs switch RHDH_DB_VENDOR in the same namespace,
    # and the previous operator would otherwise keep its cluster.
    log_info "Deleting RHDH database resources for crunchy-postgres and cloudnative-pg"
    if $cli get crd postgresclusters.postgres-operator.crunchydata.com >/dev/null 2>&1; then
        $clin delete postgrescluster.postgres-operator.crunchydata.com rhdh-postgresql-cluster --ignore-not-found=true --wait
    fi
    if $cli get crd clusters.postgresql.cnpg.io >/dev/null 2>&1; then
        $clin delete cluster.postgresql.cnpg.io rhdh-postgresql-cluster --ignore-not-found=true --wait
    fi
    $clin delete deployment rhdh-postgresql-cluster-pgbouncer --ignore-not-found=true --wait
    $clin delete statefulset -l postgres-operator.crunchydata.com/cluster=rhdh-postgresql-cluster --ignore-not-found=true --wait
    $clin delete subscription.operators.coreos.com crunchy-postgres-operator --ignore-not-found=true --wait
    $clin delete subscription.operators.coreos.com cloudnative-pg --ignore-not-found=true --wait
    $clin delete csv -l "operators.coreos.com/crunchy-postgres-operator.${RHDH_NAMESPACE}" --ignore-not-found=true --wait
    $clin delete csv -l "operators.coreos.com/cloudnative-pg.${RHDH_NAMESPACE}" --ignore-not-found=true --wait
    $clin delete deployment pgo --ignore-not-found=true --wait
    $clin delete deployment cnpg-controller-manager --ignore-not-found=true --wait
}

delete_rhdh_db() {
    delete_rhdh_db_objects
    $clin delete secret rhdh-db-credentials --ignore-not-found=true --wait
    $clin delete secret rhdh-db-sonataflow-credentials --ignore-not-found=true --wait
    $clin delete configmap rhdh-db-init-sql --ignore-not-found=true --wait
}

plugins=("backstage_plugin_permission" "backstage_plugin_auth" "backstage_plugin_catalog" "backstage_plugin_scaffolder" "backstage_plugin_search" "backstage_plugin_app")

psql_debug_cleanup() {
    log_info "Removing PostgreSQL debug"
    helm uninstall pg-exporter -n "${RHDH_NAMESPACE}" --ignore-not-found=true --wait
    for plugin in "${plugins[@]}"; do
        helm uninstall "${plugin//_/-}" -n "${RHDH_NAMESPACE}" --ignore-not-found=true --wait
    done
}

# shellcheck disable=SC2016,SC1001,SC2086
psql_debug() {
    if ${PSQL_EXPORT}; then
        log_info "Debugging PostgreSQL"
        if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
            wait_for_cnpg_primary
            psql_db_pod=$($clin get pod -l cnpg.io/instanceRole=primary -o jsonpath='{.items[0].metadata.name}')
        else
            wait_to_exist "$RHDH_NAMESPACE" "statefulset" "rhdh-postgresql-cluster-primary" 300
            psql_db_ss=$($clin get statefulset -o name | grep rhdh-postgresql-cluster-primary | sed 's/statefulset.apps\///')
            psql_db_pod="${psql_db_ss}-0"
        fi
        log_info "Setting up PostgreSQL metrics exporter"
        $clin exec "${psql_db_pod}" -- sh -c 'psql -c "CREATE EXTENSION pg_stat_statements;"'

        helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
        export POSTGRES_HOST POSTGRES_PORT POSTGRES_USER POSTGRES_PASSWORD POSTGRES_DATABASE_NAME POSTGRES_EXPORTER_UID
        if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ]; then
            POSTGRES_HOST=rhdh-postgresql-cluster-rw
        else
            POSTGRES_HOST=rhdh-postgresql-cluster-primary
        fi
        POSTGRES_PORT=$($clin get secret "rhdh-db-credentials" -o jsonpath='{.data.POSTGRES_PORT}' | base64 -d)
        POSTGRES_USER=$($clin get secret "rhdh-db-credentials" -o jsonpath='{.data.POSTGRES_USER}' | base64 -d)
        POSTGRES_PASSWORD=$($clin get secret "rhdh-db-credentials" -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d)
        POSTGRES_DATABASE_NAME=$($clin get secret "rhdh-db-credentials" -o jsonpath='{.data.POSTGRES_DATABASE_NAME}' | base64 -d)
        POSTGRES_EXPORTER_UID=$(oc get namespace "${RHDH_NAMESPACE}" -o go-template='{{ index .metadata.annotations "openshift.io/sa.scc.supplemental-groups" }}' | cut -d '/' -f 1)
        envsubst '${POSTGRES_HOST} ${POSTGRES_PORT} ${POSTGRES_USER} ${POSTGRES_PASSWORD} ${POSTGRES_EXPORTER_UID}' <template/postgres-exporter/chart-values.yaml >"$TMP_DIR/pg-exporter.yaml"
        helm install pg-exporter prometheus-community/prometheus-postgres-exporter -n "${RHDH_NAMESPACE}" -f "$TMP_DIR/pg-exporter.yaml"
        for plugin in "${plugins[@]}"; do
            export POSTGRES_DATABASE_NAME=$plugin
            envsubst '${POSTGRES_HOST} ${POSTGRES_PORT} ${POSTGRES_USER} ${POSTGRES_PASSWORD} ${POSTGRES_DATABASE_NAME} ${POSTGRES_EXPORTER_UID}' <template/postgres-exporter/values-template.yaml >"${TMP_DIR}/${plugin}.yaml"
            helm_name=${plugin//_/-}
            helm install "${helm_name}" prometheus-community/prometheus-postgres-exporter -n "${RHDH_NAMESPACE}" -f "${TMP_DIR}/${plugin}.yaml"
        done

        log_info "Setting up PostgreSQL monitoring"
        plugins=("pg-exporter" "backstage-plugin-permission" "backstage-plugin-auth" "backstage-plugin-catalog" "backstage-plugin-scaffolder" "backstage-plugin-search" "backstage-plugin-app")
        for plugin in "${plugins[@]}"; do
            export PG_LABEL=$plugin
            envsubst '${PG_LABEL} ${RHDH_NAMESPACE}' <template/postgres-exporter/service-monitor-template.yaml >"${TMP_DIR}/${plugin}-monitor.yaml"
            $clin apply -f "${TMP_DIR}/${plugin}-monitor.yaml"
        done
    fi
}

###############################################################################
# Section 6: RHDH Deployment
###############################################################################

setup_rbac_policy_from_url() {
    log_info "Setting up RBAC policy from URL: $RBAC_POLICY_FILE_URL"

    # Create PVC for RBAC policy
    log_info "Creating PVC for RBAC policy"
    envsubst <template/backstage/helm/rbac-policy-pvc.yaml | $clin apply -f -

    # Delete previous job if exists
    $clin delete job rbac-policy-download --ignore-not-found=true --wait

    # Create and run the download job
    log_info "Creating RBAC policy download job"
    envsubst <template/backstage/helm/rbac-policy-download-job.yaml | $clin apply -f -

    # Wait for PVC to be bound (happens once the job pod is scheduled)
    log_info "Waiting for RBAC policy PVC to be bound"
    $clin wait --for=jsonpath='{.status.phase}'=Bound pvc/rbac-policy-pvc --timeout=120s || {
        log_warn "PVC not bound yet, checking status..."
        $clin get pvc rbac-policy-pvc -o yaml
    }

    # Wait for the job to complete
    log_info "Waiting for RBAC policy download job to complete"
    $clin wait --for=condition=complete job/rbac-policy-download --timeout=300s || {
        log_error "RBAC policy download job failed"
        $clin logs job/rbac-policy-download
        return 1
    }

    log_info "RBAC policy download job completed successfully"
    $clin logs job/rbac-policy-download
}

delete_rbac_policy_pvc() {
    log_info "Deleting RBAC policy PVC and related resources"
    $clin delete job rbac-policy-download --ignore-not-found=true --wait
    $clin delete pvc rbac-policy-pvc --ignore-not-found=true --wait
}

restart_rhdh_deployment() {
    replica_count=${1:-1}
    if [ "$INSTALL_METHOD" == "helm" ]; then
        rhdh_deployment="${RHDH_HELM_RELEASE_NAME}-developer-hub"
    elif [ "$INSTALL_METHOD" == "olm" ]; then
        rhdh_deployment="backstage-developer-hub"
    fi
    wait_to_exist "${RHDH_NAMESPACE}" "deployment" "${rhdh_deployment}$" 300
    $clin scale deployment "$rhdh_deployment" --replicas=0
    for ((replicas = 1; replicas <= replica_count; replicas++)); do
        log_info "Scaling developer-hub deployment to $replicas/$replica_count replicas"
        $clin scale deployment "$rhdh_deployment" --replicas=$replicas
        sleep 1m
    done
    wait_timeout=${RHDH_STARTUP_TIMEOUT_SECONDS:-$((600 * replica_count))}
    wait_to_start deployment "$rhdh_deployment" 300 "$wait_timeout"
}

# shellcheck disable=SC2016,SC1004
install_rhdh_with_helm() {
    chart_values_template=template/backstage/helm/chart-values.yaml
    if [ -n "${RHDH_IMAGE_REGISTRY}${RHDH_IMAGE_REPO}${RHDH_IMAGE_TAG}" ]; then
        echo "Using '$RHDH_IMAGE_REGISTRY/$RHDH_IMAGE_REPO:$RHDH_IMAGE_TAG' image for RHDH"
        chart_values_template=template/backstage/helm/chart-values.image-override.yaml
    fi
    version_arg=""
    chart_origin=$RHDH_HELM_REPO
    if [ -n "${RHDH_HELM_CHART_VERSION}" ]; then
        version_arg="--version $RHDH_HELM_CHART_VERSION"
        chart_origin="$chart_origin@$RHDH_HELM_CHART_VERSION"
    fi

    cp "$chart_values_template" "$TMP_DIR/chart-values.temp.yaml"

    # OAuth2 Proxy
    log_info "Setting up OAuth2 Proxy"
    if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        log_info "Setting up OAuth2 Proxy container"
        yq -i '. |= . + load("template/backstage/helm/oauth2-container-patch.yaml")' "$TMP_DIR/chart-values.temp.yaml"
        log_info "Setting up OAuth2 Proxy service extra ports"
        yq -i '.service.extraPorts |= . + [{"name": "oauth2-proxy", "port": 4180, "targetPort": 4180}]' "$TMP_DIR/chart-values.temp.yaml"
        log_info "Setting up OAuth2 Proxy route target port"
        yq -i '.openshift.route.targetPort = "oauth2-proxy"' "$TMP_DIR/chart-values.temp.yaml"
        log_info "Enabling oauth2-proxy auth backend dynamic plugin"
        envsubst <template/backstage/helm/oauth2-proxy-auth-plugin-patch.yaml >"$TMP_DIR/oauth2-proxy-auth-plugin-patch.yaml"
        yq -i '.dynamicPlugins.plugins |= . + load("'"$TMP_DIR/oauth2-proxy-auth-plugin-patch.yaml"'")' "$TMP_DIR/chart-values.temp.yaml"
    fi

    # RBAC
    if ${ENABLE_RBAC}; then
        log_info "Setting up RBAC"
        yq -i '. |= . + load("template/backstage/helm/extravolume-patch-rbac-pvc.yaml")' "$TMP_DIR/chart-values.temp.yaml"
        yq -i '.dynamicPlugins.plugins |= . + load("template/backstage/helm/rbac-plugin-patch.yaml")' "$TMP_DIR/chart-values.temp.yaml"
    fi

    # Dynamic plugins root volume
    if [ "${CATALOG_TAB_N_COUNT}" -gt 0 ] || [ "${PAGE_N_COUNT}" -gt 0 ]; then
        log_info "Setting up dynamic plugins root volume to 10Gi"
        yq '.dynamicPlugins.volume.ephemeral.resources.requests.storage = "10Gi"' -i "$TMP_DIR/chart-values.temp.yaml"
    fi

    # Page N dynamic plugins
    export PAGE_N
    rm -rvf "$TMP_DIR/page-n-plugin-patch.yaml"
    if [ "${PAGE_N_COUNT}" -gt 0 ]; then
        for ((PAGE_N = 1; PAGE_N <= PAGE_N_COUNT; ++PAGE_N)); do
            log_info "Setting up Page ${PAGE_N}/${PAGE_N_COUNT} dynamic plugin"
            envsubst '${DYNAMIC_PLUGIN_BS_VERSION} ${PAGE_N}' <template/backstage/helm/page-n-plugin-patch.yaml >>"$TMP_DIR/page-n-plugin-patch.yaml"
        done
        yq -i '.dynamicPlugins.plugins |= . + load("'"$TMP_DIR/page-n-plugin-patch.yaml"'")' "$TMP_DIR/chart-values.temp.yaml"
    fi

    export CATALOG_TAB_N
    rm -rvf "$TMP_DIR/catalog-tab-n-plugin-patch.yaml"
    # Catalog tab N dynamic plugins
    if [ "${CATALOG_TAB_N_COUNT}" -gt 0 ]; then
        for ((CATALOG_TAB_N = 1; CATALOG_TAB_N <= CATALOG_TAB_N_COUNT; ++CATALOG_TAB_N)); do
            log_info "Setting up Catalog tab ${CATALOG_TAB_N}/${CATALOG_TAB_N_COUNT} dynamic plugin"
            envsubst '${DYNAMIC_PLUGIN_BS_VERSION} ${CATALOG_TAB_N}' <template/backstage/helm/catalog-tab-n-plugin-patch.yaml >>"$TMP_DIR/catalog-tab-n-plugin-patch.yaml"
        done
        yq -i '.dynamicPlugins.plugins |= . + load("'"$TMP_DIR/catalog-tab-n-plugin-patch.yaml"'")' "$TMP_DIR/chart-values.temp.yaml"
    fi

    # Pod affinity for multiple replicas to schedule on same node
    if [ "${RHDH_DEPLOYMENT_REPLICAS}" -gt 1 ]; then
        log_info "Applying pod affinity for multiple replicas to schedule on same node"
        yq -i '. |= . + load("template/backstage/helm/pod-affinity-patch.yaml")' "$TMP_DIR/chart-values.temp.yaml"
    fi

    # Override catalog index image
    if [ -n "${RHDH_CATALOG_INDEX_IMAGE_REGISTRY}${RHDH_CATALOG_INDEX_IMAGE_REPO}${RHDH_CATALOG_INDEX_IMAGE_TAG}" ]; then
        log_info "Overriding catalog index image to $RHDH_CATALOG_INDEX_IMAGE_REGISTRY/$RHDH_CATALOG_INDEX_IMAGE_REPO:$RHDH_CATALOG_INDEX_IMAGE_TAG"
        yq -i '.catalogIndex.image.registry = "'"$RHDH_CATALOG_INDEX_IMAGE_REGISTRY"'"' "$TMP_DIR/chart-values.temp.yaml"
        yq -i '.catalogIndex.image.repository = "'"$RHDH_CATALOG_INDEX_IMAGE_REPO"'"' "$TMP_DIR/chart-values.temp.yaml"
        yq -i '.catalogIndex.image.tag = "'"$RHDH_CATALOG_INDEX_IMAGE_TAG"'"' "$TMP_DIR/chart-values.temp.yaml"
    fi

    log_info "Installing RHDH Helm chart $RHDH_HELM_RELEASE_NAME from $chart_origin in $RHDH_NAMESPACE namespace"

    envsubst \
        '${OPENSHIFT_APP_DOMAIN} \
            ${RHDH_HELM_RELEASE_NAME} \
            ${RHDH_HELM_CHART} \
            ${RHDH_DEPLOYMENT_REPLICAS} \
            ${RHDH_DB_REPLICAS} \
            ${RHDH_DB_MAX_CONNECTIONS} \
            ${RHDH_DB_STORAGE} \
            ${RHDH_IMAGE_REGISTRY} \
            ${RHDH_IMAGE_REPO} \
            ${RHDH_IMAGE_TAG} \
            ${RHDH_NAMESPACE} \
            ${RHDH_METRIC} \
            ${RHDH_LOG_LEVEL} \
            ${RHDH_BASE_VERSION} \
            ${COOKIE_SECRET} \
            ' <"$TMP_DIR/chart-values.temp.yaml" >"$TMP_DIR/chart-values.yaml"

    # HTTP/2: bake Caddy public URL into chart values (leaves default templates unchanged).
    if [ "${ENABLE_HTTP2_PROXY}" == "true" ]; then
        http2_bake_helm_chart_values "$TMP_DIR/chart-values.yaml"
    fi

    # Orchestrator
    if ${ENABLE_ORCHESTRATOR}; then
        log_info "Enabling orchestrator plugins"
        yq -i '.orchestrator.enabled = true' "$TMP_DIR/chart-values.yaml"
        yq -i ".orchestrator.sonataflowPlatform.externalDB.host=\"${POSTGRES_HOST}\"" "$TMP_DIR/chart-values.yaml"
        yq -i ".orchestrator.sonataflowPlatform.externalDB.port=\"${POSTGRES_PORT}\"" "$TMP_DIR/chart-values.yaml"
        if [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
            yq -i '.orchestrator.sonataflowPlatform.externalDB.existingSecret="rhdh-db-sonataflow-credentials"' "$TMP_DIR/chart-values.yaml"
        else
            yq -i '.orchestrator.sonataflowPlatform.externalDB.existingSecret="rhdh-db-credentials"' "$TMP_DIR/chart-values.yaml"
        fi
        yq -i '.orchestrator.sonataflowPlatform.externalDB.name="postgres"' "$TMP_DIR/chart-values.yaml"
        # Orchestrator plugin workaround
        envsubst '${RHDH_NAMESPACE}' <template/backstage/helm/orchestrator-plugin-patch.yaml >"$TMP_DIR/orchestrator-plugin-patch.yaml"
        yq -i '.orchestrator.plugins = load("'"$TMP_DIR/orchestrator-plugin-patch.yaml"'")' "$TMP_DIR/chart-values.yaml"
    fi

    # RHDH resources
    log_info "Setting up RHDH resources"
    if [ -n "${RHDH_RESOURCES_CPU_REQUESTS}" ]; then yq -i '.resources.requests.cpu = "'"${RHDH_RESOURCES_CPU_REQUESTS}"'"' "$TMP_DIR/chart-values.yaml"; fi
    if [ -n "${RHDH_RESOURCES_CPU_LIMITS}" ]; then yq -i '.resources.limits.cpu = "'"${RHDH_RESOURCES_CPU_LIMITS}"'"' "$TMP_DIR/chart-values.yaml"; fi
    if [ -n "${RHDH_RESOURCES_MEMORY_REQUESTS}" ]; then yq -i '.resources.requests.memory = "'"${RHDH_RESOURCES_MEMORY_REQUESTS}"'"' "$TMP_DIR/chart-values.yaml"; fi
    if [ -n "${RHDH_RESOURCES_MEMORY_LIMITS}" ]; then yq -i '.resources.limits.memory = "'"${RHDH_RESOURCES_MEMORY_LIMITS}"'"' "$TMP_DIR/chart-values.yaml"; fi
    if [ -n "${RHDH_RESOURCES_EPHEMERAL_STORAGE_REQUESTS}" ]; then yq -i '.resources.requests.ephemeral-storage = "'"${RHDH_RESOURCES_EPHEMERAL_STORAGE_REQUESTS}"'"' "$TMP_DIR/chart-values.yaml"; fi
    if [ -n "${RHDH_RESOURCES_EPHEMERAL_STORAGE_LIMITS}" ]; then yq -i '.resources.limits.ephemeral-storage = "'"${RHDH_RESOURCES_EPHEMERAL_STORAGE_LIMITS}"'"' "$TMP_DIR/chart-values.yaml"; fi
    if [ -n "${RHDH_NODEJS_MAX_HEAP_SIZE}" ]; then
        yq -i '.extraEnv |= . + [{"name": "NODE_OPTIONS", "value": "--max-old-space-size='"${RHDH_NODEJS_MAX_HEAP_SIZE}"'"}]' "$TMP_DIR/chart-values.yaml"
    fi
    if ${ENABLE_PROFILING}; then
        log_info "Setting up NodeJS Profiling"
        yq -i '.commandOverride = ["node","--prof","--logfile=/tmp/rhdh-v8.log","--no-logfile-per-isolate","--heapsnapshot-signal=SIGUSR2","--diagnostic-dir=/tmp","--require","./instrumentation.js","packages/backend"]' "$TMP_DIR/chart-values.yaml"
        yq -i '.argsOverride = ["--config", "app-config.yaml", "--config", "app-config.example.yaml", "--config", "app-config.example.production.yaml"] + (.argsOverride // [])' "$TMP_DIR/chart-values.yaml"
    fi

    log_info "Setting up relaxed liveness/readiness probes for large LDAP sync tolerance"
    failureThreshold=$(bc -l <<<"scale=0; v = ($API_COUNT + $COMPONENT_COUNT + $BACKSTAGE_USER_COUNT + $GROUP_COUNT) / 2000; if (v < 1) 1 else v")
    yq -i '.readinessProbe |= {"httpGet":{"path":"/healthcheck","port":7007,"scheme":"HTTP"},"initialDelaySeconds":60,"timeoutSeconds":5,"periodSeconds":60,"successThreshold":1,"failureThreshold":'"$failureThreshold"'}' "$TMP_DIR/chart-values.yaml"
    yq -i '.livenessProbe |= {"httpGet":{"path":"/healthcheck","port":7007,"scheme":"HTTP"},"initialDelaySeconds":60,"timeoutSeconds":5,"periodSeconds":60,"successThreshold":1,"failureThreshold":'"$failureThreshold"'}' "$TMP_DIR/chart-values.yaml"

    # RHDH database connection
    yq -i '.externalDatabase.host = "'"${POSTGRES_HOST}"'"' "$TMP_DIR/chart-values.yaml"
    yq -i '.externalDatabase.port = '"${POSTGRES_PORT}" "$TMP_DIR/chart-values.yaml"
    yq -i '.externalDatabase.user = "'"${POSTGRES_USER}"'"' "$TMP_DIR/chart-values.yaml"

    # Initial RHDH replicas to 1 before scaling up
    yq -i '.replicaCount = 1' "$TMP_DIR/chart-values.yaml"

    # Install RHDH Helm chart
    #shellcheck disable=SC2086
    helm upgrade "${RHDH_HELM_RELEASE_NAME}" -i "${RHDH_HELM_REPO}" ${version_arg} -n "${RHDH_NAMESPACE}" --values "$TMP_DIR/chart-values.yaml"

    if ${ENABLE_ORCHESTRATOR}; then
        wait_to_start deployment "sonataflow-platform-data-index-service" 300 300
        wait_to_start deployment "sonataflow-platform-jobs-service" 300 300
        install_workflows
    fi

    wait_to_exist "${RHDH_NAMESPACE}" "deployment" "${RHDH_HELM_RELEASE_NAME}-developer-hub$" 300

    # Patch deployment strategy to start replicas one by one
    log_info "Patching RHDH deployment strategy for sequential replica startup"
    $clin patch deployment "${RHDH_HELM_RELEASE_NAME}-developer-hub" --type='merge' -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'

    if [[ ${ENABLE_ORCHESTRATOR} == "true" && "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
        patch_sonataflow_flyway
    fi
    restart_rhdh_deployment "$RHDH_DEPLOYMENT_REPLICAS"

    return $?
}

install_rhdh_with_olm() {
    $clin create cm app-config-backend-secret --from-file=template/backstage/olm/app-config.rhdh.backend-secret.yaml
    mark_resource_for_rhdh cm app-config-backend-secret

    $clin create cm app-config-rhdh-db --from-file=template/backstage/olm/app-config.rhdh.db.yaml
    mark_resource_for_rhdh cm app-config-rhdh-db

    export RHDH_URL
    if [ "$AUTH_PROVIDER" == "keycloak" ]; then
        RHDH_URL="https://rhdh-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}"
    else
        RHDH_URL="http://backstage-developer-hub-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}"
    fi
    # shellcheck disable=SC2016
    envsubst '${RHDH_URL}' <template/backstage/olm/app-config.rhdh.urls.yaml >"$TMP_DIR/app-config.rhdh.urls.yaml"
    $clin create cm app-config-rhdh-urls --from-file="$TMP_DIR/app-config.rhdh.urls.yaml"
    mark_resource_for_rhdh configmap app-config-rhdh-urls

    cp template/backstage/olm/dynamic-plugins.configmap.yaml "$TMP_DIR/dynamic-plugins.configmap.yaml"
    if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        # shellcheck disable=SC2016
        envsubst <template/backstage/olm/oauth2-proxy-auth-plugin-patch.yaml >>"$TMP_DIR/dynamic-plugins.configmap.yaml"
    fi
    if ${ENABLE_RBAC}; then
        cat template/backstage/olm/rbac-plugin-patch.yaml >>"$TMP_DIR/dynamic-plugins.configmap.yaml"
    fi
    if ${ENABLE_DEV_SANDBOX_CATALOG_PLUGIN}; then
        cat template/backstage/olm/dev-sandbox/dev-sandbox-catalog-plugin-patch.yaml >>"$TMP_DIR/dynamic-plugins.configmap.yaml"
    fi
    $clin apply -f "$TMP_DIR/dynamic-plugins.configmap.yaml"
    mark_resource_for_rhdh cm dynamic-plugins-rhdh
    mark_resource_for_rhdh cm app-config-rhdh
    if [ "$AUTH_PROVIDER" == "keycloak" ]; then
        mark_resource_for_rhdh secret keycloak-client-secret-backstage
    fi
    mark_resource_for_rhdh secret rhdh-db-credentials
    mark_resource_for_rhdh secret rhdh-backend-secret
    mark_resource_for_rhdh cm app-config-backend-secret
    set -x

    if [ -n "${RHDH_IMAGE_REGISTRY}${RHDH_IMAGE_REPO}${RHDH_IMAGE_TAG}" ]; then
        rhdh_image="${RHDH_IMAGE_REGISTRY}/${RHDH_IMAGE_REPO}:${RHDH_IMAGE_TAG}"
        echo "Using '$rhdh_image' image for RHDH"
    else
        rhdh_image=""
    fi
    OLM_CHANNEL="${RHDH_OLM_CHANNEL}" UPSTREAM_IIB="${RHDH_OLM_INDEX_IMAGE}" NAMESPACE_SUBSCRIPTION="${RHDH_OPERATOR_NAMESPACE}" WATCH_EXT_CONF="${RHDH_OLM_WATCH_EXT_CONF}" ENABLE_CACHE_LABEL_FILTER="${RHDH_OLM_ENABLE_CACHE_LABEL_FILTER}" RHDH_IMAGE="${rhdh_image}" ./install-rhdh-catalog-source.sh --install-operator "${RHDH_OLM_OPERATOR_PACKAGE:-rhdh}"
    set +x
    wait_for_crd backstages.rhdh.redhat.com

    if [ "$AUTH_PROVIDER" == "keycloak" ]; then
        envsubst <template/backstage/olm/rhdh-oauth2.deployment.yaml >"$TMP_DIR/rhdh-oauth2.deployment.yaml"
        $clin apply -f "$TMP_DIR/rhdh-oauth2.deployment.yaml"
    fi

    backstage_yaml="$TMP_DIR/backstage.yaml"
    envsubst <template/backstage/olm/backstage.yaml >"$backstage_yaml"
    if [ -n "${RHDH_CATALOG_INDEX_IMAGE_REGISTRY}${RHDH_CATALOG_INDEX_IMAGE_REPO}${RHDH_CATALOG_INDEX_IMAGE_TAG}" ]; then
        log_info "Overriding catalog index image to $RHDH_CATALOG_INDEX_IMAGE_REGISTRY/$RHDH_CATALOG_INDEX_IMAGE_REPO:$RHDH_CATALOG_INDEX_IMAGE_TAG"
        catalog_index_image="${RHDH_CATALOG_INDEX_IMAGE_REGISTRY}/${RHDH_CATALOG_INDEX_IMAGE_REPO}:${RHDH_CATALOG_INDEX_IMAGE_TAG}"
        yq -i '(.spec.deployment.patch.spec.template.spec.initContainers[] | select(.name == "install-dynamic-plugins")).env += [{"name": "CATALOG_INDEX_IMAGE", "value": "'"$catalog_index_image"'"}]' "$backstage_yaml"
    fi
    if ${ENABLE_RBAC}; then
        # Patch backstage deployment to mount rbac-policy PVC if setup_rbac_policy_from_url was used
        log_info "Patching backstage deployment to mount rbac-policy PVC"
        # Add volume if not already present
        if ! yq -e '.spec.deployment.patch.spec.template.spec.volumes[] | select(.name == "rbac-policy")' "$backstage_yaml" >/dev/null 2>&1; then
            yq -i '.spec.deployment.patch.spec.template.spec.volumes += [{"name": "rbac-policy", "persistentVolumeClaim": { "claimName": "rbac-policy-pvc" }}]' "$backstage_yaml"
        fi
        # Add volumeMount if not present for rbac-policy
        if ! yq -e '.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend") | .volumeMounts[] | select(.name == "rbac-policy")' "$backstage_yaml" >/dev/null 2>&1; then
            yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend") | .volumeMounts) += [{"name": "rbac-policy", "mountPath": "/opt/app-root/src/rbac"}]' "$backstage_yaml"

        fi
    fi
    # RHDH resources
    log_info "Setting up RHDH resources"
    if [ -n "${RHDH_RESOURCES_CPU_REQUESTS}" ]; then yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend")).resources.requests.cpu = "'"${RHDH_RESOURCES_CPU_REQUESTS}"'"' "$backstage_yaml"; fi
    if [ -n "${RHDH_RESOURCES_CPU_LIMITS}" ]; then yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend")).resources.limits.cpu = "'"${RHDH_RESOURCES_CPU_LIMITS}"'"' "$backstage_yaml"; fi
    if [ -n "${RHDH_RESOURCES_MEMORY_REQUESTS}" ]; then yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend")).resources.requests.memory = "'"${RHDH_RESOURCES_MEMORY_REQUESTS}"'"' "$backstage_yaml"; fi
    if [ -n "${RHDH_RESOURCES_MEMORY_LIMITS}" ]; then yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend")).resources.limits.memory = "'"${RHDH_RESOURCES_MEMORY_LIMITS}"'"' "$backstage_yaml"; fi
    if [ -n "${RHDH_NODEJS_MAX_HEAP_SIZE}" ]; then yq -i '(.spec.application.extraEnvs.envs) += [{"name": "NODE_OPTIONS", "value": "--max-old-space-size='"${RHDH_NODEJS_MAX_HEAP_SIZE}"'"}]' "$backstage_yaml"; fi

    if ${ENABLE_DEV_SANDBOX_CATALOG_PLUGIN}; then
        log_info "Applying dev-sandbox-catalog-plugin"
        envsubst <template/backstage/olm/dev-sandbox/dev-sandbox-catalog.rbac.yaml | $clin apply -f -
        yq -i '.spec.deployment.patch.spec.template.spec.serviceAccountName = "developer-hub"' "$backstage_yaml"
        # Add volume if not already present
        if ! yq -e '.spec.deployment.patch.spec.template.spec.volumes[] | select(.name == "kube-api-access")' "$backstage_yaml" >/dev/null 2>&1; then
            yq -i '.spec.deployment.patch.spec.template.spec.volumes += load("template/backstage/olm/dev-sandbox/dev-sandbox-catalog-plugin-volumes-patch.yaml")' "$backstage_yaml"
        fi
        # Add volumeMount if not present for kube-api-access
        if ! yq -e '.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend") | .volumeMounts[] | select(.name == "kube-api-access")' "$backstage_yaml" >/dev/null 2>&1; then
            yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend") | .volumeMounts) += load("template/backstage/olm/dev-sandbox/dev-sandbox-catalog-plugin-volumemounts-patch.yaml")' "$backstage_yaml"
        fi
        $clin create cm app-config-rhdh-dev-sandbox-catalog-plugin --from-file=template/backstage/olm/dev-sandbox/app-config.rhdh.dev-sandbox-catalog-plugin.yaml
        mark_resource_for_rhdh cm app-config-rhdh-dev-sandbox-catalog-plugin
        yq -i '.spec.application.appConfig.configMaps += [{"name": "app-config-rhdh-dev-sandbox-catalog-plugin", "key": "app-config.rhdh.dev-sandbox-catalog-plugin.yaml"}]' "$backstage_yaml"
    fi
    log_info "Setting up relaxed liveness/readiness probes for large LDAP sync tolerance"
    failureThreshold=$(bc -l <<<"scale=0; v = ($API_COUNT + $COMPONENT_COUNT + $BACKSTAGE_USER_COUNT + $GROUP_COUNT) / 2000; if (v < 1) 1 else v")
    yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend") | .readinessProbe) = {"httpGet":{"path":"/healthcheck","port":7007,"scheme":"HTTP"},"initialDelaySeconds":60,"timeoutSeconds":5,"periodSeconds":60,"successThreshold":1,"failureThreshold":'"$failureThreshold"'}' "$backstage_yaml"
    yq -i '(.spec.deployment.patch.spec.template.spec.containers[] | select(.name == "backstage-backend") | .livenessProbe) = {"httpGet":{"path":"/healthcheck","port":7007,"scheme":"HTTP"},"initialDelaySeconds":60,"timeoutSeconds":5,"periodSeconds":60,"successThreshold":1,"failureThreshold":'"$failureThreshold"'}' "$backstage_yaml"
    yq -i '(.spec.deployment.patch.spec.progressDeadlineSeconds) = '"${RHDH_STARTUP_TIMEOUT_SECONDS}"'' "$backstage_yaml"

    log_info "Installing network policies"
    $clin apply -f template/backstage/olm/network-policies.yaml
    $clin apply -f "$backstage_yaml"

    wait_for_rhdh_db_to_start
    wait_timeout=${RHDH_STARTUP_TIMEOUT_SECONDS:-$((600 * replica_count))}
    wait_to_start deployment "backstage-developer-hub" 300 "$wait_timeout"
    return $?
}

backstage_install() {
    log_info "Installing RHDH with install method: $INSTALL_METHOD"
    if [ "${ENABLE_HTTP2_PROXY}" == "true" ] && [ "${INSTALL_METHOD}" != "helm" ]; then
        log_error "ENABLE_HTTP2_PROXY is only supported with Helm (INSTALL_METHOD=helm)."
        log_error "Current INSTALL_METHOD=${INSTALL_METHOD}. Disable ENABLE_HTTP2_PROXY or use deploy-rhdh-helm."
        exit 1
    fi
    cp "template/backstage/app-config.yaml" "$TMP_DIR/app-config.yaml"
    if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        yq -i '. |= . + load("template/backstage/app-config-oauth2-proxy-patch.yaml")' "$TMP_DIR/app-config.yaml"
    else
        yq -i '. |= . + {"auth":{"providers":{"guest":{"dangerouslyAllowOutsideDevelopment":true}}}}' "$TMP_DIR/app-config.yaml"
    fi

    if ${ENABLE_ORCHESTRATOR}; then
        install_orchestrator_infra
    fi
    until envsubst <template/backstage/secret-rhdh-pull-secret.yaml | $clin apply -f -; do $clin delete secret rhdh-pull-secret --ignore-not-found=true; done
    if ${ENABLE_RBAC}; then yq -i '. |= . + load("template/backstage/'$INSTALL_METHOD'/app-rbac-patch.yaml")' "$TMP_DIR/app-config.yaml"; fi
    if ${PRE_LOAD_DB}; then
        echo "locations: []" >"$TMP_DIR/locations.yaml"
        create_objs
        yq -i '.catalog.locations |= . + load("'"$TMP_DIR/locations.yaml"'").locations' "$TMP_DIR/app-config.yaml"
    fi
    if [ -n "${CATALOG_REFRESH_INTERVAL_MINUTES}" ]; then
        yq -i '.catalog.processingInterval.hours = 0' "$TMP_DIR/app-config.yaml"
        yq -i '.catalog.processingInterval.minutes = '"${CATALOG_REFRESH_INTERVAL_MINUTES}"'' "$TMP_DIR/app-config.yaml"
        yq -i '.catalog.providers.ldapOrg.default.schedule.frequency.hours = 0' "$TMP_DIR/app-config.yaml"
        yq -i '.catalog.providers.ldapOrg.default.schedule.frequency.minutes = '"${CATALOG_REFRESH_INTERVAL_MINUTES}"'' "$TMP_DIR/app-config.yaml"
    fi
    if [ -n "${LDAP_SCHEDULE_TIMEOUT_MINUTES}" ]; then
        yq -i '.catalog.providers.ldapOrg.default.schedule.timeout.hours = 0' "$TMP_DIR/app-config.yaml"
        yq -i '.catalog.providers.ldapOrg.default.schedule.timeout.minutes = '"${LDAP_SCHEDULE_TIMEOUT_MINUTES}"'' "$TMP_DIR/app-config.yaml"
    fi
    if [ "${ENABLE_HTTP2_PROXY}" == "true" ]; then
        http2_bake_app_config "$TMP_DIR/app-config.yaml"
    fi
    until $clin create configmap app-config-rhdh --from-file "app-config.rhdh.yaml=$TMP_DIR/app-config.yaml"; do $clin delete configmap app-config-rhdh --ignore-not-found=true; done
    if [ "$INSTALL_METHOD" == "olm" ]; then
        mark_resource_for_rhdh configmap app-config-rhdh
    fi
    $clin create secret generic rhdh-backend-secret --from-literal=BACKEND_SECRET="$(mktemp -u XXXXXXXXXXX)"
    if ${ENABLE_RBAC}; then
        if ${RBAC_POLICY_UPLOAD_TO_GITHUB}; then
            log_info "RBAC policy will be generated and uploaded to GitHub"
            create_and_upload_rbac_policy_csv "$RBAC_POLICY"
            log_info "RBAC policy uploaded to GitHub. URL: $RBAC_POLICY_FILE_URL"
            setup_rbac_policy_from_url
        elif [ -n "${RBAC_POLICY_FILE_URL}" ]; then
            log_info "RBAC policy will be downloaded from URL: $RBAC_POLICY_FILE_URL"
            setup_rbac_policy_from_url
        else
            cp template/backstage/rbac-config.yaml "${TMP_DIR}/rbac-config.yaml"
            if [[ $RBAC_POLICY == "$RBAC_POLICY_COMPLEX" ]]; then
                cat template/backstage/complex-rbac-config.csv >>"${TMP_DIR}/rbac-config.yaml"
            fi
            create_rbac_policy "$RBAC_POLICY"
            cat "$TMP_DIR/group-rbac.yaml" >>"$TMP_DIR/rbac-config.yaml"
            if [[ "$INSTALL_METHOD" == "helm" ]] && ${ENABLE_ORCHESTRATOR}; then
                cat template/backstage/helm/orchestrator-rbac-patch.yaml >>"$TMP_DIR/rbac-config.yaml"
                if [[ $RBAC_POLICY == "$RBAC_POLICY_COMPLEX" ]]; then
                    cat template/backstage/helm/complex-orchestrator-rbac-patch.yaml >>"${TMP_DIR}/rbac-config.yaml"
                fi
            fi
            until $clin create -f "$TMP_DIR/rbac-config.yaml"; do $clin delete configmap rbac-policy --ignore-not-found=true; done
        fi
    fi
    envsubst <template/backstage/plugin-secrets.yaml | $clin apply -f -
    until $clin create -f "template/backstage/techdocs-pvc.yaml"; do $clin delete pvc rhdh-techdocs --ignore-not-found=true; done

    setup_rhdh_db

    # Deploy Redis for OAuth2 Proxy session storage
    if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        log_info "Deploying Redis for OAuth2 Proxy session storage"
        $clin apply -f template/backstage/oauth2-proxy-redis.yaml
        wait_to_start deployment oauth2-proxy-redis 300 300
    fi

    # Install Caddy before Helm wait so auth/backstage.url use the HTTP/2 host (Helm only).
    if [ "${ENABLE_HTTP2_PROXY}" == "true" ]; then
        install_caddy_proxy
    fi

    if [ "$INSTALL_METHOD" == "helm" ]; then
        install_rhdh_with_helm
        install_exit_code=$?
    elif [ "$INSTALL_METHOD" == "olm" ]; then
        install_rhdh_with_olm
        install_exit_code=$?
    else
        log_error "Invalid install method: $INSTALL_METHOD, currently allowed methods are helm or olm"
        exit 1
    fi
    date -u -Ins >"${TMP_DIR}/populate-before"
    # shellcheck disable=SC2064
    trap "date -u -Ins >'${TMP_DIR}/populate-after'" RETURN EXIT

    if ${RHDH_METRIC}; then
        log_info "Setting up RHDH metrics"
        if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
            $clin create -f template/backstage/rhdh-metrics-service.yaml
        fi
        envsubst <template/backstage/rhdh-servicemonitor.yaml | $clin create -f -
    fi
    if [ "$install_exit_code" -ne 0 ]; then
        log_error "RHDH installation with install method $INSTALL_METHOD failed"
        return $install_exit_code
    fi
    log_info "RHDH Installed, waiting for the catalog to be populated"

    ensure_catalog_population
}

ensure_catalog_population() {
    pids=()
    ensure_entity_count "User" "$((BACKSTAGE_USER_COUNT + 1))" "$ENSURE_CATALOG_POPULATION_TIMEOUT" &
    pids+=("$!")
    ensure_entity_count "Group" "$GROUP_COUNT" "$ENSURE_CATALOG_POPULATION_TIMEOUT" &
    pids+=("$!")
    ensure_entity_count "Component" "$COMPONENT_COUNT" "$ENSURE_CATALOG_POPULATION_TIMEOUT" &
    pids+=("$!")
    ensure_entity_count "API" "$API_COUNT" "$ENSURE_CATALOG_POPULATION_TIMEOUT" &
    pids+=("$!")
    exit_code=0
    for pid in "${pids[@]}"; do
        wait "$pid"
        exit_code=$((exit_code + $?))
    done
    return "$exit_code"
}

log_entity_count() {
    local entity_type=$1
    local e_count=$2
    local b_count=$3
    local timeout=$4

    mkdir -p "$TMP_DIR/catalog-entity-counts"
    out="$TMP_DIR/catalog-entity-counts/entity-count.$entity_type.csv"
    if [ ! -f "$out" ]; then
        echo "Timestamp;Entity_Type;Expected_Count;Current_Count;Timeout" >"$out"
    fi
    echo "$(date -u -Ins);$entity_type;$e_count;$b_count;$timeout" >>"$out"
}

ensure_entity_count() {
    local entity_type=$1
    if [ "$entity_type" == "User" ]; then
        entity_icon="👤"
    elif [ "$entity_type" == "Group" ]; then
        entity_icon="👥"
    elif [ "$entity_type" == "Component" ]; then
        entity_icon="🧩"
    elif [ "$entity_type" == "API" ]; then
        entity_icon="⚙️"
    fi
    entity_log="$entity_icon $entity_type"
    local e_count=$2
    local timeout=$3

    last_count=-1
    timeout_timestamp=$(python3 -c "from datetime import datetime, timedelta; t_add=int('$timeout'); print(int((datetime.now() + timedelta(seconds=t_add)).timestamp()))")
    while true; do
        b_count=$(get_catalog_entity_count "$entity_type")
        timeout_remaining=$((timeout_timestamp - $(date "+%s")))
        if [ "$(date "+%s")" -gt "$timeout_timestamp" ]; then
            log_error "Timeout waiting on '$entity_log' count"
            exit 1
        else
            log_entity_count "$entity_type" "$e_count" "$b_count" "$timeout_remaining"
            if [[ "$last_count" != "$b_count" ]]; then # reset the timeout if current count changes
                log_info "The current '$entity_log' count changed, resetting waiting timeout to $timeout seconds"
                timeout_timestamp=$(python3 -c "from datetime import datetime, timedelta; t_add=int('$timeout'); print(int((datetime.now() + timedelta(seconds=t_add)).timestamp()))")
                last_count=$b_count
            fi
            if [[ $b_count -ge $e_count ]]; then
                log_info "The '$entity_log' count reached expected value ($b_count)"
                break
            fi
        fi
        log_info "Waiting ($timeout_remaining seconds remaining) for the '$entity_log' count to be ${e_count} (current: ${b_count})"
        sleep 10s
    done
}

###############################################################################
# Section 7: Monitoring
###############################################################################

setup_monitoring() {
    log_info "Ensuring Prometheus persistent storage"
    config="$TMP_DIR/cluster-monitoring-config.yaml"
    rm -rvf "$config"
    if $cli -n openshift-monitoring get cm cluster-monitoring-config; then
        $cli -n openshift-monitoring extract configmap/cluster-monitoring-config --to=- --keys=config.yaml >"$config"
    else
        echo "" >"$config"
        $cli -n openshift-monitoring create configmap cluster-monitoring-config --from-file=config.yaml="$config"
    fi

    update_config=0
    if [ "$(yq '.enableUserWorkload' "$config")" != "true" ]; then
        yq -i '.enableUserWorkload = true' "$config"
        update_config=1
    fi

    if [ "$(yq '.prometheusK8s.volumeClaimTemplate' "$config")" == "null" ]; then
        yq -i '.prometheusK8s = {"volumeClaimTemplate":{"spec":{"storageClassName":"gp3-csi","volumeMode":"Filesystem","resources":{"requests":{"storage":"60Gi"}}}}}' "$config"
        update_config=1
    fi

    if [ $update_config -gt 0 ]; then
        log_info "Updating cluster monitoring config"
        $cli -n openshift-monitoring set data configmap/cluster-monitoring-config --from-file=config.yaml="$config"

        log_info "Restarting Prometheus"
        oc -n openshift-monitoring rollout restart statefulset/prometheus-k8s
        oc -n openshift-monitoring rollout status statefulset/prometheus-k8s -w
    fi

    # Setup user workload monitoring
    log_info "Enabling user workload monitoring"
    before=$(date -u +%s)
    while true; do
        count=$(kubectl -n "openshift-user-workload-monitoring" get StatefulSet -l operator.prometheus.io/name=user-workload -o name 2>/dev/null | wc -l)
        [ "$count" -gt 0 ] && break
        now=$(date -u +%s)
        if [[ $((now - before)) -ge "300" ]]; then
            log_error "Required StatefulSet did not appeared before timeout"
            exit 1
        fi
        sleep 3
    done

    kubectl -n openshift-user-workload-monitoring rollout status --watch --timeout=600s StatefulSet/prometheus-user-workload
    kubectl -n openshift-user-workload-monitoring wait --for=condition=ready pod -l app.kubernetes.io/component=prometheus
    kubectl -n openshift-user-workload-monitoring get pod

    config="$TMP_DIR/user-workload-monitoring-config.yaml"
    rm -rvf "$config"
    if $cli -n openshift-user-workload-monitoring get cm user-workload-monitoring-config; then
        $cli -n openshift-user-workload-monitoring extract configmap/user-workload-monitoring-config --to=- --keys=config.yaml >"$config"
    else
        $cli -n openshift-user-workload-monitoring create configmap user-workload-monitoring-config
        echo "" >"$config"
    fi

    if [ "$(yq '.prometheus.volumeClaimTemplate' "$config")" == "null" ]; then
        yq -i '.prometheus = {"volumeClaimTemplate":{"spec":{"storageClassName":"gp3-csi","volumeMode":"Filesystem","resources":{"requests":{"storage":"10Gi"}}}}}' "$config"
        log_info "Updating user workload monitoring config"
        $cli -n openshift-user-workload-monitoring set data configmap/user-workload-monitoring-config --from-file=config.yaml="$config"

        log_info "Restarting User Workload Prometheus"
        oc -n openshift-user-workload-monitoring rollout restart statefulset/prometheus-user-workload
        oc -n openshift-user-workload-monitoring rollout status statefulset/prometheus-user-workload -w
    fi

    log_info "Setting up Locust monitoring"
    envsubst <template/locust-metrics/locust-service-monitor.yaml | kubectl -n "${LOCUST_NAMESPACE}" apply -f -
}

###############################################################################
# Section 8: Cleanup & Delete
###############################################################################

delete_rhdh_with_olm() {
    $clin delete backstage developer-hub --ignore-not-found=true --wait
    delete_rhdh_db_objects
    $cli delete namespace "$RHDH_NAMESPACE" --ignore-not-found=true --wait

    $cli -n "$RHDH_OPERATOR_NAMESPACE" delete subscriptions.operators.coreos.com rhdh --ignore-not-found=true --wait
    for i in $($cli get catsrc -n openshift-marketplace -o json | jq -rc '.items[] | select(.metadata.name | startswith("rhdh")).metadata.name'); do
        $cli -n openshift-marketplace delete catsrc "$i" --ignore-not-found=true --wait
    done
    $cli delete namespace "$RHDH_OPERATOR_NAMESPACE" --ignore-not-found=true --wait
    $cli delete crd backstages.rhdh.redhat.com --ignore-not-found=true --wait
    $cli delete -f template/backstage/olm/dev-sandbox/dev-sandbox-catalog.rbac.yaml --ignore-not-found=true --wait
}

delete() {
    log_info "Remove RHDH with install method: $INSTALL_METHOD"
    if [ "$INSTALL_METHOD" == "helm" ]; then
        log_info "Uninstalling RHDH Helm release"
        helm uninstall "${RHDH_HELM_RELEASE_NAME}" --namespace "${RHDH_NAMESPACE}"
        $clin delete pvc "data-${RHDH_HELM_RELEASE_NAME}-postgresql-0" --ignore-not-found=true
        # Clean up RBAC policy PVC if it exists
        delete_rbac_policy_pvc
        delete_rhdh_db_objects
        $cli delete ns "${RHDH_NAMESPACE}" --ignore-not-found=true --wait
    elif [ "$INSTALL_METHOD" == "olm" ]; then
        delete_rhdh_with_olm
    fi
    if ${ENABLE_ORCHESTRATOR}; then
        if ${FORCE_ORCHESTRATOR_INFRA_UNINSTALL}; then
            log_info "FORCE_ORCHESTRATOR_INFRA_UNINSTALL=true, uninstalling existing orchestrator infra if present"
            delete_orchestrator_infra
        fi
    fi
}

###############################################################################
# Section 9: Main Entry Point
###############################################################################

install() {
    if [ "$INSTALL_METHOD" != "helm" ] && ${ENABLE_ORCHESTRATOR}; then
        log_error "Orchestrator is only supported with Helm install method"
        return 1
    fi
    rm -f "${TMP_DIR}/backstage.url" "${TMP_DIR}/rhdh_token.json" "${TMP_DIR}/cookie.jar"
    setup_rhdh_namespace
    setup_operator_group
    setup_monitoring
    appurl=$(oc whoami --show-console)
    export OPENSHIFT_APP_DOMAIN=${appurl#*.}

    ldap_install 2>&1 | tee "${TMP_DIR}/ldap_install.log"

    keycloak_install 2>&1 | tee "${TMP_DIR}/keycloak_install.log"

    backstage_install 2>&1 | tee -a "${TMP_DIR}/backstage-install.log"
    exit_code=${PIPESTATUS[0]}
    if [ "$exit_code" -ne 0 ]; then
        log_error "Installation failed!!!"
        return "$exit_code"
    fi

    psql_debug

    #log_info "Scaling RHDH deployment to $RHDH_DEPLOYMENT_REPLICAS replicas"
    #restart_rhdh_deployment "$RHDH_DEPLOYMENT_REPLICAS"
}

###############################################################################
# Section 10: CLI Parsing
###############################################################################

while getopts "oi:mrdwcWCeEklpH" flag; do
    case "${flag}" in
    o)
        export INSTALL_METHOD=olm
        ;;
    r)
        delete
        install
        ;;
    d)
        delete
        ;;
    i)
        AUTH_PROVIDER="$OPTARG"
        install
        ;;
    w)
        if [ "$INSTALL_METHOD" == "helm" ]; then
            install_workflows
        elif [ "$INSTALL_METHOD" == "olm" ]; then
            log_info "Orchestrator workflows are not supported with OLM"
        fi
        ;;
    W)
        if [ "$INSTALL_METHOD" == "helm" ]; then
            uninstall_workflows
        elif [ "$INSTALL_METHOD" == "olm" ]; then
            log_info "Orchestrator workflows are not supported with OLM"
        fi
        ;;
    m)
        setup_monitoring
        ;;
    c)
        setup_rhdh_db
        ;;
    C)
        delete_rhdh_db
        ;;
    e)
        psql_debug
        ;;
    E)
        psql_debug_cleanup
        ;;
    k)
        setup_rhdh_namespace
        setup_operator_group
        appurl=$(oc whoami --show-console)
        export OPENSHIFT_APP_DOMAIN=${appurl#*.}
        keycloak_install
        ;;
    p)
        #shellchekc disable=SC2119
        ensure_catalog_population
        ;;
    l)
        setup_rhdh_namespace
        ldap_install
        ;;
    H)
        setup_http2_proxy
        ;;
    \?)
        log_warn "Invalid option: ${flag} - defaulting to -i (install)"
        install
        ;;
    esac
done
