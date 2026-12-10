locals {
  # VMs do ambiente empresarial simulado.
  # IMPORTANTE: os templates (ex: tmpl-debian-13) devem existir no PVE
  # — ver scripts/create-templates.sh
  vms = {
    "srv-linux-01" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.servers
      cores       = 2
      memory      = 1024
      description = "Servidor Linux app-01"
    }
    "srv-linux-02" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.servers
      cores       = 2
      memory      = 1024
      description = "Servidor Linux app-02"
    }
    "db-postgres-01" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.databases
      cores       = 4
      memory      = 1536
      description = "PostgreSQL primario"
    }
    "db-postgres-02" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.databases
      cores       = 2
      memory      = 1024
      description = "PostgreSQL replica streaming"
    }
    "mon-prometheus" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.monitor
      cores       = 2
      memory      = 1024
      description = "Prometheus + Grafana"
    }
    "mon-zabbix" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.monitor
      cores       = 2
      memory      = 1024
      description = "Zabbix server"
    }
    "mon-wazuh" = {
      template    = "tmpl-debian-13"
      vlan        = var.networks.monitor
      cores       = 4
      memory      = 3072
      description = "Wazuh manager + indexer (SIEM)"
    }
    # --- Fase 6: Windows ---
    # Requer template cloudbase-init (tmpl-win2022). O DC entrega AD+DNS+DHCP;
    # DFS-N/DFS-R configurados via Ansible (roles/windows_*).
    # "win-dc-01" = { template = "tmpl-win2022", vlan = var.networks.windows,
    #                 cores = 2, memory = 4096, description = "AD DS + DNS + DHCP (primario)" }
    # "win-dc-02" = { template = "tmpl-win2022", vlan = var.networks.windows,
    #                 cores = 2, memory = 4096, description = "AD DS replica + DNS + DHCP failover" }
    # "win-dfs-01" = { template = "tmpl-win2022", vlan = var.networks.windows,
    #                  cores = 2, memory = 4096, description = "DFS Namespace + Replication" }
  }
}

# Lista todas as VMs/templates do PVE para resolver VMID por nome
data "proxmox_virtual_environment_vms" "all" {}

locals {
  # mapa nome-do-template -> vm_id
  template_ids = {
    for vm in data.proxmox_virtual_environment_vms.all.vms : vm.name => vm.vm_id
    if contains(values(local.vms)[*].template, vm.name)
  }
}

data "proxmox_virtual_environment_vm" "template" {
  for_each = { for k, v in local.vms : k => v.template }

  node_name = var.proxmox_node
  vm_id     = local.template_ids[each.value]
}

resource "proxmox_virtual_environment_vm" "vm" {
  for_each = local.vms

  name        = each.key
  node_name   = var.proxmox_node
  description = each.value.description
  tags        = ["lab", "terraform"]
  on_boot     = true

  clone {
    vm_id         = data.proxmox_virtual_environment_vm.template[each.key].vm_id
    node_name     = var.template_node
    datastore_id  = var.datastore_id
    full          = true
    retries       = 3
  }

  cpu {
    cores = each.value.cores
    type  = "host" # host-passthrough: expõe vmx/ept p/ nested KVM nas guests
    flags = ["+pcid"]
  }

  memory {
    dedicated = each.value.memory
  }

  agent {
    enabled = true
  }

  operating_system {
    type = "l26" # Linux >= 2.6
  }

  initialization {
    datastore_id = "local-lvm"

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }

    user_account {
      username = "root"
      password = var.vm_password
    }

    dns {
      domain = "lab.local"
    }
  }

  network_device {
    bridge   = "vmbr0"
    vlan_id  = null # TODO: reativar quando CHR/VLANs estiverem no ar
    firewall = false
    model    = "virtio"
  }
}
