#!/usr/bin/env bash
set -euo pipefail

# Связывает группы пользователей с ролями.
# Привязки выполняются к группам, а не к отдельным пользователям.

kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdevelopment-cluster-viewers-binding
subjects:
  - kind: Group
    name: propdevelopment:cluster-viewers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: propdevelopment-cluster-viewer
  apiGroup: rbac.authorization.k8s.io
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdevelopment-cluster-configurators-binding
subjects:
  - kind: Group
    name: propdevelopment:cluster-configurators
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: propdevelopment-cluster-configurator
  apiGroup: rbac.authorization.k8s.io
YAML

bind_operator_group() {
  local namespace="$1"
  local group="$2"
  local binding_name="$3"

  kubectl apply -n "$namespace" -f - <<YAML
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: ${binding_name}
subjects:
  - kind: Group
    name: ${group}
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: propdevelopment-namespace-operator
  apiGroup: rbac.authorization.k8s.io
YAML
}

bind_secret_reader() {
  local namespace="$1"

  kubectl apply -n "$namespace" -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: security-admins-secret-reader-binding
subjects:
  - kind: Group
    name: propdevelopment:security-admins
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: propdevelopment-secret-reader
  apiGroup: rbac.authorization.k8s.io
YAML
}

bind_operator_group "sales" "propdevelopment:sales-operators" "sales-operators-binding"
bind_operator_group "housing" "propdevelopment:housing-operators" "housing-operators-binding"
bind_operator_group "smart-home" "propdevelopment:housing-operators" "smart-home-operators-binding"
bind_operator_group "finance" "propdevelopment:finance-operators" "finance-operators-binding"
bind_operator_group "data" "propdevelopment:data-operators" "data-operators-binding"

bind_secret_reader "housing"
bind_secret_reader "smart-home"

echo "RBAC bindings created. Quick checks:"

echo "cluster-viewer can list pods in all namespaces:"
kubectl auth can-i list pods --as=cluster-viewer --as-group=propdevelopment:cluster-viewers --all-namespaces

echo "cluster-viewer cannot get secrets:"
kubectl auth can-i get secrets --as=cluster-viewer --as-group=propdevelopment:cluster-viewers -n smart-home

echo "sales-operator can create deployment in sales:"
kubectl auth can-i create deployment --as=sales-operator --as-group=propdevelopment:sales-operators -n sales

echo "sales-operator cannot create deployment in finance:"
kubectl auth can-i create deployment --as=sales-operator --as-group=propdevelopment:sales-operators -n finance

echo "cluster-configurator can create namespace:"
kubectl auth can-i create namespace --as=cluster-configurator --as-group=propdevelopment:cluster-configurators

echo "cluster-configurator cannot get secrets:"
kubectl auth can-i get secrets --as=cluster-configurator --as-group=propdevelopment:cluster-configurators -n smart-home

echo "security-admin can get secrets in smart-home:"
kubectl auth can-i get secrets --as=security-admin --as-group=propdevelopment:security-admins -n smart-home

echo "security-admin cannot get secrets in sales:"
kubectl auth can-i get secrets --as=security-admin --as-group=propdevelopment:security-admins -n sales
