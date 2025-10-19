#!/bin/bash

###############################################################################
# Скрипт создания пользователей для Kubernetes кластера PropDevelopment
# 
# Этот скрипт создаёт пользователей с помощью сертификатов X.509
# Каждый пользователь получает свой приватный ключ и сертификат
###############################################################################

set -e  # Остановка при ошибке

echo "=========================================="
echo "Создание пользователей для K8s кластера"
echo "=========================================="

# Создаём директорию для хранения сертификатов
CERT_DIR="./k8s-users-certs"
mkdir -p $CERT_DIR

echo ""
echo "📁 Директория для сертификатов: $CERT_DIR"
echo ""

# Массив пользователей: имя:группа
USERS=(
    "security-admin-user:security-admins"
    "devops-user:devops-engineers"
    "developer-user:developers"
    "analyst-user:viewers"
)

# Функция создания пользователя
create_user() {
    local USERNAME=$1
    local GROUP=$2
    
    echo "----------------------------------------"
    echo "👤 Создаём пользователя: $USERNAME"
    echo "   Группа: $GROUP"
    echo "----------------------------------------"
    
    # 1. Создаём приватный ключ
    echo "🔑 Генерируем приватный ключ..."
    openssl genrsa -out $CERT_DIR/$USERNAME.key 2048
    
    # 2. Создаём Certificate Signing Request (CSR)
    echo "📝 Создаём запрос на сертификат (CSR)..."
    openssl req -new \
        -key $CERT_DIR/$USERNAME.key \
        -out $CERT_DIR/$USERNAME.csr \
        -subj "/CN=$USERNAME/O=$GROUP"
    
    # 3. Создаём CSR объект в Kubernetes
    echo "☸️  Отправляем CSR в Kubernetes..."
    
    # Кодируем CSR в base64 для YAML
    CSR_BASE64=$(cat $CERT_DIR/$USERNAME.csr | base64 | tr -d '\n')
    
    # Создаём манифест для CertificateSigningRequest
    cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: ${USERNAME}-csr
spec:
  request: ${CSR_BASE64}
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 31536000  # 1 год
  usages:
  - client auth
EOF
    
    # 4. Подтверждаем (approve) CSR
    echo "✅ Подтверждаем CSR..."
    kubectl certificate approve ${USERNAME}-csr
    
    # Ждём немного, чтобы сертификат был выдан
    sleep 2
    
    # 5. Получаем подписанный сертификат
    echo "📜 Получаем подписанный сертификат..."
    kubectl get csr ${USERNAME}-csr -o jsonpath='{.status.certificate}' | base64 -d > $CERT_DIR/$USERNAME.crt
    
    # 6. Добавляем пользователя в kubeconfig
    echo "⚙️  Добавляем пользователя в kubeconfig..."
    
    # Получаем CA сертификат кластера
    kubectl config view --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > $CERT_DIR/ca.crt
    
    # Получаем адрес API сервера
    CLUSTER_ENDPOINT=$(kubectl config view --raw -o jsonpath='{.clusters[0].cluster.server}')
    
    # Создаём credentials для пользователя
    kubectl config set-credentials $USERNAME \
        --client-certificate=$CERT_DIR/$USERNAME.crt \
        --client-key=$CERT_DIR/$USERNAME.key \
        --embed-certs=true
    
    # Создаём context для пользователя
    kubectl config set-context ${USERNAME}-context \
        --cluster=minikube \
        --user=$USERNAME
    
    echo "✅ Пользователь $USERNAME успешно создан!"
    echo ""
}

# Создаём всех пользователей
for user_info in "${USERS[@]}"; do
    IFS=':' read -r username group <<< "$user_info"
    create_user "$username" "$group"
done

echo "=========================================="
echo "✅ Все пользователи успешно созданы!"
echo "=========================================="
echo ""
echo "📋 Список созданных пользователей:"
echo "   1. security-admin-user (группа: security-admins)"
echo "   2. devops-user (группа: devops-engineers)"
echo "   3. developer-user (группа: developers)"
echo "   4. analyst-user (группа: viewers)"
echo ""
echo "📁 Сертификаты сохранены в: $CERT_DIR/"
echo ""
echo "🔍 Проверить пользователей:"
echo "   kubectl config get-contexts"
echo ""
echo "🔄 Переключиться на пользователя:"
echo "   kubectl config use-context security-admin-user-context"
echo ""
echo "📌 Примечание: Пользователи созданы, но пока не имеют прав."
echo "   Запустите create-roles.sh и bind-users-roles.sh для назначения ролей."
echo ""

