# Override test environment variables
ifneq (,$(wildcard test.env))
	include test.env
endif

# Scenario to run. It correlates with the locust file at scenarios/<SCENARIO>.py
export SCENARIO ?= mvp

# Used to set --host option of locust CLI (base URL to load test). See https://docs.locust.io/en/stable/configuration.html#command-line-options for details
# If unsed or empty, the value is determined automatically from RHDH route
export BASE_HOST ?=

# Used to set --users option of locust CLI (Peak number of concurrent Locust users.). See https://docs.locust.io/en/stable/configuration.html#command-line-options for details
export USERS ?= 100

# Number of locust worker pods
export WORKERS ?= 5

# Used to set --run-time option of locust CLI (Stop after the specified amount of time, e.g. (300s, 20m, 3h, 1h30m, etc.). See https://docs.locust.io/en/stable/configuration.html#command-line-options for details
export DURATION ?= 1m

# Used to set --spawn-rate option of locust CLI (Rate to spawn users at (users per second)).  See https://docs.locust.io/en/stable/configuration.html#command-line-options for details
export SPAWN_RATE ?= 20

# Used to set logging level of RHDH
export RHDH_LOG_LEVEL ?= warn
export KEYCLOAK_LOG_LEVEL ?= WARN

# RHDH image to deploy. Uncomment and set to override RHDH image to deploy and test.
export RHDH_IMAGE_REGISTRY ?=
export RHDH_IMAGE_REPO ?=
export RHDH_IMAGE_TAG ?=

export RHDH_CATALOG_INDEX_IMAGE_REGISTRY ?=
export RHDH_CATALOG_INDEX_IMAGE_REPO ?=
export RHDH_CATALOG_INDEX_IMAGE_TAG ?=

# RHDH base version
export RHDH_BASE_VERSION ?= 2.1

# RHDH Helm chart to deploy
export RHDH_NAMESPACE ?= rhdh-performance
export RHDH_HELM_REPO ?= oci://quay.io/rhdh/chart
export RHDH_HELM_CHART ?= redhat-developer-hub
# RHDH_HELM_CHART_VERSION auto-determined in deploy.sh if empty
export RHDH_HELM_CHART_VERSION ?=
export RHDH_HELM_RELEASE_NAME ?= rhdh

# RHDH OLM subscription to deploy
# RHDH_OLM_INDEX_IMAGE auto-determined in deploy.sh if empty
export RHDH_OLM_INDEX_IMAGE ?=
export RHDH_OLM_CHANNEL ?= fast
export RHDH_OLM_WATCH_EXT_CONF ?= true

