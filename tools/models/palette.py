"""Wspólna paleta modeli: jeden obrazek, w którym każdy kolor to pole z gradientem (u góry jaśniej).

Z prawej strony pola jest jaśniejszy pasek na sfazowane krawędzie. Modele trzymają w sobie współrzędne pól,
więc nowe kolory dopisuj TYLKO NA KOŃCU listy. Zmiana kolejności pomalowałaby gotowe modele na inne kolory.
Zmiana samej wartości koloru jest bezpieczna i działa od razu na wszystkie modele.
"""

import struct
import zlib

COLUMNS = 16
ROWS = 8
SIZE = 512
CELL_W = SIZE // COLUMNS
CELL_H = SIZE // ROWS
# Część szerokości pola, od której zaczyna się pasek na krawędzie.
EDGE_FROM = 0.62

COLORS = [
    # drewno
    ("wood", "7a5a3a"), ("wood_light", "a8814f"), ("wood_dark", "4a3423"), ("wood_grey", "8a8072"), ("bark", "5b4431"),
    ("birch", "dddacf"),
    # kamień i beton
    ("concrete", "a3a29b"), ("stone", "8d8a84"), ("asphalt", "55565a"), ("dirt", "8a7250"),
    # metal
    ("metal", "6d757a"), ("metal_light", "c9ced2"), ("metal_dark", "4d4a48"), ("rust", "8a4b2c"), ("gold", "d8b24a"),
    # ściany
    ("white", "ece7da"), ("cream", "d9c08a"), ("wall_grey", "b9b7ae"), ("wall_orange", "c98f6b"), ("wall_green", "a9bf9a"),
    ("wall_blue", "c7cbd0"), ("wall_pink", "d8a9a0"), ("brick", "7d4a3a"),
    # dachy
    ("roof_red", "8c3f2c"), ("roof_brown", "6b3427"), ("roof_grey", "5a5754"), ("copper", "4f6f63"),
    # rośliny
    ("grass", "6f8f45"), ("leaves", "86a34a"), ("leaves_dark", "3c5f3a"), ("straw", "d3b257"),
    # czyste kolory: szyldy, ubrania, drobiazgi
    ("red", "b3282d"), ("orange", "d9762b"), ("yellow", "d8b23c"), ("green", "3f6b45"), ("green_dark", "2f4f34"),
    ("teal", "5e8a77"), ("blue", "2f5fa8"), ("blue_light", "8fb3c4"), ("navy", "20293f"), ("purple", "7d5a94"),
    ("pink", "a85f6e"), ("wine", "5a2233"), ("black", "26262b"),
    # szkło butelek (nieprzezroczyste)
    ("bottle_green", "3d6b3a"), ("bottle_brown", "5a3a1c"), ("bottle_clear", "cfdfe3"),
    # skóra i włosy
    ("skin", "d9a98a"), ("skin_red", "c9826a"), ("hair_red", "8a3b1f"), ("hair_brown", "4a3a2a"), ("hair_grey", "8d8a84"),
    ("hair_white", "c9c4bb"),
    # jedzenie
    ("bread", "c98d47"),
    # ubrania i twarze mieszkańców
    ("denim", "4f6d8a"), ("denim_dark", "3b4a5c"), ("cap_olive", "5b5b4a"), ("khaki", "8a8062"), ("trousers", "4a4238"),
    ("scarf_green", "5b7f6a"), ("plum", "55434a"), ("cloth_grey", "4b4b52"), ("hair_sandy", "7a5a3a"), ("skin_shade", "bd8d74"),
    ("uniform", "2f4678"), ("parka", "5f6b45"), ("trousers_brown", "5a4a3a"), ("beanie", "7d3b34"), ("beard_grey", "6b6660"), ("plastic_bag", "d8dbe0"),
    # sklep: tynk, lamperia, linoleum, plastik
    ("plaster", "ecdcae"), ("mint", "86b09a"), ("olive", "a5ad72"), ("lino", "c2ab84"), ("lino_dark", "94704e"),
    ("beige", "d8ccaa"), ("grey_dark", "3b3d42"),
    # jaskrawy plastik i cukierki
    ("red_bright", "d9372f"), ("blue_bright", "3b82c9"), ("sky", "9cc9e6"), ("lime", "8fbf45"), ("pink_bright", "ea86a8"),
    ("yellow_bright", "f4c935"),
    # światło
    ("light_warm", "fff0c8"), ("light_cold", "eaf4ff"),
    # gracze: ortalion, waciak, futro
    ("shell_teal", "2fa39a"), ("shell_pink", "c93a7c"), ("quilt", "94683c"), ("fur", "5c3f2a"), ("suit", "ddd3b8"), ("hair_blond", "d2a551"),
    # towar, te same kolory co rysunki w sklepie (product_art.gd)
    ("can_orange", "e8762b"), ("can_green", "3f9a4c"), ("can_red", "d0342c"), ("can_yellow", "e9b52a"), ("can_blue", "2f74c0"),
    ("can_green_dark", "24642f"), ("mustard_dark", "6b4300"), ("glass_clear", "b4d3e2"), ("crust", "a8652a"), ("sausage", "b34a32"),
    # domy: biel, którą gra maluje na kolor z tabeli, pustaki, okno nocą
    ("tint", "ffffff"), ("block", "b8aa9b"), ("block_dark", "94867a"), ("window_light", "ffd46b"),
    # zwierzęta
    ("dog", "b07a42"), ("dog_light", "ecd2a2"), ("dog_dark", "6b4526"), ("hen", "bf5a2c"), ("hen_light", "e09a58"), ("hen_dark", "7d3a1e"),
]

