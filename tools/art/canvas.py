"""Primitive di disegno deterministiche (solo interi + aritmetica base)."""

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def bayer(x: int, y: int) -> float:
    """Soglia Bayer 4x4 in (0,1)."""
    return (BAYER4[y & 3][x & 3] + 0.5) / 16.0


def h32(*vals: int) -> int:
    """Hash intero a 32 bit di una sequenza di interi."""
    h = 0x811C9DC5
    for v in vals:
        h ^= (v & 0xFFFFFFFF)
        h = (h * 0x01000193) & 0xFFFFFFFF
        h ^= h >> 15
        h = (h * 0x2C1B3C6D) & 0xFFFFFFFF
        h ^= h >> 12
    return h


class Rng:
    """xorshift32 con seed fisso."""

    def __init__(self, *seed: int):
        self.s = h32(*seed) or 0x1234567

    def next(self) -> int:
        s = self.s
        s ^= (s << 13) & 0xFFFFFFFF
        s ^= s >> 17
        s ^= (s << 5) & 0xFFFFFFFF
        self.s = s & 0xFFFFFFFF
        return self.s

    def rint(self, n: int) -> int:
        return self.next() % n

    def rng(self, a: int, b: int) -> int:
        return a + self.next() % (b - a + 1)

    def chance(self, num: int, den: int) -> bool:
        return self.next() % den < num


def _smooth(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)


def vnoise(x: int, y: int, cell: int, seed: int, period: int = 16) -> float:
    """Value noise periodico (torus `period`), valore in [0,1]."""
    n = period // cell
    fx = (x % period) / cell
    fy = (y % period) / cell
    ix, iy = int(fx), int(fy)
    tx, ty = _smooth(fx - ix), _smooth(fy - iy)

    def lat(a, b):
        return (h32(a % n, b % n, seed) & 1023) / 1023.0

    a = lat(ix, iy)
    b = lat(ix + 1, iy)
    c = lat(ix, iy + 1)
    d = lat(ix + 1, iy + 1)
    top = a + (b - a) * tx
    bot = c + (d - c) * tx
    return top + (bot - top) * ty


def ramp_dither(v: float, ramp, x: int, y: int):
    """Quantizza v (0..1) sui colori di `ramp` con dithering Bayer."""
    n = len(ramp) - 1
    v = 0.0 if v < 0 else (1.0 if v > 1 else v)
    f = v * n
    lo = int(f)
    if lo >= n:
        return ramp[n]
    return ramp[lo + 1] if (f - lo) > bayer(x, y) else ramp[lo]


class Grid:
    """Griglia di pixel (colore RGB o None = trasparente)."""

    def __init__(self, w: int, h: int, fill=None):
        self.w, self.h = w, h
        self.p = [[fill] * w for _ in range(h)]

    def set(self, x: int, y: int, c) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[y][x] = c

    def setw(self, x: int, y: int, c) -> None:
        """Set con wrap (torus)."""
        self.p[y % self.h][x % self.w] = c

    def get(self, x: int, y: int):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.p[y][x]
        return None

    def getw(self, x: int, y: int):
        return self.p[y % self.h][x % self.w]

    def blit(self, src: "Grid", ox: int, oy: int) -> None:
        for y in range(src.h):
            for x in range(src.w):
                c = src.p[y][x]
                if c is not None:
                    self.set(ox + x, oy + y, c)

    def to_rgba(self) -> bytes:
        out = bytearray()
        for row in self.p:
            for c in row:
                if c is None:
                    out += b"\x00\x00\x00\x00"
                else:
                    out += bytes((c[0], c[1], c[2], 255))
        return bytes(out)


def line_pts(x0: int, y0: int, x1: int, y1: int):
    """Bresenham."""
    pts = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx + dy
    while True:
        pts.append((x0, y0))
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy
    return pts
