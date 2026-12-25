# Not secret.
environment         = "production"
repository_url      = "git@github.com:gt-engineering/infra.git"
repository_revision = "main"

# Same Argo CD chart as Hetzner (ansible/inventories/development).
argocd_chart_version      = "9.5.22"
argocd_apps_chart_version = "2.0.8"
