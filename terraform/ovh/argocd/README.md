# Argo CD on the OVHcloud production cluster

Installs Argo CD (same chart and values as Hetzner:
`bootstrap/argocd/values.yaml`) and one root Application, `cluster-root`,
that syncs `clusters/production/` from Git. Everything else in the cluster
comes from Git through Argo CD.

The cluster comes from `terraform/ovh/cluster`; this stack reads its
kubeconfig from that stack's state.

```bash
make argocd-init
make argocd-plan
make argocd-apply
make argocd-deploy-key   # add it to GitHub: Settings → Deploy keys, read-only
make argocd-ui           # http://localhost:8081, user admin
```

Terraform creates the repository deploy key and keeps its private half in
the state (`gtlab-tfstate-49b14591`, private). It is an accepted bootstrap
secret; no app secret passes through Terraform.