INDEX = {name: i for i, (name, _) in enumerate(COLORS)}
assert len(INDEX) == len(COLORS), "powtórzona nazwa koloru"
assert len(COLORS) <= COLUMNS * ROWS, "paleta jest pełna"


def uv(name, height, edge=False):
    """Punkt w palecie. `height` to 0 na dole części i 1 na górze. Zwraca (u, v) z v rosnącym w górę obrazka."""
    if name not in INDEX:
        raise KeyError(f"nie ma koloru „{name}” w tools/models/palette.py")
    index = INDEX[name]
    # Margines chroni przed przesiąkaniem sąsiednich pól, gdy model jest daleko.
    v_in_cell = 0.1 + 0.8 * min(max(height, 0.0), 1.0)
    u_in_cell = (EDGE_FROM + 1.0) * 0.5 if edge else EDGE_FROM * 0.5
    row = index // COLUMNS
    return (index % COLUMNS + u_in_cell) / COLUMNS, 1.0 - (row + 1.0 - v_in_cell) / ROWS


def _mix(color, other, amount):
    return tuple(a + (b - a) * amount for a, b in zip(color, other))


def write_png(path):
    """Rysuje paletę. Bez zewnętrznych bibliotek, żeby wynik był zawsze taki sam."""
    pixels = bytearray(b"\xff" * (SIZE * SIZE * 3))
    for index, (_, code) in enumerate(COLORS):
        base = tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))
        # Światło jest ciepłe, a cień chłodny, tak jak w modelach KayKit.
        light = _mix(base, (255, 244, 214), 0.2)
        dark = _mix(tuple(c * 0.62 for c in base), (52, 48, 84), 0.18)
        x0 = index % COLUMNS * CELL_W
        y0 = index // COLUMNS * CELL_H
        for y in range(CELL_H):
            down = y / (CELL_H - 1)
            tone = _mix(light, base, down * 2.0) if down < 0.5 else _mix(base, dark, down * 2.0 - 1.0)
            edge = _mix(tone, (255, 244, 214), 0.22)
            for x in range(CELL_W):
                color = edge if x >= CELL_W * EDGE_FROM else tone
                at = ((y0 + y) * SIZE + x0 + x) * 3
                pixels[at:at + 3] = bytes(round(c) for c in color)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    lines = b"".join(b"\0" + bytes(pixels[y * SIZE * 3:(y + 1) * SIZE * 3]) for y in range(SIZE))
    with open(path, "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
                   + chunk(b"IDAT", zlib.compress(lines, 9)) + chunk(b"IEND", b""))
