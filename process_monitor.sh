#!/bin/bash

# Настройки
PROCESS_NAME="btop"                 # Имя процесса для мониторинга
LOG_FILE="/var/log/monitoring.log"  # Файл лога
SLEEP_INTERVAL=5                    # Интервал проверки в секундах
total_restarts=0                    # Кол-во рестартов процесса
last_pid=""                         # Последний PID процесса  
old_pid=""
current_pid=""                      # Текущий PID процесса

# Функция логирования
log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# Функция логирования перезапусков
log_restart() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - Процесс $PROCESS_NAME был перезапущен. PID до: $old_pid, PID после: $current_pid. Всего перезапусков: $total_restarts" >> "$LOG_FILE"
}

# Функция получения PID процесса
get_process_pid() {
    pgrep -x "$PROCESS_NAME" | head -1
}

# Функция проверки процесса
is_process_running() {
  pgrep -x "$PROCESS_NAME" > /dev/null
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
        old_pid=$last_pid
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

# Основной цикл
while true; do
    if is_process_running; then
      if was_process_restarted; then
        ((total_restarts++))
        log_restart
      fi
    else
      log "Процесс $PROCESS_NAME не найден"
    fi
    sleep $SLEEP_INTERVAL
done