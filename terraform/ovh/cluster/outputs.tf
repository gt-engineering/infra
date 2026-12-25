output "cluster_id" {
  value = ovh_cloud_project_kube.this.id
}

output "kubernetes_version" {
  value = ovh_cloud_project_kube.this.version
}

output "kubeconfig" {
  description = "Admin kubeconfig. Read it with `make kubeconfig`; never commit it."
  value       = ovh_cloud_project_kube.this.kubeconfig
  sensitive   = true
}
