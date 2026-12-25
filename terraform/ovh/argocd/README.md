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
make argocd-ui           # http://localhost:8081, user admin
```

Argo CD reads the repository through a read-only GitHub App (Contents:
Read, installed only on `infra`). Its App ID and installation ID are in
`terraform.tfvars`; its private key is the KeePass entry
`TF_VAR_github_app_private_key_base64` (the .pem, base64 on one line). The
key ends up in the Terraform state and in the `argocd-repo-infra` Secret
(created by Terraform directly, so it is not in the Helm release record),
both accepted bootstrap secrets; it can only mint 1-hour, read-only tokens.
