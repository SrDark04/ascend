#!/usr/bin/env python3
"""Patrones de movimiento de las ilustraciones de técnica (fuente única).

    python3 tool/illustrations/poses.py          # vista previa + Dart
    python3 tool/illustrations/poses.py --check  # solo comprueba

Cada patrón tiene dos posturas clave (inicio y fin) de una figura
esquemática. La app interpola entre ambas. Este script:
  1. dibuja tool/out/movement_patterns.png para revisarlas;
  2. genera lib/ui/illustrations/movement_poses.g.dart (no editar a mano).

Ángulos en grados, ABSOLUTOS respecto a la vertical (0 = hacia abajo,
90 = hacia delante/derecha, 180 = hacia arriba, -90 = hacia atrás/izquierda),
salvo el tronco: 0 = vertical hacia arriba, 90 = inclinado hacia delante.
Vista lateral: la figura mira a la derecha. Extremidad A = cercana; B = lejana.
"""
import math, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
L = dict(torso=.28, head=.075, headR=.048, ua=.14, fa=.13, th=.19, sh=.19, foot=.065, shoulderW=.075, hipW=.045)
FLOOR = .92

# --- Rig ---------------------------------------------------------------------
def v(angle_from_down, length):
    a = math.radians(angle_from_down)
    return (math.sin(a) * length, math.cos(a) * length)

def add(p, q): return (p[0] + q[0], p[1] + q[1])
def sub(p, q): return (p[0] - q[0], p[1] - q[1])

def solve_side(k):
    """k: dict con root ('feet'|'pelvis'|'hands'|'toes'), ángulos y anclas."""
    t = k.get('torso', 0)
    torso = (math.sin(math.radians(t)) * L['torso'], -math.cos(math.radians(t)) * L['torso'])
    uaA, faA = k.get('ua', 0), k.get('fa', 0)
    uaB, faB = k.get('uaB', uaA), k.get('faB', faA)
    thA, shA = k.get('th', 0), k.get('sh', 0)
    thB, shB = k.get('thB', thA), k.get('shB', shA)
    foot = k.get('foot', 90)  # 90 = pie horizontal hacia delante
    footB = k.get('footB', foot)
    root = k.get('root', 'feet')
    if root == 'pelvis':
        pelvis = k['at']
    elif root == 'feet':
        ankle = k.get('at', (.45, FLOOR - .01))
        pelvis = sub(sub(ankle, v(shA, L['sh'])), v(thA, L['th']))
    elif root == 'toes':
        toe = k.get('at', (.52, FLOOR - .01))
        ankle = sub(toe, v(foot, L['foot']))
        pelvis = sub(sub(ankle, v(shA, L['sh'])), v(thA, L['th']))
    elif root == 'hands':
        hand = k['at']
        neck = sub(sub(hand, v(faA, L['fa'])), v(uaA, L['ua']))
        pelvis = sub(neck, torso)
    neck = add(pelvis, torso)
    head = add(neck, (math.sin(math.radians(t)) * L['head'], -math.cos(math.radians(t)) * L['head']))
    def arm(ua, fa):
        e = add(neck, v(ua, L['ua'])); return e, add(e, v(fa, L['fa']))
    def leg(th, sh, ft):
        kn = add(pelvis, v(th, L['th'])); an = add(kn, v(sh, L['sh'])); return kn, an, add(an, v(ft, L['foot']))
    eA, hA = arm(uaA, faA); eB, hB = arm(uaB, faB)
    kA, aA, tA = leg(thA, shA, foot); kB, aB, tB = leg(thB, shB, footB)
    return dict(head=head, neck=neck, shoulderA=neck, elbowA=eA, handA=hA, shoulderB=neck, elbowB=eB, handB=hB,
                pelvis=pelvis, hipA=pelvis, kneeA=kA, ankleA=aA, toeA=tA, hipB=pelvis, kneeB=kB, ankleB=aB, toeB=tB)

