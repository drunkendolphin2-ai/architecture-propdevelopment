Проверка RBAC:
1. minikube start
2. ./create-users.sh
3. ./create-roles.sh
4. ./bind-users-to-roles.sh
5. kubectl auth can-i ... показал:
    - cluster-viewer может читать pods во всех namespace;
    - cluster-viewer не может читать secrets;
    - sales-operator может управлять workload только в sales;
    - sales-operator не может управлять finance;
    - cluster-configurator может настраивать кластерные ресурсы, но не secrets;
    - security-admin может читать secrets только в housing и smart-home.

| Роль | Права роли | Группы пользователей |
| --- | --- | --- |
| `ClusterRole/propdevelopment-cluster-viewer` | Только чтение ресурсов кластера: `get`, `list`, `watch` для `pods`, `pods/log`, `services`, `endpoints`, `configmaps`, `namespaces`, `nodes`, `events`, `deployments`, `replicasets`, `statefulsets`, `daemonsets`, `jobs`, `cronjobs`, `ingresses`, `networkpolicies`, `storageclasses`. Нет доступа к `secrets`, `pods/exec`, RBAC-ресурсам и изменению ресурсов. | `propdevelopment:cluster-viewers` — менеджеры, бизнес-аналитики, BI-аналитики, аудиторы и сотрудники, которым нужен только просмотр состояния кластера. |
| `Role/propdevelopment-namespace-operator` | Управление прикладными ресурсами только в своём namespace: `get`, `list`, `watch`, `create`, `update`, `patch`, `delete` для `deployments`, `replicasets`, `statefulsets`, `daemonsets`, `jobs`, `cronjobs`, `services`, `configmaps`, `pods`; чтение `pods/log`; `create` для `pods/exec`. Нет доступа к `secrets`, RBAC-ресурсам, `nodes`, `namespaces` и ресурсам других namespace. | `propdevelopment:sales-operators`, `propdevelopment:housing-operators`, `propdevelopment:finance-operators`, `propdevelopment:data-operators` — функциональные и эксплуатационные команды соответствующих доменов. Привязка выполняется через `RoleBinding` только в namespace своего домена. |
| `ClusterRole/propdevelopment-cluster-configurator` | Настройка общекластерных и инфраструктурных ресурсов без доступа к секретам: `get`, `list`, `watch`, `create`, `update`, `patch`, `delete` для `namespaces`, `resourcequotas`, `limitranges`, `networkpolicies`, `ingressclasses`, `storageclasses`, `persistentvolumes`, `persistentvolumeclaims`; чтение `nodes`, `pods`, `pods/log`, `events`. Нет доступа к `secrets` и управлению RBAC. | `propdevelopment:cluster-configurators` — DevOps/SRE/платформенная команда, отвечающая за настройку Kubernetes-кластера и инфраструктурных политик. |
| `Role/propdevelopment-secret-reader` | Привилегированное чтение секретов только в чувствительных namespace: `get`, `list` для `secrets`. Нет доступа к изменению секретов, RBAC и ресурсам других namespace. | `propdevelopment:security-admins` — специалист ИБ и доверенные DevSecOps-инженеры. Привязка выполняется через `RoleBinding` в namespace `housing` и `smart-home`, где находятся интеграции с партнёрами и чувствительные данные. |
