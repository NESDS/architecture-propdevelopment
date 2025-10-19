#!/bin/bash

###############################################################################
# Скрипт тестирования сетевой связности между сервисами
# Задание 5: Управление трафиком внутри кластера Kubernetes
#
# Этот скрипт проверяет:
# 1. Разрешенные соединения (должны работать ✅)
# 2. Запрещенные соединения (должны быть заблокированы ❌)
###############################################################################

set +e  # Не останавливаться при ошибках (некоторые тесты должны падать)

echo "=========================================="
echo "Тестирование сетевой связности"
echo "=========================================="
echo ""

# Цвета для вывода
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Счетчики
PASSED=0
FAILED=0

# Функция тестирования соединения
test_connection() {
    local FROM_POD=$1
    local TO_SERVICE=$2
    local EXPECTED=$3  # "allowed" или "blocked"
    local TEST_NAME=$4
    
    echo "🔍 Тест: $TEST_NAME"
    echo "   От: $FROM_POD"
    echo "   К: $TO_SERVICE"
    
    # Выполняем wget с таймаутом 5 секунд
    RESULT=$(kubectl exec -n dev $FROM_POD -- wget -qO- --timeout=5 http://${TO_SERVICE} 2>&1)
    EXIT_CODE=$?
    
    if [ "$EXPECTED" == "allowed" ]; then
        # Соединение должно работать
        if [ $EXIT_CODE -eq 0 ]; then
            echo -e "   ${GREEN}✅ PASSED${NC}: Соединение разрешено (как и ожидалось)"
            ((PASSED++))
        else
            echo -e "   ${RED}❌ FAILED${NC}: Соединение заблокировано (должно было работать!)"
            echo "   Ошибка: $RESULT"
            ((FAILED++))
        fi
    else
        # Соединение должно быть заблокировано
        if [ $EXIT_CODE -ne 0 ]; then
            echo -e "   ${GREEN}✅ PASSED${NC}: Соединение заблокировано (как и ожидалось)"
            ((PASSED++))
        else
            echo -e "   ${RED}❌ FAILED${NC}: Соединение работает (должно было быть заблокировано!)"
            ((FAILED++))
        fi
    fi
    
    echo ""
}

# Проверка наличия подов
echo "📦 Проверка наличия подов..."
PODS=(
    "front-end-app"
    "back-end-api-app"
    "admin-front-end-app"
    "admin-back-end-api-app"
)

for pod in "${PODS[@]}"; do
    if kubectl get pod -n dev $pod &> /dev/null; then
        STATUS=$(kubectl get pod -n dev $pod -o jsonpath='{.status.phase}')
        if [ "$STATUS" == "Running" ]; then
            echo "   ✅ $pod: Running"
        else
            echo "   ⚠️  $pod: $STATUS (не готов)"
        fi
    else
        echo "   ❌ $pod: Не найден"
    fi
done
echo ""

# Ждем, пока все поды будут готовы
echo "⏳ Ожидание готовности всех подов..."
kubectl wait --for=condition=Ready pod -n dev -l 'role in (front-end,back-end-api,admin-front-end,admin-back-end-api)' --timeout=60s
echo ""

echo "=========================================="
echo "Начало тестов"
echo "=========================================="
echo ""

# ============================================
# ТЕСТЫ РАЗРЕШЕННЫХ СОЕДИНЕНИЙ (должны работать)
# ============================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Группа 1: Разрешенные соединения"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

test_connection \
    "front-end-app" \
    "back-end-api" \
    "allowed" \
    "front-end → back-end-api"

test_connection \
    "admin-front-end-app" \
    "admin-back-end-api" \
    "allowed" \
    "admin-front-end → admin-back-end-api"

# ============================================
# ТЕСТЫ ЗАПРЕЩЕННЫХ СОЕДИНЕНИЙ (должны быть заблокированы)
# ============================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Группа 2: Запрещенные соединения"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

test_connection \
    "front-end-app" \
    "admin-back-end-api" \
    "blocked" \
    "front-end → admin-back-end-api (должно быть заблокировано)"

test_connection \
    "admin-front-end-app" \
    "back-end-api" \
    "blocked" \
    "admin-front-end → back-end-api (должно быть заблокировано)"

test_connection \
    "front-end-app" \
    "admin-front-end" \
    "blocked" \
    "front-end → admin-front-end (должно быть заблокировано)"

test_connection \
    "back-end-api-app" \
    "admin-back-end-api" \
    "blocked" \
    "back-end-api → admin-back-end-api (должно быть заблокировано)"

# ============================================
# ИТОГОВЫЙ ОТЧЕТ
# ============================================

echo "=========================================="
echo "Итоговый отчет"
echo "=========================================="
echo ""

TOTAL=$((PASSED + FAILED))
echo "Всего тестов: $TOTAL"
echo -e "${GREEN}Успешно: $PASSED${NC}"
echo -e "${RED}Провалено: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}✅ ВСЕ ТЕСТЫ ПРОЙДЕНЫ УСПЕШНО!${NC}"
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo "🎉 Сетевые политики работают корректно:"
    echo "   ✅ Разрешенные соединения работают"
    echo "   ✅ Запрещенные соединения заблокированы"
    exit 0
else
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${RED}❌ НЕКОТОРЫЕ ТЕСТЫ ПРОВАЛЕНЫ${NC}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo "⚠️  Проверьте сетевые политики:"
    echo "   kubectl get networkpolicies -n dev"
    echo "   kubectl describe networkpolicy -n dev"
    exit 1
fi

