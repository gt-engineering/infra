variable "okms_id" {
  description = "ID of the Secret Manager (OKMS) domain, activated by hand in the OVH console."
  type        = string
}

variable "reader_email" {
  description = "Contact email OVH requires for the read-only IAM user (not a login)."
  type        = string
}
