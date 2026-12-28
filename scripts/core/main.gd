extends Node
## Scena glowna: menu albo swiat gry. Swiat powstaje, gdy gospodarz zacznie gre, i znika po wyjsciu
## albo rozlaczeniu.
##
## Parametry do testow (po "--"):
##   --no-steam           bez Steama, tylko gra po IP,
##   --host               hostuje gre po IP (--port=N zmienia port),
##   --join=127.0.0.1     dolacza po IP,
##   --name=Nick          nick bez Steama,
##   --auto-ready         gosc od razu zglasza gotowosc,
##   --autostart=2        gospodarz zaczyna gre, gdy w lobby jest tylu graczy,
##   --settings-path=plik osobny plik ustawien (zeby testy nie ruszaly ustawien gracza),
##   --lang=pl|en         wymusza jezyk,
##   --shot=plik.png      po --shot-delay sekundach (domyslnie 3) zapisuje zrzut ekranu i konczy,
##   --menu-screen=settings|credits|records|parts|browser  otwiera ten ekran menu, --settings-tab=0..3 wybiera zakladke,
##   --day-event=promo|strike|inspection|blackout|harvest|rain|birthday  gospodarz zaczyna od tego zdarzenia dnia,
##   --weather=0..4       pogoda (Weather.Kind: pogodnie, mgla, wiatr, deszcz z tecza, upal), do zrzutow,
##   --hour=8..22         godzina w grze, do zrzutow,
##   --view=x,z,obrot,pochylenie     gracz staje w tym miejscu (stopnie), do zrzutow,
##   --open-pause, --open-shop, --show-mic, --take-quests, --open-jobs, --show-theft, --show-duel,
##   --show-night=0..2, --show-photo=fall (kicked, hurl, blackout, chase; po chwili pokazuje gazetke z tym zdjeciem), --show-blackout, --show-over, --show-law, --show-jail, --show-scratch=flask (roll, refund, harnol, cash albo pusto), --show-chronicle=day (albo game), --show-town=buyback (zajecie albo pusto; z --hour=9.35 jazda PKS-em), --stuff, --first-steps, --intro=3.5, --show-transition, --show-effects, --hands=sip:0.7 (eat, swing, grab, kick, wave, point, toast, dance), --gesture-wheel=0..4, --with-cart, --promile=2.5, --hangover=90   stany gry do zrzutow,
##   --test=solo|net|join|lost|life|trouble|quests|theft|law|cart|officer|dispute|event|living|shift|tractor|chores|save|town|crew|trade|season|outskirts|intro|slapstick|gestures|traffic|photos   testy z tests/game, uruchamia je tools/check.sh.

const ChronicleRules := preload("res://scripts/gameplay/chronicle_rules.gd")
const TESTS := "res://tests/game/%s_test.gd"

var menu: MainMenu
var world: World
var hud: Hud
var pause: PauseMenu
var drunk_view: DrunkView
var life_hud: LifeHud
var quest_hud: QuestHud
var shop: ShopMenu
var town_menu: TownMenu
var dispute_hud: DisputeHud
var dispute_menu: DisputeMenu
var duel_hud: DuelHud
var theft_hud: TheftHud
var status_hud: StatusHud
var emote_wheel: EmoteWheel
var jobs_board: JobsBoard
var front_page: FrontPage
var finale_page: FinalePage
var wardrobe_menu: WardrobeMenu
var election_menu: ElectionMenu
var first_steps: FirstSteps
var transition: Transition
var args := {}

var _backdrop: MenuBackdrop