def solve_front(k):
    """Vista frontal: brazos/piernas abiertos simétricos (ángulo hacia fuera)."""
    cx = .5
    pelvis = (cx, k.get('pelvisY', .55))
    neck = (cx, pelvis[1] - L['torso'])
    lift = k.get('shrug', 0)
    head = (cx, neck[1] - L['head'])
    out = {}
    for side, sgn in (('A', 1), ('B', -1)):
        sh = (cx + sgn * L['shoulderW'], neck[1] + .02 - lift)
        ua = k.get('ua', 8); fa = k.get('fa', ua)
        e = add(sh, (sgn * math.sin(math.radians(ua)) * L['ua'], math.cos(math.radians(ua)) * L['ua']))
        h = add(e, (sgn * math.sin(math.radians(fa)) * L['fa'], math.cos(math.radians(fa)) * L['fa']))
        hp = (cx + sgn * L['hipW'], pelvis[1])
        lg = k.get('leg', 3)
        kn = add(hp, (sgn * math.sin(math.radians(lg)) * L['th'], math.cos(math.radians(lg)) * L['th']))
        an = add(kn, (sgn * math.sin(math.radians(lg)) * L['sh'], math.cos(math.radians(lg)) * L['sh']))
        to = add(an, (sgn * .03, 0))
        out.update({f'shoulder{side}': sh, f'elbow{side}': e, f'hand{side}': h, f'hip{side}': hp,
                    f'knee{side}': kn, f'ankle{side}': an, f'toe{side}': to})
    # Apoyar los pies en el suelo
    dy = FLOOR - .01 - max(out['ankleA'][1], out['ankleB'][1])
    out.update(head=head, neck=neck, pelvis=pelvis)
    return {n: (p[0], p[1] + dy) for n, p in out.items()}

# --- Patrones ----------------------------------------------------------------
# props: floor | bench(x0,x1,y) | seat(x0,x1,y) | bar(y) (barra fija) | pad(x0,x1,y)
# anchor: punto de la polea/banda (para equipo polea/banda)
P = {}
def pat(name, view, start, end, props=(), anchor=None, label='', wrist=0):
    # wrist: barrido (grados) de la muñeca; mueve solo la mano, no el antebrazo.
    P[name] = dict(view=view, start=start, end=end, props=list(props), anchor=anchor, label=label, wrist=wrist)

pat('squat', 'side',
    dict(torso=8, ua=25, fa=170, th=0, sh=0),
    dict(torso=42, ua=48, fa=165, th=88, sh=-32), ['floor'], label='Sentadilla')
pat('hinge', 'side',
    dict(torso=2, ua=0, fa=0, th=2, sh=2),
    dict(torso=72, ua=0, fa=0, th=22, sh=8), ['floor'], label='Bisagra de cadera')
pat('lunge', 'side',
    dict(torso=0, ua=0, fa=0, th=18, sh=-4, thB=-18, shB=-30, footB=60, at=(.6, FLOOR - .01)),
    dict(torso=4, ua=0, fa=0, th=82, sh=-6, thB=-8, shB=-88, footB=60, at=(.6, FLOOR - .01)),
    ['floor'], label='Zancada / pierna atrasada')
pat('legPress', 'side',
    dict(root='pelvis', at=(.34, .7), torso=-48, ua=40, fa=40, th=150, sh=60, foot=150),
    dict(root='pelvis', at=(.34, .7), torso=-48, ua=40, fa=40, th=122, sh=122, foot=210),
    [('line', .36, .75, .12, .54, 8)], label='Prensa')
pat('legExtension', 'side',
    dict(root='pelvis', at=(.38, .64), torso=-8, ua=10, fa=40, th=90, sh=0),
    dict(root='pelvis', at=(.38, .64), torso=-8, ua=10, fa=40, th=90, sh=88, foot=170),
    [('seat', .22, .5, .66)], label='Extensión de rodilla')
