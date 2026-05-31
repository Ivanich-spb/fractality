# WEB_EXPORT.md — Fractality

## Назначение

Этот файл описывает локальный Web export для закрытой itch.io-страницы. Сборочные файлы не хранятся в git.

Текущая страница игры: `https://kukuruzo.itch.io/fractality`.

## Export templates

Текущая версия Godot:

```sh
./Godot.app/Contents/MacOS/Godot --version
```

Ожидается `4.6.2.stable`. Matching templates должны лежать здесь:

```sh
~/Library/Application Support/Godot/export_templates/4.6.2.stable/
```

Если templates надо переустановить из локального архива:

```sh
mkdir -p "$HOME/Library/Application Support/Godot/export_templates/4.6.2.stable"
unzip -q -j "$HOME/Downloads/Godot_v4.6.2-stable_export_templates.tpz" "templates/*" -d "$HOME/Library/Application Support/Godot/export_templates/4.6.2.stable"
```

Для Web MVP нужны `web_nothreads_release.zip`, `web_nothreads_debug.zip` и `version.txt`.

## Build

Release export:

```sh
./Godot.app/Contents/MacOS/Godot --headless --export-release "Web MVP" export/web/index.html
```

Локальная проверка:

```sh
python3 -m http.server 8060 --directory export/web
```

Открыть `http://127.0.0.1:8060` и проверить:

- игра стартует без boot errors;
- язык по умолчанию English;
- переключение RU обновляет HUD без restart;
- можно сделать несколько ходов;
- ability targeting включается через кнопку способности;
- layout читается на desktop 640×360 и mobile landscape.

Portrait viewport сейчас может показывать 16:9 canvas с letterbox-полями. Это допустимо для текущего MVP, потому что игровой UI проектируется как landscape-first.

## itch.io ZIP

Перед upload:

1. Убедиться, что `export/web/index.html` запускается локально через HTTP server.
2. Архивировать содержимое `export/web`, не сам каталог `export/web`.
3. На itch.io загрузить ZIP как HTML build.
4. Держать страницу Draft или Restricted.
5. Public не включать до отдельной проверки cover, screenshots/GIF, описания, controls, tags и AI Disclosure.

Команда ZIP:

```sh
(cd export/web && zip -qr ../fractality-web-mvp.zip .)
```

## itch.io API update через butler

Для повторяемых обновлений использовать официальный itch.io CLI `butler`, а не ручной ZIP-upload в браузере.

Что нужно один раз:

1. Установить `butler` и убедиться, что команда доступна в `PATH`.
2. Создать API key в itch.io account settings: `https://itch.io/user/settings/api-keys`.
3. Добавить ключ только в локальный `.env`, не в git:

```sh
BUTLER_API_KEY=itchio_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
ITCH_CHANNEL=kukuruzo/fractality:web
ITCH_VERSION_MESSAGE=Fractality Web MVP update
```

Dry-run:

```sh
python3 tools/itch_upload/itch_upload.py --dry-run
```

Полный upload pipeline:

```sh
python3 tools/itch_upload/itch_upload.py
```

Скрипт запускает GUT, Web export, web smoke и затем выполняет:

```sh
butler push export/web kukuruzo/fractality:web --userversion "Fractality Web MVP update"
```

Если проверки уже были выполнены локально:

```sh
python3 tools/itch_upload/itch_upload.py --skip-tests --skip-export --skip-smoke
```
