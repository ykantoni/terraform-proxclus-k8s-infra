# Managed by the kubernetes provider rather than Helm, for the same reason as
# every other addon's namespace (see e.g. modules/addons/argocd).
resource "kubernetes_namespace" "external_secrets" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "external_secrets" {
  depends_on = [
    kubernetes_namespace.external_secrets,
  ]

  name      = "external-secrets"
  namespace = var.namespace

  repository = "https://charts.external-secrets.io"
  chart      = "external-secrets"
  version    = var.external_secrets_version

  # Also proves the webhook is up: the ClusterSecretStore below is validated
  # by it.
  wait    = true
  timeout = var.helm_timeout

  values = [
    yamlencode(var.external_secrets_extra_values),
  ]
}

# OpenBao is outside the cluster, so it has no ServiceAccount of its own to
# review tokens with. It reviews each login with the token being presented,
# which needs the TokenReview access this grants. See `just bao-k8s` in vm-infra.
resource "kubernetes_cluster_role_binding" "auth_delegator" {
  metadata {
    name = "external-secrets-auth-delegator"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "system:auth-delegator"
  }

  subject {
    kind      = "ServiceAccount"
    name      = "external-secrets"
    namespace = var.namespace
  }

  depends_on = [
    kubernetes_namespace.external_secrets,
  ]
}

# A chart rather than a kubernetes_manifest for the same reason as ArgoCD's
# root Application: the CRD only exists once helm_release.external_secrets has
# applied, so it can't be schema-checked at plan time.
resource "helm_release" "secret_store" {
  depends_on = [
    helm_release.external_secrets,
    kubernetes_cluster_role_binding.auth_delegator,
  ]

  name      = "openbao-secret-store"
  namespace = var.namespace

  chart = "${path.module}/charts/openbao-secret-store"

  # try() above and a precondition rather than a bare file(): `tofu destroy`
  # evaluates this too, and removing the cluster must not depend on OpenBao.
  lifecycle {
    precondition {
      condition     = fileexists(var.openbao_ca_cert_path)
      error_message = "${var.openbao_ca_cert_path} not found. Start OpenBao first: run `just apply` from vm-infra or the umbrella repo."
    }
  }

  values = [
    yamlencode({
      name               = var.store_name
      server             = var.openbao_addr
      caCert             = try(file(var.openbao_ca_cert_path), "")
      role               = var.openbao_role
      allowedNamespaces  = var.allowed_namespaces
      serviceAccountName = "external-secrets"
    })
  ]
}
