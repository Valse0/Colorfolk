"""Colorfolk kural denemesi. OYUN KODU DEGILDIR.

Iki ev kuralini ayni sehirlerde karsilastirir:
  hucre : her hucre doldukca tek tek acilir (Tint Town gibi)
  butun : ev tamamen dolana kadar tum hucreleri gorusu kapatir
Basitlestirme: gruplar yolda sirayla (tek tek) doner.
Calistirma: python3 kural_denemesi.py
"""
import random

N, COLORS, COLUMNS, BENCH, GROUP = 8, 4, 3, 5, 10
SHAPES = [
    [(0, 0)],
    [(0, 0), (1, 0)], [(0, 0), (0, 1)],
    [(0, 0), (1, 0), (2, 0)], [(0, 0), (1, 0), (1, 1)], [(0, 0), (0, 1), (1, 1)],
    [(0, 0), (1, 0), (0, 1), (1, 1)],
]


def city(rng):
    """Izgarayi tamamen 1-4 hucreli evlerle doseyip renk verir."""
    owner = [-1] * (N * N)
    colors, cells = [], []
    for y in range(N):
        for x in range(N):
            if owner[y * N + x] >= 0:
                continue
            fits = []
            for s in SHAPES:
                p = [(x + dx, y + dy) for dx, dy in s]
                if all(a < N and b < N and owner[b * N + a] < 0 for a, b in p):
                    fits.append([b * N + a for a, b in p])
            pick = rng.choice(fits)
            for c in pick:
                owner[c] = len(cells)
            cells.append(pick)
            colors.append(rng.randrange(COLORS))
    return owner, colors, cells


def line(slot):
    side, i = divmod(slot, N)
    for d in range(N):
        yield [(N - 1 - d) * N + i, (N - 1 - i) * N + (N - 1 - d),
               d * N + (N - 1 - i), i * N + d][side]


LINES = [list(line(s)) for s in range(4 * N)]


def lap(c, filled, color, count, whole):
    """Bir grubun tam turu. filled: dolu hucre bit maskesi. (yeni maske, kalan)."""
    owner, colors, cells = c
    for ln in LINES:
        if not count:
            break
        for cell in ln:
            h = owner[cell]
            if whole:
                full = all(filled >> k & 1 for k in cells[h])
                if full:
                    continue
                if colors[h] == color:
                    free = next(k for k in cells[h] if not filled >> k & 1)
                    filled |= 1 << free
                    count -= 1
            else:
                if filled >> cell & 1:
                    continue
                if colors[h] == color:
                    filled |= 1 << cell
                    count -= 1
            break
    return filled, count


def queues(c, whole, rng):
    filled, seq = 0, []
    done = (1 << N * N) - 1
    while filled != done:
        opts = [(col, GROUP - lap(c, filled, col, GROUP, whole)[1]) for col in range(COLORS)]
        opts = [o for o in opts if o[1]]
        big = [o for o in opts if o[1] >= GROUP // 2]
        col, n = rng.choice(big or opts)
        filled, _ = lap(c, filled, col, n, whole)
        seq.append((col, n))
    q = [[], [], []]
    for g in seq:
        short = min(map(len, q))
        rng.choice([x for x in q if len(x) <= short + 1]).append(g)
    for _ in range(len(seq)):
        col = rng.choice(q)
        if len(col) > 1:
            i = rng.randrange(len(col) - 1)
            j = min(i + 1 + rng.randrange(3), len(col) - 1)
            col[i], col[j] = col[j], col[i]
    return q


def moves(c, q, state, whole):
    filled, nxt, bench = state
    for i, (col, n) in enumerate(bench):
        f, left = lap(c, filled, col, n, whole)
        if left < n:
            rest = bench[:i] + bench[i + 1:] + (((col, left),) if left else ())
            yield (f, nxt, rest)
    if len(bench) < BENCH:
        for k in range(COLUMNS):
            if nxt[k] < len(q[k]):
                col, n = q[k][nxt[k]]
                f, left = lap(c, filled, col, n, whole)
                nn = nxt[:k] + (nxt[k] + 1,) + nxt[k + 1:]
                yield (f, nn, bench + (((col, left),) if left else ()))


def solvable(c, q, whole, budget=20000):
    stack, seen = [(0, (0, 0, 0), ())], set()
    done = (1 << N * N) - 1
    while stack and budget:
        s = stack.pop()
        if s[0] == done:
            return True
        if s in seen:
            continue
        seen.add(s)
        budget -= 1
        stack.extend(moves(c, q, s, whole))
    return False


def careless(c, q, whole, rng, games=60):
    done, wins = (1 << N * N) - 1, 0
    for _ in range(games):
        s = (0, (0, 0, 0), ())
        for _ in range(300):
            if s[0] == done:
                wins += 1
                break
            m = list(moves(c, q, s, whole))
            if not m:
                break
            s = rng.choice(m)
    return 100 * wins / games


def measure(n, colors, bench, group, whole, total=120):
    global N, COLORS, BENCH, GROUP, LINES
    N, COLORS, BENCH, GROUP = n, colors, bench, group
    LINES = [list(line(s)) for s in range(4 * N)]
    solved, rates = 0, []
    for seed in range(total):
        rng = random.Random(seed)
        c = city(rng)
        q = queues(c, whole, rng)
        if solvable(c, q, whole, 6000):
            solved += 1
            rates.append(careless(c, q, whole, rng, 40))
    return solved, total, sum(rates) / max(1, len(rates)), sum(map(len, q))


CONFIGS = [  # izgara, renk, bank, en buyuk grup
    (8, 4, 5, 10),
    (8, 4, 5, 5),
    (8, 4, 4, 5),
    (8, 5, 4, 5),
    (10, 5, 5, 8),
    (10, 5, 4, 6),
]

if __name__ == "__main__":
    print("izgara renk bank grup | kural | cozum | rastgele kazanma")
    for n, colors, bench, group in CONFIGS:
        for whole, name in ((False, "hucre"), (True, "butun")):
            ok, total, rate, _ = measure(n, colors, bench, group, whole)
            print(f"{n}x{n:<3} {colors:<4} {bench:<4} {group:<4} | {name} | {ok}/{total} | %{rate:.0f}", flush=True)
