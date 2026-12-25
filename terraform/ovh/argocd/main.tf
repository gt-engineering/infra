resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  wait             = true
  timeout          = 600

  values = [file("${path.module}/../../../bootstrap/argocd/values.yaml")]
}

# Argo CD reads the repo as a read-only GitHub App: the app's private key only
# mints 1-hour tokens. A plain Secret (not Helm values) keeps the key out of
# the Helm release record and out of `terraform plan` output. App ID and
# installation ID are not secret; the key comes from KeePass (TF_VAR_...).
resource "kubernetes_secret_v1" "repository" {
  metadata {
    name      = "argocd-repo-infra"
    namespace = helm_release.argocd.namespace
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    type                    = "git"
    url                     = var.repository_url
    githubAppID             = var.github_app_id
    githubAppInstallationID = var.github_app_installation_id
    githubAppPrivateKey     = base64decode(var.github_app_private_key_base64)
  }
}

# The one root Application: everything else comes from clusters/<env>/ in Git.
# Same settings as bootstrap/root.yaml (Hetzner).
resource "helm_release" "root" {
  name       = "cluster-root"
  namespace  = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_chart_version

  values = [yamlencode({
    applications = {
      cluster-root = {
        namespace = "argocd"
        project   = "default"
        source = {
          repoURL        = var.repository_url
          targetRevision = var.repository_revision
          path           = "clusters/${var.environment}"
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "argocd"
        }
        syncPolicy = {
          automated = { prune = true, selfHeal = true }
          retry = {
            limit   = 10
            backoff = { duration = "10s", factor = 2, maxDuration = "3m" }
          }
          syncOptions = ["CreateNamespace=true", "PruneLast=true", "ServerSideApply=true"]
        }
      }
    }
  })]

  depends_on = [kubernetes_secret_v1.repository]
}
