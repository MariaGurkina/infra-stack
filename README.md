# infra-stack

Учебный, но полностью рабочий стек инфраструктуры на одной виртуальной машине: мониторинг, инвентаризация сети, бэкапы, автоматическое развёртывание и CI.

Проект показывает, как части связаны между собой: код хранится в Git, проверки идут через GitHub Actions, виртуальная машина описывается и настраивается через Ansible, сервисы запускаются в Docker Compose, а состояние видно в Prometheus и Grafana.

## Что внутри

| Компонент | Назначение | Где лежит |
|---|---|---|
| NetBox | Инвентаризация: устройства, IP, стойки | `netbox/` |
| PostgreSQL, Redis | База и кэш для NetBox | `netbox/docker-compose.yml` |
| Prometheus | Сбор метрик и правила алертов | `monitoring/` |
| Grafana | Дашборды, provisioning из файлов | `monitoring/` |
| node_exporter | Метрики хоста | `monitoring/` |
| blackbox_exporter | HTTP-проверка доступности NetBox | `monitoring/` |
| Бэкап PostgreSQL | Дамп с ротацией старых копий | `scripts/bash/backup_netbox.sh` |
| systemd service и timer | Ежедневный запуск бэкапа в 03:00 | `scripts/systemd/` |
| Ansible | Установка Docker и поднятие стека на чистой VM | `ansible/` |
| Makefile | Единые команды для типовых действий | `Makefile` |
| GitHub Actions | Линтинг и проверки при каждом push | `.github/workflows/` |
| Python-выгрузка | Выгрузка устройств из NetBox через REST API в CSV | `scripts/python/` |
| Kubernetes (kind + Helm) | Кластер kind и kube-prometheus-stack в namespace `monitoring` | `kubernetes/` |
| Публикация образа | Сборка и push образа `netbox-inventory` в GHCR по тегу `v*` | `.github/workflows/publish.yml` |

## Схема

```
GitHub (код, PR, CI)
        │
        ▼
  Ansible (роли docker, netbox-stack)
        │  запускается на VM Ubuntu 22.04
        ▼
┌───────────────────── VM netbox-vm ─────────────────────┐
│  Docker Compose                                        │
│   ├─ NetBox ─────── PostgreSQL                         │
│   │              └─ Redis                              │
│   ├─ Prometheus ◄── node_exporter                      │
│   │             ◄── blackbox_exporter ──► NetBox (HTTP)│
│   └─ Grafana ◄── Prometheus (datasource)               │
│                                                        │
│  systemd timer ──► backup_netbox.sh ──► дамп базы      │
└────────────────────────────────────────────────────────┘
```

## Быстрый старт

### Локально, на Windows с Docker Desktop

Из папки `netbox/`:

```bash
cp .env.example .env    # задать свои пароли и SECRET_KEY
docker compose up -d
```

NetBox откроется на `http://localhost:8000`.

Мониторинг из папки `monitoring/`:

```bash
cp .env.example .env    # задать пароль Grafana
docker compose up -d
```

Prometheus на `http://localhost:9090`, Grafana на `http://localhost:3000`.

Через Makefile (из Ubuntu в WSL):

```bash
make help
make up
make monitoring-up
make backup
```

### Развёртывание на чистой VM через Ansible

1. Создать VM (в проекте использовался Multipass, Ubuntu 22.04).
2. Добавить SSH-ключ в VM.
3. Скопировать папки `ansible/` и `netbox/` на VM.
4. Внутри VM установить Ansible и коллекцию `community.docker`.
5. Создать vault с секретами:
   ```bash
   ansible-vault create inventories/dev/group_vars/all/vault.yml
   ```
6. Запустить плейбук:
   ```bash
   ansible-playbook -i inventories/dev/hosts-local.yml site.yml --ask-vault-pass
   ```

Повторный запуск не должен ничего менять (`changed=0`). Это проверка идемпотентности.

### Бэкап по расписанию (systemd)

```bash
sudo cp scripts/systemd/netbox-backup.* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now netbox-backup.timer
systemctl list-timers | grep netbox
```

### Выгрузка устройств из NetBox

Скрипт читает список устройств через REST API NetBox, обрабатывает пагинацию и сохраняет результат в `devices.csv`.

