# Read-only deploy key for the private infra repository. Terraform keeps the
# private half in its state (an accepted bootstrap secret); add the public
# half to GitHub: `make argocd-deploy-key`.
resource "tls_private_key" "repository" {
  algorithm = "ED25519"
}

resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  wait             = true
  timeout          = 600

  values = [
    file("${path.module}/../../../bootstrap/argocd/values.yaml"),
    yamlencode({
      configs = {
        repositories = {
          infra = {
            type          = "git"
            url           = var.repository_url
            sshPrivateKey = tls_private_key.repository.private_key_openssh
          }
        }
      }
    }),
  ]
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

  depends_on = [helm_release.argocd]
}