pat('legCurl', 'side',
    dict(root='pelvis', at=(.5, .62), torso=-90, ua=-95, fa=-100, th=92, sh=92, foot=180),
    dict(root='pelvis', at=(.5, .62), torso=-90, ua=-95, fa=-100, th=92, sh=205, foot=280),
    [('bench', .1, .9, .655)], label='Flexión de rodilla')
pat('hipThrust', 'side',
    dict(at=(.74, FLOOR - .01), torso=-70, ua=30, fa=100, th=115, sh=0),
    dict(at=(.74, FLOOR - .01), torso=-88, ua=30, fa=100, th=90, sh=0),
    ['floor', ('bench', .06, .3, .725)], label='Empuje de cadera')
pat('calfRaise', 'side',
    dict(root='toes', at=(.55, FLOOR - .05), torso=0, ua=0, fa=0, th=0, sh=0, foot=90),
    dict(root='toes', at=(.55, FLOOR - .05), torso=0, ua=0, fa=0, th=0, sh=0, foot=35),
    [('step', .4, .62, FLOOR - .04)], label='Elevación de talones')
pat('horizontalPush', 'side',
    dict(root='pelvis', at=(.66, .6), torso=-90, ua=180, fa=180, th=58, sh=-8),
    dict(root='pelvis', at=(.66, .6), torso=-90, ua=72, fa=178, th=58, sh=-8),
    ['floor', ('bench', .16, .74, .64)], label='Empuje horizontal')
pat('pushUp', 'side',
    dict(root='toes', at=(.08, FLOOR - .01), torso=68, ua=0, fa=0, th=-68, sh=-68, foot=-68),
    dict(root='toes', at=(.08, FLOOR - .01), torso=81, ua=-125, fa=22, th=-81, sh=-81, foot=-81),
    ['floor'], label='Flexión de brazos')
pat('verticalPush', 'side',
    dict(torso=0, ua=20, fa=172, th=0, sh=0),
    dict(torso=0, ua=175, fa=178, th=0, sh=0), ['floor'], label='Empuje vertical')
pat('verticalPull', 'side',
    dict(root='hands', at=(.5, .06), torso=0, ua=178, fa=178, th=14, sh=-70),
    dict(root='hands', at=(.5, .06), torso=-8, ua=25, fa=165, th=18, sh=-70),
    [('bar', .06)], label='Tirón vertical (colgado)')
pat('verticalPullSeated', 'side',
    dict(root='pelvis', at=(.45, .68), torso=-6, ua=172, fa=175, th=90, sh=5),
    dict(root='pelvis', at=(.45, .68), torso=-14, ua=12, fa=165, th=90, sh=5),
    [('seat', .3, .58, .7)], anchor=(.5, .03), label='Tirón vertical (sentado)')
pat('row', 'side',
    dict(torso=68, ua=0, fa=0, th=18, sh=8),
    dict(torso=68, ua=-72, fa=-8, th=18, sh=8), ['floor'], label='Remo inclinado')
pat('rowSeated', 'side',
    dict(root='pelvis', at=(.3, .74), torso=12, ua=88, fa=88, th=88, sh=70),
    dict(root='pelvis', at=(.3, .74), torso=-6, ua=-35, fa=88, th=88, sh=70),
    [('seat', .14, .42, .76)], anchor=(.96, .66), label='Remo sentado')
pat('curl', 'side',
    dict(torso=0, ua=4, fa=4, th=0, sh=0),
    dict(torso=0, ua=12, fa=158, th=0, sh=0), ['floor'], label='Flexión de codo')
pat('tricepsPushdown', 'side',
    dict(torso=12, ua=-4, fa=120, th=0, sh=0),
    dict(torso=12, ua=-4, fa=2, th=0, sh=0), ['floor'], anchor=(.62, .04), label='Extensión de codo (polea)')