# RHDH horizontal scaling
export RHDH_DEPLOYMENT_REPLICAS ?= 1
# PostgreSQL operator for the RHDH database: crunchy-postgres or cloudnative-pg
export RHDH_DB_VENDOR ?= crunchy-postgres
export RHDH_DB_REPLICAS ?= 1
export RHDH_DB_STORAGE ?= 1Gi
export RHDH_RESOURCES_CPU_REQUESTS ?=
export RHDH_RESOURCES_CPU_LIMITS ?=
export RHDH_RESOURCES_MEMORY_REQUESTS ?=
export RHDH_RESOURCES_MEMORY_LIMITS ?=
export RHDH_RESOURCES_EPHEMERAL_STORAGE_REQUESTS ?=
export RHDH_RESOURCES_EPHEMERAL_STORAGE_LIMITS ?=
export RHDH_NODEJS_MAX_HEAP_SIZE ?=
export RHDH_DB_RESOURCES_CPU_REQUESTS ?=
export RHDH_DB_RESOURCES_CPU_LIMITS ?=
export RHDH_DB_RESOURCES_MEMORY_REQUESTS ?=
export RHDH_DB_RESOURCES_MEMORY_LIMITS ?=
export RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_REQUESTS ?=
export RHDH_DB_RESOURCES_EPHEMERAL_STORAGE_LIMITS ?=
export RHDH_KEYCLOAK_REPLICAS ?= 1
export LOCUST_EXTRA_CMD ?=
export LOCUST_EXTRA_CMD := $(subst ",,$(subst ',,$(LOCUST_EXTRA_CMD)))
export LOCUST_WORKER_MEMORY_LIMIT ?= 2Gi
export AUTH_PROVIDER ?= keycloak
export KEYCLOAK_USER_PASS ?= changeme

export UPLOAD_TO_OPENSEARCH ?= false
export OPENSEARCH_INDEX ?= rhdh-performance.default

export PAGE_N_COUNT ?= 0
export CATALOG_TAB_N_COUNT ?= 0

# RHDH install method - one of 'helm' or 'olm'
export RHDH_INSTALL_METHOD ?= helm

# python's venv base dir relative to the root of the repository
PYTHON_VENV=.venv

# Local directory to store temporary files
export TMP_DIR ?= $(shell python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' .tmp)

# Local directory to store artifacts
export ARTIFACT_DIR ?= $(shell python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' .artifacts)

# Timeout to ensure catalog population
export ENSURE_CATALOG_POPULATION_TIMEOUT ?= 3600

# Catalog refresh interval in minutes
export CATALOG_REFRESH_INTERVAL_MINUTES ?= 50

export PROJ_ROOT := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))

# Name of the namespace to install locust operator as well as to run Pods of master and workers.
export LOCUST_NAMESPACE ?= locust-operator

# Helm repository name to install locust operator from
LOCUST_OPERATOR_REPO=locust-k8s-operator

# Helm chart of locust operator
LOCUST_OPERATOR=locust-operator

.DEFAULT_GOAL := help

##	=== Setup Environment ===

## Setup python's virtual environment
.PHONY: setup-venv
setup-venv:
	python3 -m venv $(PYTHON_VENV)
	$(PYTHON_VENV)/bin/python3 -m pip install --upgrade pip
	$(PYTHON_VENV)/bin/python3 -m pip install -r requirements.txt

.PHONY: namespace
namespace:
	@kubectl create namespace $(LOCUST_NAMESPACE) --dry-run=client -o yaml | kubectl apply -f -

##	=== Red Hat Developer Hub (RHDH)

## Deploy RHDH with Helm
.PHONY: deploy-rhdh-helm
deploy-rhdh-helm: $(TMP_DIR) deploy-rhdh-db
	date -u -Ins>$(TMP_DIR)/deploy-before
	cd ./ci-scripts/rhdh-setup/; ./deploy.sh -i "$(AUTH_PROVIDER)"
	date -u -Ins>$(TMP_DIR)/deploy-after

## Undeploy RHDH with Helm
.PHONY: undeploy-rhdh-helm
undeploy-rhdh-helm:
	cd ./ci-scripts/rhdh-setup/; ./deploy.sh -d

## Create temp directory
.PHONY: $(TMP_DIR)
$(TMP_DIR):
	mkdir -p $(TMP_DIR)

## Create artifacts directory
.PHONY: $(ARTIFACT_DIR)
$(ARTIFACT_DIR):
	mkdir -p $(ARTIFACT_DIR)

## Deploy RHDH database
.PHONY: deploy-rhdh-db
deploy-rhdh-db:
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -c

## Undeploy RHDH database
.PHONY: undeploy-rhdh-db
undeploy-rhdh-db:
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -C

## Deploy Keycloak
deploy-keycloak:
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -k

## Deploy LDAP
deploy-ldap:
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -l

## Deploy RHDH with OLM
.PHONY: deploy-rhdh-olm
deploy-rhdh-olm: $(TMP_DIR) deploy-rhdh-db
	date -u -Ins>$(TMP_DIR)/deploy-before
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -o -i "$(AUTH_PROVIDER)"
	date -u -Ins>$(TMP_DIR)/deploy-after

## Undeploy RHDH with OLM
.PHONY: undeploy-rhdh-olm
undeploy-rhdh-olm:
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -o -d

## Install workflows
.PHONY: install-workflows
install-workflows:
	cd ./ci-scripts/rhdh-setup; ./deploy.sh -w

## Uninstall workflows
.PHONY: uninstall-workflows
uninstall-workflows:
	-cd ./ci-scripts/rhdh-setup; ./deploy.sh -W

##	=== Locust Operator ===

## Deploy and install locust operator helm chart
.PHONY: deploy-locust
deploy-locust: namespace
	helm repo add $(LOCUST_OPERATOR_REPO) https://abdelrhmanhamouda.github.io/locust-k8s-operator/ --force-update --namespace $(LOCUST_NAMESPACE)

	@if ! helm list --namespace $(LOCUST_NAMESPACE) | grep -q "$(LOCUST_OPERATOR)"; then \
		envsubst<./config/locust-k8s-operator.values.yaml > $(TMP_DIR)/locust-k8s-operator.values.yaml; \
		helm install $(LOCUST_OPERATOR) locust-k8s-operator/locust-k8s-operator --namespace $(LOCUST_NAMESPACE) --values $(TMP_DIR)/locust-k8s-operator.values.yaml; \
	else \
		echo "Helm release \"$(LOCUST_OPERATOR)\" already exists"; \
	fi
	kubectl wait --timeout=180s --namespace $(LOCUST_NAMESPACE) --for=condition=ready $$(kubectl get --namespace $(LOCUST_NAMESPACE) pod -l app.kubernetes.io/name=locust-k8s-operator -o name)

## Uninstall locust operator helm chart
.PHONY: undeploy-locust
undeploy-locust: clean
	@kubectl delete crd locusttests.locust.io --wait --ignore-not-found=true
	@kubectl delete namespace $(LOCUST_NAMESPACE) --wait --ignore-not-found=true
	@kubectl delete clusterrolebinding $(LOCUST_NAMESPACE)-locust-k8s-operator --wait --ignore-not-found=true
	@kubectl delete clusterrole $(LOCUST_NAMESPACE)-locust-k8s-operator --wait --ignore-not-found=true
	@helm repo remove $(LOCUST_OPERATOR_REPO) || true

##	=== Testing ===

## Remove test related resources from cluster
## Run `make clean SCENARIO=...` to clean a specific scenario from cluster
.PHONY: clean
clean:
	kubectl delete --namespace $(LOCUST_NAMESPACE) cm locust.$(SCENARIO) --ignore-not-found --wait
	kubectl delete --namespace $(LOCUST_NAMESPACE) locusttests.locust.io $(SCENARIO).test --ignore-not-found --wait || true

.PHONY: test-local
test-local: setup-venv
ifeq ($(shell test "$(PAGE_N_COUNT)" -gt 0 2>/dev/null && echo 1 || echo 0),1)
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --page-n-count $(PAGE_N_COUNT))
endif
ifeq ($(shell test "$(CATALOG_TAB_N_COUNT)" -gt 0 2>/dev/null && echo 1 || echo 0),1)
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --catalog-tab-n-count $(CATALOG_TAB_N_COUNT))
endif
ifneq ($(shell test '$(AUTH_PROVIDER)' == 'keycloak' && echo 1 || echo 0),0)
	$(eval key_pass := $(shell oc -n $(RHDH_NAMESPACE) get secret perf-test-secrets -o template --template='{{.data.keycloak_user_pass}}' | base64 -d))
	$(eval key_host := $(shell oc -n $(RHDH_NAMESPACE) get routes/keycloak -o template --template='{{.spec.host}}' ))
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --keycloak-host $(key_host) --keycloak-password $(key_pass))
ifeq ($(ENABLE_ORCHESTRATOR),true)
ifeq ($(SCENARIO),complex-rbac)
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --enable-orchestrator true)
endif
endif
ifneq ($(shell test $(USERS) -gt $(WORKERS) && echo 1 || echo 0),0)
	@echo "users greater than  workers "
