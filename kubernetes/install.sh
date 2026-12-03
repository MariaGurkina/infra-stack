#!/usr/bin/env bash
# Поднимает кластер kind и kube-prometheus-stack.
set -euo pipefail

kind create cluster --name lab --config kubernetes/kind-config.yaml

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install kps prometheus-community/kube-prometheus-stack -n monitoring \
  --set prometheus.prometheusSpec.resources.requests.memory=512Mi
