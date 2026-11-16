#!/bin/bash
set -euo pipefail

# Переменные
SRC_DIR="$HOME/education/source_data"
TRG_DIR="$HOME/education/backups"
KEEP=5      # сколько последних архивов хранить
DATE=$(date +%Y-%m-%d_%H-%M-%S)

# Проверяем, что исходная папка существует
if [[ ! -d "$SRC_DIR" ]]; then
    echo "Папки $SRC_DIR не существует" >&2
    exit 1
fi

# Создаём папку для бэкапов, если её ещё нет
mkdir -p "$TRG_DIR"

# Упаковываем source_data в backups с датой в названии.
# -C: tar сначала переходит в родительскую папку, чтобы в архиве не было полного пути
tar -czf "${TRG_DIR}/backup_${DATE}.tar.gz" -C "$(dirname "$SRC_DIR")" "$(basename "$SRC_DIR")"
echo "Бэкап создан: ${TRG_DIR}/backup_${DATE}.tar.gz"

# Ротация: свои архивы от новых к старым, всё после KEEP-го — на удаление.
# Маска backup_* — чтобы не задеть чужие архивы в этой папке.
# Имена архивов задаём сами, пробелов в них нет, поэтому ls здесь безопасен.
# shellcheck disable=SC2012
ls -t "${TRG_DIR}"/backup_*.tar.gz | tail -n +$((KEEP + 1)) | xargs -r rm -v