else
	$(eval WORKERS := $(USERS))
endif
else
	@echo "no changes"
endif
	@ if [ -z "$$BASE_HOST" ]; then \
	    if [ "$$ENABLE_HTTP2_PROXY" == "true" ]; then \
	        caddy_host="$$(oc get route caddy-fronting-proxy -n "$$RHDH_NAMESPACE" -o jsonpath='{.spec.host}' 2>/dev/null || true)"; \
	        if [ -z "$$caddy_host" ]; then echo "ERROR: ENABLE_HTTP2_PROXY=true but route caddy-fronting-proxy not found. Run: make deploy-http2-proxy"; exit 1; fi; \
	        BASE_HOST="https://$$caddy_host"; \
	        echo "Locust host is the HTTP/2 proxy: $$BASE_HOST"; \
	    elif [ "$$RHDH_INSTALL_METHOD" == "olm" ]; then \
				if [ "$$AUTH_PROVIDER" == "keycloak" ]; then \
						rhdh_route="rhdh"; \
				else \
						rhdh_route="backstage-developer-hub"; \
				fi; \
				BASE_HOST="https://$$(oc get routes "$$rhdh_route" -n "$$RHDH_NAMESPACE" -o jsonpath='{.spec.host}')"; \
		elif [ "$$RHDH_INSTALL_METHOD" == "helm" ]; then \
				rhdh_route="$$(oc -n "$$RHDH_NAMESPACE" get routes -l app.kubernetes.io/instance="$${RHDH_HELM_RELEASE_NAME}" -o jsonpath='{.items[0].metadata.name}')"; \
				BASE_HOST="https://$$(oc get routes "$$rhdh_route" -n "$$RHDH_NAMESPACE" -o jsonpath='{.spec.host}')"; \
		fi; \
	fi; \
	mkdir -p $(TMP_DIR)/local-test; \
	$(PYTHON_VENV)/bin/locust --host "$$BASE_HOST" --headless --users $$USERS --spawn-rate $$SPAWN_RATE --run-time $$DURATION --print-stats --page-n-count=$$PAGE_N_COUNT --catalog-tab-n-count=$$CATALOG_TAB_N_COUNT --html "$$TMP_DIR/local-test/local-summary.html" --csv "$$TMP_DIR/local-test/summary" $$LOCUST_EXTRA_CMD -f ./scenarios/$$SCENARIO.py > local-locust-test.log
	@echo "All done!!!"


