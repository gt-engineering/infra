# Not secret: they go into the ClusterSecretStore in Git.
output "okms_id" {
  value = ovh_okms.this.id
}

output "okms_rest_endpoint" {
  value = ovh_okms.this.rest_endpoint
}
