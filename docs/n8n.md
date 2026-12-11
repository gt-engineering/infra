# n8n

n8n runs publicly at `https://n8n.podolog-warsaw.pl` from
[`charts/n8n`](../charts/n8n), in its own `n8n` namespace with a dedicated
single-instance CloudNativePG cluster (`n8n-postgres`). Workflows, credentials
and execution history live in PostgreSQL; the `n8n-data` volume holds the
instance settings in `/home/node/.n8n`.

## Before the first deployment

1. Add a DNS `A` record for `n8n.podolog-warsaw.pl` pointing to the VPS. The
   Let's Encrypt HTTP-01 challenge fails without it.
2. Add the two values from [`ansible/vault.example.yml`](../ansible/vault.example.yml)
   with `make vault-edit`:

   ```bash
   openssl rand -hex 32   # vault_n8n_encryption_key
   openssl rand -hex 24   # vault_n8n_postgres_password
   ```

   **Back up `vault_n8n_encryption_key` separately in a password manager.**
   n8n encrypts every saved credential with it; if it is lost or changed, those
   credentials cannot be decrypted. Never rotate it on an existing instance.
3. Commit the encrypted Vault and the manifests, then run `make bootstrap`.

## Claim the owner account immediately

A fresh n8n instance lets the first visitor create the owner account. As soon
as `https://n8n.podolog-warsaw.pl` responds, open it, create the owner account,
and enable two-factor authentication under **Settings → Personal**.

## Upgrades

The image is pinned by version and digest in
[`charts/n8n/values.yaml`](../charts/n8n/values.yaml) and is intentionally not
managed by Image Updater, because upgrades can run database migrations.

1. Read the release notes for breaking changes.
2. Resolve the new multi-arch digest, for example
   `docker buildx imagetools inspect docker.io/n8nio/n8n:<version>`.
3. Update the tag, digest and `appVersion`, open a pull request, and merge it.
   Argo CD recreates the single pod; n8n migrates the database on start.

To roll back after a migration, restore the database as described in
[database operations](database.md); downgrading the image alone is not safe.

## Operations

```bash
kubectl -n n8n get pods,pvc,cluster
kubectl -n n8n logs deployment/n8n
kubectl -n n8n rollout restart deployment/n8n
```
