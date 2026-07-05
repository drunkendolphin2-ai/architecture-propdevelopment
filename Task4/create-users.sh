#!/usr/bin/env bash
set -euo pipefail

# Создаёт пользователей Kubernetes через клиентские сертификаты Minikube.
# Группа пользователя задаётся через поле O в сертификате и используется в RoleBinding/ClusterRoleBinding.

CERT_DIR="${CERT_DIR:-./certs}"
MINIKUBE_DIR="${MINIKUBE_DIR:-$HOME/.minikube}"
CLUSTER_NAME="${CLUSTER_NAME:-minikube}"

mkdir -p "$CERT_DIR"

if [[ ! -f "$MINIKUBE_DIR/ca.crt" || ! -f "$MINIKUBE_DIR/ca.key" ]]; then
  echo "Не найдены $MINIKUBE_DIR/ca.crt или $MINIKUBE_DIR/ca.key. Сначала запусти: minikube start" >&2
  exit 1
fi

create_user() {
  local username="$1"
  local group="$2"
  local namespace="$3"

  echo "Creating user=${username}, group=${group}, namespace=${namespace}"

  openssl genrsa -out "${CERT_DIR}/${username}.key" 2048 >/dev/null 2>&1
  openssl req \
    -new \
    -key "${CERT_DIR}/${username}.key" \
    -out "${CERT_DIR}/${username}.csr" \
    -subj "/CN=${username}/O=${group}" >/dev/null 2>&1

  openssl x509 \
    -req \
    -in "${CERT_DIR}/${username}.csr" \
    -CA "${MINIKUBE_DIR}/ca.crt" \
    -CAkey "${MINIKUBE_DIR}/ca.key" \
    -CAcreateserial \
    -out "${CERT_DIR}/${username}.crt" \
    -days 365 >/dev/null 2>&1

  kubectl config set-credentials "${username}" \
    --client-certificate="${CERT_DIR}/${username}.crt" \
    --client-key="${CERT_DIR}/${username}.key" \
    --embed-certs=true >/dev/null

  kubectl config set-context "${username}@${CLUSTER_NAME}" \
    --cluster="${CLUSTER_NAME}" \
    --user="${username}" \
    --namespace="${namespace}" >/dev/null
}

create_user "cluster-viewer" "propdevelopment:cluster-viewers" "default"
create_user "sales-operator" "propdevelopment:sales-operators" "sales"
create_user "housing-operator" "propdevelopment:housing-operators" "housing"
create_user "finance-operator" "propdevelopment:finance-operators" "finance"
create_user "data-operator" "propdevelopment:data-operators" "data"
create_user "cluster-configurator" "propdevelopment:cluster-configurators" "default"
create_user "security-admin" "propdevelopment:security-admins" "smart-home"

echo "Users and kubeconfig contexts created."
kubectl config get-contexts | grep -E 'cluster-viewer|sales-operator|housing-operator|finance-operator|data-operator|cluster-configurator|security-admin' || true
