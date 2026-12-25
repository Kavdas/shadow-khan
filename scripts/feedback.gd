class_name Feedback
## Отзыв игрока: строка о забеге и ссылка на страницу, где её можно оставить. Сама игра ничего никуда не отправляет.

const PAGE := "https://kavdas.itch.io/shadow-khan"
## Где игра живёт сама по себе. Чужие порталы вроде CrazyGames ссылки наружу запрещают, там кнопки нет.
const HOMES: Array[String] = ["itch.io", "itch.zone", "github.io", "localhost", "127.0.0.1"]

static func home(host: String) -> bool:
	return HOMES.any(func(own: String) -> bool: return host == own or host.ends_with("." + own))

static func allowed() -> bool:
	if not OS.has_feature("web"):
		return true
	var host: Variant = JavaScriptBridge.eval("location.hostname", true)
	return host is String and home(host)

## Одна строка: версия, что за забег, кем играл, чем кончилось. Имени и других данных об игроке в ней нет.
static func line(m: Node, won: bool) -> String:
	var w: World = m.world
	var where: String = TranslationServer.translate("CH_%d" % w.chapter) if w.chapter >= 0 else ""
	if m.climb > 0:
		where = tr_("CLIMBED") % [m.climb, w.ascent.tier + 1, Data.TIERS]
	elif not m.trial.is_empty():
		where = tr_("DAILY")
	elif m.forever:
		where = tr_("FOREVER")
	elif m.practice:
		where = tr_("PRACTICE")
	var end := tr_("FB_WON")
	if not won:
		var who := ("BOSS_" if w.slayer in Data.BOSSES else "E_") + w.slayer
		end = tr_("SLAIN") % tr_(who).capitalize() if Loc.TEXT.has(who) else tr_("LOSE")
	var parts: Array[String] = [
		"v" + str(ProjectSettings.get_setting("application/config/version")),
		where + ", " + tr_("DIFF_" + w.rated).to_lower(),
		tr_("H_" + m.trial.get("hero", Save.hero)),
		tr_("FB_RUN") % [Hud.clock(w.t), w.level, w.kills],
		end,
		tr_("FB_COUNT") % Chronicle.count("run"),
	]
	return " | ".join(parts)

static func tr_(key: String) -> String:
	return TranslationServer.translate(key)

## На itch.io игре внутри страницы закрыт обычный доступ к буферу обмена, поэтому в браузере копируем через поле ввода.
static func copy(s: String) -> bool:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(s)
		return true
	# Логическое значение из браузера приходит числом, поэтому отвечаем словом.
	return str(JavaScriptBridge.eval("""(() => {
		const box = document.createElement('textarea');
		box.value = %s;
		box.style.position = 'fixed';
		box.style.opacity = '0';
		document.body.appendChild(box);
		const was = document.activeElement;
		box.select();
		let done = false;
		try { done = document.execCommand('copy'); } catch (e) {}
		box.remove();
		if (was) was.focus();
		return done ? "yes" : "no";
	})()""" % JSON.stringify(s), true)) == "yes"
