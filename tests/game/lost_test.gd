extends "res://tests/game/multi_test.gd"
## Nagly koniec gospodarza (zabity proces) widziany oczami goscia, nieudane polaczenia i zajety port.


func judge() -> void:
	label = "utrata"
	launch("host")
	await wait(2.0)
	main.menu.join_ip("127.0.0.1", port)
	await expect("polaczenie z gospodarzem", func(): return Net.players.size() == 2, 15.0)
	await ask("host", "start")
	await expect("gra wystartowala", func(): return me() != null, 5.0)
	var messages := []
	Net.session_ended.connect(func(message: String): messages.append(message))
	kill("host")
	await expect("zerwane polaczenie konczy gre u goscia", func(): return messages == [NetSession.HOST_LOST], 12.0)
	check(main.world == null and main.menu.visible and not Net.is_online(), "i wraca on do menu")

	messages.clear()
	main.menu.join_ip("127.0.0.1", port)
	await wait(0.3)
	Net.leave()
	await wait(0.3)
	check(messages == [""] and not Net.is_online(), "laczenie z nieistniejaca gra mozna anulowac")

	messages.clear()
	var blocker := ENetMultiplayerPeer.new()
	blocker.create_server(port, 1)
	main.menu.host_ip(port)
	await wait(0.2)
	check(messages == [tr("Nie można otworzyć portu %d.") % port] and not Net.is_online(), "zajety port daje komunikat %s" % str(messages))
	blocker.close()
	finish()


func do_start() -> void:
	Net.start_game.call_deferred()