## Deploy and run the locust test
## Run `make test SCENARIO=...` to run a specific scenario
.PHONY: test
test: $(TMP_DIR) $(ARTIFACT_DIR)
	echo $(SCENARIO)>$(TMP_DIR)/benchmark-scenario
ifeq ($(shell test "$(PAGE_N_COUNT)" -gt 0 2>/dev/null && echo 1 || echo 0),1)
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --page-n-count $(PAGE_N_COUNT))
endif
ifeq ($(shell test "$(CATALOG_TAB_N_COUNT)" -gt 0 2>/dev/null && echo 1 || echo 0),1)
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --catalog-tab-n-count $(CATALOG_TAB_N_COUNT))
endif
ifneq ($(shell test '$(AUTH_PROVIDER)' == 'keycloak' && echo 1 || echo 0),0)
	$(eval key_pass := $(shell oc -n $(RHDH_NAMESPACE) get secret perf-test-secrets -o template --template='{{.data.keycloak_user_pass}}' | base64 -d))
	$(eval key_host := $(shell oc -n $(RHDH_NAMESPACE) get routes/keycloak -o template --template='{{.spec.host}}' ))
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --keycloak-host $(key_host) --keycloak-password $(key_pass))
ifeq ($(ENABLE_ORCHESTRATOR),true)
ifeq ($(SCENARIO),complex-rbac)
	$(eval LOCUST_EXTRA_CMD := $(LOCUST_EXTRA_CMD) --enable-orchestrator true)
