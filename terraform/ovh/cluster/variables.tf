variable "project_id" {
  description = "OVHcloud Public Cloud project ID (gtlab)."
  type        = string
}

variable "region" {
  description = "OVHcloud region of the cluster."
  type        = string
}

variable "cluster_name" {
  description = "Name of the Managed Kubernetes cluster."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes minor version, for example \"1.33\". null = the latest OVH offers at creation."
  type        = string
  default     = null
}

variable "node_flavor" {
  description = "Instance type of the worker nodes."
  type        = string
}

variable "node_count" {
  description = "Number of worker nodes."
  type        = number
}

variable "monthly_billed" {
  description = "Bill nodes monthly (cheaper for always-on nodes). Changing it recreates the node pool."
  type        = bool
  default     = false
}
