locals {
  dashboards = {
    for name, enabled in {
      gpu      = var.enable_gpu
      longhorn = var.enable_longhorn
    } : name => file("${path.module}/dashboards/${name}.json") if enabled
  }
}

# kube-prometheus-stack's Grafana sidecar loads any ConfigMap labelled
# grafana_dashboard=1, in any namespace, and reloads it when it changes.
# Dashboards edited in Grafana's UI are overwritten on the next change here:
# export the JSON back into dashboards/ to keep an edit.
resource "kubernetes_config_map" "dashboard" {
  for_each = local.dashboards

  metadata {
    name      = "homelab-dashboard-${each.key}"
    namespace = var.namespace

    labels = {
      grafana_dashboard = "1"
    }
  }

  data = {
    "${each.key}.json" = each.value
  }
}

# A chart rather than kubernetes_manifest for the same reason as cilium's
# cilium-lb-ipam: ServiceMonitor and PrometheusRule are CRDs from
# kube-prometheus-stack, which a fresh cluster doesn't have at plan time.
resource "helm_release" "observability" {
  count = var.enable_gpu || var.enable_longhorn ? 1 : 0

  name      = "observability"
  namespace = var.namespace

  chart = "${path.module}/charts/observability"

  values = [
    yamlencode({
      gpu = {
        enabled = var.enable_gpu
      }
      longhorn = {
        enabled   = var.enable_longhorn
        namespace = var.longhorn_namespace
      }
    })
  ]
}
