# OVHcloud production cluster

Terraform for the OVHcloud Managed Kubernetes cluster (`gtlab` project,
WAW1): the cluster and its node pool. State is in the `gtlab-tfstate-49b14591`
bucket (OVH Object Storage, S3 backend).

Run from the repository root:

```bash
make cluster-init    # once, and after provider or backend changes
make cluster-plan    # shows what would change, saves it to tfplan
make cluster-apply   # applies exactly that plan
make kubeconfig      # writes ~/.kube/gtlab-production.yaml (mode 600)
```

Each command asks for the KeePass master password once and loads every
entry of the `OVH/gtlab` group as an environment variable
(`scripts/with-ovh-credentials.sh`). It needs `KEEPASS_DB` and
`KEEPASS_KEYFILE` in your shell profile. In CI the variables are set
directly and KeePass is skipped.

Values that are not secret are in `terraform.tfvars`.
