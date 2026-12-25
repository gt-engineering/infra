resource "ovh_cloud_project_kube" "this" {
  service_name = var.project_id
  name         = var.cluster_name
  region       = var.region
  version      = var.kubernetes_version
  plan         = "free"

  update_policy = "MINIMAL_DOWNTIME"

  timeouts {
    create = "30m"
    update = "30m"
  }
}

resource "ovh_cloud_project_kube_nodepool" "default" {
  service_name   = ovh_cloud_project_kube.this.service_name
  kube_id        = ovh_cloud_project_kube.this.id
  name           = "default"
  flavor_name    = var.node_flavor
  desired_nodes  = var.node_count
  min_nodes      = var.node_count
  max_nodes      = var.node_count
  autoscale      = false
  monthly_billed = var.monthly_billed

  timeouts {
    create = "30m"
    update = "30m"
  }
}
