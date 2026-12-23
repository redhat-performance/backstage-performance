#!/bin/bash
# HTTP/2 Caddy fronting proxy helpers (Helm and OLM).
# Sourced by deploy.sh. Call sites must remain gated on ENABLE_HTTP2_PROXY=true
# (except setup_http2_proxy via deploy.sh -H / make deploy-http2-proxy).
#
# clin/TMP_DIR/AUTH_PROVIDER/INSTALL_METHOD/RHDH_* are provided by deploy.sh.
# shellcheck disable=SC2154

http2_require_install_method() {
    if [ "${INSTALL_METHOD}" != "helm" ] && [ "${INSTALL_METHOD}" != "olm" ]; then
        log_error "ENABLE_HTTP2_PROXY requires INSTALL_METHOD=helm or olm (got ${INSTALL_METHOD})."
        exit 1
    fi
}

ensure_caddy_hostname() {
    http2_require_install_method
    if [ -z "${OPENSHIFT_APP_DOMAIN:-}" ]; then
        local appurl
        appurl=$(oc whoami --show-console)
        export OPENSHIFT_APP_DOMAIN=${appurl#*.}
    fi
    export CADDY_ROUTE_HOSTNAME=${CADDY_ROUTE_HOSTNAME:-"rhdh-h2-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}"}
    export CADDY_URL="https://${CADDY_ROUTE_HOSTNAME}"
    export CADDY_OLM_CR_NAME=developer-hub
    export CADDY_OLM_APP_LABEL="backstage-${CADDY_OLM_CR_NAME}"
    export CADDY_OLM_BACKEND_PORT=7007
    if [ "${INSTALL_METHOD}" == "olm" ]; then
        if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
            # Caddy fronts the standalone oauth2 Deployment (labels from rhdh-oauth2.deployment.yaml).
            export CADDY_BACKEND_PORT=4180
            export CADDY_BACKEND_HOST="http://rhdh.${RHDH_NAMESPACE}.svc.cluster.local:${CADDY_BACKEND_PORT}"
            export CADDY_NP_COMPONENT=oauth2
            export CADDY_NP_INSTANCE=rhdh
            export CADDY_NP_NAME=developer-hub
        else
            # Caddy fronts the operator-managed hub Service (port 80 -> pod 7007).
            export CADDY_BACKEND_PORT=80
            export CADDY_BACKEND_HOST="http://${CADDY_OLM_APP_LABEL}.${RHDH_NAMESPACE}.svc.cluster.local:${CADDY_BACKEND_PORT}"
            export CADDY_NP_COMPONENT=backstage
            export CADDY_NP_INSTANCE="${CADDY_OLM_CR_NAME}"
            export CADDY_NP_NAME=backstage
        fi
    else
        if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
            export CADDY_BACKEND_PORT=4180
        else
            export CADDY_BACKEND_PORT=7007
        fi
        export CADDY_BACKEND_HOST="http://${RHDH_HELM_RELEASE_NAME}-developer-hub.${RHDH_NAMESPACE}.svc.cluster.local:${CADDY_BACKEND_PORT}"
        export CADDY_NP_COMPONENT=backstage
        export CADDY_NP_INSTANCE="${RHDH_HELM_RELEASE_NAME}"
        export CADDY_NP_NAME=developer-hub
    fi
    export CADDY_NP_PORT="${CADDY_BACKEND_PORT}"
}

http2_backend_deployment() {
    if [ "${INSTALL_METHOD}" == "olm" ]; then
        echo "backstage-developer-hub"
    else
        echo "${RHDH_HELM_RELEASE_NAME}-developer-hub"
    fi
}

http2_oauth2_deployment() {
    if [ "${INSTALL_METHOD}" == "olm" ]; then
        echo "rhdh"
    else
        echo "${RHDH_HELM_RELEASE_NAME}-developer-hub"
    fi
}

# Override Keycloak OAuth2 redirect URI to the Caddy public URL.
http2_set_oauth2_redirect_uri() {
    ensure_caddy_hostname
    if [ "${INSTALL_METHOD}" == "olm" ]; then
        export OAUTH2_REDIRECT_URI="https://rhdh-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
    else
        export OAUTH2_REDIRECT_URI="https://${RHDH_HELM_RELEASE_NAME}-developer-hub-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
    fi
    log_info "Keycloak oauth2 redirect URI (HTTP/1): ${OAUTH2_REDIRECT_URI}"
}

# Bake Caddy URL into rendered Helm chart values (baseUrl/cors + oauth2 redirect).
# Leaves oauth2-container-patch.yaml untouched for the default HTTP/1 path.
http2_bake_helm_chart_values() {
    local chart_values="${1:?chart values path required}"
    ensure_caddy_hostname
    log_info "Setting Helm appConfig baseUrl/cors to Caddy URL: ${CADDY_URL}"
    yq -i ".appConfig.app.baseUrl = \"${CADDY_URL}\"" "$chart_values"
    yq -i ".appConfig.backend.baseUrl = \"${CADDY_URL}\"" "$chart_values"
    yq -i ".appConfig.backend.cors.origin = \"${CADDY_URL}\"" "$chart_values"
    if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        log_info "Patching oauth2-proxy --redirect-url to ${CADDY_URL}/oauth2/callback"
        sed -E "s|--redirect-url=https://[^\"[:space:]]*|--redirect-url=${CADDY_URL}/oauth2/callback|" \
            "$chart_values" >"${chart_values}.http2" && mv "${chart_values}.http2" "$chart_values"
    fi
}

# Bake Caddy URL into app-config.yaml before ConfigMap create (Helm).
http2_bake_app_config() {
    local app_config="${1:?app-config path required}"
    ensure_caddy_hostname
    log_info "Setting app-config-rhdh baseUrl/cors to Caddy URL: ${CADDY_URL}"
    yq -i ".app.baseUrl = \"${CADDY_URL}\"" "$app_config"
    yq -i ".backend.baseUrl = \"${CADDY_URL}\"" "$app_config"
    yq -i ".backend.cors.origin = \"${CADDY_URL}\"" "$app_config"
}

install_caddy_proxy() {
    ensure_caddy_hostname
    log_info "Installing Caddy HTTP/2 fronting proxy -> ${CADDY_URL} (upstream ${CADDY_BACKEND_HOST})"
    if [ -z "${CADDY_TLS_CERT:-}" ] || [ -z "${CADDY_TLS_KEY:-}" ]; then
        log_info "No TLS cert provided, generating self-signed cert for ${CADDY_ROUTE_HOSTNAME}"
        cat >"${TMP_DIR}/caddy-csr.cnf" <<EOF
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no
[req_distinguished_name]
CN = caddy-proxy
[v3_req]
subjectAltName = DNS:${CADDY_ROUTE_HOSTNAME}
EOF
        openssl req -x509 -newkey rsa:4096 \
            -keyout "${TMP_DIR}/caddy-tls.key" \
            -out "${TMP_DIR}/caddy-tls.crt" \
            -days 365 -nodes \
            -config "${TMP_DIR}/caddy-csr.cnf" \
            -extensions v3_req 2>/dev/null
        CADDY_TLS_CERT="${TMP_DIR}/caddy-tls.crt"
        CADDY_TLS_KEY="${TMP_DIR}/caddy-tls.key"
    fi
    $clin create secret tls caddy-tls-certs \
        --cert="${CADDY_TLS_CERT}" --key="${CADDY_TLS_KEY}" \
        --dry-run=client -o yaml | $clin apply -f -
    # shellcheck disable=SC2016
    envsubst '${CADDY_ROUTE_HOSTNAME} ${CADDY_BACKEND_HOST}' \
        <template/backstage/caddy-proxy.yaml | $clin apply -f -
    if [ "${INSTALL_METHOD}" == "olm" ]; then
        # shellcheck disable=SC2016
        envsubst '${CADDY_OLM_APP_LABEL} ${CADDY_OLM_BACKEND_PORT}' \
            <template/backstage/olm/caddy-network-policy.yaml | $clin apply -f -
    else
        # shellcheck disable=SC2016
        envsubst '${CADDY_NP_COMPONENT} ${CADDY_NP_INSTANCE} ${CADDY_NP_NAME} ${CADDY_NP_PORT}' \
            <template/backstage/helm/caddy-network-policy.yaml | $clin apply -f -
    fi

    wait_to_start deployment caddy-fronting-proxy 120 120
    echo -n "${CADDY_URL}" >"${TMP_DIR}/backstage.url"
    if [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        local kc_host kc_user kc_pass admin_token client_id current_uris new_uris http_code
        kc_host="https://keycloak-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}"
        kc_user=$(oc -n "${RHDH_NAMESPACE}" get secret rhdh-keycloak-initial-admin -o jsonpath='{.data.username}' | base64 -d)
        kc_pass=$(oc -n "${RHDH_NAMESPACE}" get secret rhdh-keycloak-initial-admin -o jsonpath='{.data.password}' | base64 -d)
        admin_token=$(curl -s -k "${kc_host}/realms/master/protocol/openid-connect/token" \
            -d "client_id=admin-cli&username=${kc_user}&password=${kc_pass}&grant_type=password" | jq -r '.access_token')
        if [ -z "${admin_token}" ] || [ "${admin_token}" == "null" ]; then
            log_error "Failed to obtain Keycloak admin token while registering Caddy redirect URI"
            exit 1
        fi
        client_id=$(curl -s -k "${kc_host}/admin/realms/backstage/clients?clientId=backstage" \
            -H "Authorization: Bearer ${admin_token}" | jq -r '.[0].id')
        if [ -z "${client_id}" ] || [ "${client_id}" == "null" ]; then
            log_error "Failed to resolve Keycloak client id for 'backstage'"
            exit 1
        fi
        current_uris=$(curl -s -k "${kc_host}/admin/realms/backstage/clients/${client_id}" \
            -H "Authorization: Bearer ${admin_token}" | jq -c '.redirectUris')
        local http1_uri
        if [ "${INSTALL_METHOD}" == "olm" ]; then
            http1_uri="https://rhdh-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
        else
            http1_uri="https://${RHDH_HELM_RELEASE_NAME}-developer-hub-${RHDH_NAMESPACE}.${OPENSHIFT_APP_DOMAIN}/oauth2/callback"
        fi
        new_uris=$(echo "${current_uris}" | jq --arg h2 "${CADDY_URL}/oauth2/callback" --arg h1 "${http1_uri}" '. + [$h2, $h1] | unique')
        http_code=$(curl -s -k -o /dev/null -w "%{http_code}" -X PUT "${kc_host}/admin/realms/backstage/clients/${client_id}" \
            -H "Authorization: Bearer ${admin_token}" -H "Content-Type: application/json" \
            -d "{\"redirectUris\": ${new_uris}}")
        if [[ ! "${http_code}" =~ ^2 ]]; then
            log_error "Failed to register Caddy redirect URI in Keycloak (HTTP ${http_code})"
            exit 1
        fi
        log_info "Registered Caddy redirect URI in Keycloak: ${CADDY_URL}/oauth2/callback"
    fi
}

# True if a known app-config ConfigMap already references the Caddy host.
http2_is_rhdh_wired_to_caddy() {
    ensure_caddy_hostname
    local cm_name
    for cm_name in \
        "app-config-rhdh" \
        "app-config-rhdh-urls" \
        "${RHDH_HELM_RELEASE_NAME}-developer-hub-app-config"; do
        if ! $clin get configmap "$cm_name" &>/dev/null; then
            continue
        fi
        if $clin get configmap "$cm_name" -o yaml 2>/dev/null | grep -q "${CADDY_ROUTE_HOSTNAME}"; then
            return 0
        fi
    done
    return 1
}

# Patch baseUrl/cors in known app-config ConfigMaps to the Caddy URL.
http2_patch_appconfig_cms() {
    local cm_name patched=false
    for cm_name in \
        "app-config-rhdh" \
        "app-config-rhdh-urls" \
        "${RHDH_HELM_RELEASE_NAME}-developer-hub-app-config"; do
        if ! $clin get configmap "$cm_name" &>/dev/null; then
            continue
        fi
        log_info "Patching $cm_name: baseUrl + cors.origin -> ${CADDY_URL}"
        $clin get configmap "$cm_name" -o yaml |
            sed -E \
                -e "s|(baseUrl:[[:space:]]*)https?://[^[:space:]]+|\\1${CADDY_URL}|g" \
                -e "s|(origin:[[:space:]]*)https?://[^[:space:]]+|\\1${CADDY_URL}|g" |
            $clin replace -f -
        patched=true
    done
    if $patched; then
        return 0
    fi
    return 1
}

http2_restart_deployment() {
    local deploy_name="${1:?deployment name required}"
    local wait_timeout="${2:?timeout required}"
    if ! $clin get deployment "$deploy_name" &>/dev/null; then
        log_warn "Deployment '$deploy_name' not found; skip restart"
        return 0
    fi
    log_info "Restarting $deploy_name (strategy=Recreate, progressDeadlineSeconds=${wait_timeout})"
    $clin patch deployment "$deploy_name" --type=merge \
        -p "{\"spec\":{\"progressDeadlineSeconds\":${wait_timeout},\"strategy\":{\"type\":\"Recreate\"}}}"
    $clin rollout restart deployment "$deploy_name"
    if ! wait_to_start deployment "$deploy_name" 300 "$wait_timeout"; then
        log_error "$deploy_name did not become ready within ${wait_timeout}s after HTTP/2 wiring"
        exit 1
    fi
}

# Idempotent path for deploy.sh -H / make deploy-http2-proxy:
# 1) (re)apply Caddy manifests
# 2) if RHDH is not already using the Caddy URL, patch app-config (+ oauth2) and restart
setup_http2_proxy() {
    ensure_caddy_hostname
    log_info "HTTP/2 ensure (${INSTALL_METHOD}): Caddy ${CADDY_URL} -> ${CADDY_BACKEND_HOST}"

    install_caddy_proxy

    if http2_is_rhdh_wired_to_caddy; then
        log_info "RHDH app-config already references ${CADDY_ROUTE_HOSTNAME}; Caddy ensured, no RHDH restart"
        rm -f "${TMP_DIR}/rhdh_token.json" "${TMP_DIR}/cookie.jar"
        log_info "HTTP/2 proxy setup complete: ${CADDY_URL}"
        return 0
    fi

    log_info "RHDH is not wired to Caddy yet; applying post-install baseUrl/oauth2 patches"
    local wait_timeout=${RHDH_STARTUP_TIMEOUT_SECONDS:-3600}
    local patched=false

    if http2_patch_appconfig_cms; then
        patched=true
    else
        log_warn "No app-config ConfigMaps found to patch; is RHDH installed in ${RHDH_NAMESPACE}?"
    fi

    if ! $patched; then
        log_error "Caddy is up at ${CADDY_URL}, but RHDH could not be wired (no ConfigMaps/Deployments patched)."
        log_error "Install with ENABLE_HTTP2_PROXY=true, or ensure RHDH is deployed first."
        exit 1
    fi

    http2_restart_deployment "$(http2_backend_deployment)" "$wait_timeout"
    if [ "${INSTALL_METHOD}" == "olm" ] && [ "${AUTH_PROVIDER}" == "keycloak" ]; then
        http2_restart_deployment "$(http2_oauth2_deployment)" "$wait_timeout"
    fi

    if ! http2_is_rhdh_wired_to_caddy; then
        log_error "Post-install patch finished but app-config still does not reference ${CADDY_ROUTE_HOSTNAME}"
        exit 1
    fi

    rm -f "${TMP_DIR}/rhdh_token.json" "${TMP_DIR}/cookie.jar"
    log_info "HTTP/2 proxy setup complete: ${CADDY_URL}"
}