endif
endif
ifneq ($(shell test $(USERS) -gt $(WORKERS) && echo 1 || echo 0),0)
	@echo "users greater than  workers "
else
	$(eval WORKERS := $(USERS))
endif
else
	@echo "no changes"
endif
	@ if [ -z "$$BASE_HOST" ]; then \
	    if [ "$$ENABLE_HTTP2_PROXY" == "true" ]; then \
	        caddy_host="$$(oc get route caddy-fronting-proxy -n "$$RHDH_NAMESPACE" -o jsonpath='{.spec.host}' 2>/dev/null || true)"; \
	        if [ -z "$$caddy_host" ]; then echo "ERROR: ENABLE_HTTP2_PROXY=true but route caddy-fronting-proxy not found. Run: make deploy-http2-proxy"; exit 1; fi; \
	        BASE_HOST="https://$$caddy_host"; \
	        echo "Locust host is the HTTP/2 proxy: $$BASE_HOST"; \
	    elif [ "$$RHDH_INSTALL_METHOD" == "olm" ]; then \
				if [ "$$AUTH_PROVIDER" == "keycloak" ]; then \
						rhdh_route="rhdh"; \
				else \
						rhdh_route="backstage-developer-hub"; \
				fi; \
				BASE_HOST="https://$$(oc get routes "$$rhdh_route" -n "$$RHDH_NAMESPACE" -o jsonpath='{.spec.host}')"; \
		elif [ "$$RHDH_INSTALL_METHOD" == "helm" ]; then \
				rhdh_route="$$(oc -n "$$RHDH_NAMESPACE" get routes -l app.kubernetes.io/instance="$${RHDH_HELM_RELEASE_NAME}" -o jsonpath='{.items[0].metadata.name}')"; \
				BASE_HOST="https://$$(oc get routes "$$rhdh_route" -n "$$RHDH_NAMESPACE" -o jsonpath='{.spec.host}')"; \
		fi; \
	fi; \
	envsubst < locust-test-template.yaml | tee $(TMP_DIR)/locust-test.yaml | kubectl apply --namespace $(LOCUST_NAMESPACE) -f - ; \
	if [[ "$(SCENARIO)" == *"ui"* ]]; then \
		kubectl create --namespace $(LOCUST_NAMESPACE) configmap locust.$(SCENARIO) --from-file scenarios/$(SCENARIO).py $(addprefix --from-file ,$(wildcard scenarios/ui_shared.py)) --dry-run=client -o yaml | kubectl apply --namespace $(LOCUST_NAMESPACE) -f - ; \
	else \
		kubectl create --namespace $(LOCUST_NAMESPACE) configmap locust.$(SCENARIO) --from-file scenarios/$(SCENARIO).py --dry-run=client -o yaml | kubectl apply --namespace $(LOCUST_NAMESPACE) -f - ; \
	fi
	date -u -Ins>$(TMP_DIR)/benchmark-before
	timeout=$$(python3 -c "from datetime import datetime, timedelta;t_add=int('680'); print(int((datetime.now() + timedelta(seconds=t_add)).timestamp()))"); while [ -z "$$(kubectl get --namespace $(LOCUST_NAMESPACE) pod -l performance-test-pod-name=$(SCENARIO)-test-master -o name)" ]; do if [ "$$(date "+%s")" -gt "$$timeout" ]; then echo "ERROR: Timeout waiting for locust master pod to start"; exit 1; else echo "Waiting for locust master pod to start..."; sleep 5s; fi; done
	kubectl wait --namespace $(LOCUST_NAMESPACE) --for=condition=Ready=true $$(kubectl get --namespace $(LOCUST_NAMESPACE) pod -l performance-test-pod-name=$(SCENARIO)-test-master -o name) --timeout=60s
	@echo "Getting locust master log:"
	kubectl logs --namespace $(LOCUST_NAMESPACE) -f -l performance-test-pod-name=$(SCENARIO)-test-master | tee load-test.log
	date -u -Ins>$(TMP_DIR)/benchmark-after
	@echo "All done!!!"


