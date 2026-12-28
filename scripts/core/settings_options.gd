class_name SettingsOptions
extends RefCounted
## Dodatkowe ustawienia opisane danymi. Nowa opcja to jeden wpis w OPTIONS: wartosc domyslna,
## zakladka panelu, tytul, podpowiedz i rodzaj kontrolki. Settings bierze stad wartosc domyslna,
## SettingsPanel rysuje wiersz na koncu zakladki i przywraca go przyciskiem "Przywróć domyślne".
## Gdy opcja musi cos zmienic w grze od razu, jej klucz obsluguje apply() ponizej (albo kod gry
## czyta Settings.value(klucz) w chwili uzycia, wtedy nic wiecej nie trzeba).
##
## Rodzaje kontrolek ("type"):
##   "toggle"  wl./wyl.; opcjonalnie "on" i "off" z napisami,
##   "choice"  przyciski obok siebie; "options": [[wartosc, "Napis"], ...], opcjonalnie "font",
##   "list"    lista rozwijana; "names": ["Napis 0", "Napis 1", ...] (wartosc to numer pozycji),
##   "slider"  suwak; "min", "max", "step", "format": "percent" | "int" | "float" | "degrees".

## Zakladki jak SettingsPanel.Tab (tu jako liczby, zeby plik nie zalezal od panelu).
const GRAPHICS := 0
const AUDIO := 1
const CONTROLS := 2

## Nazwy szyn dzwieku dodawanych przy starcie (glosnosc z ustawienia o tej nazwie).
const BUS_SFX := "SFX"
const BUS_UI := "UI"
const BUS_MUSIC := "Music"
## Szyny, ktore cichna, gdy ktos mowi (Music): utwory i glosniki we wsi oraz tlo i silniki. Suwaki dalej dzialaja,
## bo dzwiek z nich idzie do szyny z suwakiem.
const BUS_TUNES := "Tunes"
const BUS_AMBIENT := "Ambient"
const DUCKED := { BUS_TUNES: BUS_MUSIC, BUS_AMBIENT: BUS_SFX }
const BUSES := { BUS_SFX: "sfx_volume", BUS_UI: "ui_volume", BUS_MUSIC: "music_volume" }

const OPTIONS: Array[Dictionary] = [
	{ "key": "language", "default": "auto", "tab": GRAPHICS, "type": "choice", "font": 14,
		"title": "Język / Language", "hint": "Auto: według języka systemu.",
		"options": [["auto", "Auto"], ["pl", "Polski"], ["en", "English"]] },
	{ "key": "shadows", "default": 0, "tab": GRAPHICS, "type": "list",
		"title": "Cienie", "hint": "Cień słońca. Domyślnie według jakości.",
		"names": ["Według jakości", "Wyłączone", "Niskie", "Średnie", "Wysokie"] },
	{ "key": "antialiasing", "default": -1, "tab": GRAPHICS, "type": "choice", "font": 14,
		"title": "Wygładzanie krawędzi", "hint": "2× i 4× to MSAA: ostrzej, ale wolniej.",
		"options": [[-1, "Auto"], [0, "Wył."], [1, "FXAA"], [2, "2×"], [3, "4×"]] },
	{ "key": "first_steps", "default": true, "tab": GRAPHICS, "type": "toggle",
		"title": "Pierwsze kroki", "hint": "Od nowej gry pokazuje, co robić na początku." },
	{ "key": "drunk_effects", "default": 1.0, "tab": GRAPHICS, "type": "slider", "min": 0.0, "max": 1.0, "step": 0.05, "format": "percent",
		"title": "Obraz po pijaku", "hint": "Falowanie, podwójne widzenie i kac. Zero je wyłącza." },
	{ "key": "show_fps", "default": false, "tab": GRAPHICS, "type": "toggle",
		"title": "Licznik klatek", "hint": "W prawym dolnym rogu ekranu." },
	{ "key": "music_volume", "default": 0.7, "tab": AUDIO, "type": "slider", "min": 0.0, "max": 1.0, "step": 0.01, "format": "percent",
		"title": "Muzyka", "hint": "Menu, radio pani Magdy i pościgi." },
	{ "key": "sfx_volume", "default": 1.0, "tab": AUDIO, "type": "slider", "min": 0.0, "max": 1.0, "step": 0.01, "format": "percent",
		"title": "Efekty", "hint": "Kroki, uderzenia i przedmioty." },
	{ "key": "ui_volume", "default": 1.0, "tab": AUDIO, "type": "slider", "min": 0.0, "max": 1.0, "step": 0.01, "format": "percent",
		"title": "Interfejs", "hint": "Kliknięcia przycisków i suwaków." },
]

