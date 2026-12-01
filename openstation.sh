#!/usr/bin/env bash
set -eu

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

usage() {
    cat <<'HELP'
OpenStation Max — команды для Linux

  bash openstation.sh deploy [-DeviceSerial ID|IP]   Установка из firmware/ по USB или сети
  bash openstation.sh rollback [-UninstallApps]      Восстановление файлов из резервной копии
  bash openstation.sh misc [-CheckOnly]               Диагностика и ремонт Wi-Fi/Bluetooth
  bash openstation.sh build [-RebuildIme]             Сборка прошивки и manifest.json
  bash openstation.sh update-mode [--revision REV]    Переход в сервисный режим Update
  bash openstation.sh service [--help]                Прошивка через сервисный порт
  bash openstation.sh after-ubt                       Завершающий этап сервисной прошивки

Для deploy, rollback и misc можно указать -AdbPath и -DeviceSerial.
Команда service без параметров выполняет диагностику USB.
HELP
}

require_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        printf 'Требуется %s. %s\n' "$1" "$2" >&2
        exit 127
    fi
}

run_powershell() {
    local script=$1
    shift
    require_command pwsh 'Установите PowerShell 7.'
    exec pwsh -NoLogo -NoProfile -File "$repo_dir/scripts/$script.ps1" "$@"
}

run_python() {
    local script=$1
    shift
    require_command python3 'Установите Python 3.'
    exec python3 "$repo_dir/service_flash/$script.py" "$@"
}

case "${1:---help}" in
    -h|--help)
        usage
        ;;
    deploy|rollback)
        operation=$1
        shift
        if [[ "$operation" == deploy ]]; then
            set -- -UseFirmware "$@"
        fi
        if [[ -t 0 ]]; then
            set -- -Interactive "$@"
        fi
        run_powershell "$operation" "$@"
        ;;
    misc)
        shift
        run_powershell post_fix_misc "$@"
        ;;
    build)
        shift
        run_powershell build_firmware "$@"
        ;;
    update-mode)
        shift
        run_python boot-g12 "$@"
        ;;
    service)
        shift
        if [[ $# -eq 0 ]]; then
            set -- --check
        fi
        run_python flash_service "$@"
        ;;
    after-ubt)
        shift
        run_python flash_service --after-ubt "$@"
        ;;
    *)
        printf 'Неизвестная команда: %s\n' "$1" >&2
        usage >&2
        exit 2
        ;;
esac
