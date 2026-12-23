class_name Lang
extends RefCounted
## Jezyk gry. Teksty w kodzie sa po polsku i sluza jako klucze tlumaczen (msgid w plikach
## translations/en.po). Kontrolki i Label3D tlumacza swoj tekst same (auto_translate), ale tekst
## sklejany z liczbami trzeba przepuscic przez tr() PRZED formatowaniem: tr("Dzień %d z %d") % [a, b].
## Tekst wysylany przez siec wysylamy po polsku (klucz) i tlumaczymy dopiero u odbiorcy.
## Polskie formy liczby mnogiej (gracz / gracze / graczy) to osobne klucze, wiec kazda ma swoje
## angielskie tlumaczenie i wybor formy po polsku wystarcza.

## Wartosc ustawienia "language": "auto" (jezyk systemu), "pl" albo "en".
const AUTO := "auto"
const SUPPORTED := ["pl", "en"]


## Jezyk dla wartosci ustawienia: przy "auto" polski, gdy system jest po polsku, inaczej angielski.
## Test: --lang=pl|en wymusza jezyk bez zmiany ustawien.
static func locale_for(value: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			value = arg.trim_prefix("--lang=")
	if value in SUPPORTED:
		return value
	return "pl" if OS.get_locale_language() == "pl" else "en"


static func apply(value: String) -> void:
	TranslationServer.set_locale(locale_for(value))


## Polska forma liczby mnogiej (1 gracz, 2 gracze, 5 graczy), od razu przetlumaczona.
static func plural(count: int, one: String, few: String, many: String) -> String:
	var form := many
	if count == 1:
		form = one
	elif count % 10 in [2, 3, 4] and not count % 100 in [12, 13, 14]:
		form = few
	return TranslationServer.translate(form)