func _ready() -> void:
	# Menu i pauza dzialaja tez wtedy, gdy swiat stoi.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var parts := arg.substr(2).split("=", true, 1)
			args[parts[0]] = parts[1] if parts.size() > 1 else ""
	# Test albo zrzut nie moze zabierac myszy komus, kto akurat pracuje na tym komputerze.
	Player.test_control = args.has("test") or args.has("shot")
	World.use_test_field = args.has("test") and not args.test in ["life", "trouble", "quests", "theft", "law", "cart", "officer", "dispute", "event", "living", "crew", "trade", "season", "outskirts", "intro", "slapstick", "gestures", "traffic", "town", "shift", "tractor", "chores", "save", "politics", "leisure", "photos", "perf"]
	SaveGame.enabled = not args.has("test") and not args.has("shot")
	Photos.keeps_files = SaveGame.enabled
	DayEvents.random_days = not args.has("test")
	Busking.random_places = not args.has("test")
	Goat.random_butts = not args.has("test")
	Barrow.random_mornings = not args.has("test")
	Weather.forced = int(args.get("weather", -1))
	Slapstick.random_trips = not args.has("test")
	SettingsPanel.start_tab = clampi(int(args.get("settings-tab", "0")), 0, 3) as SettingsPanel.Tab
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	menu = MainMenu.new()
	menu.covered.connect(func(yes: bool):
		if _backdrop != null:
			_backdrop.set_covered(yes))
	_show_backdrop(true)
	layer.add_child(menu)
	transition = Transition.new()
	add_child(transition)
	Net.game_starting.connect(func(): if _shows_off(): transition.expect_world())
	Net.game_started.connect(_on_game_started)
	Net.session_ended.connect(_on_session_ended)
	Net.players_changed.connect(_on_players_changed)
	_run_args.call_deferred()


func _run_args() -> void:
	if args.has("test"):
		var path := TESTS % args.test
		# Testy nie trafiaja do wydanej gry (exclude_filter w export_presets.cfg).
		if not ResourceLoader.exists(path):
			push_error("Nie ma testu: %s" % args.test)
			get_tree().quit(1)
			return
		var script := load(path) as GDScript
		# Test z bledem skladni ma od razu dac wynik, a nie zostawic wlaczonej gry.
		if script == null or not script.can_instantiate():
			get_tree().quit(1)
			return
		var test: Node = script.new()
		test.set("main", self)
		# Stala nazwa, bo testy sieciowe wolaja sie nawzajem przez RPC po sciezce wezla.
		test.name = "Test"
		add_child(test)
		return
	match String(args.get("menu-screen", "")):
		"settings":
			menu.show_settings()
		"credits":
			menu.show_credits()
		"wardrobe":
			menu._show(MainMenu.Screen.WARDROBE)
		"records":
			menu.show_records()
		"browser":
			menu._show(MainMenu.Screen.BROWSER)
			menu._on_lobby_list([{ "id": 1, "name": "Zenek", "members": 2, "max": 4 }, { "id": 2, "name": "Ekipa spod sklepu", "members": 4, "max": 4 }])
		"parts":
			menu.add_child(PartsGallery.new())
	var port := int(args.get("port", Net.DEFAULT_PORT))
	if args.has("host"):
		menu.host_ip(port)
	elif args.has("join"):
		menu.join_ip(String(args.join) if not String(args.join).is_empty() else "127.0.0.1", port)
	if args.has("shot"):
		_take_shot(String(args.shot))


func _show_backdrop(shown: bool) -> void:
	if shown:
		Music.play("menu", -4.0)
	else:
		Music.play("")
	if shown and _backdrop == null:
		_backdrop = MenuBackdrop.new()
		add_child(_backdrop)
	elif not shown and _backdrop != null:
		# Od razu z drzewa: tlo i swiat to ta sama polana, wiec nie moga istniec naraz.
		remove_child(_backdrop)
		_backdrop.queue_free()
		_backdrop = null


# --- Sesja ----------------------------------------------------------------------

func _on_players_changed() -> void:
	if args.has("auto-ready") and Net.is_online() and not Net.is_host() and Net.players.has(Net.local_id()) and not Net.players[Net.local_id()].ready:
		Net.set_ready(true)
	if args.has("autostart") and not Net.in_game and Net.players.size() >= int(args.autostart) and Net.can_start():
		Net.start_game.call_deferred()


