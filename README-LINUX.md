# OpenStation Max на Linux

Linux-компьютер используется для установки и обслуживания Яндекс Станции Макс (`yandexstation_2`). После установки OpenStation работает на самой станции. Все команды ниже запускаются в терминале Linux.

## Установка по ADB

Этот вариант подходит, если станция загружается и на ней уже доступен root ADB. Для установки готового пакета из `firmware/` нужны Bash, Git, ADB и PowerShell 7 (`pwsh`).

В Ubuntu установите Git и ADB. Пакет `android-sdk-platform-tools-common` добавляет правила udev для ADB по USB. [Пакет ADB в Ubuntu](https://packages.ubuntu.com/noble/adb) · [Настройка USB на Linux](https://developer.android.com/studio/run/device)

```bash
sudo apt update
sudo apt install git adb android-sdk-platform-tools-common
```

Установите PowerShell 7 по инструкции для вашего дистрибутива и проверьте, что `pwsh` и `adb` доступны в терминале. [Установка PowerShell на Linux](https://learn.microsoft.com/powershell/scripting/install/linux-overview)

```bash
pwsh --version
adb version
git clone https://github.com/zilla998/OPENSTATION-fork.git
cd OPENSTATION-fork
bash openstation.sh --help
```

### По USB

Подключите станцию кабелем USB с передачей данных. В выводе `adb devices` у станции должен быть статус `device`. Если подключено несколько устройств, подставьте серийный номер станции вместо `SERIAL`.

```bash
adb devices
adb -s SERIAL shell id
bash openstation.sh deploy -DeviceSerial SERIAL
```

Ожидаемый результат `adb shell id` содержит `uid=0(root)`. Команда `bash openstation.sh deploy` без номера откроет интерактивный выбор устройства.

### По сети

Подставьте IP станции. В примере ADB на станции слушает порт `5555`.

```bash
adb connect 192.168.0.20:5555
adb -s 192.168.0.20:5555 shell id
bash openstation.sh deploy -DeviceSerial 192.168.0.20
```

Установщик проверит SHA-256 по `firmware/manifest.json`, сохранит доступные системные файлы в резервную копию и установит OpenStation. После перезагрузки продолжите настройку на телевизоре. Ключ Gemini можно ввести в мастере настройки.

Если ADB показывает `unauthorized`, подтвердите подключение на станции, если на экране появился запрос. Если ADB сообщает об ошибке прав доступа по USB в Ubuntu, проверьте членство в группе `plugdev` командой `id -nG`. Добавьте пользователя через `sudo usermod -aG plugdev "$(id -un)"`, затем выйдите из сеанса и войдите снова. [Настройка USB на Linux](https://developer.android.com/studio/run/device)

## Диагностика Wi-Fi/Bluetooth и откат

Укажите серийный номер или IP станции. Для проверки `misc` используйте `-CheckOnly`. Для интерактивного ремонта запустите `misc` без этого флага и выберите ревизию по наклейке на станции.

```bash
bash openstation.sh misc -CheckOnly -DeviceSerial SERIAL
bash openstation.sh misc -DeviceSerial SERIAL
```

Команда `rollback` восстанавливает системные файлы и настройки, сохранённые при установке по ADB. Для восстановления после записи разделов через сервисный порт потребуется подходящий заводской образ.

```bash
bash openstation.sh rollback -DeviceSerial SERIAL
```

Чтобы при откате также удалить приложения OpenStation и их рабочие файлы на станции, добавьте `-UninstallApps`.

## Восстановление через сервисный порт

Этот вариант предназначен для установки с нуля и восстановления при недоступном ADB. Нужны Python 3 и системная библиотека libusb 1.0. В Ubuntu и Debian их можно установить так:

```bash
sudo apt install python3 libusb-1.0-0
```

Подключите станцию по [схеме сервисного разъёма](README.md#схема-7-пинового-сервисного-разъёма). Для начала запустите только диагностику:

```bash
bash openstation.sh service
```

В строке `[CHECK_JSON]` поле `driver_installed` показывает, найдена ли libusb. Поле `usb_connected` показывает, обнаружено ли устройство WorldCup (`1b8e:c003`), а `usb_accessible` показывает, есть ли у текущего пользователя доступ к нему.

Если устройство найдено, но доступ закрыт, для локального сеанса на Linux с systemd можно сохранить следующее правило в `/etc/udev/rules.d/70-openstation.rules`. [Правила доступа systemd](https://www.freedesktop.org/software/systemd/man/latest/sd-login.html#udev%20Rules)

```udev
SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="1b8e", ATTR{idProduct}=="c003", TAG+="uaccess"
```

Выполните `sudo udevadm control --reload-rules`, переподключите станцию в сервисном режиме и повторите диагностику. [Документация udevadm](https://www.freedesktop.org/software/systemd/man/latest/udevadm.html)

Выберите один из способов прошивки. Первый скачивает совместимый ROM из релизов исходного проекта. Для второго укажите папку с распакованными `vbmeta.img`, `vendor.img` и `system.img`. Скрипт проверит контрольные суммы перед записью.

```bash
bash openstation.sh service --flash
bash openstation.sh service --flash --rom-dir "/путь/к/ROM"
```

Сервисная прошивка записывает системные разделы, в том числе `boot`, и автоматически выполняет After UBT. По умолчанию операция пропускает `misc`. Если этот раздел нужно записать, добавьте `--revision 0008`, `--revision 00052` или `--revision 00053` согласно наклейке на станции. Дождитесь окончания записи, снимите перемычку и переподключите питание.

Отдельные команды `bash openstation.sh update-mode --revision 00053` и `bash openstation.sh after-ubt` доступны для входа в Update и повторного запуска завершающего этапа на станции в режиме U-Boot Update. В примере выбрана ревизия YNDX-00053.

## Сборка из исходников

Для сборки нужны PowerShell 7, JDK 17, Gradle 8.5 в `PATH`, CMake, Ninja, Android SDK Platform 34 и Android NDK (например, r26c). Укажите установленный Android SDK в `ANDROID_HOME`. Если инструменты установлены в отдельных каталогах, задайте `JAVA_HOME` и `ANDROID_NDK_HOME`. [Установка компонентов Android SDK](https://developer.android.com/tools/sdkmanager)

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
bash openstation.sh build
bash openstation.sh deploy
```

Замените путь к SDK, если он установлен в другом каталоге. Сборка обновляет файлы в `firmware/` и создаёт манифест с SHA-256. Готовая клавиатура из `firmware/OpenStationIME.apk` используется по умолчанию. Чтобы пересобрать её из исходников, выполните `bash openstation.sh build -RebuildIme`.
