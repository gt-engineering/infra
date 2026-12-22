# Refactor plan: make Ansible app-agnostic

_Started 2026-12-22. Update the status column as phases land._

## Goal

Ansible is the layer **underneath** the apps: it prepares a server and hands
it to Argo CD. A lower layer must not know about the layers above it, so
Ansible should not contain a single app name.

**Done when** this returns nothing (and `scripts/validate.sh` enforces it):

```bash
grep -rniE 'cortex|podolog|n8n' ansible/ --exclude=vault.yml
```

Adding, renaming or removing an app is then a Git commit only, never an
Ansible change and never `make bootstrap`.

## Where Ansible knows about apps today

| Place | What it knows | Why it is there |
| --- | --- | --- |
| `roles/kubernetes_secrets` | App namespaces, 6 Secrets, `rollout restart` of named deployments | App secrets live in Ansible Vault, so Ansible must deliver them before Argo CD starts the apps |
| `roles/gitops_bootstrap` | App names (3 lists), `cortex-postgres`, `cortex-redis`, `n8n-postgres` | Ansible enforces start-up order (operator → databases → apps) because Argo CD does not wait for child Applications to become healthy by default |
| `roles/verification` | 4 deployments, 4 certificates, Cortex port-forward check, 3 public URLs | Hand-written smoke tests from when Cortex was the only app |
| `roles/preflight` | Cortex/n8n Vault keys and their formats, Cortex/Podolog release files, the Cortex `DATABASE_URL` pattern | Validates the app secrets it is about to deliver |
| Inventories, `vault.example.yml` | `cortex_postgres_user`, `n8n_postgres_user`, app secret values | Same reason as `kubernetes_secrets` |

Two root causes explain almost everything: **app secrets are delivered by
Ansible**, and **Ansible, not Argo CD, enforces ordering and health**.

## Target end state

Ansible keeps only what must exist before Argo CD can run:

| Role | Responsibility |
| --- | --- |
| `preflight` | Host checks and validation of the few bootstrap secrets |
| `host_packages` | OS packages |
| `k3s` | Install and configure k3s |
| `argocd` | Install Argo CD; Git deploy key; admin password; GitHub webhook secret; the secret-decryption key |
| `gitops_bootstrap` | Apply **one** root Application, then wait until **every** Application is Synced and Healthy |
| `verification` | Generic: all Applications Healthy, all Certificates Ready, Secret encryption on |

The Vault shrinks to: the Argo CD admin password and its hash, the Argo CD
repository deploy key, the Argo CD GitHub webhook secret, and the Sealed
Secrets private key.

## Phases

### Phase 0: land pending work (prerequisite)

| Step | Status |
| --- | --- |
| Merge `fix/pin-k3s-installer`. `main` downloads `get.k3s.io`, whose content changes upstream, so its pinned checksum fails on a fresh install | ☑ 2026-12-22 |
| Merge `refactor/gitops-owned-config`, wait for Argo CD to sync `cortex`, run `make bootstrap` once | ☐ |
| Merge `refactor/environment-overlays` (no bootstrap needed) | ☐ |

### Phase 1: Argo CD owns ordering and health

Removes app names from `gitops_bootstrap` and `verification`. No secret
changes, so this phase can land independently.

1. Add Argo CD's documented health check for `argoproj.io/Application` to
   `bootstrap/argocd/values.yaml` (`configs.cm.resource.customizations`).
   With it, an app-of-apps waits for each sync wave's child apps to be
   **Healthy** before starting the next wave.
2. Express the start-up order with sync waves on the Application files
   (some exist already): operators and CRDs → platform config and
   databases → workloads.
3. Replace the two roots with one root per environment
   (`clusters/<env>/`, containing `platform/` and `workloads/` as child
   app-of-apps in consecutive waves). Ansible applies only that root.
4. Rewrite `gitops_bootstrap` as: apply the root, then poll
   `kubectl get applications -n argocd -o json` until every Application is
   `Synced` and `Healthy`. Recovery of failed syncs loops over whatever
   Applications exist instead of a name list.
5. Rewrite `verification` generically: every Application Healthy, every
   `Certificate` in every namespace Ready, k3s Secret encryption enabled.
   Drop the Cortex port-forward check and the per-app deployment waits:
   every app has a readiness probe, so Argo CD's Healthy already means the
   app answers its health endpoint.
6. Optional public check without app names: read hostnames from the
   Gateway listeners (`kubectl get gateway -A -o json`) and confirm each
   serves a valid certificate.

**Risk:** low. The deployed manifests do not change; only how Ansible
waits. Test by running `make bootstrap` twice on the live server; the
second run must report no changes.

### Phase 2: secrets move to Git (Sealed Secrets)

Removes app names from `kubernetes_secrets`, `preflight`, the inventories
and the Vault. This is the larger phase.

1. Add the Sealed Secrets controller as a platform Application in an early
   sync wave.
2. Store the controller's sealing key in the Vault. Ansible creates it in the
   cluster **before** the controller starts, so a rebuilt server can still
   decrypt every SealedSecret already in Git. This is the only new
   bootstrap secret.
3. For each existing Secret (`cortex-runtime`, `cortex-database-credentials`,
   `n8n-runtime`, `n8n-database-credentials`, and the two Image Updater
   Secrets), create a SealedSecret with the **same name and namespace**
   next to the app's values in `environments/<env>/<app>/`. Before
   switching, annotate the live Secret with
   `sealedsecrets.bitnami.com/managed: "true"` so the controller is allowed
   to take it over without deleting it.
4. Add Stakater Reloader as a platform app and annotate the app Deployments,
   so a changed Secret restarts its pods. This replaces Ansible's
   `rollout restart` tasks.
5. Delete from Ansible: the app namespace creation (`platform/config/namespaces.yaml`
   and `CreateNamespace=true` already cover it; Ansible keeps creating only
   `argocd`, which must exist before Argo CD is installed), the app Secret tasks, the
   restarts, the app checks in `preflight`, the app variables in the
   inventories, and the app keys in `vault.example.yml`.
6. Document the new workflow in `docs/secrets.md`: create a Secret →
   `kubeseal` → commit.

**Risk:** medium. A wrong key or name leaves an app without its Secret.
Migrate one app at a time, starting with n8n, and keep the old Ansible
task until that app is verified.

### Phase 3: optional simplifications

| Change | Effect |
| --- | --- |
| Argo CD manages its own chart after the first install | Argo CD upgrades become Git commits; Ansible installs it only once |
| Install Argo CD through k3s's built-in Helm controller (`HelmChart` manifest in `/var/lib/rancher/k3s/server/manifests/`) | No Helm binary on the server; the `helm` role disappears |

### Phase 4: small cleanups

- Use `ansible_user` instead of the hard-coded `/home/deploy` (k3s role and
  `scripts/argocd-tunnel.sh`, `scripts/lens-tunnel.sh`).
- Rename `managed_path: /etc/cortex-infra` and the inventory host name
  `cortex-vps` to app-neutral names.
- Remove the preflight assertion that compares `infra_repository_url` with
  its own literal value.
- Keep the Let's Encrypt email only in `platform/config/cluster-issuer.yaml`
  and drop `letsencrypt_email` and its matching check from Ansible.
- Replace the fixed `argocdServerAdminPasswordMtime` with a value that
  changes when the password changes.
- Stop running `helm repo add` and `helm repo update` on every bootstrap
  (or remove them entirely with Phase 3).
- Add the "no app names in `ansible/`" guard to `scripts/validate.sh`.
