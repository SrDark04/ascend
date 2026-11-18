#!/usr/bin/env python3
"""Asigna un patrón de movimiento (ilustración) a cada ejercicio del seed.

Las reglas van por palabras del nombre, en orden; la primera que coincide
gana. `None` = sin ilustración (ningún patrón lo representa bien: mejor
nada que una ilustración engañosa). Uso: llamado por build_guides.py.
"""
RULES = [
    # (palabras que deben aparecer todas, patrón)
    (['talones'], 'calfRaise'),
    (['prensa'], 'legPress'),
    (['extensión de cuádriceps'], 'legExtension'),
    (['curl femoral'], 'legCurl'), (['curl nórdico'], 'legCurl'),
    (['hip thrust'], 'hipThrust'), (['puente de glúteo'], 'hipThrust'),
    (['swing'], 'swing'),
    (['peso muerto'], 'hinge'), (['buenos días'], 'hinge'), (['pull-through'], 'hinge'),
    (['cargada'], 'hinge'), (['arrancada'], 'hinge'),
    (['hiperextensiones'], 'hipExtension'), (['extensión lumbar'], 'hipExtension'),
    (['búlgara'], 'lunge'), (['zancada'], 'lunge'), (['subidas al cajón'], 'lunge'),
    (['cosaca'], 'lunge'),
    (['sentadilla'], 'squat'), (['thruster'], 'squat'), (['sissy'], 'squat'),
    (['abducción'], 'hipAbduction'), (['paso lateral'], 'hipAbduction'),
    (['aducción'], 'hipAdduction'), (['copenhague'], None),
    (['pájaro-perro'], None), (['pájaro'], 'lateralRaise'), (['pájaros'], 'lateralRaise'),
    (['aperturas inversas'], 'lateralRaise'), (['separación de banda'], 'lateralRaise'),
    (['aperturas'], 'fly'), (['cruce de poleas'], 'fly'),
    (['face pull'], None), (['remo al mentón'], 'lateralRaise'),
    (['fondos'], 'dip'),
    (['flexiones en pica'], 'verticalPush'), (['pino'], 'verticalPush'),
    (['flexiones'], 'pushUp'),
    (['press militar'], 'verticalPush'), (['press de hombros'], 'verticalPush'),
    (['press arnold'], 'verticalPush'), (['push press'], 'verticalPush'),
    (['press z'], 'verticalPush'), (['press con kettlebell'], 'verticalPush'),
    (['press landmine'], 'verticalPush'),
    (['press francés'], 'tricepsOverhead'), (['press jm'], 'tricepsOverhead'),
    (['sobre la cabeza'], 'tricepsOverhead'),
    (['extensión de tríceps'], 'tricepsPushdown'), (['patada de tríceps'], 'tricepsPushdown'),
    (['press de pecho de pie'], 'pallofPress'), (['press de pecho a una mano en polea'], 'pallofPress'),
    (['press'], 'horizontalPush'),
    (['pullover'], 'pullover'),
    (['dominadas'], 'verticalPull'), (['colgarse'], 'verticalPull'),
    (['jalón'], 'verticalPullSeated'),
    (['remo invertido'], None),
    (['remo', 'polea'], 'rowSeated'), (['remo en máquina'], 'rowSeated'),
    (['remo a una mano en máquina'], 'rowSeated'),
    (['remo'], 'row'),
    (['encogimientos'], 'shrug'),
    (['elevación en y'], 'frontRaise'),
    (['elevaciones laterales'], 'lateralRaise'), (['elevación lateral'], 'lateralRaise'),
    (['elevaciones frontales'], 'frontRaise'),
    (['curl de muñeca'], None), (['rodillo'], None), (['pinza'], None),
    (['curl'], 'curl'),
    (['paseo'], 'carry'),
    (['plancha'], 'plank'), (['escaladores'], 'plank'), (['rueda abdominal'], 'plank'),
    (['elevación de piernas colgado'], 'hangingLegRaise'), (['elevación de rodillas'], 'hangingLegRaise'),
    (['pies a la barra'], 'hangingLegRaise'), (['limpiaparabrisas'], 'hangingLegRaise'),
    (['crunch'], 'crunch'), (['abdominales completos'], 'crunch'), (['giros rusos'], 'crunch'),
    (['pallof'], 'pallofPress'), (['leñador'], 'pallofPress'),
]

def pattern_for(name):
    n = name.lower()
    for words, pattern in RULES:
        if all(w in n for w in words):
            return pattern
    return None
