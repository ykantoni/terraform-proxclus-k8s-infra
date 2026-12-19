# External Secrets Addon Module

Installs [External Secrets Operator](https://external-secrets.io/) (ESO), which
copies secrets from the OpenBao server outside the cluster into ordinary
Kubernetes Secrets. See vm-infra's `openbao/README.md` for that server.

## Responsibilities

This module manages:

- the `external-secrets` namespace (`var.namespace`)
- the `external-secrets` Helm release
- a `system:auth-delegator` binding for the operator's ServiceAccount, so
  OpenBao can validate its logins against the API server
- a `ClusterSecretStore` (`charts/openbao-secret-store`) usable only from
  `var.allowed_namespaces`

It reads `var.openbao_ca_cert_path` at plan time, so OpenBao must have been
started first (`just apply` in vm-infra); destroying doesn't need the file. It expects a bootstrapped cluster and the
`helm`/`kubernetes` providers to be configured by the caller.

## Exposure

Synced values are normal Secrets: stored in etcd, encrypted at rest by Talos, and
readable by anyone with `get secrets` in that namespace. Choosing ESO over the
agent injector or CSI driver means apps need no changes, and running or
restarting pods don't depend on OpenBao being unsealed. If OpenBao is sealed,
only refreshes stop.

The store uses one OpenBao role, so `allowed_namespaces` is the boundary between
namespaces: add one only for apps that should read everything in
`openbao/external-secrets.hcl`.
