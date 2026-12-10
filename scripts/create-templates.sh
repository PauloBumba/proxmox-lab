#!/usr/bin/env bash
# Cria templates Debian cloud-image e Windows no PVE para uso pelo Terraform.
# Execute NO HOST Proxmox VE (ou via ssh root@<pve>):
#   ssh root@<pve> 'bash -s' < scripts/create-templates.sh
#
# Pré-requisito Debian: imagem cloud https://cloud.debian.org/images/cloud/
set -euo pipefail

STORAGE="local-lvm"
NODE="$(hostname -s)"

echo "==> Criando template Debian 12 cloud-image"

IMG_URL="https://cloud.debian.org/images/cloud/debian-12/latest/debian-12-generic-amd64.qcow2"
IMG="/tmp/debian-12-generic-amd64.qcow2"
VMID=9000

curl -fSL -o "$IMG" "$IMG_URL"

qm create "$VMID" --name tmpl-debian-12 --memory 2048 --cores 2 \
  --net0 virtio,bridge=vmbr0 --scsihw virtio-scsi-single --agent enabled=1
qm importdisk "$VMID" "$IMG" "$STORAGE"
qm set "$VMID" --scsi0 "$STORAGE":vm-"$VMID"-disk-0
qm set "$VMID" --ide2 "$STORAGE":cloudinit
qm set "$VMID" --boot order=scsi0
qm set "$VMID" --serial0 socket --vga serial0
qm set "$VMID" --ciuser root --ipconfig0 ip=dhcp
qm template "$VMID"
echo "Template tmpl-debian-12 criado (VMID $VMID)"

# --- Windows (Fase 6) -------------------------------------------------------
# Criar template Windows exige ISO do Windows + cloudbase-init.
# Procedimento resumido:
#   1. Baixar cloudbase-init: https://cloudbase.it/downloads/
#   2. Criar VM Windows Server com a ISO, instalar, instalar cloudbase-init
#   3. qm template <vmid> --name tmpl-win2022
# Documentar aqui quando executado.
