# Infra Lab — Proxmox VE + Automação

Plataforma de automação de infraestrutura rodando sobre um Proxmox VE em VM (nested KVM).

## Arquitetura

```
Fedora 44 (host, KVM)
└── VM: proxmox-ve (PVE 9.3)          <- este diretório é a "plataforma"
    ├── chr-router (MikroTik CHR)     <- roteador/NAT/firewall, gateway das VLANs
    ├── VMs provisionadas via Terraform (bpg/proxmox)
    │   ├── srv-linux-01/02  (cloud-init + Ansible)
    │   ├── db-postgres-01   (primário)
    │   ├── db-postgres-02   (réplica streaming)
    │   ├── mon-prometheus   (Prometheus + Grafana)
    │   ├── mon-zabbix       (monitoramento tradicional)
    │   ├── mon-wazuh        (SIEM)
    │   └── win-*            (AD DS, DNS, DHCP, DFS — Fase 6)
    ├── SDN: VLANs 10/20/30/40/50 (ver docs/network-design.md)
    ├── Backup: jobs PBS/Vzdump agendados
    └── Monitoring: Prometheus + Grafana + Zabbix + Wazuh
```

> **Atenção — memória**: o desenho completo precisa de ~30GB RAM dentro do PVE.
> O host tem 16GB; a VM `proxmox-ve` foi criada com 6GB. Para o lab completo,
> aumente a VM para 12–14GB (`virsh setmaxmem proxmox-ve 12G --config` +
> `virsh setmem`) ou rode as fases gradualmente (Terraform permite `-target`).

## Componentes

| Camada       | Ferramenta                          | Localização      |
|--------------|-------------------------------------|------------------|
| Hypervisor   | Proxmox VE 9.3 (VM nested)          | QEMU/KVM no host|
| Roteador     | MikroTik CHR (RouterOS)             | VM no PVE        |
| Rede         | VLANs 10/20/30/40/50 + IP plan      | `docs/network-design.md` |
| Provisionamento | Terraform + provider `bpg/proxmox` | `terraform/`     |
| Configuração | Ansible                             | `ansible/`       |
| Identidade   | AD DS + DNS + DHCP (failover)       | win-dc-01/02     |
| Arquivos     | DFS Namespace + DFS Replication     | win-dfs-01       |
| SIEM         | Wazuh (indexer + manager + dashboard) | mon-wazuh      |
| Observabilidade | Prometheus, Grafana, Zabbix      | mon-prometheus / mon-zabbix |
| CLI/automação| Makefile + scripts                  | `Makefile`       |

## Quickstart

```bash
# 1. Criar a VM do Proxmox (após baixar a ISO em isos/)
./scripts/create-pve-vm.sh

# 2. Instalar o PVE (console VNC ou autoinstall)
virt-viewer --connect qemu:///system <dominio>   # ou virt-manager

# 3. Após o PVE estar no ar, configurar acesso API:
export PROXMOX_VE_ENDPOINT=https://<ip-pve>:8006/
export PROXMOX_VE_API_TOKEN_ID=root@pam!terraform
export PROXMOX_VE_API_TOKEN_SECRET=xxxxxxxx
export TF_VAR_proxmox_api_token=...              # ver terraform/terraform.tfvars.example

# 4. Provisionar VMs
cd terraform && terraform init && terraform plan && terraform apply

# 5. Configurar com Ansible
cd ansible && ansible-playbook -i inventory/hosts.yml playbooks/site.yml

# 6. Publicar monitoramento na VM mon-prometheus e subir a stack
make monitor-up          # rsync monitoring/ -> mon-prometheus:/opt/monitoring + compose up
make monitor-status     # estado dos containers
```

## Monitoramento (Fase 5)

| Stack | VM | URL / porta | Credenciais padrão |
|-------|----|-------------|--------------------|
| Prometheus + Grafana | mon-prometheus (192.168.122.163) | http://192.168.122.163:9090 · http://192.168.122.163:3000 | Grafana `admin` / `${GRAFANA_ADMIN_PASSWORD}` (fallback `admin`) |
| Zabbix (server + frontend + MySQL) | mon-zabbix (192.168.122.90) | http://192.168.122.90/zabbix/ · server `10051` | `Admin` / `zabbix` |
| Wazuh (indexer + manager + dashboard) | mon-wazuh (192.168.122.6) | https://192.168.122.6 · API `55000` · agentes `1514/1515` | `admin` / `admin` |

Todos os exporters (node_exporter em todas as VMs Linux + postgres_exporter no
primário) são instalados pelo role `monitoring_agent` do Ansible. O Prometheus já
coleta 10 alvos; o único alvo pendente é o `postgres_exporter` da réplica
(`db-postgres-02`), que depende da TASK de réplica streaming.

> **Nota — mon-wazuh**: o disco foi expandido de 20G para 50G (`qm resize` +
> `growpart`/`resize2fs`) e foi criado um swapfile de 2G. A detecção de
> vulnerabilidades (feed CVE ~10.9G descompactado) ficou **desabilitada** em
> `ossec.conf` por falta de RAM no host nested; reabilite com
> `<vulnerability-detection><enabled>yes</enabled>` após ampliar a VM.
> As senhas padrão devem ser trocadas com
> `/usr/share/wazuh-indexer/plugins/opensearch-security/tools/wazuh-passwords-tool.sh`.

## Roadmap

1. **Fase 1** — PVE no ar + Terraform provisionando 1 VM Linux cloud-init
2. **Fase 2** — Ansible: hardening base, PostgreSQL primário + réplica streaming
3. **Fase 3** — SDN: VLANs (mgmt/data/db/monitor), bridges virtuais
4. **Fase 4** — Backup: job Vzdump agendado + PBS opcional
5. **Fase 5** — Monitoring: Prometheus exporters + Grafana dashboards + Zabbix + Wazuh ✅
6. **Fase 6** — Windows: template Win (cloudbase-init) + WinRM via Ansible
