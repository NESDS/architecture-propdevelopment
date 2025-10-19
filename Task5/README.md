# Задание 5: Управление трафиком внутри кластера Kubernetes

## 📁 Содержимое

- **`deploy-services.yaml`** - развертывание 4 подов с метками
- **`network-policies.yaml`** - сетевые политики для изоляции трафика
- **`setup.sh`** - скрипт автоматического развертывания
- **`test-connectivity.sh`** - скрипт проверки связности

---

## ⚠️ Требования

Для работы NetworkPolicy необходим кластер Kubernetes с поддержкой CNI (Calico, Cilium и др.).

**Для Minikube:**
```bash
minikube delete  # Если уже запущен
minikube start --network-plugin=cni --cni=calico --driver=docker
```

---

## 🚀 Быстрый запуск

```bash
# 1. Перейти в директорию
cd Task5

# 2. Сделать скрипты исполняемыми
chmod +x setup.sh test-connectivity.sh

# 3. Развернуть сервисы и политики
./setup.sh

# 4. Проверить связность
./test-connectivity.sh
```

---

## 📋 Архитектура

### Развернутые сервисы (в namespace `dev`):
1. **front-end-app** (метка: `role=front-end`)
2. **back-end-api-app** (метка: `role=back-end-api`)
3. **admin-front-end-app** (метка: `role=admin-front-end`)
4. **admin-back-end-api-app** (метка: `role=admin-back-end-api`)

### Правила трафика:
- ✅ `front-end` ↔️ `back-end-api` — **разрешено**
- ✅ `admin-front-end` ↔️ `admin-back-end-api` — **разрешено**
- ❌ Все остальные комбинации — **заблокированы**

---

## 🔍 Полезные команды

```bash
# Просмотр подов
kubectl get pods -n dev

# Просмотр сервисов
kubectl get services -n dev

# Просмотр сетевых политик
kubectl get networkpolicies -n dev

# Детали политик
kubectl describe networkpolicy -n dev

# Удаление всего
kubectl delete -f deploy-services.yaml
kubectl delete -f network-policies.yaml
```

---

## ✅ Результат

Реализована изоляция трафика между сервисами с помощью NetworkPolicy. Каждый frontend может общаться только со своим backend, что соответствует требованиям безопасности компании PropDevelopment.

### Проверенные сценарии:

| Соединение | Статус | Результат |
|------------|--------|-----------|
| front-end → back-end-api | ✅ Разрешено | Работает |
| admin-front-end → admin-back-end-api | ✅ Разрешено | Работает |
| front-end → admin-back-end-api | ❌ Заблокировано | Заблокировано |
| admin-front-end → back-end-api | ❌ Заблокировано | Заблокировано |
| front-end ↔ admin-front-end | ❌ Заблокировано | Заблокировано |
| back-end-api ↔ admin-back-end-api | ❌ Заблокировано | Заблокировано |