pat('tricepsOverhead', 'side',
    dict(torso=0, ua=158, fa=-25, th=0, sh=0),
    dict(torso=0, ua=158, fa=172, th=0, sh=0), ['floor'], label='Extensión de codo sobre la cabeza')
pat('frontRaise', 'side',
    dict(torso=0, ua=4, fa=6, th=0, sh=0),
    dict(torso=0, ua=90, fa=92, th=0, sh=0), ['floor'], label='Elevación frontal')
pat('lateralRaise', 'front', dict(ua=8, fa=10), dict(ua=86, fa=88), ['floor'], label='Elevación lateral')
pat('fly', 'front', dict(ua=82, fa=86), dict(ua=-14, fa=-24), ['floor'], label='Aperturas')
pat('shrug', 'front', dict(ua=6, fa=6, shrug=0), dict(ua=6, fa=6, shrug=.035), ['floor'], label='Encogimiento')
pat('hipAbduction', 'front', dict(ua=10, fa=10, leg=3), dict(ua=10, fa=10, leg=22), ['floor'], label='Abducción de cadera')
pat('hipAdduction', 'front', dict(ua=10, fa=10, leg=22), dict(ua=10, fa=10, leg=3), ['floor'], label='Aducción de cadera')
pat('pullover', 'side',
    dict(root='pelvis', at=(.66, .6), torso=-90, ua=-82, fa=-84, th=58, sh=-8),
    dict(root='pelvis', at=(.66, .6), torso=-90, ua=178, fa=178, th=58, sh=-8),
    ['floor', ('bench', .16, .74, .64)], label='Pullover')
pat('dip', 'side',
    dict(root='hands', at=(.5, .5), torso=6, ua=2, fa=0, th=12, sh=-60),
    dict(root='hands', at=(.5, .5), torso=18, ua=-70, fa=12, th=20, sh=-55),
    [('bars', .5)], label='Fondos')
pat('hangingLegRaise', 'side',
    dict(root='hands', at=(.5, .06), torso=0, ua=178, fa=178, th=6, sh=-45),
    dict(root='hands', at=(.5, .06), torso=-10, ua=178, fa=178, th=92, sh=70),
    [('bar', .06)], label='Elevación de piernas')
pat('crunch', 'side',
    dict(root='pelvis', at=(.55, .86), torso=-88, ua=-170, fa=-120, th=135, sh=30),
    dict(root='pelvis', at=(.55, .86), torso=-55, ua=-160, fa=-110, th=135, sh=30), ['floor'], label='Encogimiento abdominal')
pat('plank', 'side',
    dict(root='toes', at=(.08, FLOOR - .01), torso=79, ua=0, fa=90, th=-79, sh=-79, foot=-79),
    dict(root='toes', at=(.08, FLOOR - .01), torso=80, ua=-2, fa=90, th=-80, sh=-80, foot=-80),
    ['floor'], label='Plancha (isométrico)')
pat('hipExtension', 'side',
    dict(root='pelvis', at=(.48, .5), torso=158, ua=40, fa=140, th=-58, sh=-58, foot=-150),
    dict(root='pelvis', at=(.48, .5), torso=92, ua=40, fa=140, th=-58, sh=-58, foot=-150),
    [('pad', .38, .56, .54), ('block', .02, .22, .72)], label='Extensión de cadera')
pat('swing', 'side',
    dict(torso=62, ua=-15, fa=-20, th=24, sh=10),
    dict(torso=0, ua=88, fa=90, th=0, sh=0), ['floor'], label='Swing')
pat('carry', 'side',
    dict(torso=0, ua=0, fa=0, th=18, sh=0, thB=-16, shB=-22),
    dict(torso=0, ua=0, fa=0, th=-16, sh=-22, thB=18, shB=0), ['floor'], label='Acarreo')
