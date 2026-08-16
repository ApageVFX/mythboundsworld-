#!/usr/bin/env python3
"""Generator terenu Mythbounds - Kraina I: Las.

Wszystko wynika z JEDNEGO ziarna. Ta sama funkcja wysokosci wyliczona dla
tych samych wspolrzednych zawsze da ten sam wynik, wiec sasiednie chunki
skladaja sie bez szwow i nie trzeba niczego zapisywac.

Warstwy wysokosci (kazda to osobny szum):
    kontynent  - bardzo niska czestotliwosc, wielkie wyniesienia
    pagorki    - srednia, faluje teren
    detal      - wysoka, drobne nierownosci
    gory       - ridged noise przez maske; tylko tam, gdzie maska > progu
    kolumny    - szum komorkowy (Worley); izolowane sluppy o pionowych scianach

Na koncu wysokosc jest KWANTYZOWANA do stopni. Stad schodkowy, voxelowy
wyglad i naturalne scianki wspinaczkowe: roznica jednego stopnia to wejscie,
kilku - trzeba sie wspiac.
"""

import numpy as np

# ------------------------------------------------------------- parametry
# Komorka 2 m zgadza sie z istniejacym chunk_world (chunk 16 m / 8 komorek).
# Krok 1 m przy komorce 2 m daje ZWARTE tarasy. Przy komorce 1 m i kroku 0.75
# tarasy wychodzily dlugie i cienkie, a teren czytal sie jak mapa poziomicowa.
CELL = 2.0            # metr na komorke siatki
# Krok tarasu MUSI byc mniejszy niz MAX_STEP_HEIGHT gracza (0.6 m w player.gd),
# inaczej gracz nie wejdzie na zaden stopien bez wspinaczki i swiat robi sie
# nieprzejezdny. 0.5 m: jeden stopien to krok, dwa (1.0 m) to juz wspinaczka.
STEP = 0.5
WALK_STEPS = 1        # 0.5 m - gracz wchodzi krokiem
CLIMB_STEPS = 10      # do 5 m wspinaczka; wyzej sciana do obejscia

SEA_LEVEL = 0.0


# ------------------------------------------------------------------ szum
def _hash2(ix, iy, seed):
    """Deterministyczny hash calkowitych wspolrzednych -> [0,1)."""
    h = (ix.astype(np.int64) * np.int64(374761393)
         + iy.astype(np.int64) * np.int64(668265263)
         + np.int64(seed) * np.int64(2246822519))
    h = (h ^ (h >> np.int64(13))) * np.int64(1274126177)
    h = h ^ (h >> np.int64(16))
    return (h & np.int64(0x7FFFFFFF)).astype(np.float64) / float(0x7FFFFFFF)


def _fade(t):
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


def value_noise(x, y, seed):
    """Gladki szum wartosciowy 2D w [0,1]."""
    ix, iy = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    fx, fy = x - ix, y - iy
    u, v = _fade(fx), _fade(fy)
    n00 = _hash2(ix, iy, seed)
    n10 = _hash2(ix + 1, iy, seed)
    n01 = _hash2(ix, iy + 1, seed)
    n11 = _hash2(ix + 1, iy + 1, seed)
    return (n00 * (1 - u) * (1 - v) + n10 * u * (1 - v)
            + n01 * (1 - u) * v + n11 * u * v)


def fbm(x, y, seed, freq, octaves=4, gain=0.5, lacunarity=2.0):
    """Suma oktaw. Zwraca [0,1]."""
    total = np.zeros_like(x, dtype=np.float64)
    amp, norm, f = 1.0, 0.0, freq
    for o in range(octaves):
        total += amp * value_noise(x * f, y * f, seed + o * 7919)
        norm += amp
        amp *= gain
        f *= lacunarity
    return total / norm


def ridged(x, y, seed, freq, octaves=4, gain=0.5, lacunarity=2.0):
    """Grzbiety gorskie: odwrocony i wyostrzony szum. Zwraca [0,1]."""
    total = np.zeros_like(x, dtype=np.float64)
    amp, norm, f = 1.0, 0.0, freq
    for o in range(octaves):
        n = value_noise(x * f, y * f, seed + o * 6271)
        n = 1.0 - np.abs(n * 2.0 - 1.0)
        total += amp * (n * n)
        norm += amp
        amp *= gain
        f *= lacunarity
    return total / norm


