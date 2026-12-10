#!/bin/bash
# Cria template Windows Server 2022 (eval) no PVE — instalação unattended via autounattend.xml.
# Pré-requisitos: ISOs em /var/lib/vz/template/iso (SERVER_EVAL, autounattend, virtio-win)
set -euo pipefail
PVE=${PVE:-root@192.168.122.246}
ISO_DIR=/var/lib/vz/template/iso
VMID=${1:-9001}
NAME=${2:-tmpl-win2022}
MEM=${3:-4096}

ssh $PVE bash -s <<REMOTE
set -e
# ISOs esperados
ls $ISO_DIR/SERVER_EVAL_x64FRE_en-us.iso $ISO_DIR/autounattend.iso

qm destroy $VMID --purge 2>/dev/null || true
# e1000 + sata0 = drivers inbox do Windows (sem precisar de virtio-win no install)
qm create $VMID \
  --name $NAME \
  --memory $MEM --cores 4 --sockets 1 \
  --net0 e1000,bridge=vmbr0 \
  --sata0 local-lvm:60 \
  --ide2 $ISO_DIR/SERVER_EVAL_x64FRE_en-us.iso,media=cdrom \
  --ide3 $ISO_DIR/autounattend.iso,media=cdrom \
  --bios ovmf --machine q35 \
  --efidisk0 local-lvm:1,efitype=4m,pre-enrolled-keys=0 \
  --agent enabled=1 \
  --ostype win11 \
  --boot order=ide2

qm start $VMID
echo "VM $VMID ($NAME) iniciada — instalação unattended em andamento (~15-25min)."
echo "Acompanhe: qm terminal $VMID  ou console no painel :8006"
REMOTE
