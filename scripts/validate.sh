#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
cd "$repo_root"

for chart in charts/cortex-data charts/cortex charts/podolog charts/n8n; do
  helm lint "$chart"
done

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT INT TERM

helm template cortex-data charts/cortex-data --namespace cortex > "$tmp_dir/cortex-data.yaml"
helm template cnpg cloudnative-pg \
  --repo https://cloudnative-pg.github.io/charts \
  --version 0.29.0 \
  --namespace cnpg-system > "$tmp_dir/cloudnative-pg.yaml"
helm template argocd-image-updater argocd-image-updater \
  --repo https://argoproj.github.io/argo-helm \
  --version 1.2.4 \
  --namespace argocd > "$tmp_dir/argocd-image-updater.yaml"
# Render every environment: each clusters/<env>/ has a matching environments/<env>/.
for cluster_dir in clusters/*/; do
  env=$(basename "$cluster_dir")
  values=environments/$env
  kubectl kustomize "$cluster_dir" > "$tmp_dir/$env-root-apps.yaml"
  # A new environment starts with only its root (clusters/<env>/); its
  # apps, platform and workloads are checked once they exist.
  if [ -d "$values/external-secrets" ]; then
    kubectl kustomize "$values/external-secrets" > "$tmp_dir/$env-external-secrets.yaml"
  fi
  if [ ! -f "$values/cortex/values.yaml" ]; then
    continue
  fi
  helm template cortex charts/cortex --namespace cortex \
    -f "$values/cortex/values.yaml" \
    -f "$values/cortex/release.yaml" > "$tmp_dir/$env-cortex.yaml"
  helm template podolog charts/podolog --namespace podolog \
    -f "$values/podolog/values.yaml" \
    -f "$values/podolog/release.yaml" > "$tmp_dir/$env-podolog.yaml"
  helm template n8n charts/n8n --namespace n8n \
    -f "$values/n8n/values.yaml" > "$tmp_dir/$env-n8n.yaml"
  kubectl kustomize "$values/platform" > "$tmp_dir/$env-platform.yaml"
  kubectl kustomize "$values/image-updater" > "$tmp_dir/$env-image-updater-config.yaml"
  kubectl kustomize "$cluster_dir/platform" > "$tmp_dir/$env-platform-apps.yaml"
  kubectl kustomize "$cluster_dir/workloads" > "$tmp_dir/$env-workload-apps.yaml"

  release_text=$(cat "$values/cortex/release.yaml" "$values/podolog/release.yaml")
  if [ "$(printf '%s\n' "$release_text" | grep -Ec 'ghcr\.io/.+:main@sha256:[0-9a-f]{64}$')" -ne 3 ]; then
    echo "$values: release files must contain exactly three immutable main-tag image references." >&2
    exit 1
  fi
done
kubectl kustomize platform/config > "$tmp_dir/platform-base.yaml"

grep -q 'targetRevision: 0.29.0' clusters/development/platform/cloudnative-pg.yaml
grep -Eq 'tag: 1\.30\.0@sha256:[0-9a-f]{64}$' clusters/development/platform/cloudnative-pg.yaml
grep -Eq 'image: ghcr.io/cloudnative-pg/postgresql:16\.10-system-trixie@sha256:[0-9a-f]{64}$' \
  charts/cortex-data/values.yaml
grep -q 'cortex-postgres-rw:5432' ansible/vault.example.yml
grep -Eq 'image: docker\.io/n8nio/n8n:[0-9]+\.[0-9]+\.[0-9]+@sha256:[0-9a-f]{64}$' charts/n8n/values.yaml
grep -q 'targetRevision: 1.2.4' clusters/development/platform/image-updater.yaml
grep -q 'v1.2.2@sha256:6a61e42794105cfd0ca029068f0cfc27bc29b9882d23df7bded7fcd1e14203da' \
  clusters/development/platform/image-updater.yaml

for manifest in "$tmp_dir"/*.yaml; do
  if command -v kubeconform >/dev/null 2>&1; then
    kubeconform -strict -summary -ignore-missing-schemas "$manifest"
  else
    docker run --rm -i \
      ghcr.io/yannh/kubeconform:v0.7.0-alpine@sha256:8f0eeaaa96ba27ba1500b0e4b1c215acc358d159c62a7ecae58d7a03403287b0 \
      -strict -summary -ignore-missing-schemas < "$manifest"
  fi
done

find scripts -type f -name '*.sh' -exec bash -n {} \;
if command -v shellcheck >/dev/null 2>&1; then
  find scripts -type f -name '*.sh' -exec shellcheck {} +
fi

vault_file=ansible/inventories/development/group_vars/all/vault.yml
if test -f "$vault_file"; then
  head -n 1 "$vault_file" | grep -Eq "^\\\$ANSIBLE_VAULT;1\\.[12];AES256(;development)?$" || {
    echo "$vault_file is not an encrypted Ansible Vault file." >&2
    exit 1
  }
else
  echo "Vault has not been initialized yet; run make vault-create before bootstrap." >&2
fi

if git grep -nE 'BEGIN (OPENSSH|RSA) PRIVATE KEY|AUTH_(ACCESS|REFRESH)_TOKEN_SECRET=' -- \
  ':!ansible/vault.example.yml' \
  ':!ansible/roles/preflight/tasks/main.yml' \
  ':!docs/**' \
  ':!scripts/validate.sh'; then
  echo 'A plaintext secret appears to be tracked.' >&2
  exit 1
fi
