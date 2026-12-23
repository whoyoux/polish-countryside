class_name LeaveConfirm
extends RefCounted
## "Wyjdź do menu" w pauzie. Gracz wychodzi od razu, a gospodarz najpierw potwierdza, bo jego
## wyjscie konczy gre wszystkim.


## `parent` to warstwa pauzy, `card` to karta pauzy chowana na czas pytania.
static func ask(parent: Control, card: Control) -> void:
	if not Net.is_host() or Net.players.size() <= 1:
		Net.leave()
		return
	card.visible = false
	var box := UiKit.centered_panel(parent, 440)
	var holder := box.get_parent().get_parent() as Control
	holder.name = "LeaveConfirm"
	box.add_child(UiKit.label("Zakończyć grę?", 26, UiKit.INK, true))
	var about := UiKit.label("Wszyscy gracze wrócą do menu.", 16, UiKit.MUTED)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(about)
	var row := UiKit.hbox(10)
	var back := UiKit.button("Wróć", func():
		holder.queue_free()
		card.visible = true, UiSound.Cue.BACK)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	var end := UiKit.primary(UiKit.button("Zakończ grę", func(): Net.leave()))
	end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(end)
	box.add_child(row)
	UiKit.pop_in(holder.get_child(0) as Control)


## Zamyka pytanie (np. gdy gracz zamknie pauze klawiszem Esc).
static func close(parent: Control, card: Control) -> void:
	var holder := parent.get_node_or_null("LeaveConfirm")
	if holder != null:
		holder.queue_free()
		card.visible = true
