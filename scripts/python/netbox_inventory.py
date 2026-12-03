#!/usr/bin/env python3
"""Выгружает список устройств из NetBox и сохраняет его в CSV.

Переменные окружения:
  NETBOX_URL    адрес NetBox, например http://localhost:8000
  NETBOX_TOKEN  API-токен
"""
import csv
import os
import sys

import requests


def fetch_devices(base_url: str, token: str) -> list[dict]:
    headers = {"Authorization": f"Token {token}", "Accept": "application/json"}
    url = f"{base_url.rstrip('/')}/api/dcim/devices/?limit=100"
    devices = []
    while url:
        response = requests.get(url, headers=headers, timeout=10)
        response.raise_for_status()
        data = response.json()
        devices.extend(data["results"])
        url = data.get("next")
    return devices


def write_csv(devices: list[dict], path: str) -> None:
    with open(path, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["name", "status", "site", "primary_ip"])
        for d in devices:
            writer.writerow([
                d["name"],
                d["status"]["value"] if d.get("status") else "",
                d["site"]["name"] if d.get("site") else "",
                d["primary_ip"]["address"] if d.get("primary_ip") else "",
            ])


def main() -> int:
    base_url = os.environ.get("NETBOX_URL")
    token = os.environ.get("NETBOX_TOKEN")
    if not base_url or not token:
        print("Задайте NETBOX_URL и NETBOX_TOKEN", file=sys.stderr)
        return 1

    devices = fetch_devices(base_url, token)
    out = "devices.csv"
    write_csv(devices, out)
    print(f"Выгружено устройств: {len(devices)} -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())