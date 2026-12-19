variable "external_secrets_version" {
  description = "external-secrets Helm chart version. Check https://github.com/external-secrets/external-secrets/releases for the latest before relying on this default."
  type        = string
  default     = "2.14.0"
}

variable "namespace" {
  description = "Namespace External Secrets Operator is installed into. OpenBao's Kubernetes auth role binds to it (see `just bao-k8s` in vm-infra), so changing this means changing that too."
  type        = string
  default     = "external-secrets"
}

variable "external_secrets_extra_values" {
  description = "Extra external-secrets Helm values merged over the chart's defaults"
  type        = any
  default     = {}
}

variable "helm_timeout" {
  description = "Seconds to wait for the release to become ready. Higher than Helm's 300s default: on a new cluster it installs alongside Longhorn and Prometheus, and missed the default while their images were pulling too."
  type        = number
  default     = 600
}

variable "openbao_addr" {
  description = "URL of the OpenBao server, reachable from pods"
  type        = string
}

variable "openbao_ca_cert_path" {
  description = "Local path to the PEM certificate OpenBao's TLS listener is verified against"
  type        = string
}

variable "openbao_role" {
  description = "OpenBao Kubernetes auth role the operator logs in as"
  type        = string
  default     = "external-secrets"
}

variable "allowed_namespaces" {
  description = "Namespaces allowed to read through the ClusterSecretStore. Every ExternalSecret reads with the operator's single OpenBao role, so anyone able to create one in a listed namespace can read all that role can."
  type        = list(string)
}

variable "store_name" {
  description = "Name of the ClusterSecretStore"
  type        = string
  default     = "openbao"
}
