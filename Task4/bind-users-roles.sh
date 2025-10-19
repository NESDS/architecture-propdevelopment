#!/bin/bash

###############################################################################
# Скрипт связывания пользователей с ролями (RoleBinding/ClusterRoleBinding)
# для Kubernetes кластера PropDevelopment
# 
# Связывает группы пользователей с ролями:
# 1. security-admins → security-admin (ClusterRole)
# 2. devops-engineers → devops-engineer (ClusterRole)
# 3. developers → developer (Role в dev/test/production)
# 4. viewers → viewer (Role во всех namespace)
###############################################################################

set -e  # Остановка при ошибке

echo "=========================================="
echo "Связывание пользователей с ролями"
echo "=========================================="
echo ""

###############################################################################
# 1. ClusterRoleBinding для security-admins
###############################################################################

echo "🔐 Связывание: security-admins → security-admin (ClusterRole)"
echo ""

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: security-admins-binding
  annotations:
    description: "Предоставляет группе security-admins полный административный доступ"
subjects:
- kind: Group
  name: security-admins
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: security-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo "✅ ClusterRoleBinding 'security-admins-binding' создан"
echo "   👤 Пользователь: security-admin-user"
echo "   👥 Группа: security-admins"
echo "   🎭 Роль: security-admin (полный доступ)"
echo ""

###############################################################################
# 2. ClusterRoleBinding для devops-engineers
###############################################################################

echo "⚙️  Связывание: devops-engineers → devops-engineer (ClusterRole)"
echo ""

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: devops-engineers-binding
  annotations:
    description: "Предоставляет группе devops-engineers права на управление инфраструктурой"
subjects:
- kind: Group
  name: devops-engineers
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: devops-engineer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "✅ ClusterRoleBinding 'devops-engineers-binding' создан"
echo "   👤 Пользователь: devops-user"
echo "   👥 Группа: devops-engineers"
echo "   🎭 Роль: devops-engineer (управление инфраструктурой)"
echo ""

# Дополнительно: даём DevOps полный доступ к Secrets в их namespace
# (в ClusterRole у них только get/list для всех secrets)
echo "🔑 Предоставление DevOps полного доступа к Secrets в своих доменах..."
echo ""

DEVOPS_NAMESPACES=("sales" "housing-services" "finance" "data" "production")

for ns in "${DEVOPS_NAMESPACES[@]}"; do
    cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: devops-secrets-access
  namespace: $ns
  annotations:
    description: "Полный доступ к Secrets для DevOps в namespace $ns"
subjects:
- kind: Group
  name: devops-engineers
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: admin  # Используем встроенную роль admin для полного доступа в namespace
  apiGroup: rbac.authorization.k8s.io
EOF
    echo "   ✅ DevOps получили admin права в namespace: $ns"
done

echo ""

###############################################################################
# 3. RoleBinding для developers
###############################################################################

echo "💻 Связывание: developers → developer (Role)"
echo ""

# В dev и test - полные права разработчика
for ns in "dev" "test"; do
    cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: $ns
  annotations:
    description: "Предоставляет группе developers права на разработку в $ns"
subjects:
- kind: Group
  name: developers
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: developer
  apiGroup: rbac.authorization.k8s.io
EOF
    echo "   ✅ RoleBinding создан в namespace: $ns (полные права разработчика)"
done

# В production - только чтение
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developers-binding
  namespace: production
  annotations:
    description: "Предоставляет группе developers права только на чтение в production"
subjects:
- kind: Group
  name: developers
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: developer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "   ✅ RoleBinding создан в namespace: production (только чтение)"
echo ""
echo "✅ Группа 'developers' связана с ролью 'developer'"
echo "   👤 Пользователь: developer-user"
echo "   👥 Группа: developers"
echo "   🎭 Роль: developer (dev/test - полные права, production - чтение)"
echo ""

###############################################################################
# 4. RoleBinding для viewers
###############################################################################

echo "👁️  Связывание: viewers → viewer (Role)"
echo ""

NAMESPACES=("sales" "housing-services" "finance" "data" "dev" "test" "production")

for ns in "${NAMESPACES[@]}"; do
    cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: viewers-binding
  namespace: $ns
  annotations:
    description: "Предоставляет группе viewers права только на чтение в $ns"
subjects:
- kind: Group
  name: viewers
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: viewer
  apiGroup: rbac.authorization.k8s.io
EOF
    echo "   ✅ RoleBinding создан в namespace: $ns"
done

echo ""
echo "✅ Группа 'viewers' связана с ролью 'viewer'"
echo "   👤 Пользователь: analyst-user"
echo "   👥 Группа: viewers"
echo "   🎭 Роль: viewer (только чтение во всех namespace)"
echo ""

###############################################################################
# Итоговая информация
###############################################################################

echo "=========================================="
echo "✅ Все связывания успешно созданы!"
echo "=========================================="
echo ""
echo "📋 Итоговая матрица доступа:"
echo ""
echo "┌─────────────────────┬──────────────────────┬────────────────────────────┐"
echo "│ Пользователь        │ Группа               │ Роль и права               │"
echo "├─────────────────────┼──────────────────────┼────────────────────────────┤"
echo "│ security-admin-user │ security-admins      │ security-admin             │"
echo "│                     │                      │ • Полный доступ ко всему   │"
echo "│                     │                      │ • Доступ к secrets везде   │"
echo "├─────────────────────┼──────────────────────┼────────────────────────────┤"
echo "│ devops-user         │ devops-engineers     │ devops-engineer            │"
echo "│                     │                      │ • Управление инфраструктурой│"
echo "│                     │                      │ • Admin в своих доменах    │"
echo "│                     │                      │ • Доступ к secrets в домене│"
echo "├─────────────────────┼──────────────────────┼────────────────────────────┤"
echo "│ developer-user      │ developers           │ developer                  │"
echo "│                     │                      │ • Dev/Test: полные права   │"
echo "│                     │                      │ • Production: только чтение│"
echo "│                     │                      │ • БЕЗ доступа к secrets    │"
echo "├─────────────────────┼──────────────────────┼────────────────────────────┤"
echo "│ analyst-user        │ viewers              │ viewer                     │"
echo "│                     │                      │ • Только чтение везде      │"
echo "│                     │                      │ • БЕЗ доступа к secrets    │"
echo "│                     │                      │ • БЕЗ доступа к логам      │"
echo "└─────────────────────┴──────────────────────┴────────────────────────────┘"
echo ""
echo "🔍 Проверить привязки:"
echo "   kubectl get clusterrolebindings | grep -E 'security-admins|devops-engineers'"
echo "   kubectl get rolebindings -A | grep -E 'developers|viewers'"
echo ""
echo "🧪 Тестирование доступа:"
echo "   # Переключиться на пользователя"
echo "   kubectl config use-context developer-user-context"
echo ""
echo "   # Попробовать посмотреть pods (должно работать)"
echo "   kubectl get pods -n dev"
echo ""
echo "   # Попробовать посмотреть secrets (должно быть запрещено для developer)"
echo "   kubectl get secrets -n dev"
echo ""
echo "   # Вернуться к admin"
echo "   kubectl config use-context minikube"
echo 