pat('pallofPress', 'side',
    dict(torso=0, ua=12, fa=120, th=4, sh=-4),
    dict(torso=0, ua=88, fa=90, th=4, sh=-4), ['floor'], anchor=(.04, .48), label='Antirrotación')


# --- Patrones añadidos para cubrir todo el seed (1.8) -----------------------------
pat('invertedRow', 'side',
    dict(root='toes', at=(.14, FLOOR - .01), torso=77.7, ua=180, fa=180, th=-77.7, sh=-77.7, foot=-77.7),
    dict(root='toes', at=(.14, FLOOR - .01), torso=66, ua=95, fa=-138, th=-66, sh=-66, foot=-66),
    ['floor', ('bar', .5)], label='Remo invertido')
pat('facePull', 'side',
    dict(torso=0, ua=88, fa=88, th=0, sh=0),
    dict(torso=0, ua=-80, fa=120, th=0, sh=0), ['floor'], anchor=(.96, .2), label='Face pull')
pat('wristCurl', 'side',
    dict(root='pelvis', at=(.42, .62), torso=30, ua=10, fa=80, th=90, sh=0),
    dict(root='pelvis', at=(.42, .62), torso=30, ua=10, fa=80, th=90, sh=0),
    ['floor', ('seat', .24, .52, .66)], label='Flexión de muñeca', wrist=55)
pat('wristRoller', 'side',
    dict(torso=0, ua=88, fa=88, th=0, sh=0),
    dict(torso=0, ua=88, fa=88, th=0, sh=0), ['floor'], label='Rodillo de muñeca', wrist=55)
pat('pinchHold', 'side',
    dict(torso=0, ua=3, fa=3, th=0, sh=0),
    dict(torso=0, ua=3, fa=3, th=0, sh=0), ['floor'], label='Agarre de pinza (isométrico)')
pat('kickbackStanding', 'side',
    dict(root='pelvis', at=(.5, .53), torso=12, ua=35, fa=35, th=0, sh=0, thB=0, shB=0),
    dict(root='pelvis', at=(.5, .53), torso=12, ua=35, fa=35, th=-38, sh=-38, thB=0, shB=0),
    ['floor'], label='Patada de glúteo de pie')
pat('kickbackQuadruped', 'side',
    dict(root='pelvis', at=(.47, .73), torso=73, ua=0, fa=0, th=0, sh=-90, foot=-90, thB=0, shB=-90, footB=-90),
    dict(root='pelvis', at=(.47, .73), torso=73, ua=0, fa=0, th=-95, sh=-175, foot=-175, thB=0, shB=-90, footB=-90),
    ['floor'], label='Patada de glúteo en cuadrupedia')
pat('deadBug', 'side',
    dict(root='pelvis', at=(.55, .86), torso=-88, ua=180, fa=180, th=180, sh=-90),
    dict(root='pelvis', at=(.55, .86), torso=-88, ua=-100, fa=-100, uaB=180, faB=180, th=180, sh=-90, thB=96, shB=96),
    ['floor'], label='Dead bug')
pat('superman', 'side',
    dict(root='pelvis', at=(.57, .84), torso=-88, ua=-92, fa=-92, th=92, sh=92, foot=90),
    dict(root='pelvis', at=(.57, .84), torso=-80, ua=-108, fa=-110, th=108, sh=112, foot=112),
    ['floor'], label='Superman')
pat('turkishGetUp', 'side',
    dict(root='pelvis', at=(.55, .86), torso=-88, ua=180, fa=180, uaB=-72, faB=-60, th=135, sh=30, thB=92, shB=92),
    dict(torso=0, ua=150, fa=165, uaB=8, faB=8, th=0, sh=0), ['floor'], label='Levantamiento turco')
pat('lyingLegRaise', 'side',
    dict(root='pelvis', at=(.55, .86), torso=-88, ua=88, fa=88, th=94, sh=94),
    dict(root='pelvis', at=(.55, .86), torso=-88, ua=88, fa=88, th=172, sh=172), ['floor'], label='Elevación de piernas tumbado')
