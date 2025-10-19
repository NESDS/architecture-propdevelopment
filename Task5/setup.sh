#!/bin/bash

###############################################################################
# Скрипт развертывания сервисов и сетевых политик
# Задание 5: Управление трафиком внутри кластера Kubernetes
#
# Этот скрипт автоматически:
# 1. Проверяет наличие namespace dev
# 2. Развертывает 4 сервиса с Nginx
# 3. Применяет сетевые политики для изоляции трафика
###############################################################################

set -e  # Остановка при ошибке

echo "=========================================="
echo "Развертывание сервисов и сетевых политик"
echo "=========================================="
echo ""

# Проверка наличия kubectl
if ! command -v kubectl &> /dev/null; then
    echo "❌ Ошибка: kubectl не установлен"
    echo "   Установите kubectl и попробуйте снова"
    exit 1
fi

echo "✅ kubectl найден"
echo ""

# Проверка подключения к кластеру
echo "🔍 Проверка подключения к кластеру..."
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Ошибка: Не удается подключиться к кластеру Kubernetes"
    echo "   Убедитесь, что кластер запущен (например, minikube start)"
    exit 1
fi

echo "✅ Подключение к кластеру установлено"
echo ""

# Проверка наличия namespace dev
echo "📦 Проверка namespace 'dev'..."
if kubectl get namespace dev &> /dev/null; then
    echo "✅ Namespace 'dev' существует"
else
    echo "⚠️  Namespace 'dev' не найден. Создаем..."
    kubectl create namespace dev
    echo "✅ Namespace 'dev' создан"
fi
echo ""

# Шаг 1: Развертывание сервисов
echo "=========================================="
echo "Шаг 1: Развертывание 4 сервисов"
echo "=========================================="
echo ""

echo "🚀 Применяем deploy-services.yaml..."
kubectl apply -f deploy-services.yaml

echo ""
echo "⏳ Ожидание запуска подов (10 секунд)..."
sleep 10

echo ""
echo "📋 Статус подов:"
kubectl get pods -n dev -l 'role in (front-end,back-end-api,admin-front-end,admin-back-end-api)'

echo ""
echo "📋 Статус сервисов:"
kubectl get services -n dev

echo ""
echo "✅ Сервисы развернуты!"
echo ""

# Шаг 2: Применение сетевых политик
echo "=========================================="
echo "Шаг 2: Применение сетевых политик"
echo "=========================================="
echo ""

echo "🔒 Применяем network-policies.yaml..."
kubectl apply -f network-policies.yaml

echo ""
echo "📋 Список сетевых политик:"
kubectl get networkpolicies -n dev

echo ""
echo "✅ Сетевые политики применены!"
echo ""

# Итоговая информация
echo "=========================================="
echo "✅ Развертывание завершено успешно!"
echo "=========================================="
echo ""
echo "📊 Развернутые сервисы в namespace 'dev':"
echo "   1. front-end-app (role=front-end)"
echo "   2. back-end-api-app (role=back-end-api)"
echo "   3. admin-front-end-app (role=admin-front-end)"
echo "   4. admin-back-end-api-app (role=admin-back-end-api)"
echo ""
echo "🔒 Сетевые политики:"
echo "   ✅ front-end → back-end-api (разрешено)"
echo "   ✅ admin-front-end → admin-back-end-api (разрешено)"
echo "   ❌ Все остальные комбинации (заблокированы)"
echo ""
echo "🧪 Для проверки связности запустите:"
echo "   ./test-connectivity.sh"
echo ""
echo "🔍 Полезные команды для проверки:"
echo "   kubectl get pods -n dev"
echo "   kubectl get services -n dev"
echo "   kubectl get networkpolicies -n dev"
echo "   kubectl describe networkpolicy -n dev"
echo ""

