class_name ProductArt
extends RefCounted
## Rysunki towaru do sklepu i na ekran gry. SVG powstaje w kodzie, bo wtedy kazdy rozmiar jest ostry,
## a piwa roznia sie tylko kolorem i znaczkiem. Marki i etykiety sa zmyslone.

## Piwo: kolor puszki i znaczek na etykiecie (srodek w 32,57).
const CANS := {
	&"harnol": ["#e8762b", '<path d="M19 68L29 46l6 11 4-6 7 17z" fill="#e8762b"/><path d="M29 46l4 8-4 3-4-3z" fill="#7a3510"/>'],
	&"zuber": ["#3f9a4c", '<path d="M18 50c0 9 5 11 9 11h10c4 0 9-2 9-11 3 12-3 17-8 17l-6 5-6-5c-5 0-11-5-8-17z" fill="#24642f"/>'],
	&"marka": ["#d0342c", '<path d="M19 66l-2-17 8 7 7-11 7 11 8-7-2 17z" fill="#d0342c"/><rect x="19" y="68" width="26" height="3" fill="#d0342c"/>'],
	&"tysiek": ["#e9b52a", '<path d="M20 47h24v7h-8v17h-8V54h-8z" fill="#6b4300"/>'],
	&"perelka": ["#2f74c0", '<circle cx="32" cy="58" r="10" fill="#2f74c0"/><circle cx="29" cy="55" r="3.4" fill="#fff"/>'],
}
const CAN := '<path d="M12 6h40l5 9v84l-5 8H12l-5-8V15z" fill="#aeb6bb"/><path d="M7 20h50v74H7z" fill="%s"/>' \
	+ '<ellipse cx="32" cy="58" rx="19" ry="21" fill="#fff"/>%s<path d="M12 20h6v74h-6z" fill="#fff" opacity=".35"/>' \
	+ '<path d="M50 20h7v74h-7z" fill="#000" opacity=".14"/><ellipse cx="32" cy="7" rx="20" ry="4" fill="#e6eaec"/><ellipse cx="32" cy="7" rx="7" ry="1.6" fill="#8d979c"/>'

## Reszta: [szerokosc, wysokosc, tresc].
const OTHERS := {
	&"cheap_wine": [50, 130, '<path d="M19 4h12v34c0 8 11 10 11 24v58c0 5-3 7-7 7H15c-4 0-7-2-7-7V62c0-14 11-16 11-24z" fill="#6b1f3a"/><path d="M18 3h14v15H18z" fill="#c9a24a"/><path d="M8 72h34v36H8z" fill="#f5ecd2"/><circle cx="21" cy="84" r="4" fill="#6b1f3a"/><circle cx="29" cy="84" r="4" fill="#6b1f3a"/><circle cx="25" cy="91" r="4" fill="#6b1f3a"/><path d="M13 99h24v3H13z" fill="#6b1f3a"/><path d="M12 62c0-6 3-9 6-12v68h-6z" fill="#fff" opacity=".18"/>'],
	&"vodka_small": [60, 104, '<path d="M22 14h16v12c0 5 14 7 14 18v50c0 5-3 7-7 7H15c-4 0-7-2-7-7V44c0-11 14-13 14-18z" fill="#d9e6ea" stroke="#8fa8b0" stroke-width="2"/><path d="M20 3h20v13H20z" fill="#c22b2b"/><path d="M12 52h36v34H12z" fill="#fff"/><path d="M12 52h36v7H12zM12 79h36v7H12z" fill="#c22b2b"/><circle cx="23" cy="69" r="4" fill="#8a5a34"/><circle cx="37" cy="69" r="4" fill="#8a5a34"/><circle cx="30" cy="68" r="7" fill="#8a5a34"/><ellipse cx="30" cy="71" rx="5" ry="4" fill="#e8c39a"/>'],
	&"flask": [56, 150, '<path d="M21 16h14v30c0 8 14 10 14 24v68c0 5-3 8-8 8H15c-5 0-8-3-8-8V70c0-14 14-16 14-24z" fill="#dcebf0" stroke="#8fa8b0" stroke-width="2"/><path d="M19 3h18v20H19z" fill="#e3121d"/><path d="M19 19h18v3H19z" fill="#a50d15"/><path d="M9 78h38v46H9z" fill="#fff"/><path d="M9 78h38v11H9z" fill="#e3121d"/><path d="M28 93l3 7 8 .6-6 5 2 7.600-7-4-7 4 2-7.600-6-5 8-.6z" fill="#e3121d"/><path d="M14 117h28v3H14z" fill="#111"/><path d="M12 72c0-6 3-9 6-12v78h-6z" fill="#fff" opacity=".6"/>'],
	&"roll": [120, 70, '<path d="M6 44C6 18 34 6 60 6s54 12 54 38c0 16-22 20-54 20S6 60 6 44z" fill="#d99a4e"/><path d="M8 48c4 12 26 16 52 16s48-4 52-16c-8 6-30 8-52 8S16 54 8 48z" fill="#a8652a"/><path d="M26 22c12 4 18 14 20 26M54 14c10 6 15 18 15 32M82 17c6 6 10 14 10 26" stroke="#f6dcae" stroke-width="6" fill="none" stroke-linecap="round"/>'],
	&"sausage": [130, 80, '<path d="M14 22c10 44 78 52 104 12" stroke="#8a3322" stroke-width="26" fill="none" stroke-linecap="round"/><path d="M14 21c10 43 78 51 104 11" stroke="#b34a32" stroke-width="20" fill="none" stroke-linecap="round"/><path d="M20 20c12 32 66 38 90 12" stroke="#e39a78" stroke-width="5" fill="none" stroke-linecap="round" opacity=".8"/><path d="M8 6l6 14M124 20l-4 12" stroke="#7a2f1e" stroke-width="4" stroke-linecap="round"/>'],
}

static var _cache := {}


## `id` to produkt z Catalog.PRODUCTS albo &"flask" (flaszka na wieczor).
static func has(id: StringName) -> bool:
	return CANS.has(id) or OTHERS.has(id)


static func texture(id: StringName, height: float) -> Texture2D:
	var key := [id, height]
	if not _cache.has(key):
		var shape: Array = [64, 112, CAN % CANS[id]] if CANS.has(id) else OTHERS[id]
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [shape[0], shape[1], shape[0], shape[1], shape[2]]
		_cache[key] = DPITexture.create_from_string(svg, height / shape[1])
	return _cache[key]


## Obrazek o zadanej wysokosci. Szerokie rzeczy (bulka, kielbasa) sa nizsze, zeby nie byly wieksze od butelki.
static func image(id: StringName, height: float) -> TextureRect:
	var rect := TextureRect.new()
	var wide := OTHERS.has(id) and int(OTHERS[id][0]) > int(OTHERS[id][1])
	rect.texture = texture(id, height * (0.62 if wide else 1.0))
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