def worley(x, y, seed, freq):
    """Szum komorkowy. Zwraca (odleglosc_do_najblizszego_punktu, id_komorki).

    Uzywany do KOLUMN: kazda komorka ma jeden punkt centralny, a slup
    powstaje tam, gdzie jestesmy blisko tego punktu.
    """
    gx, gy = x * freq, y * freq
    ix, iy = np.floor(gx).astype(np.int64), np.floor(gy).astype(np.int64)
    best = np.full(x.shape, 9.9)
    best_id = np.zeros(x.shape, dtype=np.int64)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = ix + ox, iy + oy
            px = cx + _hash2(cx, cy, seed)
            py = cy + _hash2(cx, cy, seed + 1013)
            d = np.hypot(gx - px, gy - py)
            cell_id = (cx * np.int64(73856093)) ^ (cy * np.int64(19349663))
            take = d < best
            best = np.where(take, d, best)
            best_id = np.where(take, cell_id, best_id)
    return best, best_id


def smoothstep(a, b, t):
    """Dziala takze gdy progi a/b sa tablicami (kolumny maja promien per komorka)."""
    denom = np.asarray(b, dtype=np.float64) - np.asarray(a, dtype=np.float64)
    denom = np.where(np.abs(denom) < 1e-6, 1e-6, denom)
    t = np.clip((np.asarray(t, dtype=np.float64) - a) / denom, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------- teren
class ForestRegion:
    """Kraina I - las. Pagorki, gory na obrzezach, skalne kolumny."""

    def __init__(self, seed=70421):
        self.seed = int(seed)

    # -- warstwy ----------------------------------------------------------
    def height_raw(self, wx, wz):
        """Wysokosc ciagla (przed kwantyzacja), w metrach."""
        s = self.seed
        # kontynent: bardzo powolne faliowanie, +-9 m
        base = (fbm(wx, wz, s + 11, 0.0022, octaves=3) - 0.5) * 18.0
        # PAGORKI - to one robia "lesny teren". Amplituda i czestotliwosc musza
        # byc na tyle duze, zeby zbocze przechodzilo kilka tarasow na kilku
        # metrach. Przy lagodnym zboczu kwantyzacja daje poziomice jak na mapie
        # topograficznej zamiast pagorkow - to byl pierwszy, odrzucony strzal.
        hills = (fbm(wx, wz, s + 23, 0.019, octaves=3, gain=0.55) - 0.5) * 16.0
        # drugie pietro pagorkow, zeby teren nie mial jednej skali
        bumps = (fbm(wx, wz, s + 29, 0.045, octaves=2, gain=0.5) - 0.5) * 5.0
        # detal: drobne nierownosci
        detail = (fbm(wx, wz, s + 37, 0.10, octaves=2) - 0.5) * 2.2

        # GORY - tylko tam, gdzie maska przekracza prog. Dzieki temu las nie
        # zamienia sie w jednolite pasmo, tylko ma wyrazne masywy.
        mask = smoothstep(0.52, 0.78, fbm(wx, wz, s + 51, 0.0016, octaves=2))
        peaks = ridged(wx, wz, s + 67, 0.0055, octaves=4, gain=0.55)
        mountains = mask * (peaks ** 1.6) * 46.0

        h = base + hills + bumps + detail + mountains

        # KOLUMNY - izolowane slupy skalne o pionowych scianach.
        h = h + self._columns(wx, wz, h)
        return h

    def _columns(self, wx, wz, base_h):
        """Slupy terenu. Ostra krawedz = pionowa sciana po kwantyzacji."""
        s = self.seed
        d, cid = worley(wx, wz, s + 91, 0.010)      # komorka ~100 m
        # Tylko czesc komorek dostaje slup - inaczej swiat wyglada jak grzybnia.
        pick = _hash2(cid, cid >> np.int64(7), s + 137)
        is_col = pick > 0.72
        # Promien i wysokosc losowane per komorka.
        radius = 0.10 + 0.10 * _hash2(cid, cid >> np.int64(11), s + 149)
        height = 6.0 + 16.0 * _hash2(cid, cid >> np.int64(13), s + 151)
        # Ostry profil: plaski wierzch, gwaltowny spadek na krawedzi.
        core = smoothstep(radius, radius * 0.55, d)
        return np.where(is_col, core * height, 0.0)

    # -- teren gotowy -----------------------------------------------------
    def height(self, wx, wz):
        """Wysokosc skwantyzowana do tarasow - to jest teren gry."""
        return np.floor(self.height_raw(wx, wz) / STEP) * STEP

    def grid(self, x0, z0, w, h):
        """Siatka wysokosci dla prostokata (w komorkach).

        Probkujemy SRODKI komorek - dokladnie tak, jak robi to
        stepped_terrain.gd. Przy probkowaniu rogow podglad pokazywalby inny
        teren niz gra.
        """
        xs = (np.arange(w) + x0 + 0.5) * CELL
        zs = (np.arange(h) + z0 + 0.5) * CELL
        wx, wz = np.meshgrid(xs, zs)
        return self.height(wx, wz), wx, wz

    # -- pochodne ---------------------------------------------------------
    @staticmethod
    def slope_steps(hg):
        """Najwiekszy skok wysokosci do sasiada, w STOPNIACH tarasu.

        To jest miara "czy tu wejde": 1 stopien to krok, 2-6 wspinaczka,
        wiecej - sciana nie do zdobycia bez obejscia.
        """
        st = hg / STEP
        d = np.zeros_like(st)
        for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
            d = np.maximum(d, np.abs(st - np.roll(st, sh, axis=ax)))
        return d

    def scatter(self, x0, z0, w, h, hg):
        """Rozstawia drzewa i skaly. Zwraca liste (typ, x, z, y, skala).

        Gestosc drzew steruje osobny szum, wiec las ma polany i zageszczenia
        zamiast rownomiernej siatki.
        """
        s = self.seed
        xs = (np.arange(w) + x0 + 0.5) * CELL
        zs = (np.arange(h) + z0 + 0.5) * CELL
        wx, wz = np.meshgrid(xs, zs)
        slope = self.slope_steps(hg)

        dens = fbm(wx, wz, s + 211, 0.006, octaves=2)     # polany vs gestwina
        jitter = _hash2(np.floor(wx).astype(np.int64),
                        np.floor(wz).astype(np.int64), s + 223)
        size_roll = _hash2(np.floor(wx).astype(np.int64),
                           np.floor(wz).astype(np.int64), s + 227)

        out = []
        # Drzewa: las ma byc GESTY, ale przejezdny i nie moze zaslaniac rzezby.
        # Docelowo ~1 drzewo na 38 m2 w gestwinie, polany pomiedzy.
        # Prog 0.42 z gainem 0.16 dawal 1 na 164 m2 - to byl rzadki zagajnik,
        # a nie las. Odwrotny skrajny przypadek (1 na 22 m2) zakrywal kolumny
        # i pagorki, czyli to, po co ten teren w ogole powstal.
        # Nachylenie do 2 stopni (1 m) pozwala lasowi wchodzic na zbocza.
        tree_ok = (slope <= 2.0) & (dens > 0.32)
        p_tree = np.clip((dens - 0.32) * 0.30, 0.0, 0.125)
        take = tree_ok & (jitter < p_tree)
        ti, tj = np.nonzero(take)
        for j, i in zip(ti, tj):
            roll = size_roll[j, i]
            if roll > 0.86:
                kind, scale = "tree_big", 1.5 + 0.4 * roll
            elif roll > 0.52:
                kind, scale = "tree_mid", 1.0 + 0.3 * roll
            else:
                kind, scale = "tree_small", 0.6 + 0.3 * roll
            out.append((kind, wx[j, i], wz[j, i], hg[j, i], scale))

        # Skaly: preferuja stromizne i okolice kolumn.
        rock_roll = _hash2(np.floor(wx).astype(np.int64) + 7919,
                           np.floor(wz).astype(np.int64), s + 233)
        rock_ok = (slope >= 2.0) | (rock_roll > 0.9985)
        take_r = rock_ok & (rock_roll > 0.9965)
        ri, rj = np.nonzero(take_r)
        for j, i in zip(ri, rj):
            out.append(("rock", wx[j, i], wz[j, i], hg[j, i],
                        0.7 + 1.6 * rock_roll[j, i]))
        return out


# ------------------------------------------------------------ statystyki
def describe(region, span=768):
    """Szybki raport o krainie - ile procent to gory, ile scian do wspinania."""
    hg, _, _ = region.grid(-span // 2, -span // 2, span, span)
    slope = region.slope_steps(hg)
    total = hg.size
    return {
        "min_h": float(hg.min()),
        "max_h": float(hg.max()),
        "srednia": float(hg.mean()),
        "plaskie_%": 100.0 * float((slope <= WALK_STEPS).sum()) / total,
        "wspinaczka_%": 100.0 * float(((slope > WALK_STEPS)
                                       & (slope <= CLIMB_STEPS)).sum()) / total,
        "sciany_%": 100.0 * float((slope > CLIMB_STEPS).sum()) / total,
        "gory_%": 100.0 * float((hg > 14.0).sum()) / total,
    }


if __name__ == "__main__":
    import sys
    seed = int(sys.argv[1]) if len(sys.argv) > 1 else 70421
    r = ForestRegion(seed)
    st = describe(r)
    print("Kraina I - Las, seed %d" % seed)
    for k, v in st.items():
        print("  %-14s %8.2f" % (k, v))
