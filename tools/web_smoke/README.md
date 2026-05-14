# Web Smoke

Минимальная автоматическая проверка Web MVP:

1. экспортирует preset `Web MVP`;
2. поднимает локальный HTTP server для `export/web`;
3. открывает Chromium через Playwright;
4. ждёт видимый `canvas`;
5. собирает console/page/request errors;
6. сохраняет desktop `640x360` и mobile landscape screenshots.

Запуск:

```sh
npm install
npx playwright install chromium
node tools/web_smoke/web_smoke.mjs
```

Опционально:

```sh
GODOT_BIN=/path/to/Godot WEB_SMOKE_PORT=8061 node tools/web_smoke/web_smoke.mjs
```

Артефакты пишутся в `tools/web_smoke/output/` и не коммитятся.
