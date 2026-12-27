variable "ovh_subsidiary" {
  description = "OVH subsidiary of the account (the account is Polish)."
  type        = string
}

variable "okms_region" {
  description = "Region of the Secret Manager (OKMS) domain."
  type        = string
}

variable "reader_email" {
  description = "Contact email OVH requires for the read-only IAM user (not a login)."
  type        = string
}