func _on_game_started() -> void:
	if world != null:
		return
	if _shows_off():
		transition.cover(true)
	menu.visible = false
	_show_backdrop(false)
	world = World.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	hud = Hud.new()
	hud.world = world
	hud.force_mic = args.has("show-mic")
	add_child(hud)
	if world.life != null:
		drunk_view = DrunkView.new()
		drunk_view.life = world.life
		drunk_view.keep_eyes_open = args.has("shot")
		add_child(drunk_view)
		life_hud = LifeHud.new()
		life_hud.life = world.life
		add_child(life_hud)
		duel_hud = DuelHud.new()
		duel_hud.life = world.life
		add_child(duel_hud)
		theft_hud = TheftHud.new()
		theft_hud.life = world.life
		add_child(theft_hud)
		status_hud = StatusHud.new()
		status_hud.life = world.life
		add_child(status_hud)
		quest_hud = QuestHud.new()
		quest_hud.quests = world.life.quests
		add_child(quest_hud)
		jobs_board = JobsBoard.new()
		jobs_board.life = world.life
		jobs_board.force_open = args.has("open-jobs")
		add_child(jobs_board)
		emote_wheel = EmoteWheel.new()
		emote_wheel.life = world.life
		emote_wheel.force_pick = int(args.get("gesture-wheel", "-1"))
		add_child(emote_wheel)
		front_page = FrontPage.new()
		front_page.life = world.life
		add_child(front_page)
		finale_page = FinalePage.new()
		finale_page.life = world.life
		add_child(finale_page)
		wardrobe_menu = WardrobeMenu.new()
		wardrobe_menu.life = world.life
		add_child(wardrobe_menu)
		election_menu = ElectionMenu.new()
		election_menu.life = world.life
		election_menu.finale = finale_page
		add_child(election_menu)
		dispute_hud = DisputeHud.new()
		dispute_hud.life = world.life
		add_child(dispute_hud)
		dispute_menu = DisputeMenu.new()
		dispute_menu.life = world.life
		add_child(dispute_menu)
		shop = ShopMenu.new()
		shop.life = world.life
		add_child(shop)
		town_menu = TownMenu.new()
		town_menu.life = world.life
		add_child(town_menu)
	pause = PauseMenu.new()
	add_child(pause)
	if world.life != null and (args.has("first-steps") or (_shows_off() and Settings.value("first_steps"))):
		first_steps = FirstSteps.new()
		first_steps.life = world.life
		first_steps.column = status_hud.column
		first_steps.tree_exited.connect(func(): first_steps = null)
		add_child(first_steps)
	if world.life != null and (args.has("intro") or _shows_off()):
		var intro := Intro.new()
		intro.player = world.local_player()
		intro.hold = float(args.get("intro", -1.0))
		world.add_child(intro)
		# Lot czeka, az ktokolwiek go zobaczy.
		intro.set_process(false)
		transition.opening.connect(intro.set_process.bind(true), CONNECT_ONE_SHOT)
	transition.reveal()
	if args.has("day-event") and world.life != null and world.life.is_authority():
		world.life.events.start(StringName(args["day-event"]))
	if args.has("hour") and world.life != null:
		world.life.day_cycle.time = inverse_lerp(DayCycle.MORNING_HOUR, DayCycle.EVENING_HOUR, float(args.hour)) * world.life.day_cycle.DayRules.DAY_SECONDS
	if args.has("view"):
		_place_for_view(String(args.view).split_floats(","))
	if args.has("open-shop") and shop != null:
		shop.open()
	if args.has("take-quests") and world.life != null:
		world.life.quests.take_all()
	if args.has("open-pause"):
		pause.open()
	if world.life != null and args.has("shot"):
		_show_states()


## Przejscia, lot nad wsia i pierwsze kroki tylko przeszkadzalyby testom i zrzutom.
func _shows_off() -> bool:
	return args.has("show-off") or args.get("test") == "intro" or not args.has("test") and not args.has("shot") and DisplayServer.get_name() != "headless"


func _on_session_ended(message: String) -> void:
	if _shows_off() and world != null:
		transition.cover(true)
		transition.reveal(false)
	for node: Node in [first_steps, pause, town_menu, shop, dispute_menu, dispute_hud, election_menu, wardrobe_menu, finale_page, front_page, emote_wheel, jobs_board, quest_hud, status_hud, theft_hud, duel_hud, life_hud, drunk_view, hud, world]:
		if node != null:
			remove_child(node)
			node.queue_free()
	pause = null
	first_steps = null
	shop = null
	town_menu = null
	dispute_menu = null
	dispute_hud = null
	front_page = null
	finale_page = null
	wardrobe_menu = null
	election_menu = null
	jobs_board = null
	emote_wheel = null
	duel_hud = null
	theft_hud = null
	status_hud = null
	life_hud = null
	drunk_view = null
	quest_hud = null
	hud = null
	world = null
	Player.menu_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_backdrop(true)
	menu.visible = true
	menu.show_message(message)