pat('hollowHold', 'side',
    dict(root='pelvis', at=(.55, .86), torso=-72, ua=-100, fa=-100, th=100, sh=100),
    dict(root='pelvis', at=(.55, .86), torso=-72, ua=-100, fa=-100, th=100, sh=100), ['floor'], label='Posición hueca (isométrico)')
pat('birdDog', 'side',
    dict(root='pelvis', at=(.47, .73), torso=73, ua=0, fa=0, th=0, sh=-90, foot=-90, thB=0, shB=-90, footB=-90),
    dict(root='pelvis', at=(.47, .73), torso=73, ua=0, fa=0, uaB=90, faB=90, th=-95, sh=-95, foot=-95, thB=0, shB=-90, footB=-90),
    ['floor'], label='Pájaro-perro')
pat('lSit', 'side',
    dict(root='hands', at=(.5, .55), torso=0, ua=0, fa=0, th=90, sh=90, foot=90),
    dict(root='hands', at=(.5, .55), torso=0, ua=0, fa=0, th=90, sh=90, foot=90),
    [('bars', .55)], label='L-sit (isométrico)')

# --- Vista previa ------------------------------------------------------------
BONES = [('neck', 'pelvis'), ('shoulderX', 'elbowX'), ('elbowX', 'handX'), ('pelvis', 'kneeX'),
         ('kneeX', 'ankleX'), ('ankleX', 'toeX'), ('neck', 'shoulderX'), ('pelvis', 'hipX'), ('hipX', 'kneeX')]

def pose(name, which):
    p = P[name]; k = p[which]
    return solve_front(k) if p['view'] == 'front' else solve_side(k)

def render_sheet(path):
    from PIL import Image, ImageDraw, ImageFont
    S = 220; cols = 6
    names = list(P)
    rows = (len(names) + cols - 1) // cols
    img = Image.new('RGB', (cols * S * 2 + cols * 10, rows * (S + 30)), (240, 238, 234))
    d = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype(str(ROOT / 'assets/fonts/IBMPlexSans/IBMPlexSans-Medium.ttf'), 14)
    except OSError:
        font = None
    for i, name in enumerate(names):
        r, c = divmod(i, cols)
        for j, which in enumerate(('start', 'end')):
            ox = c * (2 * S + 10) + j * S; oy = r * (S + 30) + 24
            d.rectangle((ox, oy, ox + S - 2, oy + S - 2), fill=(255, 255, 255))
            draw_pose(d, pose(name, which), P[name], ox, oy, S)
        d.text((c * (2 * S + 10) + 4, r * (S + 30) + 4), f"{name}", fill=(0, 0, 0), font=font)
    img.save(path)

def draw_pose(d, pts, pat_, ox, oy, S):
    T = lambda p: (ox + p[0] * S, oy + p[1] * S)
    grey = (200, 196, 190)
    for prop in pat_['props']:
        if prop == 'floor':
            d.line([T((0, FLOOR)), T((1, FLOOR))], fill=grey, width=2)
        elif prop == 'seatReclined':
            d.line([T((.12, .82)), T((.36, .7))], fill=grey, width=8); d.line([T((.12, .82)), T((.02, .56))], fill=grey, width=8)
        elif isinstance(prop, tuple):
            kind = prop[0]
            if kind in ('bench', 'seat', 'pad', 'step', 'block'):
                x0, x1, y = prop[1:]
                d.rectangle([T((x0, y)), T((x1, y + .035))], fill=grey)
            elif kind == 'line':
                x0, y0, x1, y1, w_ = prop[1:]
                d.line([T((x0, y0)), T((x1, y1))], fill=grey, width=w_)
            elif kind == 'bar':
                d.line([T((.2, prop[1])), T((.8, prop[1]))], fill=(120, 120, 120), width=4)
            elif kind == 'bars':
                d.line([T((.3, prop[1])), T((.75, prop[1]))], fill=(120, 120, 120), width=4)
    if pat_['anchor']:
        d.line([T(pts['handA']), T(pat_['anchor'])], fill=(193, 18, 31), width=1)
    w = int(S * .03)
    for side, col in (('B', (170, 170, 175)), ('A', (20, 20, 24))):
        for a, b in BONES:
            a2, b2 = a.replace('X', side), b.replace('X', side)
            d.line([T(pts[a2]), T(pts[b2])], fill=col, width=w)
            for q in (a2, b2):
                x, y = T(pts[q]); d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=col)
    x, y = T(pts['head']); R = L['headR'] * S
    d.ellipse((x - R, y - R, x + R, y + R), fill=(20, 20, 24))

