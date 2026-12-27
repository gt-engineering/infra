# The safe: an OVH Secret Manager (OKMS) domain. Secret values are typed in
# the OVH console and never pass through Terraform.
resource "ovh_okms" "this" {
  ovh_subsidiary = var.ovh_subsidiary
  region         = var.okms_region
  display_name   = "gtlab-production"
}

# A dedicated, read-only identity for External Secrets Operator in the cluster.
resource "random_password" "reader" {
  length           = 40
  override_special = "-_.!"
}

resource "ovh_me_identity_user" "reader" {
  login       = "eso-production"
  email       = var.reader_email
  group       = "UNPRIVILEGED"
  password    = random_password.reader.result
  description = "External Secrets Operator on gtlab-production: reads Secret Manager only"
}

resource "ovh_iam_policy" "reader" {
  name        = "eso-production-read-secrets"
  description = "Read secrets of the gtlab-production Secret Manager"
  identities  = [ovh_me_identity_user.reader.urn]
  resources   = [ovh_okms.this.iam.urn]
  allow = [
    "okms:apikms:secret/get",
    "okms:apikms:secret/version/getData",
    "okms:apiovh:secret/get",
  ]
}

# Token for that identity. It is a bootstrap secret: Terraform keeps it in
# its state and hands it to the cluster; nobody has to copy it.
resource "ovh_me_identity_user_token" "reader" {
  user_login  = ovh_me_identity_user.reader.login
  name        = "external-secrets"
  description = "Used by External Secrets Operator on gtlab-production"
}

resource "kubernetes_namespace_v1" "external_secrets" {
  metadata {
    name = "external-secrets"
  }
}

resource "kubernetes_secret_v1" "okms_token" {
  metadata {
    name      = "ovh-okms-token"
    namespace = kubernetes_namespace_v1.external_secrets.metadata[0].name
  }

  data = {
    token = ovh_me_identity_user_token.reader.token
  }
}
