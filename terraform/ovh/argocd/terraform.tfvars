# Not secret.
environment         = "production"
repository_url      = "https://github.com/gt-engineering/infra.git"
repository_revision = "main"

# Same Argo CD chart as Hetzner (ansible/inventories/development).
argocd_chart_version      = "9.5.22"
argocd_apps_chart_version = "2.0.8"

# Read-only GitHub App "Argo CD production" (not secret).
github_app_id              = "6397240"
github_app_installation_id = "197507971"
