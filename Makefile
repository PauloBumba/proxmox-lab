# make help
MON_VM ?= root@192.168.122.163

.PHONY: help pve-vm tf-init tf-plan tf-apply ansible monitor-deploy monitor-up monitor-down monitor-status status

help: ## Mostra esta ajuda
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'

pve-vm: ## Cria a VM do Proxmox VE (requer ISO baixada)
	./scripts/create-pve-vm.sh

tf-init: ## terraform init
	cd terraform && ~/bin/terraform init

tf-plan: ## terraform plan
	cd terraform && ~/bin/terraform plan

tf-apply: ## terraform apply
	cd terraform && ~/bin/terraform apply

ansible: ## Roda playbook principal
	cd ansible && ansible-playbook -i inventory/hosts.yml playbooks/site.yml

monitor-deploy: ## Copia monitoring/ para mon-prometheus e sobe a stack
	rsync -az --delete monitoring/ $(MON_VM):/opt/monitoring/
	ssh $(MON_VM) 'cd /opt/monitoring && docker compose up -d'

monitor-up: monitor-deploy ## Publica e sobe Prometheus + Grafana na VM

monitor-down: ## Derruba Prometheus + Grafana na VM
	ssh $(MON_VM) 'cd /opt/monitoring && docker compose down'

monitor-status: ## Estado dos containers de monitoramento
	ssh $(MON_VM) 'cd /opt/monitoring && docker compose ps'

status: ## Estado das VMs no PVE (requer qm no host ou API)
	virsh list --all
