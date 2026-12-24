class_name Transition
extends CanvasLayer
## Przejscie miedzy menu a wsia: trzy kartki gazetki zasuwaja ekran, a pod nimi buduje sie swiat.
## Swiat powstaje w jednej klatce, wiec ekran musi byc zasloniety, zanim to sie zacznie (Net.game_starting).

## Ekran wlasnie zaczyna sie odslaniac (albo nie byl zasloniety).
signal opening

const COVER_SECONDS := 0.42
const REVEAL_SECONDS := 0.5
## Tyle najkrocej widac rade, zeby dalo sie ja przeczytac.
const READ_SECONDS := 1.6
## Gospodarz oglosil start, ale gra nie ruszyla (ktos wyszedl z lobby).
const GIVE_UP_SECONDS := 4.0
const TIPS: Array[String] = [
	"Puszka za stodołą to też puszka.",
	"Dzielnicowy nie widzi tego, kto kuca w krzakach.",
	"Kto oddaje kumplowi pół flaszki, ten rano ma z kim iść po puszki.",
	"Burek nie gryzie. Burek sprawdza.",
	"Mietek też zbiera. Bądź szybszy.",
	"Umowa z księdzem to też umowa.",
	"Sprint po trzech piwach to nie jest sprint.",
	"Kiełbasa leczy głód. Kaca leczy tylko czas.",
	"Zeszytu u pani Magdy nie ma i nie będzie.",
	"Wózek mieści cztery reklamówki i jednego kumpla. Kumpla nie wolno.",
]

var _root: Control
var _sheets: Array[Page] = []
var _words: Control
var _tip: Label
var _tween: Tween
var _covered_at := 0
var _last_tip := -1


## Jedna kartka na caly ekran, z zabkami na przedniej krawedzi. `front` i `back` to polozenie krawedzi, 0-1.
class Page:
	extends Control
	const SLANT := 0.16
	const TEETH := 18
	var color := Color.WHITE
	var front := 0.0
	var back := 0.0

	func _draw() -> void:
		if front - back < 0.005:
			return
		var width := size.x * (1.0 + SLANT) + 60.0
		var slope := size.x * SLANT
		var points := PackedVector2Array()
		for edge: float in [front, back]:
			for i in TEETH * 2 + 1:
				var part := float(i) / (TEETH * 2)
				if edge == back:
					part = 1.0 - part
				var tooth := -4.0 if i % 2 else -16.0
				points.append(Vector2(edge * width - slope * part + tooth, size.y * part))
		draw_colored_polygon(points, color)


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UiKit.theme()
	UiKit.full_rect(_root)
	add_child(_root)
	for color: Color in [UiKit.YELLOW, UiKit.WHITE, UiKit.RED]:
		var page := Page.new()
		page.color = color
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.full_rect(page)
		_root.add_child(page)
		_sheets.append(page)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(center)
	_root.add_child(center)
	_words = UiKit.vbox(18)
	center.add_child(_words)
	var title := UiKit.head("Gazetka wiejska", 120, UiKit.WHITE, true, 1.0)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_child(title)
	var strip := UiKit.sheet(UiKit.paper(UiKit.YELLOW, [22, 10]))
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_words.add_child(strip)
	var row := UiKit.hbox(14)
	strip.add_child(row)
	row.add_child(UiKit.head("Rada dnia", 34, UiKit.RED, false, 1.0))
	_tip = UiKit.label("", 23, UiKit.BLACK, true)
	row.add_child(_tip)
	_root.visible = false


## Zasuwa ekran. `at_once` rysuje od razu cala kartke, gdy nie bylo zapowiedzi.
func cover(at_once := false) -> void:
	if _root.visible and _sheets[2].front >= 1.0 and _sheets[2].back <= 0.0:
		return
	_stop()
	_root.visible = true
	_covered_at = Time.get_ticks_msec()
	_last_tip = (_last_tip + randi_range(1, TIPS.size() - 1)) % TIPS.size()
	_tip.text = TIPS[_last_tip]
	_words.visible = at_once
	for page in _sheets:
		page.back = 0.0
		page.front = 1.0 if at_once else 0.0
		page.queue_redraw()
	if at_once:
		return
	_tween = create_tween().set_parallel()
	for i in _sheets.size():
		_slide(_sheets[i], "front", 0.08 * i, COVER_SECONDS - 0.16)
	_tween.tween_callback(_show_words).set_delay(COVER_SECONDS - 0.12)
	UiSound.play(UiSound.Cue.OPEN)


func _show_words() -> void:
	_words.visible = true
	UiKit.pop_in(_words, 0.0, Vector2(0.8, 0.8))


## Odslania to, co powstalo pod kartkami. Wolane zaraz po zbudowaniu swiata.
func reveal(read := true) -> void:
	if not _root.visible:
		opening.emit()
		return
	# Pierwsze klatki nowego swiata trwaja dlugo i zjadlyby cala animacje.
	for i in 4:
		await get_tree().process_frame
	var left := READ_SECONDS - (Time.get_ticks_msec() - _covered_at) / 1000.0 if read else 0.0
	if left > 0.0:
		await get_tree().create_timer(left).timeout
	_stop()
	opening.emit()
	_words.visible = false
	_tween = create_tween().set_parallel()
	for i in _sheets.size():
		_slide(_sheets[i], "back", 0.08 * (_sheets.size() - 1 - i), REVEAL_SECONDS - 0.16)
	_tween.chain().tween_callback(func(): _root.visible = false)
	UiSound.play(UiSound.Cue.CLOSE)


## Zapowiedz startu: zaslania i czeka na swiat.
func expect_world() -> void:
	cover()
	var started := _covered_at
	await get_tree().create_timer(GIVE_UP_SECONDS).timeout
	if _root.visible and _covered_at == started and not Net.in_game:
		reveal(false)


func _slide(page: Page, edge: String, delay: float, seconds: float) -> void:
	_tween.tween_method(func(value: float) -> void:
		page.set(edge, value)
		page.queue_redraw(), 0.0, 1.0, seconds).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
