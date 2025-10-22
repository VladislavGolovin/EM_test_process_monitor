#!/bin/bash

# Скрипт установки мониторинга
LOG_FILE="/var/log/monitoring.log"
SCRIPT_NAME="process_monitor.sh"

echo "Настройка прав для мониторинга..."

# Создаем лог-файл если не существует
sudo touch "$LOG_FILE"

# Даем права на запись текущему пользователю
sudo chown $USER:$USER "$LOG_FILE"
sudo chmod 644 "$LOG_FILE"

# Проверяем
if [ -w "$LOG_FILE" ]; then
    echo "✓ Права на запись в $LOG_FILE настроены успешно"
else
    echo "✗ Ошибка настройки прав на запись в $LOG_FILE"
    exit 1
fi

echo "Установка завершена"