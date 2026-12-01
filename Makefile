.PHONY: help lint up down logs backup monitoring-up monitoring-down deploy

NETBOX_DIR   := netbox
MON_DIR      := monitoring
BACKUP_DIR   ?= $(HOME)/netbox-backups
INVENTORY    ?= inventories/dev/hosts-local.yml

help: ## Показать список команд
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  %-18s %s\n", $$1, $$2}'

lint: ## Проверить shell-скрипты и Ansible-плейбук
	shellcheck scripts/bash/*.sh
	cd ansible && ansible-playbook -i $(INVENTORY) site.yml --syntax-check

up: ## Поднять NetBox
	cd $(NETBOX_DIR) && docker compose up -d

down: ## Остановить NetBox (данные сохраняются)
	cd $(NETBOX_DIR) && docker compose down

logs: ## Логи NetBox
	cd $(NETBOX_DIR) && docker compose logs netbox --tail 50

backup: ## Сделать бэкап базы NetBox
	BACKUP_DIR=$(BACKUP_DIR) bash scripts/bash/backup_netbox.sh

monitoring-up: ## Поднять Prometheus, Grafana и экспортеры
	cd $(MON_DIR) && docker compose up -d

monitoring-down: ## Остановить мониторинг
	cd $(MON_DIR) && docker compose down

deploy: ## Развернуть стек на VM через Ansible (запускать с Linux-хоста)
	cd ansible && ansible-playbook -i $(INVENTORY) site.yml --ask-vault-pass