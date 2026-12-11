#!/usr/bin/env bash
# ==============================================================================
# SimpliOS — Основной скрипт сборки загрузочного ISO (Debian live-build)
# Запускать на Debian/Ubuntu, в WSL2 или внутри Docker-контейнера от root.
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${BUILD_DIR:-${SCRIPT_DIR}/work}"
OUT_DIR="${OUT_DIR:-${SCRIPT_DIR}/out}"
DISTRO_NAME="${DISTRO_NAME:-SimpliOS}"
DISTRO_VERSION="${DISTRO_VERSION:-1.0}"
DEBIAN_RELEASE="${DEBIAN_RELEASE:-bookworm}"
DEBIAN_MIRROR="${DEBIAN_MIRROR:-http://deb.debian.org/debian/}"
DEBIAN_SECURITY_MIRROR="${DEBIAN_SECURITY_MIRROR:-http://security.debian.org/debian-security/}"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Ошибка: запустите сборку от имени root (например: sudo ./build.sh)" >&2
  exit 1
fi

for cmd in lb debootstrap xorriso mksquashfs; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Ошибка: не найдена утилита '$cmd'. Установите зависимости:" >&2
    echo "  apt-get update && apt-get install -y live-build debootstrap squashfs-tools xorriso isolinux syslinux-common dosfstools mtools grub-pc-bin grub-efi-amd64-bin grub-efi-ia32-bin shim-signed curl gnupg" >&2
    exit 1
  fi
done

echo "============================================================"
echo "  Сборка ${DISTRO_NAME} ${DISTRO_VERSION} (Debian ${DEBIAN_RELEASE}, amd64)"
echo "  Рабочая папка: ${BUILD_DIR}"
echo "  Выходная папка: ${OUT_DIR}"
echo "============================================================"

mkdir -p "${BUILD_DIR}" "${OUT_DIR}"
cd "${BUILD_DIR}"

# Очистка предыдущей конфигурации (кэш пакетов сохраняем, если он есть)
if [[ -d "${BUILD_DIR}/config" ]]; then
  lb clean --binary || true
  rm -rf "${BUILD_DIR}/config"
fi

# 1. Инициализация live-build
lb config \
  --mode debian \
  --distribution "${DEBIAN_RELEASE}" \
  --architectures amd64 \
  --linux-flavours amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --mirror-bootstrap "${DEBIAN_MIRROR}" \
  --mirror-chroot "${DEBIAN_MIRROR}" \
  --mirror-chroot-security "${DEBIAN_SECURITY_MIRROR}" \
  --mirror-binary "${DEBIAN_MIRROR}" \
  --mirror-binary-security "${DEBIAN_SECURITY_MIRROR}" \
  --binary-images iso-hybrid \
  --bootloaders "syslinux,grub-efi" \
  --debian-installer none \
  --iso-application "${DISTRO_NAME} Live" \
  --iso-publisher "${DISTRO_NAME} Project" \
  --iso-volume "${DISTRO_NAME}_${DISTRO_VERSION}" \
  --bootappend-live "boot=live components quiet splash locales=ru_RU.UTF-8 keyboard-layouts=us,ru,kz keyboard-options=grp:alt_shift_toggle,grp:win_space_toggle username=user hostname=simplios" \
  --apt-recommends true \
  --apt-indices true \
  --security true \
  --updates true \
  --backports false \
  --memtest none \
  --win32-loader false \
  --checksums sha256 \
  --zsync false

# 2. Копирование конфигурации проекта в live-build/config
cp -a "${SCRIPT_DIR}/config/." "${BUILD_DIR}/config/"

# Приведение прав для хуков и исполняемых скриптов (важно при копировании с NTFS/Windows)
find "${BUILD_DIR}/config/hooks" -type f -name "*.chroot" -exec chmod +x {} +
if [[ -d "${BUILD_DIR}/config/includes.chroot/usr/local/bin" ]]; then
  chmod +x "${BUILD_DIR}/config/includes.chroot/usr/local/bin/"*
fi
if [[ -d "${BUILD_DIR}/config/includes.chroot/etc/skel/Desktop" ]]; then
  chmod +x "${BUILD_DIR}/config/includes.chroot/etc/skel/Desktop/"*.desktop || true
fi

# Конвертация CRLF -> LF на случай, если проект редактировался в Windows
find "${BUILD_DIR}/config" -type f \( \
  -name "*.chroot" -o -name "*.list" -o -name "*.sh" -o \
  -name "*.conf" -o -name "*.desktop" -o -name "*.json" -o \
  -name "*.yaml" -o -name "*.yml" -o -name "*rc" \
\) -exec sed -i 's/\r$//' {} +

# 3. Запуск сборки ISO
echo ">>> Запуск lb build (это займёт 15-40 минут в зависимости от скорости интернета и диска)..."
lb build 2>&1 | tee "${OUT_DIR}/build.log"

# 4. Перенос готового ISO и контрольной суммы
ISO_FILE="$(find "${BUILD_DIR}" -maxdepth 1 -type f -name '*.iso' | head -n 1)"
if [[ -z "${ISO_FILE}" || ! -f "${ISO_FILE}" ]]; then
  echo "Ошибка: ISO-файл не был создан. Проверьте ${OUT_DIR}/build.log" >&2
  exit 1
fi

FINAL_ISO="${OUT_DIR}/${DISTRO_NAME}-${DISTRO_VERSION}-amd64.iso"
mv -f "${ISO_FILE}" "${FINAL_ISO}"
(cd "${OUT_DIR}" && sha256sum "$(basename "${FINAL_ISO}")" > "$(basename "${FINAL_ISO}").sha256")

echo "============================================================"
echo "  ГОТОВО! Образ успешно собран:"
echo "  ISO:    ${FINAL_ISO}"
echo "  SHA256: ${FINAL_ISO}.sha256"
echo "============================================================"
