output "dashboard_uids" {
  value = [for name, cm in kubernetes_config_map.dashboard : jsondecode(cm.data["${name}.json"]).uid]
}
