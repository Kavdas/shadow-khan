# Страница на itch.io

## Пошагово

1. Зарегистрируйся на [itch.io](https://itch.io/register), отметь, что хочешь публиковать игры.
2. Открой [создание проекта](https://itch.io/game/new) и заполни поля:

| Поле | Значение |
|---|---|
| Title | `Shadow Khan` |
| Project URL | `shadow-khan` |
| Short description | `Hook enemies through your own wall of fire. A horde survival roguelite set in a night of Kazakh legends.` |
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
| Screenshots | `itch/gameplay.gif` первым, затем `en_21_spirits.png`, `en_12_super.png`, `en_19_kempir.png`, `en_22_fork.png`, `en_10_heroes.png`, `en_23_lair.png`, `en_13_storm.png`, `en_14_aidahar.png`, `en_24_ascent.png`, `en_25_chronicle.png`, `en_8_chapters.png`. Загружать по 5–6 штук: порядок после загрузки перемешивается, его нужно выставить стрелками |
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
> Shadow Khan is a horde survival roguelite where you cast every ability yourself and combine them, in a night out of Kazakh legends: Albasty, the serpent Aidahar and seven-headed Zhalmauyz Kempir are waiting. Hold out through the night, gather gold, level up and break the shroud of the boss waiting at the end.
>
> - 9 chapters, each with its own land, horde and boss: from a giant wolf to a seven-headed witch
> - 8 heroes, each with a unique weapon and abilities, unlocked with the gold you bring back
> - 16 abilities that change each other: fire storms, burning arrow rain, ice explosions. Raise one to level 4, find its item, and it becomes a super ability
> - 22 items from chests: find both halves of a pair and they merge into a legendary one
> - 22 rewards of three rarities and 7 permanent upgrades in your yurt
> - Every night is different: runes, shrines, a black trader, cursed barrows, captives and beast lairs
> - Oaths: make the night harder for more gold
> - A daily trial, hero mastery with new looks, and a chronicle of 72 feats
> - The Ascent: a mountain of 12 short tiers with a choice of road after each, and ten stages of difficulty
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
> «Хан Теней» это выживание в орде, где каждую способность применяешь ты сам и складываешь их в комбо. Вокруг ночь казахских легенд: Албасты, змей Айдахар и семиголовая Жалмауыз Кемпир. Продержись ночь, собирай золото, расти в уровне и сорви покров с босса.
>
> - 9 глав со своей землёй, ордой и боссом: от огромного волка до семиголовой Жалмауыз Кемпир
> - 8 персонажей, у каждого своё оружие и свои способности, открываются за золото
> - 16 способностей, которые меняют друг друга. Доведи способность до 4 уровня, найди её предмет, и она станет супер-версией
> - 22 предмета из сундуков: две половины пары соединяются в легендарный предмет
> - 22 награды трёх редкостей и 7 постоянных улучшений в юрте
> - Каждая ночь другая: руны, святилища, чёрный торговец, проклятые курганы, пленные воины и логова зверей
> - Клятвы: сделай ночь труднее и получи больше золота
> - Испытание дня, мастерство героев с новыми обликами и летопись из 72 подвигов
> - Режим «Бесконечная ночь» с рекордом по времени
> - Мышь, WASD или стрелки: на стрелках способности целятся сами, мышь не нужна
>
> **Напиши в комментариях:** до какой главы дошёл, какая способность любимая, а какую ни разу не взял, и захотелось ли сыграть ещё раз.
>
> **Об ИИ:** код, графика, музыка, звуки и тексты прототипа сделаны с помощью генеративного ИИ. Идеи, проверка в игре и решения мои.

## Записи в блоге

**0.20 The bosses learned**

> Bosses used to stand still while you chained stuns on them. Not anymore.
>
> - A boss shakes off repeated stuns, so save yours for the right moment
> - Run in a straight line for too long and the boss strikes where you are going to be. Change direction
> - Items follow two simple rules now. Any ability grows freely to level 4, and its own item opens the super version. Two halves of a pair make a legendary item
> - Feats give more than gold: new looks for the heroes and four trophies for your chests
> - Crowded fights take about half as much work in the browser
> - A Feedback button after each run. It copies a line about your night, so you only have to add what you think
>
> Which boss caught you first?

**0.19 The rider queen**

> A hero who never stands still.
>
> - Tomiris fights from horseback: the faster the horse, the harder the lance. At full gallop its hooves throw small foes off the road
> - Jaw trap: stuns whoever steps on it and everyone near. Throw an enemy into it for double damage
> - Sandstorm: swirls around you, slows the horde and swallows its arrows. Carry it into fire and the sand turns to glass
> - Seven new combos, two new items and a legendary one
> - Shadow riders charge across the field in a straight line. Step aside, or leave a trap in their way
> - Banner bearers drive on everyone around them. Take them down first
>
> What was your best gallop?

**0.18 The kobyz player**

> A new hero, and new ways to fight.
>
> - Kobyzshy plays a bowed kobyz: the sound flies through enemies and every fourth note raises a spirit that fights for you
> - Call of the wolves: two spirit wolves hunt beside you. Run them through fire and they carry it to the enemy
> - Ancestors' shield: soaks up blows, then bursts. It can take in fire, ice and lightning too
> - Seven new combos, four new items and two legendary ones
> - The magpie steals your gold off the ground. Bring her down to get it back
> - Zheztyrnak, the copper-clawed woman of Kazakh tales, leaps at you and gets her claws stuck
> - Lairs now hide a bear, a boar, a great eagle or a one-eyed giant
>
> Which lair beast got you?

**0.17 The Ascent**

> A new mode for those who have cleared chapter three: a mountain of 12 short tiers, about 15 minutes a run.
>
> - Every tier has its own task: hold out, hunt a leader, guard a fire, gather seals under falling rocks, outrun a wall of shades
> - After each tier, pick one of two roads. You see the task, the reward and the danger. The dangerous road pays double
> - A halt gives you one thing only: rest, a trader or an upgrade
> - Two bosses at once wait at the summit
> - Ten stages, each one adds a new complication
> - Boss duels moved to a bigger arena in the middle of the land, and the camera now follows you and the boss
>
> Which stage stopped you?

**0.16 Every hit lands**

> This update is about how the fight feels.
>
> - Rocks, trees and ruins on all nine lands. Walk around them, or throw an enemy into one
> - Weather: snow over the barrows, sparks in the copper mountains, fog on the dead lake
> - Heroes and foes wind up and strike, enemies fall apart into pixels, and bosses get a proper entrance and a proper end
> - A sound for every weapon, a voice for every boss, and a new theme for the third act
> - Danger zones are always drawn on top, damage numbers add up instead of covering the crowd
> - New settings: damage numbers, flash brightness, large battle text
>
> Which boss sounds the scariest?

**0.15 Reasons to come back**

> The steppe now remembers what you did.
>
> - Chronicle: 55 feats with one-time rewards, every foe with a tip on how to beat it, and all 24 combos. The ones you have not found show which abilities they need
> - Three tasks at any time, no timers
> - Daily trial: one hero, kit and three oaths for everyone, new every day
> - Hero mastery: ten ranks that open two new looks and other starting abilities, never raw power
> - After each run you can see what dealt your damage and who got you
>
> Which combo was the last one you were missing?

**0.14 The night is never the same**

> The map used to be empty. Now there is a reason to leave your safe corner.
>
> - A rune lights up every 90 seconds: double damage, speed, shade, no cooldowns or gold. You have 25 seconds to reach it
> - Two or three places appear each night: a shrine to hold, a black trader, a cursed barrow with a gift and a price, a caged warrior, a beast's lair and a campfire
> - The order of ambushes and chieftains changes from run to run
> - After chapter 3 you can swear up to three oaths: a harder night for more gold
>
> Which place did you walk to first, and which one did you avoid?

## Сообщение знакомым

Для тех, кто играет в Доту:

> Привет! Делаю игру: выживание в орде, как Vampire Survivors, только крюк, стену огня и остальные способности жмёшь сам. Играется в браузере на компьютере, забег 5–10 минут. Сыграй при мне или с демонстрацией экрана, я буду молчать. Хвалить не надо, интересно, где тебе станет скучно или непонятно. https://kavdas.itch.io/shadow-khan

Если посмотреть вместе не выйдет:

> Привет! Делаю игру, забег на 5–10 минут прямо в браузере, нужен компьютер. Сыграй, пожалуйста, а после забега нажми «Отзыв», скопируй строку и пришли её мне. И одной фразой: где захотелось закрыть? https://kavdas.itch.io/shadow-khan

## На что смотреть

Нужно 10 человек, лучше не близкие друзья. Во время игры молчи и ничего не подсказывай, даже если человек застрял: это и есть находка. По каждому запиши без имени:

| Что | Как понять |
|---|---|
| Сколько секунд до первого движения | дольше 20 секунд: управление непонятно |
| Протащил ли врага крюком сквозь огонь | главная идея игры дошла или нет |
| Где погиб и что сказал | строка из «Отзыва» и его слова как есть |
| Нажал ли «Новый забег» сам | цель: хотя бы 4 из 10 |
| О чём спросил | то, чего не объяснила игра |

После игры задай один вопрос: «Кому из друзей ты бы это скинул и что бы написал?» Его слова пригодятся для рекламы.

- Начал ли человек второй забег сам. Это важнее любых похвал.
- На какой минуте бросают. Если на первой, непонятно управление; если в конце главы, слишком сложно.
- Какие способности не берут никогда.

## Правила itch.io, которые нас касаются

- Использование генеративного ИИ нужно честно указать в разделе AI Disclosure и в описании.
- Сайт просит не публиковать игры, сделанные ИИ почти без участия человека. Поэтому доделывай игру по отзывам и своими решениями, и не выкладывай почти одинаковые копии.
- [Правила качества](https://itch.io/docs/creators/quality-guidelines), [HTML5](https://itch.io/docs/creators/html5)