## Collect RHDH database logs
.PHONY: get-rhdh-db-logs
get-rhdh-db-logs:
	@echo "Collecting RHDH DB logs:"
	mkdir -p $(TMP_DIR)/rhdh-db-logs
	if [ "$(RHDH_DB_VENDOR)" = "cloudnative-pg" ]; then \
		oc -n $(RHDH_NAMESPACE) logs --tail=-1 -l cnpg.io/cluster=rhdh-postgresql-cluster --prefix > $(TMP_DIR)/rhdh-db-logs/postgresql.log; \
	elif [ "$(RHDH_DB_VENDOR)" = "crunchy-postgres" ]; then \
		statefulsets=$$(oc -n $(RHDH_NAMESPACE) get statefulset -o name) || exit 1; \
		statefulsets=$$(echo -e "$${statefulsets}\n" | grep rhdh-postgresql-cluster-primary | sed 's/statefulset.apps\///') || exit 1; \
		[ -n "$${statefulsets}" ] || { echo "No matching StatefulSet found" >&2; exit 1; }; \
		for ss in $${statefulsets}; do \
			oc -n $(RHDH_NAMESPACE) exec $${ss}-0 -- sh -c 'cat /pgdata/pg18/log/postgresql*.log' > $(TMP_DIR)/rhdh-db-logs/postgresql-$${ss}.log || exit 1; \
		done; \
	else \
		echo "Invalid RHDH_DB_VENDOR: $(RHDH_DB_VENDOR). Allowed values are crunchy-postgres or cloudnative-pg" >&2; \
		exit 1; \
	fi

## Run the scalability test
## Run `make test-scalability SCENARIO=...` to run a specific scenario
.PHONY: test-scalability
test-scalability:
	cd ./ci-scripts/scalability; ./test-scalability.sh

## Run shellcheck on all of the shell scripts
.PHONY: shellcheck
shellcheck:
	if [ ! -f "shellcheck" ]; then \
	  case "$$(uname -s)" in \
	    Linux) url="https://github.com/koalaman/shellcheck/releases/download/stable/shellcheck-stable.linux.x86_64.tar.xz" ;; \
	    Darwin) url="https://github.com/koalaman/shellcheck/releases/download/stable/shellcheck-stable.darwin.x86_64.tar.xz" ;; \
	    *) echo "Unsupported OS: $$(uname -s)" >&2; exit 1 ;; \
	  esac; \
	  curl -sSL -o shellcheck.tar.xz $$url; \
	  tar -xvf shellcheck.tar.xz --strip-components=1 shellcheck-stable/shellcheck; \
	  rm -rvf shellcheck.tar.xz; \
	fi; \
	find . -name '*.sh' -exec shellcheck {} +

.PHONY: pre-commit
pre-commit:
	pre-commit run --all-files

## Run all linters
.PHONY: lint
lint: shellcheck
	find . -name '*.sh' -exec shellcheck {} +

## Compare local overlay plugin OCI tags with rhdh-plugin-export-overlays
.PHONY: check-plugins
check-plugins:
	./ci-scripts/check-plugins.sh

##	=== CI ===

## Ensure HTTP/2 Caddy fronting proxy (Helm only; ENABLE_HTTP2_PROXY / RHDH_INSTALL_METHOD=helm)
.PHONY: deploy-http2-proxy
deploy-http2-proxy:
ifeq ($(RHDH_INSTALL_METHOD),olm)
	@echo "ERROR: ENABLE_HTTP2_PROXY / deploy-http2-proxy only works with Helm (RHDH_INSTALL_METHOD=helm)"
	@exit 1
