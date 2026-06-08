variable "vnet_name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "address_space" {
  type    = list(string)
  default = ["10.10.0.0/16"]
}

variable "bastion_subnet_prefix" {
  type    = list(string)
  default = ["10.10.0.0/26"]
}

variable "web_subnet_prefix" {
  type    = list(string)
  default = ["10.10.1.0/24"]
}

variable "app_subnet_prefix" {
  type    = list(string)
  default = ["10.10.2.0/24"]
}

variable "db_subnet_prefix" {
  type    = list(string)
  default = ["10.10.3.0/24"]
}

variable "management_subnet_prefix" {
  type    = list(string)
  default = ["10.10.4.0/24"]
}

variable "network_watcher_name" {
  type = string
}

variable "flow_log_storage_account_id" {
  type = string
}

variable "log_analytics_workspace_id" {
  type = string
}

variable "log_analytics_workspace_resource_id" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
