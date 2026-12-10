#!/usr/bin/env bash
# Gera ansible/inventory/hosts.yml a partir dos leases DHCP do dnsmasq no PVE.
# Uso: ./scripts/gen-inventory.sh   (roda do host Fedora)
set -euo pipefail

PVE="root@192.168.122.246"
OUT="$(dirname "$0")/../ansible/inventory/hosts.yml"

LEASES=$(ssh -o BatchMode=yes "$PVE" 'cat /var/lib/misc/dnsmasq.leases /run/dnsmasq.leases 2>/dev/null | sort -u')

[ -z "$LEASES" ] && { echo "Nenhum lease DHCP encontrado no PVE ainda."; exit 1; }

declare -A GROUPS=( [srv-linux]="linux_servers" [db-postgres]="databases" [mon-]="monitoring" )

echo "all:" > "$OUT"
echo "  children:" >> "$OUT"
echo "    linux_servers:" >> "$OUT"
echo "      hosts: {}" >> "$OUT"
echo "    databases:" >> "$OUT"
echo "      hosts: {}" >> "$OUT"
echo "    monitoring:" >> "$OUT"
echo "      hosts: {}" >> "$OUT"
echo "" >> "$OUT"
echo "  vars:" >> "$OUT"
echo "    ansible_user: root" >> "$OUT"
echo "    ansible_ssh_private_key_file: ~/.ssh/id_ed25519" >> "$OUT"

# Abordagem simples: mapa hostname->ip num arquivo separado para o inventory script
# do Ansible (inventory.py) ou geramos hosts.ini estatico.
INI="$(dirname "$OUT")/hosts.ini"
echo "# Gerado por gen-inventory.sh em $(date -Is)" > "$INI"
echo "" >> "$INI"

while read -r expiry mac ip hostname client_id; do
  [ -z "${ip:-}" ] && continue
  short="${hostname%%.*}"
  echo "$short ansible_host=$ip" >> "$INI"
done <<< "$LEASES"

echo "hosts.ini gerado em $INI"
cat "$INI"
