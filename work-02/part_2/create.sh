#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-derevyanko-11}
ZONE_A=${ZONE_A:-ru-central1-b}
ZONE_B=${ZONE_B:-ru-central1-d}
CIDR_A=${CIDR_A:-10.21.1.0/24}
CIDR_B=${CIDR_B:-10.21.2.0/24}
APP_PORT=${APP_PORT:-8033}
GREETING=${GREETING:-devlab}
VM_COUNT=${VM_COUNT:-2}
DISK_SIZE=${DISK_SIZE:-10}
BOOT_SIZE="${BOOT_SIZE:-20}"
IMAGE_FAMILY=${IMAGE_FAMILY:-ubuntu-2404-lts}

echo "==> Сеть"
yc vpc network create --name "$PREFIX-net"
 
yc vpc subnet create --name "$PREFIX-subnet-a" --network-name "$PREFIX-net" \
  --zone "$ZONE_A" --range "$CIDR_A"
yc vpc subnet create --name "$PREFIX-subnet-b" --network-name "$PREFIX-net" \
  --zone "$ZONE_B" --range "$CIDR_B"

echo "==> Файлы настройки из шаблонов"
SSH_KEY=$(cat ~/.ssh/id_ed25519.pub)
export APP_PORT GREETING SSH_KEY

# envsubst принимает имена переменных буквально: раскрой мы их заранее,
# подставлять было бы нечего. Одинарные кавычки здесь верны.
# shellcheck disable=SC2016
envsubst '${APP_PORT} ${GREETING} ${SSH_KEY}' \
  < work-02/part_2/cloud-init.tpl.yaml > work-02/part_2/cloud-init.yaml

echo "==> Диск создаём заранее"
yc compute disk create --name "$PREFIX-data" --zone "$ZONE_A" \
  --size "$DISK_SIZE" --type network-hdd

echo "==> Машины"
ZONES=("$ZONE_A" "$ZONE_B")
SUBNETS=("$PREFIX-subnet-a" "$PREFIX-subnet-b")

for i in $(seq 1 "$VM_COUNT"); do
  idx=$(( (i - 1) % 2 ))

  if [ "${ZONES[$idx]}" = "$ZONE_A" ]; then
    EXTRA_ARGS=(--attach-disk "disk-name=$PREFIX-data,device-name=data,auto-delete=false")
  else
    EXTRA_ARGS=()
  fi

  yc compute instance create \
  --name "$PREFIX-app-$i" \
  --zone "${ZONES[$idx]}" \
  --platform standard-v3 \
  --cores=2 --core-fraction=20 --memory=2 \
  --preemptible \
  --create-boot-disk image-folder-id=standard-images,image-family="$IMAGE_FAMILY",type=network-hdd,size="$BOOT_SIZE" \
  --network-interface subnet-name="${SUBNETS[$idx]}",nat-ip-version=ipv4 \
  --hostname "$PREFIX-app-$i" \
  --metadata-from-file user-data=work-02/part_2/cloud-init.yaml \
  "${EXTRA_ARGS[@]}"
done

echo "==> Целевая группа"

# Список аргументов собираем массивом: каждая пара «--target значение»
# остаётся отдельными словами, а кавычки при вызове ничего не ломают.
TARGETS=()
for i in $(seq 1 "$VM_COUNT"); do
  idx=$(( (i - 1) % 2 ))
  IP=$(yc compute instance get "$PREFIX-app-$i" --format json \
    | jq -r '.network_interfaces[0].primary_v4_address.address')
  TARGETS+=(--target "subnet-name=${SUBNETS[$idx]},address=$IP")
done

yc load-balancer target-group create --name "$PREFIX-tg" "${TARGETS[@]}"


echo "==> Балансировщик"

TG_ID=$(yc load-balancer target-group get --name "$PREFIX-tg" --format json | jq -r .id)

yc load-balancer network-load-balancer create \
  --name "$PREFIX-lb" \
  --region-id ru-central1 \
  --listener name=http,port=80,target-port="$APP_PORT",external-ip-version=ipv4 \
  --target-group target-group-id="$TG_ID",healthcheck-name=http,healthcheck-interval=2s,healthcheck-timeout=1s,healthcheck-unhealthythreshold=2,healthcheck-healthythreshold=2,healthcheck-http-port="$APP_PORT",healthcheck-http-path=/

echo "==> Готово"
yc compute instance list
yc load-balancer network-load-balancer list