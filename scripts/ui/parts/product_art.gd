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
	&"sugar": [80, 110, '<path d="M10 14h60v90H10z" fill="#fff" stroke="#9fb4c4" stroke-width="2"/><path d="M10 14l8-10h44l8 10z" fill="#dfe8ee"/><path d="M10 36h60v34H10z" fill="#2f74c0"/><path d="M22 46h36v5H22zM28 56h24v4H28z" fill="#fff"/><path d="M32 82h8v8h-8zM42 86h7v7h-7zM26 90h6v6h-6z" fill="#dfe8ee" stroke="#9fb4c4"/>'],
	&"yeast": [100, 74, '<path d="M8 20l12-12h72l-12 12z" fill="#f2ead8"/><path d="M8 20h72v46H8z" fill="#e2cfa6"/><path d="M80 20l12-12v46l-12 12z" fill="#c9b07e"/><path d="M8 32h72v20H8z" fill="#d0342c"/><path d="M20 39h48v5H20z" fill="#fff"/>'],
	&"moonshine": [60, 130, '<path d="M23 14h14v26c0 7 13 10 13 22v56c0 5-3 8-8 8H18c-5 0-8-3-8-8V62c0-12 13-15 13-22z" fill="#cfe3dc" stroke="#7f9c93" stroke-width="2"/><path d="M22 4h16v14H22z" fill="#a8814f"/><path d="M14 74h32v30H14z" fill="#f5ecd2" transform="rotate(-4 30 89)"/><path d="M19 82l8 12M27 82l-8 12M31 82l8 12M39 82l-8 12" stroke="#7a3510" stroke-width="3"/><path d="M14 64c0-6 3-9 6-11v66h-6z" fill="#fff" opacity=".5"/>'],
	&"pickles": [70, 100, '<path d="M8 22h54v68c0 5-4 8-9 8H17c-5 0-9-3-9-8z" fill="#dbe6c0" stroke="#8a9a62" stroke-width="2"/><path d="M20 34c8-4 12 2 12 20s-4 34-10 34-10-10-10-26 2-24 8-28z" fill="#6f8f3a"/><path d="M44 32c8-2 14 8 14 26s-6 30-12 30-10-12-10-28 2-26 8-28z" fill="#7fa045"/><path d="M10 6h50v16H10z" fill="#b3282d"/><path d="M14 50h42v22H14z" fill="#f5ecd2"/><path d="M20 58h30M20 65h22" stroke="#3d6b3a" stroke-width="3"/>'],
	&"mushroom_brown": [80, 80, '<path d="M32 36h16l4 34c0 6-24 6-24 0z" fill="#ece7da"/><path d="M4 38C6 14 24 6 40 6s34 8 36 32c-10 6-62 6-72 0z" fill="#7a4a2a"/><path d="M16 26c4-8 10-12 18-13" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round" opacity=".45"/><path d="M4 38c10 6 62 6 72 0-2 8-70 8-72 0z" fill="#5a3318"/>'],
	&"mushroom_orange": [80, 80, '<path d="M32 36h16l4 34c0 6-24 6-24 0z" fill="#ece7da"/><path d="M4 38C6 14 24 6 40 6s34 8 36 32c-10 6-62 6-72 0z" fill="#d9762b"/><path d="M16 26c4-8 10-12 18-13" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round" opacity=".45"/><path d="M4 38c10 6 62 6 72 0-2 8-70 8-72 0z" fill="#a8551a"/>'],
	&"mushroom_grey": [80, 80, '<path d="M32 36h16l4 34c0 6-24 6-24 0z" fill="#ece7da"/><path d="M4 38C6 14 24 6 40 6s34 8 36 32c-10 6-62 6-72 0z" fill="#9a968c"/><path d="M16 26c4-8 10-12 18-13" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round" opacity=".45"/><path d="M4 38c10 6 62 6 72 0-2 8-70 8-72 0z" fill="#74716a"/>'],
	&"carp": [120, 76, '<path d="M88 34l28-22-6 28 6 26-28-20z" fill="#a8702a"/><path d="M4 38C16 2 70 2 94 38 70 74 16 74 4 38z" fill="#d9a13c"/><path d="M10 42c20 16 56 16 78 0-22 26-60 26-78 0z" fill="#f2e6c8"/><circle cx="20" cy="34" r="5" fill="#fff"/><circle cx="19" cy="34" r="2.5" fill="#222"/><path d="M32 26c6 8 6 16 0 24M48 24c5 8 5 18 0 26M62 26c5 8 5 16 0 22" stroke="#a8702a" stroke-width="3" fill="none"/>'],
	&"pike": [120, 76, '<path d="M88 34l28-22-6 28 6 26-28-20z" fill="#4d6630"/><path d="M4 38C16 12 70 12 94 38 70 64 16 64 4 38z" fill="#7f9a4a"/><path d="M10 42c20 16 56 16 78 0-22 26-60 26-78 0z" fill="#f2e6c8"/><circle cx="20" cy="34" r="5" fill="#fff"/><circle cx="19" cy="34" r="2.5" fill="#222"/><path d="M32 26c6 8 6 16 0 24M48 24c5 8 5 18 0 26M62 26c5 8 5 16 0 22" stroke="#4d6630" stroke-width="3" fill="none"/>'],
	&"refund": [100, 100, '<circle cx="50" cy="50" r="46" fill="#8a6516"/><circle cx="50" cy="50" r="42" fill="#f0c64a"/><circle cx="50" cy="50" r="33" fill="none" stroke="#c9973a" stroke-width="4"/><path d="M34 60V42h24v-9l16 15-16 15v-9H44v6z" fill="#8a6516"/>'],
	&"cash": [136, 82, '<path d="M14 4h118v62H14z" fill="#2f7a46"/><path d="M4 14h118v64H4z" fill="#5fae6d" stroke="#24642f" stroke-width="3"/><path d="M12 22h102v48H12z" fill="none" stroke="#dff0d8" stroke-width="3"/><circle cx="63" cy="46" r="17" fill="#dff0d8"/><path d="M55 37h16v5L62 51h9v5H54v-5l9-9h-8z" fill="#24642f"/><circle cx="24" cy="46" r="5" fill="#dff0d8"/><circle cx="102" cy="46" r="5" fill="#dff0d8"/>'],
	&"hotdog": [130, 84, '<path d="M10 46c0-18 18-26 55-26s55 8 55 26-18 32-55 32-55-14-55-32z" fill="#d99a4e"/><path d="M4 40c6-20 30-28 61-28s55 8 61 28c2 10-12 14-20 14H24C16 54 2 50 4 40z" fill="#b34a32"/><path d="M12 36c8-14 30-18 53-18" stroke="#e39a78" stroke-width="5" fill="none" stroke-linecap="round" opacity=".8"/><path d="M14 44l12-14 12 14 12-14 12 14 12-14 12 14 12-14 14 14" stroke="#ffd900" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M10 52c14 8 32 10 55 10s41-2 55-10c-2 18-20 26-55 26S12 70 10 52z" fill="#e8b06a"/>'],
	&"mug": [92, 104, '<path d="M66 34h12c6 0 10 4 10 10v28c0 6-4 10-10 10H66v-9h8c3 0 5-2 5-5V48c0-3-2-5-5-5h-8z" fill="#b9cdd6"/><path d="M10 24h58v68c0 5-3 8-8 8H18c-5 0-8-3-8-8z" fill="#f0a81e" stroke="#b9cdd6" stroke-width="4"/><path d="M22 40v48M39 40v48M56 40v48" stroke="#ffd36a" stroke-width="6" stroke-linecap="round"/><path d="M6 26C4 14 14 8 22 11 28 2 44 2 49 10c10-4 22 3 21 16-2 8-12 8-15 4-4 8-14 6-16 1-5 6-14 5-16 0-5 4-16 4-17-5z" fill="#fff" stroke="#dfe8ee" stroke-width="2"/>'],
	&"hat": [130, 88, '<ellipse cx="65" cy="66" rx="62" ry="18" fill="#3b3b3f"/><path d="M26 62l8-46c2-8 60-8 62 0l8 46c-6 12-72 12-78 0z" fill="#55565a" transform="rotate(180 65 40)"/><ellipse cx="65" cy="20" rx="39" ry="10" fill="#222"/><path d="M31 48c10 8 58 8 68 0l2 10c-10 9-62 9-72 0z" fill="#b3282d"/><circle cx="52" cy="18" r="9" fill="#f0c64a" stroke="#8a6516" stroke-width="2"/><circle cx="74" cy="20" r="9" fill="#dfe3e6" stroke="#767676" stroke-width="2"/><circle cx="64" cy="13" r="9" fill="#f0c64a" stroke="#8a6516" stroke-width="2"/><path d="M92 2v18M92 2l10 4v6l-10-4" stroke="#e3121d" stroke-width="3" fill="#e3121d"/><ellipse cx="88" cy="21" rx="5" ry="4" fill="#e3121d"/>'],
	&"radiator": [104, 92, '<path d="M8 12h12v66H8zM27 12h12v66H27zM46 12h12v66H46zM65 12h12v66H65zM84 12h12v66H84z" fill="#ece7da" stroke="#8d979c" stroke-width="3"/><path d="M4 20h96v9H4zM4 62h96v9H4z" fill="#c9c2ae"/><path d="M10 78h8v10h-8zM86 78h8v10h-8z" fill="#8d979c"/><path d="M48 40c4 4 6 12 2 20M88 32c3 6 2 12 0 18" stroke="#a8552b" stroke-width="4" fill="none" stroke-linecap="round"/>'],
	&"roll": [120, 70, '<path d="M6 44C6 18 34 6 60 6s54 12 54 38c0 16-22 20-54 20S6 60 6 44z" fill="#d99a4e"/><path d="M8 48c4 12 26 16 52 16s48-4 52-16c-8 6-30 8-52 8S16 54 8 48z" fill="#a8652a"/><path d="M26 22c12 4 18 14 20 26M54 14c10 6 15 18 15 32M82 17c6 6 10 14 10 26" stroke="#f6dcae" stroke-width="6" fill="none" stroke-linecap="round"/>'],
	&"sausage": [130, 80, '<path d="M14 22c10 44 78 52 104 12" stroke="#8a3322" stroke-width="26" fill="none" stroke-linecap="round"/><path d="M14 21c10 43 78 51 104 11" stroke="#b34a32" stroke-width="20" fill="none" stroke-linecap="round"/><path d="M20 20c12 32 66 38 90 12" stroke="#e39a78" stroke-width="5" fill="none" stroke-linecap="round" opacity=".8"/><path d="M8 6l6 14M124 20l-4 12" stroke="#7a2f1e" stroke-width="4" stroke-linecap="round"/>'],
}

static var _cache := {}


## `id` to produkt z Catalog.PRODUCTS, &"flask" (flaszka na wieczor) albo znaczek ze zdrapki.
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