endif
	cd ci-scripts/rhdh-setup; ./deploy.sh -H

## Run the load test in CI end to end
.PHONY: ci-run
ci-run: setup-venv deploy-locust ensure-catalog-population test

## Deploy and populate RHDH in CI end to end
.PHONY: ci-deploy
ci-deploy: namespace
ifeq ($(RHDH_INSTALL_METHOD),helm)
ci-deploy: deploy-rhdh-helm
else ifeq ($(RHDH_INSTALL_METHOD),olm)
ci-deploy: deploy-rhdh-olm
endif
ifeq ($(ENABLE_HTTP2_PROXY),true)
ifneq ($(RHDH_INSTALL_METHOD),helm)
	@echo "ERROR: ENABLE_HTTP2_PROXY only works with Helm (RHDH_INSTALL_METHOD=helm); got $(RHDH_INSTALL_METHOD)"
	@exit 1
endif
	@echo "Ensuring HTTP/2 Caddy proxy (Helm; install already baked URLs when possible)"
	@$(MAKE) deploy-http2-proxy
endif


##	=== Maintanence ===

## Backup the locust images in quay.io
.PHONY: backup-locust-images
backup-locust-images:
	$(eval BACKUP_TIMESTAMP := $(shell date +%Y%m%d-%H%M%S --utc))
	skopeo copy --all --src-no-creds docker://quay.io/backstage-performance/locust:latest-2.x docker://quay.io/backstage-performance/locust:backup-$(BACKUP_TIMESTAMP)
	skopeo copy --all --src-no-creds docker://quay.io/backstage-performance/locust_exporter:latest-2.x docker://quay.io/backstage-performance/locust_exporter:backup-$(BACKUP_TIMESTAMP)
	skopeo copy --all --src-no-creds docker://quay.io/backstage-performance/locust-k8s-operator:latest-2.x docker://quay.io/backstage-performance/locust-k8s-operator:backup-$(BACKUP_TIMESTAMP)

## Make the locust images in quay.io up to date with docker.io
## Requires write permissions to quay.io/backstage-performance organization or individual repos
.PHONY: update-locust-images
update-locust-images: backup-locust-images build-locust-image build-locust-exporter-image push-locust-image push-locust-exporter-image
	skopeo copy --all --src-no-creds docker://docker.io/lotest/locust-k8s-operator:latest docker://quay.io/backstage-performance/locust-k8s-operator:latest-2.x

LOCUST_IMAGE := quay.io/backstage-performance/locust:latest-2.x
LOCUST_MANIFEST := localhost/backstage-performance/locust:latest-2.x
.PHONY: build-locust-image
build-locust-image:
	podman manifest rm $(LOCUST_MANIFEST) 2>/dev/null || true
	podman untag $(LOCUST_MANIFEST) 2>/dev/null || true
	podman build --platform linux/amd64,linux/arm64 \
	  --manifest $(LOCUST_MANIFEST) \
	  -f ./ci-scripts/ui/locust.Containerfile ./ci-scripts/ui

.PHONY: push-locust-image
push-locust-image:
	podman manifest push --all \
	  $(LOCUST_MANIFEST) \
	  docker://$(LOCUST_IMAGE)

LOCUST_EXPORTER_IMAGE := quay.io/backstage-performance/locust_exporter:latest-2.x
LOCUST_EXPORTER_MANIFEST := localhost/backstage-performance/locust_exporter:latest-2.x
.PHONY: build-locust-exporter-image
build-locust-exporter-image:
	podman manifest rm $(LOCUST_EXPORTER_MANIFEST) 2>/dev/null || true
	podman untag $(LOCUST_EXPORTER_MANIFEST) 2>/dev/null || true
	podman build --platform linux/amd64,linux/arm64 \
	  --manifest $(LOCUST_EXPORTER_MANIFEST) \
	  -f ./ci-scripts/locust-exporter/Containerfile $(TMP_DIR)/locust-exporter.git

