variable "namespace" {
  description = "Namespace kube-prometheus-stack runs in; the dashboards' ConfigMaps and this module's Helm release go here"
  type        = string
  default     = "monitoring"
}

variable "enable_gpu" {
  description = "Add the GPU dashboard and alerts. Needs dcgm-exporter (module.gpu_operator with enable_dcgm_exporter)."
  type        = bool
}

variable "enable_longhorn" {
  description = "Scrape Longhorn and add its dashboard and alerts"
  type        = bool
}

variable "longhorn_namespace" {
  description = "Namespace Longhorn runs in"
  type        = string
  default     = "longhorn-system"
}
