# Desenho de Rede — Lab Empresarial

## Topologia

```
Internet (NAT do Fedora via libvirt)
        │
   vmbr0 (libvirt, 192.168.122.0/24)  <- WAN do lab
        │
   ┌────▼─────────────────────────────┐
   │  chr-router (MikroTik CHR VM)    │  WAN: DHCP na vmbr0
   │  RouterOS: NAT, firewall, VLANs │  LANs nas VLANs abaixo
   └────┬───────┬───────┬───────┬────┘
        │       │       │       │
   VLAN10   VLAN20  VLAN30  VLAN40  VLAN50
   MGMT     SERVERS DATABASES WINDOWS MONITOR
```

## Plano de IPs (RFC1918)

| VLAN | Nome        | Sub-rede      | Gateway      | DHCP range        |
|------|-------------|---------------|--------------|-------------------|
| 10   | MGMT        | 10.10.10.0/24 | 10.10.10.1   | .100 – .199       |
| 20   | SERVERS     | 10.20.20.0/24 | 10.20.20.1   | .100 – .199       |
| 30   | DATABASES   | 10.30.30.0/24 | 10.30.30.1   | .100 – .150       |
| 40   | WINDOWS     | 10.40.40.0/24 | 10.40.40.1   | .100 – .199       |
| 50   | MONITOR     | 10.50.50.0/24 | 10.50.50.1   | .100 – .199       |

Gateway de cada VLAN = IP do chr-router naquela interface VLAN.

## Serviços por VLAN

| Serviço            | Onde roda                          | VLAN |
|--------------------|------------------------------------|------|
| DNS                | DC1/DC2 (AD DS)                    | 10/40 |
| DHCP               | DC1/DC2 (failover DHCP)            | todas |
| Active Directory   | win-dc-01, win-dc-02               | 40 |
| DFS-N / DFS-R      | win-dc-01 + file server            | 40 |
| SIEM (Wazuh)       | wazuh-manager + indexer            | 50 |
| Prometheus/Grafana | mon-prometheus                     | 50 |
| Zabbix             | mon-zabbix                         | 50 |
| PostgreSQL         | db-postgres-01/02                  | 30 |
| Apps Linux         | srv-linux-01/02                    | 20 |
| Roteamento/firewall| chr-router                         | todas |

## Monitoramento (VLAN 50)

Enquanto as VLANs do CHR não estão ativas, os serviços escutam na rede de
gerenciamento (`192.168.122.0/24`):

| Serviço | VM | Endereço atual | Porta(s) |
|---------|----|----------------|----------|
| Prometheus | mon-prometheus | 192.168.122.163 | 9090 |
| Grafana | mon-prometheus | 192.168.122.163 | 3000 |
| Zabbix frontend/server | mon-zabbix | 192.168.122.90 | 80 (/zabbix/) / 10051 |
| Wazuh dashboard | mon-wazuh | 192.168.122.6 | 443 |
| Wazuh indexer | mon-wazuh | 127.0.0.1 | 9200 |
| Wazuh API | mon-wazuh | 192.168.122.6 | 55000 |
| Wazuh agentes | mon-wazuh | 192.168.122.6 | 1514 (TCP) / 1515 (enroll) |

Depois da ativação das VLANs, mover esses IPs para `10.50.50.0/24` e ajustar
`monitoring/prometheus/prometheus.yml` e o inventário do Ansible.

## Observações

- O PVE (proxmox-ve) fica na rede de gerenciamento do host (192.168.122.x).
- O chr-router precisa de uma interface na WAN (vmbr0) + subinterfaces VLAN
  (802.1Q) — no PVE isso exige que a bridge suporte VLAN-aware ou usar
  bridges VLAN-aware separadas (vmbr10, vmbr20...). Terraform/SDN resolve.
- DHCP do Windows: escopo por VLAN, failover entre DC1 e DC2 (80/20 ou 60/40).
