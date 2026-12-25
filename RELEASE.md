# План релиза

Требования магазинов проверены 22.12.2026. Перед оплатой и подачей перечитай страницы по ссылкам.

## Готовые архивы

`./build.sh` прогоняет тесты и складывает в `build/` три архива, `tools/pack.py` сверяет их с лимитами площадок:

| Архив | Куда | Размер (0.20) |
|---|---|---|
| `shadow-khan-web.zip` | itch.io (играть в браузере), CrazyGames, GitHub Pages | 14 МБ, 10 файлов |
| `shadow-khan-windows.zip` | itch.io (скачать), Steam | 41 МБ |
| `shadow-khan-linux.zip` | itch.io (скачать), Steam | 34 МБ |

У exe есть значок, название и версия, но нет цифровой подписи: Windows при первом запуске покажет предупреждение SmartScreen. Подпись платная, через Steam она не нужна.

## 1. itch.io: первые игроки

- [ ] 5–10 знакомых прошли прототип. Смотри, начинают ли они второй забег сами.
- [x] Создать страницу по пошаговой инструкции в [itch/PAGE.md](itch/PAGE.md). Тексты, обложки, скриншоты и GIF лежат там же.
- Лимиты: до 1000 файлов, 500 МБ всего, 200 МБ на файл.
- Доход: у браузерной версии только пожертвования. Для продажи нужна скачиваемая версия.
- [Правила HTML5 на itch.io](https://itch.io/docs/creators/html5)

## 2. CrazyGames: доход с рекламы

- [ ] Подать веб-версию на Basic Launch. SDK не обязателен, монетизации на этом этапе нет.
- [ ] Если игру отберут на Full Launch, подключить их SDK: доход идёт от рекламы через него.
- Лимиты: первая загрузка до 50 МБ, до 1500 файлов.
- [Требования CrazyGames](https://docs.crazygames.com/requirements/intro/)

## 3. Steam: основной релиз

- [ ] Решить с названием. Игры «Shadow Khan» поиском не нашлось (22.12.2026), но так же зовут воинов-теней в мультсериале «Приключения Джеки Чана». Перед платным релизом проверь товарные знаки или смени имя.
- [ ] Аккаунт Steamworks: проверка личности, банка и налоговых данных, 15–30 дней.
- [ ] Взнос $100 за игру. Возвращается после $1000 скорректированной выручки.
- [ ] Не раньше чем через 21 день после взноса можно выпускать игру.
- [ ] Страница Coming Soon публична минимум 2 недели. На деле открывай её за месяцы: она собирает вишлисты.
- [ ] Проверка страницы обычно 3–5 рабочих дней, подавать минимум за 7 дней.
- [ ] Анкета о контенте: раздел об ИИ касается прежде всего контента в игре (арт, звук, тексты, перевод). Тексты этого прототипа написаны ИИ, код и рисованная им графика, музыка и звуки тоже. Опиши это честно, если они останутся.
- [ ] Вписать App ID и Depot ID в `steam/app_build.vdf`, загрузить сборку через steamcmd.
- [ ] Поставить аддон GodotSteam. `scripts/platform.gd` подхватит его сам, но с настоящим Steam это ещё не проверено.
- [ ] Завести достижения (72, список собран из `Chronicle.feats()` в версии 0.20): `BOSS_alpha`, `BOSS_stone`, `BOSS_khan`, `BOSS_aidahar`, `BOSS_albasty`, `BOSS_dev`, `BOSS_iron`, `BOSS_shadow`, `BOSS_kempir`, `FIRST_WIN`, `STORY_END`, `SUPER`, `FORGE`, `KILLS_1`, `KILLS_2`, `ELITES`, `BEAR`, `LAIR`, `PLACES`, `FREED`, `RUNES`, `LEVEL`, `LEAN`, `CURSED`, `SWORN`, `HARD`, `NIGHTMARE`, `LONG_NIGHT`, `HEROES`, `TASKS`, `DAILY`, `MASTER`, `ASCENT`, `SUMMIT`, `COMBO_FIREHOOK`, `COMBO_SPREAD`, `COMBO_FIRESTORM`, `COMBO_FIRERAIN`, `COMBO_DETONATE`, `COMBO_FIREDASH`, `COMBO_STEAM`, `COMBO_SHATTER`, `COMBO_CONDUCT`, `COMBO_ICESTORM`, `COMBO_HAIL`, `COMBO_ICEHOOK`, `COMBO_SHARDS`, `COMBO_ICEDASH`, `COMBO_THUNDER`, `COMBO_ROD`, `COMBO_RESOUND`, `COMBO_GUST`, `COMBO_VOLLEY`, `COMBO_STORMHUNT`, `COMBO_BORDER`, `COMBO_IMPACT`, `COMBO_HUNT`, `COMBO_POWDER`, `COMBO_FIREWOLF`, `COMBO_ICEWOLF`, `COMBO_HOWL`, `COMBO_PREY`, `COMBO_FIREWARD`, `COMBO_ICEWARD`, `COMBO_VOLTWARD`, `COMBO_FIRETRAP`, `COMBO_ICETRAP`, `COMBO_BAIT`, `COMBO_GLASS`, `COMBO_BURAN`, `COMBO_DRYSTORM`, `COMBO_QUICKSAND`.
- [Steam Direct](https://partner.steamgames.com/steamdirect), [взнос](https://partner.steamgames.com/doc/gettingstarted/appfee), [выпуск](https://partner.steamgames.com/doc/store/releasing), [анкета](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), [загрузка](https://partner.steamgames.com/doc/sdk/uploading)

## Чего не хватает для платной версии

- [ ] Свой художественный стиль, музыка, обложка и трейлер
- [x] 9 глав с боссами и финалом, орда, прокачка между забегами
- [ ] Больше врагов и способностей, улучшение самих способностей
- [ ] Обучение, управление с геймпада
- [ ] Проверка на Windows и на слабых компьютерах. Сборка готова, но на Windows её ещё никто не запускал
- [x] Лицензии Godot и его компонентов: «Настройки → Об игре» и `LICENSES.txt` в каждом архиве
