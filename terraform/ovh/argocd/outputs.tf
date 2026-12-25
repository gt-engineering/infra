output "deploy_key_public" {
  description = "Add to GitHub: repo Settings → Deploy keys (read-only)."
  value       = tls_private_key.repository.public_key_openssh
}