# --- Generación Dart ---------------------------------------------------------
def emit_dart(path):
    joints = ['head', 'neck', 'shoulderA', 'elbowA', 'handA', 'shoulderB', 'elbowB', 'handB', 'pelvis',
              'hipA', 'kneeA', 'ankleA', 'toeA', 'hipB', 'kneeB', 'ankleB', 'toeB']
    def fmt(p): return f'Offset({p[0]:.4f}, {p[1]:.4f})'
    out = ['// GENERADO por tool/illustrations/poses.py — no editar a mano.',
           '// ignore_for_file: lines_longer_than_80_chars', '',
           "part of 'movement_illustration.dart';", '',
           'const _poses = <MovementPattern, _PatternData>{']
    for name, p in P.items():
        props = []
        for prop in p['props']:
            if prop == 'floor': props.append('_Prop.floor()')
            elif prop == 'seatReclined': props.append('_Prop.seatReclined()')
            else:
                kind = prop[0]
                if kind in ('bench', 'seat', 'pad', 'step', 'block'):
                    props.append(f"_Prop.block({prop[1]}, {prop[2]}, {prop[3]})")
                elif kind == 'line':
                    props.append(f"_Prop.line({prop[1]}, {prop[2]}, {prop[3]}, {prop[4]})")
                elif kind == 'bar': props.append(f'_Prop.bar({prop[1]})')
                elif kind == 'bars': props.append(f'_Prop.bars({prop[1]})')
        frames = []
        for which in ('start', 'end'):
            pts = pose(name, which)
            frames.append('[' + ', '.join(fmt(pts[j]) for j in joints) + ']')
        anchor = 'null' if not p['anchor'] else fmt(p['anchor'])
        wrist = f"    wrist: {p['wrist']},\n" if p.get('wrist') else ''
        out.append(f"  MovementPattern.{name}: _PatternData(\n    front: {str(p['view'] == 'front').lower()},\n"
                   f"    start: {frames[0]},\n    end: {frames[1]},\n    props: [{', '.join(props)}],\n    anchor: {anchor},\n{wrist}  ),")
    out.append('};')
    path.write_text('\n'.join(out) + '\n')

if __name__ == '__main__':
    names = list(P)
    problems = [
        (n, w, q, round(x, 2), round(y, 2))
        for n in names for w in ('start', 'end')
        for q, (x, y) in pose(n, w).items()
        if not (-0.02 <= x <= 1.02 and -0.02 <= y <= FLOOR + .02)
    ]
    for p_ in problems:
        print('⚠ fuera del lienzo:', p_)
    if '--check' in sys.argv and problems:
        sys.exit(1)
    print(len(names), 'patrones:', ', '.join(names))
    if '--check' not in sys.argv:
        out = ROOT / 'tool/out'; out.mkdir(parents=True, exist_ok=True)
        render_sheet(out / 'movement_patterns.png')
        print('Vista previa: tool/out/movement_patterns.png')
        dart = ROOT / 'lib/ui/illustrations/movement_poses.g.dart'
        emit_dart(dart)
        print(f'Dart: {dart.relative_to(ROOT)}')
