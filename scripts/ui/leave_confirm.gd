class_name LeaveConfirm
extends RefCounted
## "Wyjdź do menu" w pauzie. Gracz wychodzi od razu, a gospodarz najpierw potwierdza, bo jego
## wyjscie konczy gre wszystkim.


## `parent` to warstwa pauzy, `card` to przyciski pauzy chowane na czas pytania.
static func ask(parent: Control, card: Control) -> void:
	if not Net.is_host() or Net.players.size() <= 1:
		Net.leave()
		return
	card.visible = false
	var leaf := Leaf.centered(parent, "Zakończyć grę?", Vector2(600, 270))
	var holder := leaf.get_parent() as Control
	holder.name = "LeaveConfirm"
	leaf.body.add_child(UiKit.scroll_padding(UiKit.wrap(UiKit.label("Wszyscy gracze wrócą do menu.", 22)), 27))
	leaf.add_foot(UiKit.button("Zakończ grę", func(): Net.leave()))
	leaf.add_foot(UiKit.spacer())
	# Czerwony jest powrot, zeby nikt przypadkiem nie zakonczyl gry wszystkim.
	leaf.add_main(UiKit.button("Wróć", func(): close(parent, card), UiSound.Cue.BACK, 50))
	UiKit.pop_in(leaf)


## Zamyka pytanie (np. gdy gracz zamknie pauze klawiszem Esc).
static func close(parent: Control, card: Control) -> void:
	var holder := parent.get_node_or_null("LeaveConfirm")
	if holder != null:
		# Od razu z drzewa, zeby kolejne pytanie dostalo te sama nazwe wezla.
		parent.remove_child(holder)
		holder.queue_free()
		card.visible = true
