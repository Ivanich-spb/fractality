# Fractality — Posting Guide (инструкция для помощника)

Игра опубликована: **https://kukuruzo.itch.io/fractality**
Задача: аккуратно разнести анонс по площадкам и собрать фидбек. **Без спама.**
Всё нужное — в этом файле. Тексты можно копировать как есть.

---

## 0. Железные правила (нарушение = бан/минусы)

- ❌ **Не копировать один и тот же текст** на разные площадки. Для каждой площадки в этом файле — свой текст.
- ❌ Не начинать с голой ссылки; не просить апвоуты/лайки; не спорить с модераторами.
- ❌ Не постить всё за один час. **Интервал между постами 1–3 часа**, площадки растянуть на 2–4 дня.
- ✅ В каждом посте — **один конкретный вопрос** для фидбека, не «что думаете?».
- ✅ Перед постом на площадку — **прочитать её правила** (Reddit: блок Rules справа; Discord: канал #rules).
- ✅ Первые **4–6 часов** после поста — отвечать на комментарии, благодарить за конкретику.

---

## 1. Картинки (лежат в `promo/shipping/`)

| Имя | Файл | Для чего |
|---|---|---|
| **finisher.gif** | `gameplay/finisher.gif` | Killer-визуал (добивание). Showcase: r/indiegames, X, DTF. |
| **gameplay.gif** | `gameplay/gameplay.gif` | Понятная партия. Feedback: r/playmygame, r/godot, Discord. |
| **карточки ×4** | `spotlight_{scorched_paw,sub_furro,raithunder,shawmancer}.jpg` | Ростер. Галереи/треды. |
| **скрины** | `gameplay/gameplay-{menu,match-start,match-played}.png` | Для itch-страницы. |
| **theme** | `banner_finisher_1280x720.png`, `itch-page-background.jpg`, `itch-embed-bg.jpg` | Оформление itch. |

Правило: на showcase-каналах первый визуал — всегда **finisher.gif**; карточки бойцов — комплектом из 4.

---

## 2. Расписание

**День 0 — сначала донастроить itch-страницу (раздел 3).**

**День 1 — релизная волна** (вт–чт, 16:00–20:00 МСК; интервал 1–3 ч):
1. itch devlog (раздел 3.5)
2. r/playmygame (раздел 4.1)
3. r/godot (раздел 4.2)
4. r/indiegames (раздел 4.3)
5. вечером — X / Bluesky (раздел 6)

**День 2 — RU** (19:00–22:00 МСК): DTF, GameDev.ru (раздел 5).

**День 2–4 — Discord** (по одному серверу, раздел 7): Godot Official → Godot Café → GameDevNetwork.

---

## 3. itch-страница — донастройка (День 0, ~15 мин)

1. **Теги** (Edit game → поле Tags, до 10): `tic-tac-toe`, `strategy`, `2-player`, `fighting`, `pixel-art`, `cats`, `godot`, `html5`, `browser`, `turn-based`.
2. **Genre** = Strategy; **Kind** = HTML; проверить галку **«This file will be played in the browser»**.
3. **AI Disclosure** (есть отдельное поле) — отметить честно: *«Some promotional images and placeholder audio are AI-assisted.»*
4. **Edit theme → IMAGES** (нажать Upload, затем Save):
   - Banner = `promo/shipping/banner_finisher_1280x720.png`
   - Background = `promo/shipping/itch-page-background.jpg`
   - Embed BG = `promo/shipping/itch-embed-bg.jpg`
5. **Screenshots** (Edit game → Screenshots): загрузить по порядку — `finisher.gif`, 4 карточки `spotlight_*.jpg`, `gameplay-menu.png`, `gameplay-match-played.png`.
6. **Аватар профиля**: `promo/assets/avatars/fractality-avatar-ember.png`.

### 3.5. itch Devlog (публиковать первым)
Edit game → **Devlogs → Create new post**. Шапка-картинка: `finisher.gif`. Текст:

```
# Fractality is live — cat fighters vs. Ultimate Tic-Tac-Toe

Fractality is now playable in your browser. It's a short tactics duel built on Ultimate Tic-Tac-Toe, dressed up as a pixel-art cat-fighter arcade match.

If you've never played Ultimate Tic-Tac-Toe: every cell you click also decides which of the nine small boards your opponent has to play in next. So a "move" is never just a move — it's a threat about where the fight goes next. On top of that, each cat fighter has one rule-breaking superpower per match.

WHAT'S IN THIS FIRST RELEASE
- 4 cat fighters, each with a unique once-per-match ability.
- Local PvP and VS AI with four difficulty levels (time-budgeted minimax — won't freeze your tab).
- Tournament mode — a gauntlet of opponents.
- Fractality finishers — win the board, then race a short visual timer to trace your fighter's pattern for a character-specific finishing move.
- English & Russian, switchable mid-game.

THE FIGHTERS
- Scorched Paw (fire) — Spear: drag your opponent to a board you pick.
- Sub-Furro (ice) — Freeze: lock a board for their next turn.
- Raithunder (lightning) — Lightning Line: wipe a full horizontal row.
- Shawmancer (soul) — Soul Erase: delete one enemy symbol.

This is an early version — systems are in and tested, but art/audio are MVP placeholders, so your feedback matters most right now.

LET'S BUILD THIS TOGETHER — which cat fighter should join next, and what superpower should they have? Drop a name, a color/element, and a one-line ability in the comments. The best ideas make it into the game, with credit.

Play it: https://kukuruzo.itch.io/fractality
```

(RU-версия для DTF — в файле `promo/dev_blog_release.md`.)

### 3.6. Индексация в поиске/Browse itch (важно)
Источник: https://itch.io/docs/creators/getting-indexed
«Indexed» = игра видна в **Search и Browse** itch, а не только по прямой ссылке.
**Проверка:** введи `Fractality` в поиск на itch — если находит, проиндексирована.

Требования (нужны все) и наш статус:
- [x] Visibility = **Public** (не Restricted).
- [ ] **Снять галку «Unlisted in search & browse»** (Edit game → Visibility & access) — если стоит, игра НЕ индексируется. **Проверить вручную.**
- [ ] **Не** включать «Disable new downloads & purchases».
- [x] Загружен **Cover image** на странице.
- [x] Игра играбельна в браузере (не пустая страница).
- [x] Аккаунт в хорошем статусе; теги релевантны, без abuse.

**Почему может не появляться сразу:** первый проект нового продавца ставится в **очередь на ручное ревью — обычно несколько рабочих дней**; плюс авто-анти-спам проверки. Ускорить нельзя — убедиться, что настройки выше верны, и подождать. Название `Fractality` уникальное — по нему найдётся.

---

## 4. Reddit — по шагам

Общий поток создания поста на reddit.com: **Create Post → выбрать community → вкладка типа поста → Title → медиа/тело → Add flair (обязательно!) → Post**. Медиа-пост не имеет текстового тела, поэтому ссылку кладём **первым комментарием** под своим постом.

### 4.1. r/playmygame — «оцените, как играется»
Картинка: **gameplay.gif**.
1. `https://www.reddit.com/r/playmygame/` → прочитать **Rules** справа.
2. **Create Post** → community **r/playmygame** → вкладка **Images & Video**.
3. **Title:**
   ```
   I made a short browser tactics duel: Ultimate Tic-Tac-Toe with cat fighters
   ```
   *(если правила требуют платформу — в начало `[Browser] `).*
4. **Upload** → `promo/shipping/gameplay/gameplay.gif`.
5. **Add flair** → выбрать `Feedback Request` / `Web` (без флейра не опубликуется).
6. **Post**.
7. **Первым комментарием** под постом:
   ```
   Fractality is a small Godot HTML5 game where you fight over a 9-board Ultimate Tic-Tac-Toe grid. Each cat fighter can bend one rule once per match.

   Looking for feedback on:
   - is the active board obvious in the first minute?
   - does a match feel too long?
   - do the fighter abilities make you want a rematch?

   Playable in browser: https://kukuruzo.itch.io/fractality
   ```

### 4.2. r/godot — «как сделано» (технический угол!)
Картинка: **gameplay.gif**. Здесь главное — ТЕЛО с тех-уроком, иначе снесут как рекламу.
1. `https://www.reddit.com/r/godot/` → **Rules** (саморекламу помечать флейром `selfpromo`).
2. **Create Post** → community **r/godot** → вкладка **Text** (не Images&Video!).
3. **Title:**
   ```
   Shipped my Godot HTML5 tactics duel — GUT-tested board logic, browser-playable
   ```
4. **Body:**
   ```
   I just released Fractality, a browser tactics duel based on Ultimate Tic-Tac-Toe.

   The useful Godot lesson: keeping the board rules in a pure RefCounted BoardLogic made it easy to test move validation, win detection, and minimax AI before the UI existed (the suite is at 277 GUT tests). GameState stays as the signal-emitting Node layer that scenes subscribe to via signals.

   I'd appreciate feedback on browser feel and UI readability at small viewports.

   Playable: https://kukuruzo.itch.io/fractality
   ```
5. В тулбаре тела нажать **Image** → встроить `gameplay.gif` (если саб разрешает картинки в Text-посте; если нет — пропустить).
6. **Add flair** → `selfpromo`.
7. **Post**.

### 4.3. r/indiegames — «смотрите, как круто» (showcase)
⚠️ **Важно: r/indiegames НЕ принимает прямую ссылку на itch app page.** По их правилам пост должен быть **ссылкой на геймплей-видео/гифку (imgur / gfycat / youtube)**, а ссылку на игру кладут **в комментарий**. Нативная загрузка тоже может отклониться автомодератором — поэтому идём через **imgur-ссылку**.

**Шаг A — залить геймплей на imgur (1 раз):**
1. Открой `https://imgur.com/` → **New post** → перетащи файл `promo/shipping/gameplay/finisher.mp4` (или `finisher.gif`). Imgur сам сделает видео-плеер.
2. После загрузки открой пост и **скопируй ссылку** вида `https://imgur.com/xxxxxx` (кнопка Share/Copy link). Это твоя «gameplay link».

**Шаг B — пост на r/indiegames:**
1. `https://www.reddit.com/r/indiegames/` → прочитать **Rules** (там и сказано про imgur/gfycat/youtube).
2. **Create Post** → community **r/indiegames** → вкладка **Link**.
3. **URL:** вставить **imgur-ссылку** из шага A (НЕ itch!).
4. **Title:**
   ```
   Fractality — cat fighters bending Ultimate Tic-Tac-Toe rules in a browser tactics duel
   ```
5. **Add flair** → `Video` / `Promotion`.
6. **Post**.
7. **Первым комментарием** (вот тут уже можно itch-ссылку и карточки):
   ```
   Four cat fighters, each with one rule-bending ability per match (redirect / freeze / clear a row / erase). Win the board, then race a short timer for a character-specific Fractality finisher.

   Playable in browser: https://kukuruzo.itch.io/fractality
   ```

> Альтернатива — **self-post (вкладка Text)**: Title + в тело вставить imgur-ссылку на геймплей + itch-ссылку + описание (это «more detailed post with several links» из правил саба). Тоже разрешено.
> То же правило (видео-линк в посте, app-ссылка в комментах) часто действует и на других showcase-сабах — если пост отклонили, читай авто-ответ модератора, он прямо пишет, что им нужно.

---

## 5. RU-площадки (День 2, вечер)

### DTF
Картинка: **finisher.gif** в шапке + 4 карточки `spotlight_*.jpg` галереей в теле.
**Заголовок:**
```
Выложил браузерную тактическую игру на Godot: кото-бойцы и Ultimate Tic-Tac-Toe
```
**Текст:**
```
Выложил в браузер Fractality — короткую тактическую дуэль на Godot.

Основа — Ultimate Tic-Tac-Toe: ход в маленькую клетку отправляет соперника в соответствующую большую доску. Сверху — слой кото-бойцов: у каждого из 4 персонажей одна суперспособность за матч, которая ломает правило в нужный момент (перенаправить соперника, заморозить доску, стереть ряд, удалить символ). Есть PvP, игра против ИИ (4 сложности), турнир и Fractality-добивание после победы.

Сейчас это ранняя версия, и мне важен понятный первый запуск:
- видно ли, куда можно ходить;
- понятно ли, почему ход запрещён;
- интересно ли использовать способность;
- хочется ли реванша.

https://kukuruzo.itch.io/fractality
```
(Полная RU-devlog версия — в `promo/dev_blog_release.md`.)

### GameDev.ru
Картинка: **gameplay.gif**.
**Заголовок:**
```
Fractality — браузерная тактическая дуэль на Godot
```
**Текст:**
```
Выложил небольшой HTML5-проект на Godot: тактическая дуэль кото-бойцов на основе Ultimate Tic-Tac-Toe. 4 бойца со способностями, PvP, ИИ на 4 сложности, турнир.

Игра сейчас в ранней версии. Нужен фидбек не по "контента мало", а по базовым вещам:
- понятно ли правило активной доски;
- читается ли UI;
- не слишком ли длинная партия;
- не ломают ли способности ощущение честной игры;
- есть ли смысл развивать визуал/звук дальше.

Ссылка: https://kukuruzo.itch.io/fractality
```

---

## 6. X / Bluesky (вечер Дня 1)
Картинка: **finisher.gif**.
**Пост 1:**
```
Fractality is out on itch.io: a short browser tactics duel where cat fighters bend Ultimate Tic-Tac-Toe rules with once-per-match abilities.

https://kukuruzo.itch.io/fractality
```
**Тред (ответами):** по одной карточке `spotlight_*.jpg` на твит, подпись = имя + способность:
- Scorched Paw — Spear: drag your opponent to a board you pick.
- Sub-Furro — Freeze: lock a board for their next turn.
- Raithunder — Lightning Line: wipe a full horizontal row.
- Shawmancer — Soul Erase: delete one enemy symbol.

---

## 7. Discord — по шагам

⚠️ **Enter сразу отправляет.** Вставляй текст разом (paste сохраняет переносы), потом прикрепляй файл, потом Enter. Перенос строки вручную — **Shift+Enter**.
⚠️ Постить **только в канал для self-promo** (`#showcase` / `#self-promotion` / `#projects` / `#share-your-work`), НЕ в `#general`.

**Общий поток для любого сервера:**
1. Вступить на сервер (инвайт).
2. Прочитать канал **#rules** (где можно показывать игру).
3. При необходимости получить роль в **#roles** (реакцией), чтобы открылся showcase-канал.
4. Зайти в showcase-канал, прочитать 10–15 последних сообщений (понять формат).
5. Вставить текст → прикрепить картинку (кнопка **«+»** слева от поля → Upload a File, или перетащить) → **Enter**.
6. Отвечать на реакции/в треде.

### Сервер 1 — Godot Official (`godotengine.org/community` → Discord)
Угол технический. Картинка: **gameplay.gif**. Канал: `#showcase` / `#projects`.
```
I just released Fractality, a small Godot 4 browser tactics duel based on Ultimate Tic-Tac-Toe.

The focus was first-minute readability: the active board, invalid moves, and ability targeting should be understandable without a tutorial wall — in a small 16:9 browser viewport.

Feedback I'd love: does the active board read fast enough?

Playable: https://kukuruzo.itch.io/fractality
```

### Сервер 2 — Godot Café (отдельный сервер, найти через godotengine.org/community)
Картинка: **finisher.gif**. Канал: `#showcase` / `#feedback`.
```
Released Fractality — a Godot HTML5 tactics duel (Ultimate Tic-Tac-Toe + cat fighters with one rule-breaking ability per match).

Question: does the ability targeting read clearly from the GIF?

https://kukuruzo.itch.io/fractality
```

### Сервер 3 — GameDevNetwork (`gamedevnetwork.org` → Discord)
Картинка: **gameplay.gif** (+ опц. 1–2 карточки). Канал: `#showcase` / `#playtesting`.
```
Fractality is a short browser tactics duel: cat fighters fight over an Ultimate Tic-Tac-Toe board, and each of the four fighters has one ability that bends the rules once per match.

Looking for playtest feedback on:
- whether legal moves are clear;
- whether one match feels too long;
- whether the ability layer makes you want a rematch.

Playable in browser: https://kukuruzo.itch.io/fractality
```

---

## 8. Опционально (по мере появления повода, не в День 1)
- **TIGSource / GameDev.net** devlog-тред, **IndieDB** news, **Newgrounds** (отдельная публикация игры). Тексты — в `promo/assets/platform_posts.md`.

---

## 9. После каждого поста (первые 4–6 часов)
- Отвечать быстро, благодарить за конкретику.
- На баг — признать, не спорить «вы не так поняли».
- Записывать повторяющиеся жалобы (ради них всё и затевалось).
- Если критичный баг — сказать «фикшу» и при возможности выпустить патч.

---

## Чек-лист «запостил» (отмечать по ходу)
- [ ] itch: теги, AI disclosure, theme images, screenshots, аватар
- [ ] itch devlog
- [ ] r/playmygame
- [ ] r/godot
- [ ] r/indiegames
- [ ] X / Bluesky
- [ ] DTF
- [ ] GameDev.ru
- [ ] Discord: Godot Official
- [ ] Discord: Godot Café
- [ ] Discord: GameDevNetwork
