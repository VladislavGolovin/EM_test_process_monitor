#!/bin/bash

# Настройки
PROCESS_NAME="btop"                             # Имя процесса для мониторинга
LOG_FILE="/var/log/monitoring.log"              # Файл лога
SERVICE_URL="https://test.com/monitoring/api"   # URL сервиса для проверки доступности
SLEEP_INTERVAL=10                               # Интервал проверки в секундах
total_restarts=0                                # Кол-во рестартов процесса
last_pid=""                                     # Последний PID процесса  
current_pid=""                                  # Текущий PID процесса

# Функция настройки прав лог-файла
setup_log_permissions() {
  # Проверяем, существует ли файл и доступен ли для записи
  if [ -f "$LOG_FILE" ] && [ ! -w "$LOG_FILE" ]; then
      echo "Запрос прав sudo для настройки прав лог-файла..."
      
      # Пытаемся изменить владельца файла
      if sudo chown $USER:$USER "$LOG_FILE" 2>/dev/null; then
          echo "✓ Права на лог-файл настроены"
      else
          echo "Не удалось настроить права."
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

# Функция получения PID процесса
get_process_pid() {
  pgrep -x "$PROCESS_NAME" | head -1
}

# Функция проверки процесса
is_process_running() {
  pgrep -x "$PROCESS_NAME" > /dev/null
}

# Функция проверки доступности сервиса с ограниченным временем подключения. Доступным считаем только ответ 200.
is_service_available() {
  response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 --max-time 10 "$SERVICE_URL")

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

# Функция получения времени работы процесса
get_process_uptime() {
  local pid=$(get_process_pid)
  if [ -n "$pid" ]; then
    ps -p "$pid" -o etimes= 2>/dev/null | awk '{print $1}'
  else
    echo "0"
  fi
}

# Инициализируем файл лога
setup_log_permissions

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
  sleep $SLEEP_INTERVAL
done