resource "hyperv_vhd" "disk" {
  path        = "C:\\HyperV\\vms\\${var.vm_name}.vhdx"
  vhd_type    = "Differencing"
  parent_path = var.base_vhdx
}

resource "hyperv_machine_instance" "vm" {
  name                 = var.vm_name
  generation           = 2
  processor_count      = var.vm_cpus
  memory_startup_bytes = var.vm_memory_gb * 1024 * 1024 * 1024
  dynamic_memory       = true


  hard_disk_drives {
    controller_type     = "Scsi"
    controller_number   = 0
    controller_location = 0
    path                = hyperv_vhd.disk.path
  }

  dvd_drives {
    controller_number   = 0
    controller_location = 1
    path                = var.seed_iso
  }

  network_adaptors {
    name        = "eth0"
    switch_name = var.switch_name
  }

  vm_firmware {
    enable_secure_boot              = "On"
    secure_boot_template            = "MicrosoftUEFICertificateAuthority"
    console_mode                    = "Default"
    pause_after_boot_failure        = "Off"
    preferred_network_boot_protocol = "IPv4"
  }

  vm_processor {
    compatibility_for_migration_enabled        = false
    compatibility_for_older_operating_systems_enabled = false
    enable_host_resource_protection            = false
    expose_virtualization_extensions           = false
    maximum                                    = 100
    relative_weight                            = 100
    reserve                                    = 0
  }

  state = "Running"
}
