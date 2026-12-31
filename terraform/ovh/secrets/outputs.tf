# Not secret: they go into the ClusterSecretStore in Git.
output "okms_id" {
  value = data.ovh_okms_resource.this.id
}

output "okms_rest_endpoint" {
  value = data.ovh_okms_resource.this.rest_endpoint
}
