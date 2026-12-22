# Страница на itch.io

## Пошагово

1. Зарегистрируйся на [itch.io](https://itch.io/register), отметь, что хочешь публиковать игры.
2. Открой [создание проекта](https://itch.io/game/new) и заполни поля:

| Поле | Значение |
|---|---|
| Title | `Shadow Khan` |
| Project URL | `shadow-khan` |
| Short description | `Hook enemies through fire, chain ability combos and face the Khan. A pixel action roguelite.` |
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
| Tags | `roguelite`, `pixel-art`, `top-down`, `boss-battle`, `singleplayer`, `fantasy`, `2d` (бери варианты, которые подсказывает сайт) |
| AI disclosure | Yes. Отметить графику, музыку и звук, текст и код |
| Cover image | `itch/cover_en.png` |
| Screenshots | `itch/gameplay.gif` первым, затем `en_2_fire.png`, `en_5_khan.png`, `en_4_rewards.png`, `en_6_foes.png`, `en_3_storm.png`, `en_1_menu.png` |
| Community | Comments: здесь игроки оставят отзывы |
| Visibility | сначала Draft |

3. Нажми Save & view page и сыграй забег прямо на странице: звук, полный экран, сохранение рекорда после обновления вкладки.
4. Дай ссылку 5–10 знакомым. Черновик виден только тебе, поэтому для них выбери Restricted с паролем или сразу Public.
5. Когда всё в порядке, переключи на Public.

## Оформление страницы

Страница: https://kavdas.itch.io/shadow-khan. Кнопка Edit theme вверху страницы:

- BG `#120c1c`, BG 2 `#221a33`, Text `#f5ecd8`, Link и Headers `#f2c14e`, Buttons `#a32a35`
- Background: `itch/page_bg.png` (повтор), Embed BG: `itch/embed_bg.png`

Картинки собирает `python3 tools/make_itch_theme.py`.

## Описание на английском

Вставь в поле Description:

> **Your hook drags an enemy through a wall of fire. He burns. You throw him into his friends. Now they all burn.**
>
> Shadow Khan is a short action roguelite about combining abilities. Survive six waves on a night steppe, build your own set of four abilities and break the shroud of the Khan himself.
>
> - 12 abilities that change each other: fire storms, burning arrow rain, ice explosions
> - 21 rewards of three rarities
> - Wolves that circle, imps full of gunpowder, shield bearers and healing shamans
> - A boss you can only hurt properly after a combo
> - Mouse or WASD controls, every ability key can be changed
> - English and Russian
>
> **Controls**
> Right mouse button: run. Left mouse button: aimed shot. Q W E R: abilities. Prefer WASD? Switch it in Settings.
>
> **This is an early prototype.** Desktop browser with a mouse recommended.
>
> **I would love to hear from you in the comments:**
> 1. Which wave did you reach?
> 2. Which ability was your favourite, and which one did you never pick?
> 3. Did you want to start another run? Why, or why not?
>
> **About AI:** the prototype's code, graphics, music, sounds and texts were made with the help of generative AI. I direct the design, playtest it and decide what changes.

## Описание на русском

Можно добавить ниже английского:

> **Крюк тащит врага сквозь огненную стену. Он горит. Ты швыряешь его в толпу. Теперь горят все.**
>
> «Хан Теней» это короткий экшен-roguelite о сочетании способностей. Переживи шесть волн в ночной степи, собери свой набор из четырёх способностей и сорви покров тьмы с самого хана.
>
> - 12 способностей, которые меняют друг друга
> - 21 награда трёх редкостей
> - Волки, шайтаны с порохом, щитоносцы и шаманы
> - Босс, которого не победить без комбо
> - Управление мышью или WASD, клавиши способностей можно менять
>
> **Напиши в комментариях:** до какой волны дошёл, какая способность любимая, а какую ни разу не взял, и захотелось ли сыграть ещё раз.
>
> **Об ИИ:** код, графика, музыка, звуки и тексты прототипа сделаны с помощью генеративного ИИ. Идеи, проверка в игре и решения мои.

## Сообщение знакомым

> Привет! Делаю игру, это ранний прототип: экшен на 5–10 минут, играется прямо в браузере. Сыграй, пожалуйста, и скажи честно: где стало скучно или непонятно? Хвалить не обязательно. Ссылка: …

## На что смотреть

- Начал ли человек второй забег сам. Это важнее любых похвал.
- На какой волне бросают. Если на первой, непонятно управление; если на 3–4, слишком сложно.
- Какие способности не берут никогда.

## Правила itch.io, которые нас касаются

- Использование генеративного ИИ нужно честно указать в разделе AI Disclosure и в описании.
- Сайт просит не публиковать игры, сделанные ИИ почти без участия человека. Поэтому доделывай игру по отзывам и своими решениями, и не выкладывай почти одинаковые копии.
- [Правила качества](https://itch.io/docs/creators/quality-guidelines), [HTML5](https://itch.io/docs/creators/html5)
