class_name Scratching
extends LifeModule
## Zdrapki przez siec. Kto kupi, stoi i drapie, a kumple widza kartonik w jego rekach i slysza wynik.
## Zdrapka lezy w stanie gracza (ZulState.scratch_card), wiec nie ginie, gdy ktos wyjdzie z gry w polowie drapania.
## Zasady sa w ScratchCard, ekran w ScratchMenu.
## - prosby: "scratch_buy", "scratch_done" (wszystko odsloniete),
## - "scratched": gracz "o" odslonil wygrana "p" (pusta, gdy nic).

const ScratchCard := preload("res://scripts/gameplay/scratch_card.gd")
const B := preload("res://scripts/village/builder.gd")
## Srodek kartonika wzgledem stop gracza, zeby dolny brzeg lezal w dloniach (CarryPose.HANDS).
const CARD_AT := Vector3(0, 0.7, -0.46)
const HEAR_DISTANCE := 14.0
const FLAKE_SECONDS := 0.35
const PRIZE_NAMES := { &"roll": "bułkę", &"refund": "zwrot za zdrapkę", &"harnol": "Harnola", &"cash": "gotówkę", &"flask": "CAŁĄ FLASZKĘ" }

## Kartoniki w rekach innych graczy i pozy ich rak.
var _cards := {}
var _poses := {}
var _time := 0.0


func is_busy(peer: int) -> bool:
	var zul := life.zul_of(peer)
	return zul != null and not zul.scratch_card.is_empty()


# --- Gospodarz ----------------------------------------------------------------

func handle(peer: int, player: Player, zul: ZulState, message: Dictionary) -> bool:
	match String(message.a):
		"scratch_buy":
			if not life.at_counter(player) or not zul.can_act() or life.is_busy(peer):
				return true
			life.magda_says(peer, "scratch_sold" if ScratchCard.buy(zul, life.day) else "no_money")
		"scratch_done":
			if zul.scratch_card.is_empty() or not zul.can_act():
				return true
			var prize := ScratchCard.cash_in(zul)
			zul.note_deed("cards")
			# Najpierw pieniadze, potem wiesc o wygranej.
			life.send_zul(peer)
			life.broadcast({ "a": "scratched", "o": peer, "p": prize })
			life.magda_says(peer, "scratch_lost" if prize == &"" else ("scratch_flask" if prize == ScratchCard.FLASK else "scratch_won"))
		_:
			return false
	return true


# --- U wszystkich -------------------------------------------------------------

func apply(message: Dictionary) -> void:
	if String(message.a) != "scratched":
		return
	var winner := life.world.player_of(int(message.o))
	var me := life.world.local_player()
	if winner == null or me == null or winner == me or winner.global_position.distance_to(me.global_position) > HEAR_DISTANCE:
		return
	if message.p == &"":
		life.subtitle.emit("", tr("%s drapie zdrapkę i nic. Jak zwykle.") % winner.display_name)
	else:
		life.subtitle.emit("", tr("%s drapie zdrapkę i wygrywa %s!") % [winner.display_name, tr(PRIZE_NAMES[message.p])])


func _process(delta: float) -> void:
	_time += delta
	for peer: int in _cards.keys():
		if not is_busy(peer) or life.world.player_of(peer) == null:
			(_cards[peer] as Node).queue_free()
			_cards.erase(peer)
			# Z graczem, ktory wyszedl, znika tez jego model razem z poza.
			if is_instance_valid(_poses[peer]):
				(_poses[peer] as Node).queue_free()
			_poses.erase(peer)
	for player: Player in life.world.players():
		if not player.is_local and is_busy(player.peer_id):
			_show_card(player, delta)


## Kartonik w obu rekach, a moneta jezdzi po nim tam i z powrotem.
func _show_card(player: Player, delta: float) -> void:
	if not _cards.has(player.peer_id):
		_cards[player.peer_id] = _make_card()
		_poses[player.peer_id] = CarryPose.attach(player.model_root.get_child(0), true)
	var card: Node3D = _cards[player.peer_id]
	card.global_transform = Transform3D(Basis(Vector3.UP, player.yaw) * Basis(Vector3.RIGHT, 0.7), player.global_position + Basis(Vector3.UP, player.yaw) * CARD_AT)
	(card.get_node("Coin") as Node3D).position = Vector3(sin(_time * 21.0) * 0.1, 0.03, sin(_time * 2.6) * 0.1)
	var flakes: float = card.get_meta("flakes", 0.0) - delta
	if flakes <= 0.0:
		flakes = FLAKE_SECONDS
		Effects.burst(Effects.Kind.FOIL, self, card.global_position + Vector3.UP * 0.05, 0.6)
	card.set_meta("flakes", flakes)


func _make_card() -> Node3D:
	var card := B.group(self, "Card", Vector3.ZERO)
	B.box(card, Vector3(0.34, 0.012, 0.42), Vector3.ZERO, UiKit.YELLOW, false)
	B.box(card, Vector3(0.28, 0.006, 0.26), Vector3(0, 0.012, 0.04), Color("aab2b8"), false)
	B.box(card, Vector3(0.28, 0.006, 0.07), Vector3(0, 0.012, -0.15), UiKit.RED, false)
	B.cylinder(B.group(card, "Coin", Vector3.ZERO), 0.035, 0.012, Vector3.ZERO, Color("e0b040"), false)
	if DisplayServer.get_name() != "headless":
		var sound := GameSound.make_loop("scratch_loop", 2.0, 14.0)
		sound.volume_db = -12.0
		card.add_child(sound)
	return card
