#!/usr/bin/env bash
# Восстанавливает исходный код удалённого скрипта, который ещё выполняется в bash.
# Процесс не останавливается и не изменяется: данные только читаются из /proc.
#
# Запуск: sudo bash recover.sh [путь_удалённого_скрипта] [куда_сохранить]
set -euo pipefail

deleted_path="${1:-/opt/script.sh}"
output="${2:-/opt/script.recovered.sh}"

if [[ -e "$output" ]]; then
    echo "Файл $output уже существует, перезаписывать не буду" >&2
    exit 1
fi

# У удалённого файла ссылка в /proc/<PID>/fd оканчивается на " (deleted)".
for fd in /proc/[0-9]*/fd/*; do
    target="$(readlink "$fd" 2>/dev/null)" || continue
    [[ "$target" == "$deleted_path (deleted)" ]] || continue

    pid="${fd#/proc/}"
    pid="${pid%%/*}"
    echo "PID:        $pid"
    echo "Команда:    $(tr '\0' ' ' < "/proc/$pid/cmdline")"
    echo "Дескриптор: $fd -> $target"

    # Чтение через /proc открывает тот же inode заново, с начала файла.
    cat "$fd" > "$output"
    echo "Сохранено:  $output"
    exit 0
done

echo "Процесс с открытым удалённым файлом $deleted_path не найден" >&2
exit 1