## Cienie (numer pozycji listy): 0 wedlug jakosci, 1 wylaczone, 2..4 atlas i filtr.
const SHADOWS_OFF := 1
const SHADOW_LEVELS := {
	2: { "shadow_atlas": 2048, "shadow_filter": RenderingServer.SHADOW_QUALITY_HARD },
	3: { "shadow_atlas": 4096, "shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW },
	4: { "shadow_atlas": 8192, "shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_HIGH },
}
## Wygladzanie: MSAA i FXAA dla wartosci 0..3.
const AA_LEVELS := {
	0: { "msaa": Viewport.MSAA_DISABLED, "fxaa": false },
	1: { "msaa": Viewport.MSAA_DISABLED, "fxaa": true },
	2: { "msaa": Viewport.MSAA_2X, "fxaa": false },
	3: { "msaa": Viewport.MSAA_4X, "fxaa": false },
}
## Slonca, ktore rzucaja cien (swiat gry). Ustawienie "Cienie: Wył." je wylacza.
const SUN_GROUP := "shadow_sun"


static func has(key: String) -> bool:
	return not find(key).is_empty()


static func find(key: String) -> Dictionary:
	for option: Dictionary in OPTIONS:
		if option.key == key:
			return option
	return {}


static func default_of(key: String) -> Variant:
	return find(key).get("default")


static func for_tab(tab: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for option: Dictionary in OPTIONS:
		if int(option.tab) == tab:
			result.append(option)
	return result


## Poziom grafiki nadpisany przez osobne ustawienie (cienie, wygladzanie) albo null.
static func level_override(key: String, settings: Node) -> Variant:
	var shadows := int(settings.value("shadows"))
	if key in ["shadow_atlas", "shadow_filter"] and SHADOW_LEVELS.has(shadows):
		return SHADOW_LEVELS[shadows][key]
	var aa := int(settings.value("antialiasing"))
	if key in ["msaa", "fxaa"] and AA_LEVELS.has(aa):
		return AA_LEVELS[aa][key]
	return null


static func sun_shadows(settings: Node) -> bool:
	return int(settings.value("shadows")) != SHADOWS_OFF


## Szyny dzwieku pod Master i te, ktore cichna przy rozmowie. Tworzone raz, przy starcie gry.
static func ensure_buses() -> void:
	for bus_name: String in BUSES:
		_ensure_bus(bus_name, "Master")
	for bus_name: String in DUCKED:
		if _ensure_bus(bus_name, DUCKED[bus_name]):
			AudioServer.add_bus_effect(AudioServer.get_bus_index(bus_name), AudioEffectAmplify.new())
	# Kilka glosnych rzeczy naraz (traktor, klakson, gwizdek) nie moze trzeszczec.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limiter)


## Prawda, gdy szyny jeszcze nie bylo.
static func _ensure_bus(bus_name: String, send: String) -> bool:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return false
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, send)
	return true


## Scisza cala szyne z DUCKED, niezaleznie od suwaka.
static func duck(bus_name: String, level_db: float) -> void:
	(AudioServer.get_bus_effect(AudioServer.get_bus_index(bus_name), 0) as AudioEffectAmplify).volume_db = level_db


## Stosuje opcje z tego pliku. Pusty klucz oznacza wszystkie.
static func apply(key: String, settings: Node) -> void:
	for bus_name: String in BUSES:
		var setting: String = BUSES[bus_name]
		if key.is_empty() or key == setting:
			var index := AudioServer.get_bus_index(bus_name)
			if index >= 0:
				var volume := float(settings.value(setting))
				AudioServer.set_bus_mute(index, volume <= 0.001)
				AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))
	if key.is_empty() or key == "language":
		Lang.apply(String(settings.value("language")))
	if DisplayServer.get_name() == "headless" or not settings.is_inside_tree():
		return
	if key.is_empty() or key == "show_fps":
		FpsCounter.ensure(settings)
	if key == "shadows" or key == "antialiasing" or key == "graphics":
		for sun in settings.get_tree().get_nodes_in_group(SUN_GROUP):
			(sun as DirectionalLight3D).shadow_enabled = sun_shadows(settings)