## Stany gry, ktore trudno zlapac na zrzucie. Tylko u gospodarza i tylko z --shot.
func _show_states() -> void:
	var life := world.life
	var zul := life.local_zul()
	if zul == null:
		return
	if args.has("stuff"):
		zul.promile = 1.6
		zul.hangover = 12.0
		zul.hunger = 81.0
		zul.money = 1240
		zul.empties = { &"can": 9, &"glass_bottle": 3 }
		zul.products = { &"harnol": 2, &"cheap_wine": 1, &"roll": 1 }
	if args.has("promile"):
		zul.promile = float(args.promile)
	if args.has("hangover"):
		zul.hangover = float(args.hangover)
	if args.has("show-theft"):
		life.theft.grab = preload("res://scripts/theft/grab.gd").new(0.7)
	if args.has("show-duel"):
		life.rival.duel = preload("res://scripts/gameplay/duel.gd").new()
	if args.has("show-photo"):
		_stage_photo(StringName(args["show-photo"]))
	elif args.has("show-night"):
		front_page.show_night(2, int(args["show-night"]))
	if args.has("show-blackout"):
		zul.blackout_left = 12.0
	if args.has("show-law"):
		zul.warnings = 2
		zul.vow_pay = 3000
		zul.vow_left = 95.0
		zul.promile = 0.0
	zul.cart = args.has("with-cart")
	if args.has("hands"):
		_hold_pose.call_deferred(String(args.hands))
	if args.has("show-transition"):
		transition.cover(true)
	if args.has("show-effects"):
		life.effects.show_all()
	if args.has("show-scratch"):
		zul.scratch_card = preload("res://scripts/gameplay/scratch_card.gd").make(StringName(args["show-scratch"]), life.day)
	if args.has("show-chronicle"):
		front_page.show_chronicle(ChronicleRules.example(), 7, args["show-chronicle"] == "game")
	if args.has("show-town"):
		if not args.has("hour"):
			life.day_cycle.time = Bus.ends(0) + 30.0
		zul.trip = { "r": 0, "d": life.day, "t": true, "k": StringName(args["show-town"]), "u": life.day_cycle.time + 15.0, "j": false }
	if args.has("show-jail"):
		life.station.lock_up(Net.local_id())
	if args.has("show-over"):
		zul.sober_seconds = 100000.0


## Smieszna chwila na zawolanie, a potem gazetka, w ktorej jest z niej zdjecie.
func _stage_photo(kind: StringName) -> void:
	var life := world.life
	var me := Net.local_id()
	await get_tree().create_timer(1.0).timeout
	match kind:
		&"hurl":
			life.slapstick.throw(me, Vector3(9, 6, 0))
		&"blackout":
			life.local_zul().blackout_left = 12.0
		&"chase":
			life.officer._walker.position = world.local_player().global_position + Vector3(8.5, 0, 0)
			life.officer._chase_left = 9.0
			life.officer._last_seen = world.local_player().global_position
			life.officer._set_state(Officer.State.CHASE, me)
		_:
			life.slapstick._knock_down(me, Vector3(3, 0, -3), kind == &"kicked", false)
			if kind == &"kicked":
				life.broadcast({ "a": "kicked", "o": me, "d": Vector3(5, 0, 0) })
	await get_tree().create_timer(2.2).timeout
	front_page.show_night(life.day + 1, int(args.get("show-night", "1")))


## Rece zatrzymane w wybranej chwili ruchu, np. --hands=sip:0.7.
func _hold_pose(what: String) -> void:
	var player := world.local_player()
	while is_instance_valid(player) and player.hands != null:
		player.hands.preview(what.get_slice(":", 0), float(what.get_slice(":", 1)))
		await get_tree().process_frame


# --- Zrzuty ekranu --------------------------------------------------------------

func _place_for_view(view: PackedFloat64Array) -> void:
	var player := world.local_player()
	if player == null or view.size() < 2:
		return
	player.teleport(Vector3(view[0], 0.05, view[1]))
	player.yaw = deg_to_rad(view[2]) if view.size() > 2 else 0.0
	player.pitch = deg_to_rad(view[3]) if view.size() > 3 else 0.0


func _take_shot(path: String) -> void:
	await get_tree().create_timer(float(args.get("shot-delay", "3"))).timeout
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("ZRZUT %s (%s), kl./s: %d" % [path, error_string(error), Engine.get_frames_per_second()])
	get_tree().quit()
