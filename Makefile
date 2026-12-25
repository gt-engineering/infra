ANSIBLE_DIR := ansible
VENV := $(ANSIBLE_DIR)/.venv
TOOLS := $(ANSIBLE_DIR)/.tools
export PATH := $(abspath $(TOOLS)):$(PATH)
ANSIBLE_ENV := ANSIBLE_HOME=$(ANSIBLE_DIR)/.ansible-home XDG_CACHE_HOME=$(ANSIBLE_DIR)/.cache ANSIBLE_CONFIG=$(ANSIBLE_DIR)/ansible.cfg
ANSIBLE_PLAYBOOK := $(ANSIBLE_ENV) $(VENV)/bin/ansible-playbook
# Target environment: make bootstrap ENV=<name> uses ansible/inventories/<name>/.
ENV ?= development
INVENTORY := $(ANSIBLE_DIR)/inventories/$(ENV)/hosts.yml
VAULT_FILE := $(ANSIBLE_DIR)/inventories/$(ENV)/group_vars/all/vault.yml

.PHONY: ansible-setup argocd-password-hash vault-create vault-edit ansible-check bootstrap argocd-tunnel lens-tunnel \
	cluster-init cluster-plan cluster-apply kubeconfig

# OVHcloud production cluster (Terraform). Credentials come from KeePass via
# scripts/with-ovh-credentials.sh, or from the environment in CI.
TF_CLUSTER := terraform -chdir=terraform/ovh/cluster
WITH_OVH := ./scripts/with-ovh-credentials.sh
KUBECONFIG_PRODUCTION ?= $(HOME)/.kube/gtlab-production.yaml

ansible-setup:
	python3 -m venv $(VENV)
	$(VENV)/bin/python -m pip install --upgrade pip
	$(VENV)/bin/pip install --requirement $(ANSIBLE_DIR)/requirements.txt
	./scripts/install-local-helm.sh
	./scripts/install-local-kubeconform.sh

argocd-password-hash:
	$(VENV)/bin/python ./scripts/generate-argocd-password-hash.py

vault-create:
	@test ! -e $(VAULT_FILE) || { echo "$(VAULT_FILE) already exists; use make vault-edit"; exit 1; }
	$(ANSIBLE_ENV) $(VENV)/bin/ansible-vault encrypt --vault-id $(ENV)@prompt --output $(VAULT_FILE) $(ANSIBLE_DIR)/vault.example.yml
	@echo "Encrypted Vault created. Now run: make vault-edit"

vault-edit:
	@test -f $(VAULT_FILE)
	$(ANSIBLE_ENV) $(VENV)/bin/ansible-vault edit --vault-id $(ENV)@prompt $(VAULT_FILE)

ansible-check:
	$(ANSIBLE_ENV) $(VENV)/bin/ansible-lint $(ANSIBLE_DIR)/playbooks/*.yml
	$(ANSIBLE_PLAYBOOK) -i $(ANSIBLE_DIR)/inventories/ci/hosts.yml $(ANSIBLE_DIR)/playbooks/bootstrap.yml --syntax-check
	./scripts/validate.sh

bootstrap:
	$(ANSIBLE_PLAYBOOK) -i $(INVENTORY) --vault-id $(ENV)@prompt --ask-become-pass $(ANSIBLE_DIR)/playbooks/bootstrap.yml

argocd-tunnel:
	./scripts/argocd-tunnel.sh

lens-tunnel:
	./scripts/lens-tunnel.sh

cluster-init:
	$(WITH_OVH) $(TF_CLUSTER) init

cluster-plan:
	$(WITH_OVH) $(TF_CLUSTER) plan -out=tfplan

cluster-apply:
	$(WITH_OVH) $(TF_CLUSTER) apply tfplan
	rm -f terraform/ovh/cluster/tfplan

kubeconfig:
	mkdir -p $(dir $(KUBECONFIG_PRODUCTION))
	umask 077 && $(WITH_OVH) $(TF_CLUSTER) output -raw kubeconfig > $(KUBECONFIG_PRODUCTION)
	@echo "Wrote $(KUBECONFIG_PRODUCTION). Use: export KUBECONFIG=$(KUBECONFIG_PRODUCTION)"
