# Secrets for the OVHcloud production cluster

Uses the OVH Secret Manager (OKMS domain in Warsaw, activated once by hand
in the OVH console; its ID is in `terraform.tfvars`) and creates a
read-only IAM user, `eso-production`, for External Secrets Operator. The
user's token goes straight into the Secret `external-secrets/ovh-okms-token`
in the cluster.

**Secret values are never in Terraform.** Type them in the OVH console
(Key and Secret Manager → the Warsaw domain), one secret per Kubernetes Secret,
as JSON (`{"KEY": "value", ...}`). In Git, an `ExternalSecret` names the
secret; External Secrets Operator copies it into the cluster.

```bash
make secrets-init
make secrets-plan
make secrets-apply    # prints okms_id and okms_rest_endpoint at the end
```

Those two outputs are not secret; they go into
`environments/production/external-secrets/cluster-secret-store.yaml`.

The token and the IAM user's random password are in the Terraform state
(accepted bootstrap secrets). The user can only read this one Secret Manager.