```bash
export NETBOX_URL=http://localhost:8000
export NETBOX_TOKEN='твой_токен'
python scripts/python/netbox_inventory.py
```

Или из образа, опубликованного в GHCR:

```bash
docker run --rm --network host \
  -e NETBOX_URL=http://localhost:8000 \
  -e NETBOX_TOKEN='твой_токен' \
  ghcr.io/mariagurkina/netbox-inventory:0.1.0
```

## Что сделано самостоятельно, а что взято из документации

Самостоятельно: структура репозитория, compose-файлы, конфиги Prometheus, алерты и blackbox-проверка, provisioning Grafana, скрипт бэкапа с ротацией, systemd-юниты, роли Ansible, Makefile, эта документация.

По официальной документации: образы NetBox, PostgreSQL, Redis, Prometheus, Grafana и экспортеров, переменные окружения NetBox, установка Docker через официальный репозиторий, модуль `community.docker`.

## Решения и причины

| Решение | Почему |
|---|---|
| Docker Compose для сервисов | Один файл описывает весь стек, его легко поднять и проверить локально |
| Ansible для VM | Настройка сервера повторяема, роли идемпотентны, не нужен ручной ввод команд |
| Ansible Vault для секретов | Пароли лежат в репозитории только в зашифрованном виде |
| Provisioning Grafana из файлов | Дашборды и источники версионируются в Git, а не настраиваются кликами |
| blackbox_exporter для NetBox | Проверяет, что сервис отвечает по HTTP, а не только что контейнер запущен |
| Бэкап через `docker exec pg_dump` | Не нужно ставить клиент PostgreSQL на хост, дамп берётся из работающего контейнера |
| `set -euo pipefail` в скрипте | Ошибка в любом шаге останавливает скрипт, неполный архив не остаётся |
| Удаление неполного дампа при ошибке | В бэкапах не появляются битые файлы |
| `Persistent=true` в таймере | Пропущенный запуск выполнится при следующем старте |
| `.env` в `.gitignore` | Пароли не попадают в репозиторий |
| Terraform пропущен | VM создана вручную через Multipass, описывать её кодом для одной машины избыточно |
| Kubernetes вынесен в отдельный проект | На этом этапе важнее разобраться с Compose и VM, чем с кластером |

## Известные ограничения

- **Секреты в учебном режиме.** Пароли вида `1234` предназначены только для стенда. Перед реальным использованием их нужно заменить, а `vault_secret_key` сгенерировать заново.
- **node_exporter видит виртуальную машину Docker, а не Windows.** На Windows с Docker Desktop метрики хоста относятся к Linux-VM внутри WSL или Hyper-V.
- **Таймер бэкапа на Windows работает только когда запущен WSL.** На Linux-сервере он работает постоянно.
- **Ansible запускается внутри VM.** Из WSL до сети Multipass нет маршрута, поэтому ansible-плейбук не запускается с хоста напрямую.
- **Сеть VM меняется.** IP-адрес `10.97.0.10` может измениться после перезапуска, его нужно обновить в инвентаре.
- **Нет проверки восстановления из бэкапа.** Бэкап создаётся и ротируется, но автоматического теста восстановления пока нет.

## Что можно добавить дальше

- Terraform или OpenTofu для создания VM.
- Kubernetes-вариант стека на k3s с Helm.
- Тест восстановления бэкапа в CI.
- Алерты в Telegram через Alertmanager.
- Отдельный inventory `prod` с другими паролями.

## Лицензия

Не указана. Проект учебный, использовать как пример можно.


## Проверки

- Идемпотентность Ansible: повторный прогон даёт `changed=0`.
- Алерт `NetBoxDown`: при остановке контейнера `netbox` правило переходит в FIRING через ~1 минуту и возвращается в INACTIVE после запуска.
- Бэкап: создаётся дамп, ротация удаляет старые копии, systemd-юнит завершается успешно.


## Terraform

Провайдер сообщества, ручная смена Secure Boot и контрольной точки, tofu state rm, IP у VM динамический

### CI/CD

- При каждом push и PR запускается `lint`: hadolint, shellcheck, проверки Ansible.
- При push тега `v*` workflow `publish` собирает образ и публикует его в GHCR с тегами версии и `latest`.