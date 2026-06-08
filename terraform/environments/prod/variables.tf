variable "resource_group_name" {
  type    = string
  default = "rg-zero-trust-hybrid-prod"
}

variable "location" {
  type    = string
  default = "westeurope"
}

variable "network_watcher_name" {
  type = string
}

variable "flow_log_storage_account_id" {
  type = string
}
