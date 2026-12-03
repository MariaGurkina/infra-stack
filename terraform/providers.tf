terraform {
  required_version = ">= 1.6"

  required_providers {
    hyperv = {
      source  = "taliesins/hyperv"
      version = "~> 1.2"
    }
  }
}

provider "hyperv" {
  user     = var.winrm_user
  password = var.winrm_password
  host     = "172.29.16.1"
  port     = 5985
  https    = false
  insecure = true
  use_ntlm = true
}
