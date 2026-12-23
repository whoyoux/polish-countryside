class_name NetSession
extends RefCounted
## Pomocnicze rzeczy do konca sesji i rozlaczen (Net): komunikaty dla gracza, krotszy czas
## wykrycia zerwanego polaczenia i zapamietywanie slotu gracza, ktory wyszedl w trakcie gry.

const HOST_QUIT := "Gospodarz zakończył grę."
const HOST_LOST := "Utracono połączenie z gospodarzem."
## Kiedy ENet uznaje druga strone za martwa. Domyslnie trwa to do 30 s, a klient przez ten czas stoi
## w zamrozonym swiecie. ENet sprawdza to tylko przy kolejnych probach wyslania, a przerwy miedzy nimi
## za kazdym razem sie podwajaja, wiec maly TIMEOUT_FACTOR jest konieczny: przy domyslnych 32 prob
## bylo tyle, ze wykrycie trwalo nawet kilkanascie sekund mimo TIMEOUT_MAX_MS. Teraz trwa 4-9 s.
const TIMEOUT_FACTOR := 8
const TIMEOUT_MIN_MS := 4000
const TIMEOUT_MAX_MS := 8000
## Ile czekamy, az wiadomosc o koncu gry wyjdzie, zanim zamkniemy polaczenie.
const FLUSH_SECONDS := 0.3


## Klucz, po ktorym poznajemy powracajacego gracza: konto Steam, a bez Steama nick.
static func slot_key(player_name: String, steam_id: int) -> String:
	return "steam:%d" % steam_id if steam_id != 0 else "name:" + player_name


## ENet po zacieciu, na przyklad przy wczytywaniu swiata, przez kilka sekund sam wyrzuca pakiety z ruchem,
## bo uznaje lacze za zapchane. Inni gracze stali wtedy w starym miejscu. Wysylamy malo, wiec to wylaczamy:
## przy zerowym ostatnim parametrze ENet nigdy nie zaczyna ich wyrzucac.
static func tune_enet(peer: MultiplayerPeer, id: int) -> void:
	var enet := peer as ENetMultiplayerPeer
	if enet == null:
		return
	var packet_peer := enet.get_peer(id)
	if packet_peer != null:
		packet_peer.set_timeout(TIMEOUT_FACTOR, TIMEOUT_MIN_MS, TIMEOUT_MAX_MS)
		packet_peer.throttle_configure(5000, 32, 0)


## Wypycha wyslane wiadomosci i czeka chwile, zanim polaczenie zostanie zamkniete.
static func flush(peer: MultiplayerPeer, tree: SceneTree) -> void:
	var enet := peer as ENetMultiplayerPeer
	if enet != null and enet.host != null:
		enet.host.flush()
	# ENet zamyka polaczenie od razu (disconnect_now), wiec dajemy klientom chwile na odbior.
	await tree.create_timer(FLUSH_SECONDS, true, false, true).timeout