.PHONY: push-locust-exporter-image
push-locust-exporter-image:
	podman manifest push --all \
	  $(LOCUST_EXPORTER_MANIFEST) \
	  docker://$(LOCUST_EXPORTER_IMAGE)

## Undeploy RHDH
.PHONY: undeploy-rhdh
ifeq ($(RHDH_INSTALL_METHOD),helm)
undeploy-rhdh: undeploy-rhdh-helm
else ifeq ($(RHDH_INSTALL_METHOD),olm)
undeploy-rhdh: undeploy-rhdh-olm
endif

## Clean local resources
.PHONY: clean-local
clean-local:
	rm -rvf *.log shellcheck $(TMP_DIR)

## Clean artifacts
.PHONY: clean-artifacts
clean-artifacts:
	rm -rvf $(ARTIFACT_DIR)

## Clean all
.PHONY: clean-all
clean-all: namespace clean clean-local clean-artifacts uninstall-workflows psql-debug-cleanup undeploy-rhdh-db undeploy-rhdh

## Deploy pgAdmin
.PHONY: deploy-pgadmin
deploy-pgadmin:
	cd ci-scripts/rhdh-setup; ./pgadmin.sh -i

## Undeploy pgAdmin
.PHONY: undeploy-pgadmin
undeploy-pgadmin:
	cd ci-scripts/rhdh-setup; ./pgadmin.sh -d

## Debug PostgreSQL
.PHONY: psql-debug
psql-debug:
	cd ci-scripts/rhdh-setup; ./deploy.sh -e

## Clean PostgreSQL debug
.PHONY: psql-debug-cleanup
psql-debug-cleanup:
	cd ci-scripts/rhdh-setup; ./deploy.sh -E

## Ensure catalog population
.PHONY: ensure-catalog-population
ensure-catalog-population:
	rm -rvf $(TMP_DIR)/rhdh_token.json	
	cd ci-scripts/rhdh-setup; ./deploy.sh -p

## Collect NodeJS profiling data
export DOWNLOAD_ONLY ?= false
export GATHER_MEMORY_PROFILE ?= true
export GATHER_CPU_PROFILE ?= true
.PHONY: collect-nodejs-profiling
collect-nodejs-profiling:
	DOWNLOAD_ONLY=$(DOWNLOAD_ONLY) GATHER_MEMORY_PROFILE=$(GATHER_MEMORY_PROFILE) GATHER_CPU_PROFILE=$(GATHER_CPU_PROFILE) ./ci-scripts/collect-nodejs-profiling.sh

##	=== Help ===

## Print help message for all Makefile targets
## Run `make` or `make help` to see the help
.PHONY: help
help: ## Credit: https://gist.github.com/prwhite/8168133#gistcomment-2749866

	@printf "Usage:\n  make <target>\n\n";

	@awk '{ \
			if ($$0 ~ /^.PHONY: [a-zA-Z\-_0-9]+$$/) { \
				helpCommand = substr($$0, index($$0, ":") + 2); \
				if (helpMessage) { \
					printf "\033[36m%-20s\033[0m %s\n", \
						helpCommand, helpMessage; \
					helpMessage = ""; \
				} \
			} else if ($$0 ~ /^[a-zA-Z\-_0-9.]+:/) { \
				helpCommand = substr($$0, 0, index($$0, ":")); \
				if (helpMessage) { \
					printf "\033[36m%-20s\033[0m %s\n", \
						helpCommand, helpMessage; \
					helpMessage = ""; \
				} \
			} else if ($$0 ~ /^##/) { \
				if (helpMessage) { \
					helpMessage = helpMessage"\n                     "substr($$0, 3); \
				} else { \
					helpMessage = substr($$0, 3); \
				} \
			} else { \
				if (helpMessage) { \
					print "\n                     "helpMessage"\n" \
				} \
				helpMessage = ""; \
			} \
		}' \
		$(MAKEFILE_LIST)
