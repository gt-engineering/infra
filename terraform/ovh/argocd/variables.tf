variable "environment" {
  description = "Environment name: Argo CD syncs clusters/<environment>/."
  type        = string
}

variable "repository_url" {
  description = "Git repository Argo CD reads (SSH form)."
  type        = string
}

variable "repository_revision" {
  description = "Branch Argo CD follows."
  type        = string
}

variable "argocd_chart_version" {
  description = "argo-cd Helm chart version."
  type        = string
}

variable "argocd_apps_chart_version" {
  description = "argocd-apps Helm chart version (installs the root Application)."
  type        = string
}
