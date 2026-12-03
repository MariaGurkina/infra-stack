# Kubernetes: kind и kube-prometheus-stack

Учебный кластер Kubernetes на одном узле, который запускается через kind внутри Docker Desktop.

## Что развёрнуто

- Кластер kind `lab` (один control-plane узел).
- Helm-релиз `kps` (chart `kube-prometheus-stack`) в namespace `monitoring`: Prometheus, Alertmanager, Grafana, node-exporter, kube-state-metrics.

## Запуск

    chmod +x kubernetes/install.sh
    ./kubernetes/install.sh

## Доступ к Grafana

    kubectl port-forward -n monitoring svc/kps-grafana 3100:80

Затем открыть http://localhost:3100.

## Ограничения

- Один узел, это учебный стенд, а не отказоустойчивый кластер.
- k3s в WSL2 не запустился: kubelet не прошёл системную валидацию cgroup (`wrong number of fields`), поэтому выбран kind.
- Пароль Grafana не хранится в репозитории.
