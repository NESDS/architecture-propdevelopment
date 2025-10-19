# Задание 4: Защита доступа к кластеру Kubernetes

## 📁 Содержимое

- **`roles_table.md`** - таблица с описанием ролей, прав и групп пользователей
- **`create-users.sh`** - скрипт создания пользователей
- **`create-roles.sh`** - скрипт создания ролей и namespace
- **`bind-users-roles.sh`** - скрипт связывания пользователей с ролями

---

## 🚀 Запуск

### Предварительные требования
- Docker Desktop
- kubectl
- Minikube
- OpenSSL
- Bash (Linux/macOS/WSL)

### Выполнение

```bash
# 1. Запустить Minikube
minikube start --driver=docker

# 2. Перейти в директорию
cd Task4

# 3. Сделать скрипты исполняемыми
chmod +x create-users.sh create-roles.sh bind-users-roles.sh

# 4. Выполнить скрипты по порядку
./create-roles.sh        # Создать namespace и роли
./create-users.sh        # Создать пользователей
./bind-users-roles.sh    # Связать пользователей с ролями
```

### Проверка

```bash
# Проверить namespace
kubectl get namespaces

# Проверить роли
kubectl get clusterroles | grep -E "security-admin|devops-engineer"
kubectl get roles -A | grep -E "developer|viewer"

# Проверить привязки
kubectl get clusterrolebindings | grep -E "security-admins|devops-engineers"
kubectl get rolebindings -n dev
```

---

## ✅ Результат

**Созданы 4 роли:**
1. `security-admin` - полный доступ для специалиста по ИБ (включая secrets)
2. `devops-engineer` - управление инфраструктурой для DevOps
3. `developer` - разработка и отладка (без доступа к secrets)
4. `viewer` - только чтение для аналитиков и менеджеров

**Созданы 7 namespace:**
sales, housing-services, finance, data, dev, test, production

**Созданы 4 пользователя:**
security-admin-user, devops-user, developer-user, analyst-user
