"""Ayni denemeyi katmanli (halka renkli) sehirlerde ve daha cok karistirilmis sirayla yapar."""
import random
import kural_denemesi as k

_city, _queues = k.city, k.queues


def city(rng):
    owner, colors, cells = _city(rng)
    order = rng.sample(range(k.COLORS), k.COLORS)
    for h, cs in enumerate(cells):
        depth = min(min(c % k.N, c // k.N, k.N - 1 - c % k.N, k.N - 1 - c // k.N) for c in cs)
        colors[h] = order[depth % k.COLORS]
    return owner, colors, cells


def queues(c, whole, rng):
    q = _queues(c, whole, rng)
    for _ in range(3 * sum(map(len, q))):
        col = rng.choice(q)
        if len(col) > 1:
            i = rng.randrange(len(col) - 1)
            col[i], col[i + 1] = col[i + 1], col[i]
    return q


k.city, k.queues = city, queues

if __name__ == "__main__":
    # sanity: iki kural gercekten farkli davraniyor mu?
    diff = 0
    for seed in range(200):
        c = city(random.Random(seed))
        diff += any(k.lap(c, 0, col, 10, False) != k.lap(c, 0, col, 10, True) for col in range(k.COLORS))
    print("kurallarin ilk turda farkli sonuc verdigi sehir:", diff, "/ 200")
    print("izgara renk bank grup | kural | cozum bulunan | rastgele kazanma")
    for n, colors, bench, group in [(8, 4, 5, 6), (8, 4, 4, 6), (10, 4, 4, 6)]:
        for whole, name in ((False, "hucre"), (True, "butun")):
            ok, total, rate, _ = k.measure(n, colors, bench, group, whole)
            print(f"{n}x{n:<3} {colors:<4} {bench:<4} {group:<4} | {name} | {ok}/{total} | %{rate:.0f}", flush=True)
