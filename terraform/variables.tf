variable "proxmox_endpoint" {
  description = "Endpoint da API do Proxmox VE, ex: https://192.168.1.10:8006/"
  type        = string
  sensitive   = true
}

variable "proxmox_api_token" {
  description = "API token no formato user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "proxmox_node" {
  description = "Nome do nó PVE"
  type        = string
  default     = "pve"
}

variable "proxmox_insecure" {
  description = "Ignorar verificação TLS (lab)"
  type        = bool
  default     = true
}

variable "datastore_id" {
  description = "ID do datastore para discos (ex: local-lvm)"
  type        = string
  default     = "local-lvm"
}

variable "template_node" {
  description = "Nó onde estão os templates"
  type        = string
  default     = "pve"
}

variable "ssh_public_key" {
  description = "Chave pública SSH injetada via cloud-init"
  type        = string
  sensitive   = true
  default     = ""
}

# Redes do ambiente empresarial simulado (ver docs/network-design.md)
variable "networks" {
  description = "Mapeamento nome->tag VLAN usado nas VMs"
  type        = map(number)
  default = {
    management = 10   # mgmt / hypervisor-adjacent
    servers    = 20   # servidores linux
    databases  = 30   # postgres primário/réplica
    windows    = 40   # AD, DFS, estações windows
    monitor    = 50   # prometheus/grafana/zabbix/wazuh
  }
}

variable "vm_password" {
  description = "Senha root das VMs (cloud-init) — usar vault em produção"
  type        = string
  sensitive   = true
  default     = "Lab@ChangeMe123"
}
