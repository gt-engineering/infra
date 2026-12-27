# The safe: an OVH Secret Manager (OKMS) domain in Warsaw. It is activated
# once by hand in the OVH console (ordering it through the API needs a long
# list of order/termination rights), and Terraform only looks it up. Secret
# values are typed in the console and never pass through Terraform.
data "ovh_okms_resource" "this" {
  id = var.okms_id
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
  resources   = [data.ovh_okms_resource.this.iam.urn]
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
