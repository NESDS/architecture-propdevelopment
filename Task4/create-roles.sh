#!/bin/bash

###############################################################################
# Скрипт создания ролей RBAC для Kubernetes кластера PropDevelopment
# 
# Создаёт роли согласно таблице ролей:
# 1. security-admin - полный административный доступ
# 2. devops-engineer - управление инфраструктурой
# 3. developer - разработка и отладка
# 4. viewer - только чтение
###############################################################################

set -e  # Остановка при ошибке

echo "=========================================="
echo "Создание ролей RBAC для K8s кластера"
echo "=========================================="
echo ""

# Создаём namespace для разных доменов компании
echo "📦 Создание namespace для доменов PropDevelopment..."
echo ""

NAMESPACES=("sales" "housing-services" "finance" "data" "dev" "test" "production")

for ns in "${NAMESPACES[@]}"; do
    if kubectl get namespace $ns &> /dev/null; then
        echo "   ✓ Namespace '$ns' уже существует"
    else
        kubectl create namespace $ns
        echo "   ✅ Создан namespace: $ns"
    fi
done

echo ""
echo "=========================================="
echo "Создание ClusterRole: security-admin"
echo "=========================================="
echo ""

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: security-admin
  annotations:
    description: "Полный административный доступ для специалиста по ИБ"
rules:
# Полный доступ ко всем ресурсам
- apiGroups: ["*"]
  resources: ["*"]
  verbs: ["*"]
# Доступ к не-resource URL (например, /healthz, /metrics)
- nonResourceURLs: ["*"]
  verbs: ["*"]
EOF

echo "✅ ClusterRole 'security-admin' создана"
echo ""

echo "=========================================="
echo "Создание ClusterRole: devops-engineer"
echo "=========================================="
echo ""

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: devops-engineer
  annotations:
    description: "Управление инфраструктурой для DevOps инженеров"
rules:
# Управление Pods
- apiGroups: [""]
  resources: ["pods", "pods/log", "pods/exec", "pods/portforward"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Управление Deployments, ReplicaSets, StatefulSets, DaemonSets
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets", "daemonsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Управление Services и Endpoints
- apiGroups: [""]
  resources: ["services", "endpoints"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Управление ConfigMaps
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Ограниченный доступ к Secrets - только get и list (без create/delete)
# Полный доступ к secrets будет выдан через RoleBinding только в своем namespace
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list"]

# Управление Ingress
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses", "networkpolicies"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Управление PersistentVolumes и PersistentVolumeClaims
- apiGroups: [""]
  resources: ["persistentvolumes", "persistentvolumeclaims"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Просмотр событий (Events)
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch"]

# Масштабирование приложений
- apiGroups: ["apps"]
  resources: ["deployments/scale", "replicasets/scale", "statefulsets/scale"]
  verbs: ["get", "update", "patch"]

# Управление Jobs и CronJobs
- apiGroups: ["batch"]
  resources: ["jobs", "cronjobs"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

# Просмотр Namespaces
- apiGroups: [""]
  resources: ["namespaces"]
  verbs: ["get", "list", "watch"]

# Просмотр Nodes (для мониторинга инфраструктуры)
- apiGroups: [""]
  resources: ["nodes"]
  verbs: ["get", "list", "watch"]
EOF

echo "✅ ClusterRole 'devops-engineer' создана"
echo ""

echo "=========================================="
echo "Создание Role: developer (для dev/test)"
echo "=========================================="
echo ""

# Создаём Role для разработчиков в dev и test namespace
for ns in "dev" "test"; do
    cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: developer
  namespace: $ns
  annotations:
    description: "Права для разработчиков в $ns окружении"
rules:
# Просмотр Pods и их логов
- apiGroups: [""]
  resources: ["pods", "pods/log"]
  verbs: ["get", "list", "watch"]

# Создание и удаление Pods (для отладки)
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["create", "delete"]

# Выполнение команд в контейнерах (для отладки)
- apiGroups: [""]
  resources: ["pods/exec"]
  verbs: ["create"]

# Просмотр Deployments, ReplicaSets
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch"]

# Просмотр Services
- apiGroups: [""]
  resources: ["services"]
  verbs: ["get", "list", "watch"]

# Просмотр ConfigMaps
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list", "watch"]

# НЕТ доступа к Secrets (важно для безопасности!)

# Просмотр событий
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch"]
EOF
    echo "   ✅ Role 'developer' создана в namespace: $ns"
done

# Создаём Role для разработчиков в production (только просмотр)
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: developer
  namespace: production
  annotations:
    description: "Ограниченные права для разработчиков в production (только чтение)"
rules:
# Только просмотр Pods и логов
- apiGroups: [""]
  resources: ["pods", "pods/log"]
  verbs: ["get", "list", "watch"]

# Только просмотр Deployments
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets"]
  verbs: ["get", "list", "watch"]

# Только просмотр Services
- apiGroups: [""]
  resources: ["services"]
  verbs: ["get", "list", "watch"]

# Просмотр событий
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch"]
EOF

echo "   ✅ Role 'developer' создана в namespace: production (read-only)"
echo ""

echo "=========================================="
echo "Создание Role: viewer"
echo "=========================================="
echo ""

# Создаём Role для viewer во всех namespace
for ns in "${NAMESPACES[@]}"; do
    cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: viewer
  namespace: $ns
  annotations:
    description: "Права только на чтение для аналитиков и менеджеров"
rules:
# Просмотр Pods
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list", "watch"]

# Просмотр Deployments, ReplicaSets, StatefulSets
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets", "statefulsets", "daemonsets"]
  verbs: ["get", "list", "watch"]

# Просмотр Services
- apiGroups: [""]
  resources: ["services"]
  verbs: ["get", "list", "watch"]

# НЕТ доступа к:
# - Secrets
# - ConfigMaps  
# - Логам (pods/log)
# - Созданию/изменению/удалению
EOF
    echo "   ✅ Role 'viewer' создана в namespace: $ns"
done

echo ""
echo "=========================================="
echo "✅ Все роли успешно созданы!"
echo "=========================================="
echo ""
echo "📋 Созданные роли:"
echo ""
echo "ClusterRoles (на уровне всего кластера):"
echo "   1. security-admin - Полный доступ (для специалиста по ИБ)"
echo "   2. devops-engineer - Управление инфраструктурой (для DevOps)"
echo ""
echo "Roles (на уровне namespace):"
echo "   3. developer - Разработка и отладка (в dev/test/production)"
echo "   4. viewer - Только чтение (во всех namespace)"
echo ""
echo "📦 Созданные namespace:"
for ns in "${NAMESPACES[@]}"; do
    echo "   - $ns"
done
echo ""
echo "🔍 Проверить роли:"
echo "   kubectl get clusterroles | grep -E 'security-admin|devops-engineer'"
echo "   kubectl get roles -A | grep -E 'developer|viewer'"
echo ""
echo "📌 Следующий шаг: Запустите bind-users-roles.sh для связывания пользователей с ролями"
echo ""

