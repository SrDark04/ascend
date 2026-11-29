#!/usr/bin/env python3
"""Genera assets/guides/exercise_guides_es.json a partir del seed.

    python3 tool/guides/build_guides.py

- patterns: patrón de ilustración para cada ejercicio (assign_patterns.py).
- guides: guías de texto (guides_es.py), indexadas por id del ejercicio.
Falla si una guía nombra un ejercicio inexistente o está incompleta.
"""
import json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
from assign_patterns import is_approximate, pattern_for
from guides_es import G

seed = json.loads((ROOT / 'assets/seeds/exercises.json').read_text())
by_name = {e['name']: e['id'] for e in seed['exercises']}

missing = [n for n in G if n not in by_name]
if missing:
    sys.exit(f'Guías de ejercicios inexistentes: {missing}')
for name, guide in G.items():
    for key, minimum in (('prep', 1), ('steps', 2), ('cues', 1), ('errors', 1)):
        if len(guide[key]) < minimum:
            sys.exit(f'«{name}»: «{key}» necesita al menos {minimum} elementos')

out = {
    'version': 1,
    '_comment': 'Guías de técnica de Ascend (orientativas). Generado por tool/guides/build_guides.py.',
    'patterns': {e['id']: p for e in seed['exercises'] if (p := pattern_for(e['name']))},
    'approximate': [e['id'] for e in seed['exercises'] if pattern_for(e['name']) and is_approximate(e['name'])],
    'guides': {by_name[n]: {k: v for k, v in g.items() if v} for n, g in G.items()},
}
path = ROOT / 'assets/guides/exercise_guides_es.json'
path.parent.mkdir(parents=True, exist_ok=True)
path.write_text(json.dumps(out, ensure_ascii=False, indent=2) + '\n')
print(f"{len(out['approximate'])} con ilustración aproximada")
print(f"{len(out['patterns'])} ejercicios con ilustración, {len(out['guides'])} con guía de texto")
