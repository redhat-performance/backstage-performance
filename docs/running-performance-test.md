# Running the RHDH performance tests

The framework operations are divided into 3 phases:

- Setup/Deploy
- Test
- Collect results

The RHDH is deployed on the OpenShift cluster provisioned on AWS along with the load generating framework simulating concurrent active users interacting with RHDH from multiple places.

RHDH is installed using Helm chart (or OLM operator) with KeyCloak used both as identity provider and OAuth2 server. Both RHDH and KeyCloak have their own PostgreSQL DB all deployed on OpenShift in a single namespace (`rhdh-performance` by default). RHDH has an additional container with `oauth2-proxy` to make the API secure. The test users and groups are created in KeyCloak and the entities are added to the RHDH Catalog during installation.

The load generating part is driven by the [Locust.io Operator](https://abdelrhmanhamouda.github.io/locust-k8s-operator/getting_started/) deployed in the `locust-operator` namespace by default.

The central configuration to control the setup and the performance test itself is the `test.env` file where all the configuration is provided.

To install RHDH and populate the DB with test users, groups and catalog entities:

## Prerequisities

Create `.setenv.local` file with the following content:

```bash
#!/bin/bash

export GITHUB_TOKEN
export GITHUB_USER
export GITHUB_REPO
export QUAY_TOKEN

GITHUB_TOKEN="$(cat /usr/local/ci-secrets/backstage-performance/github-token)"
GITHUB_USER="$(cat /usr/local/ci-secrets/backstage-performance/github-user)"
GITHUB_REPO="$(cat /usr/local/ci-secrets/backstage-performance/github-repo)"
QUAY_TOKEN="$(cat /usr/local/ci-secrets/backstage-performance/quay-token)"
```

Source the `.setenv.local` file to set the above variables with credentials in your shell environment.

```bash
source .setenv.local;
```

## Running a regular performance test against a given version of RHDH (Helm)

### 1. Setup/Deploy

- Uncomment or set the environment variables in the `test.env`

- Deploy RHDH and populate DB with the following command:

```bash
make clean-all |& tee clean.log.txt; mv -vf clean.log.txt clean.log;
./ci-scripts/setup.sh |& tee setup.log;
```

The intermediate files useful for debugging are stored under `.tmp` directory.

### 2. Test

Execute a single performance test with the following the command:

```bash
./ci-scripts/test.sh |& tee test.log;
```

### 3. Collect Results

To collect the resutls and metrics with the following command:

```bash
./ci-scripts/collect-results.sh |& tee collect-results.log
```

The artifacts are collected and stored in a directory specified by the `ARTIFACT_DIR` environment variable (`.artifacts` being the default)

## Running a scalability performance test against a given version of RHDH (Helm)

### 1. Setup/Deploy

- Uncomment or set the environment variables in the `test.env`

- Deploy RHDH and populate DB with the following command:

```bash
make clean-all |& tee clean.log.txt; mv -vf clean.log.txt clean.log
./ci-scripts/scalability/setup.sh |& tee setup.log;
```

The intermediate files useful for debugging are stored under `.tmp` directory.

### 2. Test

Execute a set of scalability test iterations with the following the command:

```bash
./ci-scripts/scalability/test.sh |& tee test.log;
```

### 3. Collect Results

To collect the resutls and metrics with the following command:

```bash
./ci-scripts/scalability/collect-results.sh |& tee collect-results.log
```

The artifacts are collected and stored in a directory specified by the `ARTIFACT_DIR` environment variable (`.artifacts` being the default)

For detailed information on environment variables controlling the performance test see [here](./environment-variables.md).
