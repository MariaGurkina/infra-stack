FROM python:3.12-slim

WORKDIR /app
RUN pip install --no-cache-dir requests

COPY netbox_inventory.py .

ENTRYPOINT ["python", "netbox_inventory.py"]