"""Foglio sprite del protagonista (24x32, 6 colonne x 6 righe).

Righe: 0 Sud (fronte), 1 Nord (schiena), 2 Est (profilo), 3 scavo Sud,
4 scavo Nord, 5 scavo Est. Colonne 0-1 idle, 2-5 camminata; scavo 0-3.
Ancora ai piedi: pixel (12,31). Silhouette neutra (genere non deducibile).
"""
from canvas import Grid, line_pts
from palette import STONE as S, EARTH as E, AMBER as A, METAL as M

FW, FH = 24, 32

SUIT, SUIT_L, SUIT_H, SUIT_D = M[1], M[2], M[3], M[0]
HEL, HEL_H, HEL_S, HEL_D = M[3], M[4], M[5], M[2]
VIS, VIS_G = S[0], S[3]
PACK, PACK_H, PACK_D = S[4], S[5], S[3]
BOOT, BOOT_H, SOLE = S[3], S[4], S[0]
GLOVE, GLOVE_H = E[3], E[4]
LAMP_HI, LAMP_MID, LAMP_BODY = A[5], A[4], A[3]
HANDLE, HANDLE_H = E[3], E[4]
PICK, PICK_H, PICK_D = M[4], M[5], M[3]


def R(g, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g.set(x, y, c)


def P(g, pts, c):
    for (x, y) in pts:
        g.set(x, y, c)


def thick_line(g, a, b, c, c2=None):
    pts = line_pts(a[0], a[1], b[0], b[1])
    for (x, y) in pts:
        g.set(x, y, c2 or c)
        g.set(x + 1, y, c)


def outline(g: Grid):
    add = []
    for y in range(g.h):
        for x in range(g.w):
            if g.p[y][x] is not None:
                continue
            col = None
            if g.get(x, y - 1) is not None:
                col = S[0]          # sotto il corpo: ombra piu' profonda
            elif (g.get(x - 1, y) is not None or g.get(x + 1, y) is not None
                  or g.get(x, y + 1) is not None):
                col = S[1]
            if col:
                add.append((x, y, col))
    for x, y, c in add:
        g.set(x, y, c)


def pick(g, hand, tip):
    """Piccone: manico da `hand` a `tip`; testa perpendicolare centrata su tip."""
    dx, dy = tip[0] - hand[0], tip[1] - hand[1]
    for i, (x, y) in enumerate(line_pts(hand[0], hand[1], tip[0], tip[1])):
        g.set(x, y, HANDLE if i % 3 else HANDLE_H)
    ln = max(abs(dx), abs(dy), 1)
    # perpendicolare quantizzata
    px, py = -dy / ln, dx / ln
    for k in range(-3, 4):
        x = tip[0] + int(round(px * k * 1.0))
        y = tip[1] + int(round(py * k * 1.0))
        if k == -3 or k == 3:
            c = PICK_H if k == 3 else PICK_D
        else:
            c = PICK
        g.set(x, y, c)
    # spessore della testa
    for k in range(-2, 3):
        x = tip[0] + int(round(px * k)) + (0 if abs(py) > 0.5 else 0)
        y = tip[1] + int(round(py * k)) + (1 if abs(px) > 0.5 else 0)
        x2 = x + (1 if abs(px) <= 0.5 else 0)
        if g.get(x, y) is None:
            g.set(x, y, PICK_D)
        if g.get(x2, y) is None and x2 != x:
            g.set(x2, y, PICK_D)


def glove(g, p):
    R(g, p[0], p[1], p[0] + 1, p[1] + 1, GLOVE)
    g.set(p[0], p[1], GLOVE_H)


# ------------------------------------------------------------ fronte / retro
def legs_fb(g, ll, lr, back=False):
    for side, lift in ((0, ll), (1, lr)):
        x0 = 8 if side == 0 else 12
        top = 21
        pb = 26 - lift
        R(g, x0, top, x0 + 3, pb, SUIT)
        if side == 0:
            R(g, x0, top, x0, pb, SUIT_L)
            R(g, x0 + 3, top, x0 + 3, pb, SUIT_D)
        else:
            R(g, x0, top, x0, pb, SUIT_D)
            R(g, x0 + 3, top, x0 + 3, pb, SUIT_L)
        P(g, [(x0 + 1, top + 2), (x0 + 2, top + 2)], SUIT_D)  # ginocchio
        by = 27 - lift
        bx0 = x0 - 1 if side == 0 else x0
        bx1 = x0 + 3 if side == 0 else x0 + 4
        R(g, bx0, by, bx1, by + 3, BOOT)
        R(g, bx0, by, bx1, by, BOOT_H)
        R(g, bx0, by + 3, bx1, by + 3, SOLE)
        g.set(bx0 + (0 if side == 0 else 1), by + 1, BOOT_H)


def head_front(g, dy):
    y0 = 6 + dy
    R(g, 9, y0, 14, y0, HEL)
    P(g, [(9, y0), (10, y0)], HEL_H)
    R(g, 8, y0 + 1, 15, y0 + 1, HEL)
    g.set(8, y0 + 1, HEL_H)
    g.set(9, y0 + 1, HEL_H)
    g.set(15, y0 + 1, HEL_D)
    g.set(14, y0 + 1, HEL_D)
    R(g, 8, y0 + 2, 15, y0 + 2, HEL_D)
    # lampada ambra sulla fronte del casco
    P(g, [(10, y0 + 1), (13, y0 + 1)], LAMP_BODY)
    P(g, [(11, y0 + 1), (12, y0 + 1)], LAMP_HI)
    P(g, [(11, y0 + 2), (12, y0 + 2)], LAMP_MID)
    for y in (y0 + 3, y0 + 4):
        g.set(8, y, HEL)
        g.set(15, y, HEL_D)
        R(g, 9, y, 14, y, VIS)
    g.set(10, y0 + 3, VIS_G)
    g.set(11, y0 + 3, S[2])
    R(g, 8, y0 + 5, 15, y0 + 5, HEL_D)
    R(g, 9, y0 + 5, 14, y0 + 5, SUIT_L)
    P(g, [(11, y0 + 5), (12, y0 + 5)], SUIT_D)
    R(g, 9, y0 + 6, 14, y0 + 6, SUIT_D)


def head_back(g, dy):
    y0 = 6 + dy
    R(g, 9, y0, 14, y0, HEL)
    P(g, [(9, y0), (10, y0), (11, y0)], HEL_H)
    R(g, 8, y0 + 1, 15, y0 + 1, HEL)
    P(g, [(8, y0 + 1), (9, y0 + 1)], HEL_H)
    g.set(15, y0 + 1, HEL_D)
    R(g, 8, y0 + 2, 15, y0 + 4, HEL)
    R(g, 14, y0 + 2, 15, y0 + 4, HEL_D)
    R(g, 8, y0 + 2, 8, y0 + 4, HEL_H)
    R(g, 8, y0 + 2, 15, y0 + 2, HEL_D)
    R(g, 9, y0 + 3, 14, y0 + 3, HEL_D)       # fascia di cinghia
    g.set(11, y0 + 3, M[4])
    g.set(12, y0 + 3, M[4])
    R(g, 8, y0 + 5, 15, y0 + 5, HEL_D)
    R(g, 9, y0 + 6, 14, y0 + 6, SUIT_D)


def torso_front(g, dy, al, ar):
    y1 = 13 + dy
    R(g, 8, y1, 15, y1 + 7, SUIT)
    R(g, 6, y1, 17, y1, SUIT_H)
    R(g, 9, y1 + 1, 14, y1 + 4, SUIT_L)
    R(g, 9, y1 + 1, 11, y1 + 1, SUIT_H)
    R(g, 9, y1 + 1, 9, y1 + 6, S[2])
    R(g, 14, y1 + 1, 14, y1 + 6, S[2])
    R(g, 8, y1 + 5, 15, y1 + 5, S[1])
    P(g, [(11, y1 + 5), (12, y1 + 5)], M[4])
    R(g, 8, y1 + 6, 15, y1 + 7, SUIT_D)
    # braccia
    for x0, off in ((6, al), (16, ar)):
        R(g, x0, y1 + 1 + off, x0 + 1, y1 + 6 + off, SUIT_L)
        R(g, x0 + (0 if x0 == 6 else 1), y1 + 1 + off, x0 + (0 if x0 == 6 else 1), y1 + 5 + off, SUIT_H if x0 == 6 else SUIT)
        glove(g, (x0, y1 + 6 + off))


def torso_back(g, dy, al, ar, pack):
    y1 = 13 + dy
    R(g, 8, y1, 15, y1 + 7, SUIT)
    R(g, 6, y1, 17, y1, SUIT_H)
    R(g, 8, y1 + 6, 15, y1 + 7, SUIT_D)
    py = y1 + 1 + pack
    R(g, 8, py, 15, py + 6, PACK)
    R(g, 8, py, 15, py, PACK_H)
    R(g, 8, py, 8, py + 6, PACK_H)
    R(g, 15, py, 15, py + 6, PACK_D)
    R(g, 8, py + 3, 15, py + 3, PACK_D)      # patta
    P(g, [(10, py + 3), (13, py + 3)], M[3])
    R(g, 8, py + 6, 15, py + 6, S[2])
    g.set(9, py + 1, S[2])
    g.set(14, py + 1, S[2])
    for x0, off in ((6, al), (16, ar)):
        R(g, x0, y1 + 1 + off, x0 + 1, y1 + 6 + off, SUIT_L)
        R(g, x0 + (0 if x0 == 6 else 1), y1 + 1 + off, x0 + (0 if x0 == 6 else 1), y1 + 5 + off, SUIT_H if x0 == 6 else SUIT)
        glove(g, (x0, y1 + 6 + off))


# ------------------------------------------------------------------ profilo
def legs_e(g, near, far):
    """near/far = (xoff, lift). Gamba lontana scura disegnata per prima."""
    for (xo, lift), c0, c1, bc in ((far, SUIT_D, SUIT_D, S[2]), (near, SUIT, SUIT_L, BOOT)):
        x0 = 9 + xo
        pb = 26 - lift
        R(g, x0, 21, x0 + 3, pb, c0)
        R(g, x0, 21, x0, pb, c1)
        by = 27 - lift
        R(g, x0, by, x0 + 5, by + 3, bc)
        R(g, x0, by, x0 + 5, by, BOOT_H if bc == BOOT else S[3])
        R(g, x0, by + 3, x0 + 5, by + 3, SOLE)
        g.set(x0 + 5, by + 1, BOOT_H if bc == BOOT else S[3])
        if c0 == SUIT:
            g.set(x0 + 2, 23, SUIT_D)


def head_e(g, dy):
    y0 = 6 + dy
    R(g, 9, y0, 14, y0, HEL)
    P(g, [(10, y0), (11, y0), (12, y0)], HEL_H)
    R(g, 8, y0 + 1, 15, y0 + 1, HEL)
    P(g, [(9, y0 + 1), (10, y0 + 1)], HEL_H)
    g.set(15, y0 + 1, HEL_D)
    R(g, 8, y0 + 2, 15, y0 + 2, HEL_D)
    for y in (y0 + 3, y0 + 4):
        R(g, 8, y, 11, y, HEL)
        R(g, 8, y, 8, y, HEL_D)
        R(g, 12, y, 15, y, VIS)
    g.set(12, y0 + 3, VIS_G)
    g.set(13, y0 + 3, S[2])
    R(g, 8, y0 + 5, 11, y0 + 5, HEL_D)
    R(g, 12, y0 + 5, 15, y0 + 5, SUIT_L)
    R(g, 9, y0 + 6, 13, y0 + 6, SUIT_D)
    # lampada ambra (davanti)
    g.set(13, y0 + 1, LAMP_BODY)
    P(g, [(14, y0 + 1), (15, y0 + 1)], LAMP_HI)
    P(g, [(15, y0 + 2), (16, y0 + 2)], LAMP_MID)
    g.set(16, y0 + 1, LAMP_BODY)


def torso_e(g, dy, near_arm, far_arm, pack_dy):
    y1 = 13 + dy
    R(g, 9, y1, 14, y1 + 7, SUIT)
    R(g, 9, y1, 14, y1, SUIT_H)
    R(g, 13, y1 + 1, 14, y1 + 5, SUIT_L)
    R(g, 9, y1 + 5, 14, y1 + 5, S[1])
    g.set(13, y1 + 5, M[4])
    R(g, 9, y1 + 6, 14, y1 + 7, SUIT_D)
    # zaino sulle spalle (a sinistra, dietro)
    py = y1 + 1 + pack_dy
    R(g, 5, py, 8, py + 8, PACK)
    R(g, 5, py, 8, py, PACK_H)
    R(g, 5, py, 5, py + 8, PACK_H)
    R(g, 8, py, 8, py + 8, PACK_D)
    R(g, 5, py + 3, 8, py + 3, PACK_D)
    g.set(6, py + 3, M[3])
    R(g, 5, py + 8, 8, py + 8, S[2])
    R(g, 8, y1 + 1, 9, y1 + 2, S[2])


def arm_e(g, shoulder, hand, near):
    c = SUIT_L if near else SUIT_D
    for (x, y) in line_pts(shoulder[0], shoulder[1], hand[0], hand[1]):
        g.set(x, y, c)
        g.set(x + 1, y, c)
    if near:
        for (x, y) in line_pts(shoulder[0], shoulder[1], hand[0], hand[1])[:2]:
            g.set(x, y, SUIT_H)
    glove(g, (hand[0], hand[1]))


# --------------------------------------------------------------- fotogrammi
def frame_walk(d: int, kind: str, i: int) -> Grid:
    """d: 0 Sud, 1 Nord, 2 Est. kind: idle|walk; i: indice fotogramma."""
    g = Grid(FW, FH)
    dy = 0
    ll = lr = 0
    al = ar = 0
    near = (0, 0)
    far = (0, 0)
    pack = 0
    if kind == "idle":
        dy = -1 if i == 1 else 0
        pack = 1 if i == 1 else 0
    else:
        if i == 0:
            ll, al, ar = 2, 1, -1
            near, far = (1, 2), (-2, 0)
        elif i == 1:
            dy = 1
            near, far = (3, 0), (-3, 0)
        elif i == 2:
            lr, al, ar = 2, -1, 1
            near, far = (-2, 0), (1, 2)
        else:
            dy = 1
            near, far = (-3, 0), (3, 0)
        pack = 1 if i in (1, 3) else 0
    if d == 2 and kind == "idle":
        near, far = (1, 0), (-1, 0)
    if d in (0, 1):
        legs_fb(g, ll, lr)
        R(g, 8, 20, 15, 20, SUIT_D)
        if d == 0:
            torso_front(g, dy, al, ar)
            head_front(g, dy)
        else:
            torso_back(g, dy, al, ar, 0)
            head_back(g, dy)
    else:
        legs_e(g, near, far)
        R(g, 9, 20, 14, 20, SUIT_D)
        torso_e(g, dy, 0, 0, pack)
        head_e(g, dy)
        sw = {0: 2, 1: 0, 2: -2, 3: 0}.get(i, 0) if kind == "walk" else 0
        arm_e(g, (10, 14 + dy), (10 - sw, 20 + dy), False)
        arm_e(g, (12, 14 + dy), (12 + sw, 20 + dy), True)
    outline(g)
    return g


# poses scavo: (dy, mano sinistra/lontana, mano destra/vicina, punta)
DIG = {
    0: [  # Sud
        (0, (15, 17), (17, 16), (21, 6)),
        (0, (17, 11), (18, 9), (18, 1)),
        (1, (10, 19), (13, 19), (12, 29)),
        (0, (15, 16), (17, 14), (20, 8)),
    ],
    1: [  # Nord (piccone dietro al corpo)
        (0, (16, 17), (18, 16), (21, 25)),
        (0, (16, 13), (18, 12), (21, 5)),
        (-1, (10, 14), (13, 14), (12, 1)),
        (0, (15, 13), (17, 12), (18, 3)),
    ],
    2: [  # Est
        (0, (12, 18), (14, 16), (6, 5)),
        (0, (13, 12), (14, 11), (11, 1)),
        (1, (14, 19), (16, 18), (22, 27)),
        (0, (13, 16), (15, 14), (19, 7)),
    ],
}


def frame_dig(d: int, i: int) -> Grid:
    g = Grid(FW, FH)
    dy, hl, hr, tip = DIG[d][i]
    if d == 0:
        legs_fb(g, 0, 0)
        R(g, 8, 20, 15, 20, SUIT_D)
        torso_front_dig(g, dy, hl, hr)
        head_front(g, dy)
        pick(g, (hr[0], hr[1]), tip)
        glove(g, hl)
        glove(g, hr)
    elif d == 1:
        pick(g, hr, tip)
        legs_fb(g, 0, 0)
        R(g, 8, 20, 15, 20, SUIT_D)
        torso_back_dig(g, dy, hl, hr)
        head_back(g, dy)
        glove(g, hl)
        glove(g, hr)
    else:
        legs_e(g, (1, 0), (-1, 0))
        R(g, 9, 20, 14, 20, SUIT_D)
        torso_e(g, dy, 0, 0, 0)
        head_e(g, dy)
        arm_e(g, (10, 14 + dy), (hl[0], hl[1]), False)
        pick(g, hr, tip)
        arm_e(g, (12, 14 + dy), (hr[0], hr[1]), True)
    outline(g)
    return g


def _bare_torso_front(g, dy):
    y1 = 13 + dy
    R(g, 8, y1, 15, y1 + 7, SUIT)
    R(g, 6, y1, 17, y1, SUIT_H)
    R(g, 9, y1 + 1, 14, y1 + 4, SUIT_L)
    R(g, 9, y1 + 1, 11, y1 + 1, SUIT_H)
    R(g, 9, y1 + 1, 9, y1 + 6, S[2])
    R(g, 14, y1 + 1, 14, y1 + 6, S[2])
    R(g, 8, y1 + 5, 15, y1 + 5, S[1])
    P(g, [(11, y1 + 5), (12, y1 + 5)], M[4])
    R(g, 8, y1 + 6, 15, y1 + 7, SUIT_D)
    return y1


def torso_front_dig(g, dy, hl, hr):
    y1 = _bare_torso_front(g, dy)
    thick_line(g, (6, y1 + 1), hl, SUIT_L, SUIT_H)
    thick_line(g, (16, y1 + 1), hr, SUIT_L, SUIT)


def torso_back_dig(g, dy, hl, hr):
    y1 = 13 + dy
    R(g, 8, y1, 15, y1 + 7, SUIT)
    R(g, 6, y1, 17, y1, SUIT_H)
    R(g, 8, y1 + 6, 15, y1 + 7, SUIT_D)
    py = y1 + 1
    R(g, 8, py, 15, py + 6, PACK)
    R(g, 8, py, 15, py, PACK_H)
    R(g, 8, py, 8, py + 6, PACK_H)
    R(g, 15, py, 15, py + 6, PACK_D)
    R(g, 8, py + 3, 15, py + 3, PACK_D)
    P(g, [(10, py + 3), (13, py + 3)], M[3])
    R(g, 8, py + 6, 15, py + 6, S[2])
    thick_line(g, (6, y1 + 1), hl, SUIT_L, SUIT_H)
    thick_line(g, (16, y1 + 1), hr, SUIT_L, SUIT)


def build_sheet() -> Grid:
    sheet = Grid(6 * FW, 6 * FH)
    for d in range(3):
        for i in range(2):
            sheet.blit(frame_walk(d, "idle", i), i * FW, d * FH)
        for i in range(4):
            sheet.blit(frame_walk(d, "walk", i), (2 + i) * FW, d * FH)
        for i in range(4):
            sheet.blit(frame_dig(d, i), i * FW, (3 + d) * FH)
    return sheet
