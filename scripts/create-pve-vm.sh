#!/usr/bin/env bash
# Cria a VM que hospeda o Proxmox VE (nested KVM habilitado).
# Requer: ISO em isos/proxmox-ve_*.iso
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ISO="$(ls "${LAB_DIR}"/isos/proxmox-ve_*.iso | head -1)"
DISK="${LAB_DIR}/vms/proxmox-ve.qcow2"
POOL="default"

[[ -f "$DISK" ]] && { echo "Disco já existe: $DISK"; exit 1; }

virt-install \
  --connect qemu:///system \
  --name proxmox-ve \
  --memory 6144 \
  --vcpus 6 \
  --cpu host-passthrough \
  --machine q35 \
  --boot uefi \
  --features vmport=off \
  --disk "path=${DISK},size=80,bus=virtio,format=qcow2" \
  --cdrom "$ISO" \
  --os-variant detect=on,require=off \
  --network "network=default,model=virtio" \
  --graphics spice,listen=127.0.0.1 \
  --noautoconsole

echo "VM criada. Instale o PVE pelo console gráfico (virt-manager) ou:"
echo "  virt-viewer --connect qemu:///system proxmox-ve"
