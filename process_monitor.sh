#!/bin/bash

# Настройки
PROCESS_NAME="test"                             # Имя процесса для мониторинга
LOG_FILE="/var/log/monitoring.log"              # Файл лога
SERVICE_URL="https://test.com/monitoring/api"   # URL сервиса для проверки доступности
CONNECTION_TIMEOUT=5                            # Максимальное время на установку соединения в секундах
CONNECTION_MAX_TIME=10                          # Максимальное время на обработку соединения в секундах 
SLEEP_INTERVAL=60                               # Интервал проверки в секундах
total_restarts=0                                # Кол-во рестартов процесса
last_pid=""                                     # Последний PID процесса  
current_pid=""                                  # Текущий PID процесса

# Функция настройки прав лог-файла
setup_log_permissions() {
  # Проверяем, существует ли лог-файл и доступен ли для записи
  if [ -f "$LOG_FILE" ] && [ ! -w "$LOG_FILE" ]; then
    echo "Запрос прав sudo для настройки прав лог-файла..."
      
    # Пытаемся изменить владельца файла
    if sudo chown $USER:$USER "$LOG_FILE" 2>/dev/null; then
      echo "Права на запись в лог-файл настроены"
    else
      echo "Не удалось настроить права на лог-файл"
      return 1
    fi
  elif [ ! -f "$LOG_FILE" ]; then
    echo "Создание лог-файла..."
    sudo touch "$LOG_FILE"
    sudo chown $USER:$USER "$LOG_FILE"
  fi
  
  return 0
}

# Функция логирования
log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# Функция проверки доступности утилиты pgrep
check_utils() {
  if ! command -v pgrep &> /dev/null; then
    return 1
  fi
  return 0
}

# Функция получения PID процесса (использует pgrep если доступен)
get_process_pid() {
  if check_utils; then
    pgrep -x "$PROCESS_NAME" | head -1
  else
    ps -e -o pid,comm= | awk -v proc="$PROCESS_NAME" '$2 == proc {print $1; exit}'
  fi
}

# Функция проверки процесса (использует pgrep если доступен и точное совпадение по имени)
is_process_running() {
  if check_utils; then
    pgrep -x "$PROCESS_NAME" > /dev/null
  else
    ps -e -o comm= | grep -q "^${PROCESS_NAME}$"
  fi
}

# Функция проверки доступности сервиса с ограниченным временем подключения. Доступным считаем только ответ 200.
is_service_available() {
  response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout $CONNECTION_TIMEOUT --max-time $CONNECTION_MAX_TIME "$SERVICE_URL")

  if [ "$response" -eq 200 ]; then
    return 0
  else
    return 1
  fi
}

# Функция проверки, был ли процесс перезапущен
was_process_restarted() {
  current_pid=$(get_process_pid)
    
  if [ -z "$last_pid" ]; then
    # Первый запуск - инициализируем PID
    last_pid=$current_pid
    return 1
  fi
  
  if [ "$last_pid" != "$current_pid" ] && [ -n "$current_pid" ]; then
    last_pid=$current_pid
    return 0
  fi
  
  last_pid=$current_pid
  return 1
}

# Инициализируем файл лога
setup_log_permissions

log "Мониторинг успешно запущен"

# Основной цикл
while true; do
  if is_process_running; then
    if was_process_restarted; then
      ((total_restarts++))
      log "Процесс $PROCESS_NAME был перезапущен. Текущий PID: $current_pid. Всего перезапусков: $total_restarts"
    fi
    if ! is_service_available; then
      log "Сервер мониторинга $SERVICE_URL не доступен"
    fi
  fi
  sleep $(($SLEEP_INTERVAL - $CONNECTION_TIMEOUT))
done

log "Мониторинг завершён"