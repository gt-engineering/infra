variable "environment" {
  description = "Environment name: Argo CD syncs clusters/<environment>/."
  type        = string
}

variable "repository_url" {
  description = "Git repository Argo CD reads (HTTPS form, for the GitHub App)."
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

variable "github_app_id" {
  description = "App ID of the read-only GitHub App Argo CD uses."
  type        = string
}

variable "github_app_installation_id" {
  description = "Installation ID of that app on gt-engineering."
  type        = string
}

variable "github_app_private_key_base64" {
  description = "The app's private key (.pem), base64 on one line. From KeePass: TF_VAR_github_app_private_key_base64."
  type        = string
  sensitive   = true
}
