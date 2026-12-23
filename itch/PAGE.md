# Страница на itch.io

## Пошагово

1. Зарегистрируйся на [itch.io](https://itch.io/register), отметь, что хочешь публиковать игры.
2. Открой [создание проекта](https://itch.io/game/new) и заполни поля:

| Поле | Значение |
|---|---|
| Title | `Shadow Khan` |
| Project URL | `shadow-khan` |
| Short description | `Survive the shadow horde, hook enemies through fire and chain ability combos. A pixel horde survival roguelite.` |
| Classification | Games |
| Kind of project | HTML |
| Release status | Prototype |
| Pricing | No payments. Пожертвования можно включить позже |
| Uploads | `build/shadow-khan-web.zip`, поставить галочку «This file will be played in the browser» |
| Embed options | Embed in page, размер 1280 × 720 |
| Click to play | оставить включённым: браузеру нужен клик, чтобы заработал звук |
| Fullscreen button | включить |
| Mobile friendly | не включать: на телефоне играть нельзя |
| Genre | Action |
| Tags | `roguelite`, `survivor-like`, `pixel-art`, `top-down`, `boss-battle`, `singleplayer`, `fantasy`, `2d` (бери варианты, которые подсказывает сайт) |
| AI disclosure | Yes. Отметить графику, музыку и звук, текст и код |
| Cover image | `itch/cover_en.png` |
| Screenshots | `itch/gameplay.gif` первым, затем `en_12_super.png`, `en_19_kempir.png`, `en_10_heroes.png`, `en_14_aidahar.png`, `en_20_story.png`, `en_13_storm.png`, `en_16_dev.png`, `en_8_chapters.png`, `en_6_foes.png`, `en_11_chest.png`. Загружать по 5–6 штук: порядок после загрузки перемешивается, его нужно выставить стрелками |
| Community | Comments: здесь игроки оставят отзывы |
| Visibility | сначала Draft |

3. Нажми Save & view page и сыграй забег прямо на странице: звук, полный экран, сохранение рекорда после обновления вкладки.
4. Дай ссылку 5–10 знакомым. Черновик виден только тебе, поэтому для них выбери Restricted с паролем или сразу Public.
5. Когда всё в порядке, переключи на Public.

## История для описания

> One day the sun did not rise. Night covered the steppe, and a horde of shadows came with it, led by a horned Khan. The last warriors and shamans light their fires and go out to meet him. But there is a man beneath the Khan's crown, and the real enemy waits deeper, under the earth.
>
> The whole story is here, nine chapters, with short scenes between them. Four difficulty levels: Easy for a first run, Normal, Hard with extra gold, and Nightmare for those who finish the story.

## Оформление страницы

Страница: https://kavdas.itch.io/shadow-khan. Кнопка Edit theme вверху страницы:

- BG `#120c1c`, BG 2 `#221a33`, Text `#f5ecd8`, Link и Headers `#f2c14e`, Buttons `#a32a35`
- Background: `itch/page_bg.png` (повтор), Embed BG: `itch/embed_bg.png`

Картинки собирает `python3 tools/make_itch_theme.py`.

## Описание на английском

Вставь в поле Description:

> **Your hook drags an enemy through a wall of fire. He burns. You throw him into his friends. Now they all burn.**
>
> Shadow Khan is a horde survival roguelite where you actively cast your abilities and combine them. Hold out through the night, gather gold, level up and break the shroud of the boss waiting at the end.
>
> - 9 chapters, each with its own land, horde and boss: from a giant wolf to a seven-headed witch
> - 6 heroes, each with a unique weapon and abilities, unlocked with the gold you bring back
> - 12 abilities that change each other: fire storms, burning arrow rain, ice explosions. Upgrade one to level 5 and it becomes a super ability
> - 12 items from chests: find both halves of a pair and they merge into a legendary one
> - 22 rewards of three rarities and 7 permanent upgrades in your yurt
> - Endless night mode with a best time to beat
> - Mouse, WASD or arrow keys. On arrows the abilities aim themselves, so you can play with no mouse at all
> - English and Russian
>
> **Controls**
> Right mouse button or arrows: run. Left mouse button: aimed shot. Q W E R: abilities. Prefer WASD? Switch it in Settings.
>
> **This is an early prototype.** Desktop browser with a keyboard recommended.
>
> **I would love to hear from you in the comments:**
> 1. Which chapter did you reach, and what killed you?
> 2. Which ability was your favourite, and which one did you never pick?
> 3. Did you want to start another run? Why, or why not?
>
> **About AI:** the prototype's code, graphics, music, sounds and texts were made with the help of generative AI. I direct the design, playtest it and decide what changes.

## Описание на русском

Можно добавить ниже английского:

> **Крюк тащит врага сквозь огненную стену. Он горит. Ты швыряешь его в толпу. Теперь горят все.**
>
> «Хан Теней» это выживание в орде, где способности применяешь ты сам и складываешь их в комбо. Продержись ночь, собирай золото, расти в уровне и сорви покров с босса.
>
> - 9 глав со своей землёй, ордой и боссом: от огромного волка до семиголовой Жалмауыз Кемпир
> - 6 персонажей, у каждого своё оружие и свои способности, открываются за золото
> - 12 способностей, которые меняют друг друга. На 5 уровне способность становится супер-версией
> - 12 предметов из сундуков: две половины пары соединяются в легендарный предмет
> - 22 награды трёх редкостей и 7 постоянных улучшений в юрте
> - Режим «Бесконечная ночь» с рекордом по времени
> - Мышь, WASD или стрелки: на стрелках способности целятся сами, мышь не нужна
>
> **Напиши в комментариях:** до какой главы дошёл, какая способность любимая, а какую ни разу не взял, и захотелось ли сыграть ещё раз.
>
> **Об ИИ:** код, графика, музыка, звуки и тексты прототипа сделаны с помощью генеративного ИИ. Идеи, проверка в игре и решения мои.

## Сообщение знакомым

> Привет! Делаю игру, это ранний прототип: экшен на 5–10 минут, играется прямо в браузере. Сыграй, пожалуйста, и скажи честно: где стало скучно или непонятно? Хвалить не обязательно. Ссылка: …

## На что смотреть

- Начал ли человек второй забег сам. Это важнее любых похвал.
- На какой минуте бросают. Если на первой, непонятно управление; если в конце главы, слишком сложно.
- Какие способности не берут никогда.

## Правила itch.io, которые нас касаются

- Использование генеративного ИИ нужно честно указать в разделе AI Disclosure и в описании.
- Сайт просит не публиковать игры, сделанные ИИ почти без участия человека. Поэтому доделывай игру по отзывам и своими решениями, и не выкладывай почти одинаковые копии.
- [Правила качества](https://itch.io/docs/creators/quality-guidelines), [HTML5](https://itch.io/docs/creators/html5)
