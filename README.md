# SimpliOS — Linux-дистрибутив в стиле Windows 10/11

**SimpliOS** — это воспроизводимый проект сборки собственного загрузочного `.iso` образа Linux на базе стабильного **Debian 12 (Bookworm)** и **KDE Plasma**, настроенный так, чтобы человек после Windows мог сразу сесть и работать без изучения терминала.

---

## Что внутри «из коробки»

- **Интерфейс как в Windows 10/11**:
  - Нижняя панель задач с кнопкой «Пуск» (открывается клавишей `Win`), закреплёнными иконками, системным треем (`EN`/`RU`, Wi-Fi, звук, Bluetooth), 24-часовыми часами с датой и кнопкой «Свернуть все окна» в правом нижнем углу.
  - **Двойной клик мышкой** для открытия папок и файлов (как в Windows).
  - Знакомые ярлыки на Рабочем столе: *Google Chrome*, *Этот компьютер*, *Корзина*, *Магазин приложений*, *Памятка после Windows*.
- **Официальный Google Chrome**:
  - Предустановлен из официального репозитория Google, получает обновления автоматически и назначен браузером по умолчанию во всей системе.
- **Привычные программы вместо стандартных утилит Windows**:
  - **OnlyOffice Desktop Editors** — аналог Word / Excel / PowerPoint с почти идентичным интерфейсом и Windows-совместимыми шрифтами (Arial, Times New Roman, Calibri, Cambria).
  - **Wine (32 и 64-бит)** + дружелюбный диалог при двойном клике по `.exe` / `.msi` + установка **Bottles** в 1 клик.
  - **Магазин приложений (Discover + Flathub)** — Telegram, Discord, Steam, OBS, Spotify и тысячи программ ставятся одной кнопкой.
  - **VLC** (все видео/аудио кодеки), **Spectacle** (Ножницы), **KolourPaint** (Paint), **Ark** (WinRAR/7-Zip), **Gwenview** (Фото), **Okular** (PDF), **Kate** (Блокнот), **KCalc** (Калькулятор).
  - Полная поддержка дисков и флешек Windows (**NTFS**, **exFAT**, **FAT32**) и драйверов Wi-Fi/Bluetooth/принтеров.
- **Русский язык и горячие клавиши Windows**:
  - `Alt+Shift` и `Win+Space` — переключение раскладки EN/RU.
  - `Win` — Пуск, `Win+E` — Проводник, `Win+D` — Рабочий стол, `Win+L` — Блокировка, `Win+I` — Параметры, `Win+R` — Выполнить, `Ctrl+Shift+Esc` — Диспетчер задач, `Win+Shift+S` — Скриншот области, `Alt+F4` — Закрыть окно.
- **Простой графический установщик Calamares**:
  - Можно сначала попробовать систему прямо с флешки (Live-режим), а затем установить рядом с Windows или вместо неё за 5 минут.

---

## Как собрать готовый `.iso` файл (3 способа)

### Способ 1: В облаке через GitHub Actions (самый простой, ничего ставить на Windows не нужно)
1. Создайте репозиторий на GitHub и загрузите туда эту папку.
2. Откройте вкладку **Actions** → **Build SimpliOS ISO** → нажмите **Run workflow**.
3. Подождите ~20–30 минут и скачайте готовый `SimpliOS-1.0-amd64.iso` из раздела **Releases** или **Artifacts**.

### Способ 2: На Windows через Docker Desktop
1. Установите и запустите [Docker Desktop](https://www.docker.com/products/docker-desktop/).
2. Откройте PowerShell в папке проекта и выполните:
   ```powershell
   .\build-docker.ps1
   ```
3. Готовый файл появится в папке `out\SimpliOS-1.0-amd64.iso`.

### Способ 3: На Windows через WSL2 (Debian или Ubuntu)
1. Если WSL2 ещё не установлен, выполните в PowerShell от администратора:
   ```powershell
   wsl --install -d Debian
   ```
2. Затем запустите в папке проекта:
   ```powershell
   .\build-wsl.ps1
   ```
3. Готовый файл появится в папке `out\SimpliOS-1.0-amd64.iso`.

### Способ 4: На обычном ПК/ВМ с Debian или Ubuntu
```bash
sudo apt-get update
sudo apt-get install -y live-build debootstrap squashfs-tools xorriso isolinux syslinux-common dosfstools mtools grub-pc-bin grub-efi-amd64-bin grub-efi-ia32-bin shim-signed curl gnupg
sudo ./build.sh
```

---

## Как записать на флешку или протестировать

- **На флешку (Windows):** скачайте бесплатную программу **Rufus** или **Ventoy**, выберите `SimpliOS-1.0-amd64.iso` и запишите на флешку от 8 ГБ. Перезагрузите ПК и загрузитесь с флешки (обычно клавиша `F12`, `F8`, `F11` или `Esc` при включении).
- **В виртуальной машине:** откройте **VirtualBox** или **VMware**, создайте машину Linux (Debian 64-bit), выделите от 4 ГБ ОЗУ и 25 ГБ диска, подключите `SimpliOS-1.0-amd64.iso` и запустите.

---

## Структура проекта

```text
simplios-distro/
├── build.sh                          # Основной скрипт сборки Debian live-build
├── build-docker.ps1                  # Запуск сборки из Windows через Docker
├── build-wsl.ps1                     # Запуск сборки из Windows через WSL2
├── Dockerfile.builder                # Docker-образ со всеми инструментами сборки
├── .github/workflows/build-iso.yml   # Автоматическая облачная сборка ISO на GitHub
├── scripts/validate.ps1              # Локальная проверка всех скриптов и конфигов
└── config/
    ├── package-lists/                # Списки пакетов (драйверы, KDE, утилиты, Wine, Calamares)
    ├── hooks/normal/                 # Хуки установки Chrome, OnlyOffice, Wine32, Flathub, локали
    └── includes.chroot/
        ├── etc/skel/.config/         # Настройки KDE Plasma, горячих клавиш, раскладки, MIME
        ├── etc/calamares/branding/   # Оформление установщика SimpliOS
        └── usr/
            ├── local/bin/            # Скрипты первого входа, запуска .exe и установки Bottles
            └── share/simplios/       # Ярлыки рабочего стола и офлайн-памятка после Windows
```
