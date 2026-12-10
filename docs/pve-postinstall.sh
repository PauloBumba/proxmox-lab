#!/usr/bin/env bash
# Pós-instalação do PVE — execute como root NO HOST Proxmox VE.
# Uso: ssh root@<pve> 'bash -s' < docs/pve-postinstall.sh
set -euo pipefail

NODE="$(hostname -s)"

echo "==> Desabilita repos Enterprise (usa no-subscription repo)"
CODENAME="$(. /etc/os-release && echo "${VERSION_CODENAME:-$(lsb_release -cs)}")"
cat > /etc/apt/sources.list.d/pve-enterprise.list <<EOF
deb http://download.proxmox.com/debian/pve ${CODENAME} pve-no-subscription
EOF
echo "Codename detectado: ${CODENAME}"

echo "==> Bridge vmbr0 VLAN-aware (necessário p/ tags VLAN das VMs)"
pvesh set /nodes/"$NODE"/network/vmbr0 --bridge_vlan_aware 1 || true
# Se vmbr0 não existir como esperado, listar:
#   cat /etc/network/interfaces

echo "==> Atualiza sistema e instala qemu-guest-agent"
apt-get update
apt-get install -y qemu-guest-agent
systemctl enable --now qemu-guest-agent

echo "==> Remove ISO do instalador do cdrom se ainda montada"
# (opcional) ejetar ISOs de instalação antigas

echo "==> Criando usuário API para Terraform"
# root@pam!terraform — troque o secret!
pveum user token add root@pam terraform --privsep 0 --comment "terraform lab" || true

echo "Concluído. Crie o token e guarde o secret para o terraform.tfvars."
