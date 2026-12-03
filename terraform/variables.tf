variable "winrm_user" {
  description = "Пользователь Windows с правами Hyper-V"
  type        = string
}

variable "winrm_password" {
  description = "Пароль пользователя. Передаётся через TF_VAR_winrm_password, в файлах не хранится"
  type        = string
  sensitive   = true
}

variable "vm_name" {
  type    = string
  default = "netbox-tf"
}

variable "vm_cpus" {
  type    = number
  default = 2
}

variable "vm_memory_gb" {
  type    = number
  default = 2
}

variable "switch_name" {
  description = "NetAdapterInterfaceDescription"
  type        = string
  default     = "Default Switch"
}

variable "base_vhdx" {
  type    = string
  default = "C:\\HyperV\\base\\jammy.vhdx"
}

variable "seed_iso" {
  description = "ISO с cloud-init (метка cidata)"
  type        = string
  default     = "C:\\HyperV\\seed\\netbox-tf-seed.iso"
}
