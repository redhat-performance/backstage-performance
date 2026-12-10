#!/bin/bash

set -uo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1090,SC1091
source "$(python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$SCRIPT_DIR"/../../test.env)"

export RHDH_NAMESPACE=${RHDH_NAMESPACE:-rhdh-performance}
export RHDH_HELM_RELEASE_NAME=${RHDH_HELM_RELEASE_NAME:-rhdh}
export RHDH_INSTALL_METHOD=${RHDH_INSTALL_METHOD:-helm}

export ENABLE_PGBOUNCER=${ENABLE_PGBOUNCER:-false}
export PGBOUNCER_REPLICAS=${PGBOUNCER_REPLICAS:-0}
export RHDH_DB_VENDOR=${RHDH_DB_VENDOR:-crunchy-postgres}
export ENABLE_ORCHESTRATOR=${ENABLE_ORCHESTRATOR:-false}

cli="oc"
clin="$cli -n $RHDH_NAMESPACE"

if [ "$RHDH_DB_VENDOR" == "cloudnative-pg" ] && [[ "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
    echo "WARNING: PgBouncer is only supported for RHDH_DB_VENDOR=crunchy-postgres. Ignoring PgBouncer for pgAdmin." >&2
    ENABLE_PGBOUNCER=false
    PGBOUNCER_REPLICAS=0
fi

export RHDH_DB_HOST RHDH_DB_USERNAME RHDH_DB_SONATAFLOW_USERNAME RHDH_DB_SONATAFLOW_PASSWORD
# Host comes from the install secret so pgAdmin follows the vendor and PgBouncer choice.
RHDH_DB_HOST="$($clin get secret rhdh-db-credentials -o jsonpath='{.data.POSTGRES_HOST}' 2>/dev/null | base64 -d)"
RHDH_DB_SONATAFLOW_USERNAME=""
RHDH_DB_SONATAFLOW_PASSWORD=""

RHDH_DB_PASSWORD_SECRET="rhdh-db-credentials"
RHDH_DB_PASSWORD_KEY="POSTGRES_PASSWORD"
RHDH_DB_USERNAME_SECRET="rhdh-db-credentials"
RHDH_DB_USERNAME_KEY="POSTGRES_USER"

RHDH_DB_PASSWORD=$($clin get secret "$RHDH_DB_PASSWORD_SECRET" -o yaml | yq ".data.$RHDH_DB_PASSWORD_KEY" | base64 -d)
RHDH_DB_USERNAME=$($clin get secret "$RHDH_DB_USERNAME_SECRET" -o yaml | yq ".data.$RHDH_DB_USERNAME_KEY" | base64 -d)

if [[ "${ENABLE_ORCHESTRATOR}" == "true" && "${ENABLE_PGBOUNCER}" == "true" && "${PGBOUNCER_REPLICAS}" -gt 0 ]]; then
    if $clin get secret rhdh-db-sonataflow-credentials >/dev/null 2>&1; then
        RHDH_DB_SONATAFLOW_USERNAME=$($clin get secret rhdh-db-sonataflow-credentials -o jsonpath='{.data.POSTGRES_USER}' | base64 -d)
        RHDH_DB_SONATAFLOW_PASSWORD=$($clin get secret rhdh-db-sonataflow-credentials -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d)
    fi
fi

drop_sonataflow_server() {
    python3 - "$1" <<'PY'
import json
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text()
marker = "servers.json: |-\n"
start = text.index(marker) + len(marker)
end = text.index("\n---", start)
lines = text[start:end].split("\n")
if lines and lines[-1] == "":
    lines = lines[:-1]
content_lines = [line for line in lines if line.strip()]
indent = min(len(line) - len(line.lstrip(" ")) for line in content_lines)
decoded = []
for line in lines:
    if line.startswith(" " * indent):
        decoded.append(line[indent:])
    else:
        decoded.append(line)
servers = json.loads("\n".join(decoded))
servers["Servers"].pop("3", None)
rendered_json = json.dumps(servers, indent=4)
indented = "\n".join(((" " * indent) + line) if line else "" for line in rendered_json.split("\n"))
path.write_text(text[:start] + indented + "\n" + text[end:])
PY
}

uninstall() {
    $clin delete -f "$SCRIPT_DIR/pgadmin.yaml" --ignore-not-found=true
}

install() {
    rendered=$(mktemp)
    envsubst <"$SCRIPT_DIR/pgadmin.yaml" >"$rendered"
    if [ -z "${RHDH_DB_SONATAFLOW_USERNAME}" ]; then
        drop_sonataflow_server "$rendered" || return 1
    fi
    $clin apply -f "$rendered"
    rm -f "$rendered"

    $clin rollout restart deployment/pgadmin
    $clin rollout status deployment/pgadmin -w

    echo
    echo "To access the pgAdmin console:"
    echo
    echo "  https://$($clin get route pgadmin -o json | jq -rc '.spec.host')"
    echo
    echo "NOTE: It takes some time to start the pgAdmin up. If you get 'Application is not available' try again in about 10 seconds."
    echo
    echo "For login use the following credentials:"
    echo "  Email:    admin@example.com"
    echo "  Password: admin"
    echo
    echo "For DB use corresponding password:"
    echo "  rhdh:     $RHDH_DB_USERNAME / $RHDH_DB_PASSWORD"
    if [[ "${ENABLE_ORCHESTRATOR}" == "true" ]]; then
        if [ -n "${RHDH_DB_SONATAFLOW_USERNAME}" ]; then
            echo "  sonataflow: $RHDH_DB_SONATAFLOW_USERNAME / $RHDH_DB_SONATAFLOW_PASSWORD"
        else
            echo "  sonataflow: uses the rhdh role ($RHDH_DB_USERNAME)"
        fi
    else
        echo "  sonataflow: not available (Orchestrator not enabled)"
    fi
    echo "  keycloak: keycloak / $($clin get secret keycloak-postgresql -o yaml | yq '.data.password' | base64 -d)"
}

while getopts "di" flag; do
    case "${flag}" in
    d)
        uninstall
        ;;
    i)
        install
        ;;
    \?)
        log_warn "Invalid option: ${flag} - defaulting to -i (install)"
        install
        ;;
    esac
done
