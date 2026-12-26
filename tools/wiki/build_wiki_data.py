"""Builds the game wiki's data from the game's own files and prints it as JSON.

The dashboard server runs this whenever the wiki asks (python -I tools/wiki/build_wiki_data.py),
so the wiki always shows what is in the project right now: change an enemy's .tres and the
wiki changes with it. Hand-written text (locations, story characters, canon labels) lives in
tools/wiki/content.json.
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
sys.dont_write_bytecode = True  # no __pycache__ folder in the project
sys.path.insert(0, HERE)
from tres import read_tres  # noqa: E402


def rel(p):
    return os.path.relpath(p, ROOT).replace('\\', '/')


def res_to_rel(res):
    return res[len('res://'):] if isinstance(res, str) and res.startswith('res://') else res


def ext_path(v):
    return res_to_rel(v['$ext']) if isinstance(v, dict) and '$ext' in v else None


def gd_defaults(script):
    """`@export var name := value` defaults from a GDScript file (numbers, bools, strings)."""
    out = {}
    try:
        text = open(os.path.join(ROOT, script), encoding='utf-8').read()
    except OSError:
        return out
    for m in re.finditer(r'@export[^\n]*?var (\w+)\s*(?::\s*\w+)?\s*:?=\s*([^\n#]+)', text):
        v = m.group(2).strip()
        if v in ('true', 'false'):
            out[m.group(1)] = v == 'true'
        elif re.fullmatch(r'-?\d+', v):
            out[m.group(1)] = int(v)
        elif re.fullmatch(r'-?\d*\.\d+', v):
            out[m.group(1)] = float(v)
        elif re.fullmatch(r'&?"[^"]*"', v):
            out[m.group(1)] = v.lstrip('&').strip('"')
    return out


_item_cache = {}


def item_info(path):
    if not path:
        return None
    if path not in _item_cache:
        try:
            r = read_tres(os.path.join(ROOT, path))['resource']
            _item_cache[path] = {'id': r.get('id', os.path.basename(path)[:-5]), 'name': r.get('display_name', os.path.basename(path)[:-5]),
                                 'flavor': r.get('flavor', ''), 'color': r.get('icon_color', '')}
        except OSError:
            _item_cache[path] = {'id': os.path.basename(path)[:-5], 'name': os.path.basename(path)[:-5], 'flavor': '', 'color': ''}
    return _item_cache[path]


# ---------- where things are referenced (which zone an enemy appears in) ----------

ZONE_RULES = [  # (regex on the referencing file's path, zone id); first match wins
    (r'gullet', 'gullet'),
    (r'outpost', 'outpost'),
    (r'^levels/highcrown|highcrown|/hc_', 'highcrown'),
    (r'^levels/sallow_mire|mire', 'sallow_mire'),
    (r'^levels/tithelands|tithe|camp_raids', 'tithelands'),
    (r'^levels/witch_hunter', 'witch_hunter'),
]


def zone_of(path):
    for rx, z in ZONE_RULES:
        if re.search(rx, path):
            return z
    return None


def reference_index():
    files = []
    for pat in ('levels/**/*.tscn', 'levels/**/*.gd', 'game/world/**/*.gd', 'data/spawns/*.tres'):
        files += glob.glob(os.path.join(ROOT, pat), recursive=True)
    refs = {}
    for f in files:
        try:
            text = open(f, encoding='utf-8', errors='ignore').read()
        except OSError:
            continue
        # The network spawner's list of every enemy scene says nothing about where they live.
        text = re.sub(r'(?m)^_spawnable_scenes = .*$', '', text)
        refs[rel(f)] = set(re.findall(r'res://([\w/.\-]+)', text))
        # Blackthorn Vale's posts name their enemies: "who": "wh_hunter".
        refs[rel(f)] |= {'game/enemies/%s.tscn' % w for w in re.findall(r'"who": "(\w+)"', text)}
    return refs


def zones_for(target, refs, depth=0):
    """Zones whose files reference `target` directly or through spawn tables."""
    found = set()
    for f, rs in refs.items():
        if target not in rs:
            continue
        if f.startswith('data/spawns/') and depth < 2:
            found |= zones_for(f, refs, depth + 1)
        else:
            z = zone_of(f)
            if z:
                found.add(z)
    return found


# ---------- enemies ----------

def family_of(r, eid):
    fac = r.get('faction') or r.get('call_family') or ''
    if fac in ('white_knights',) or eid.startswith(('enemy_wk_', 'enemy_hc_')):
        return 'white_knights'
    if fac == 'dark_ages' or eid.startswith('enemy_da_') or eid == 'enemy_marauder':
        return 'dark_ages'
    if fac == 'mire':
        return 'mire'
    if fac == 'bandits' or eid in ('enemy_harl', 'enemy_hobb'):
        return 'bandits'
    if eid in ('enemy_tallow', 'enemy_acolyte'):
        return 'old_gullet'
    return 'beasts'


def read_enemies(refs):
    defaults = gd_defaults('game/enemies/enemy_data.gd')
    attack_defaults = gd_defaults('game/combat/attack_data.gd')
    scene_of = {}
    for sc in glob.glob(os.path.join(ROOT, 'game/enemies/*.tscn')):
        m = re.search(r'res://(data/enemies/[\w]+\.tres)', open(sc, encoding='utf-8', errors='ignore').read())
        if m:
            scene_of.setdefault(m.group(1), rel(sc))
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/enemies/*.tres'))):
        path = rel(f)
        own = read_tres(f)['resource']
        r = dict(defaults)
        r.update(own)
        eid = r.get('id') or os.path.basename(f)[:-5]
        attacks = []
        for phase2, lst in ((False, r.get('attacks', [])), (True, r.get('phase2_attacks', []))):
            seen = set()  # the same attack can be listed twice in one phase (to weight it); a phase-2 copy is shown separately
            for a in lst:
                if not isinstance(a, dict):
                    continue
                ad = dict(attack_defaults)
                ad.update(a)
                row = {'name': ad.get('display_name', ''), 'damage': ad.get('base_damage'), 'poise': ad.get('base_poise_damage'),
                       'reach': ad.get('reach'), 'telegraph': ad.get('telegraph_time'), 'phase2': phase2}
                key = json.dumps(row, sort_keys=True)
                if key in seen:
                    continue
                seen.add(key)
                attacks.append(row)
        key = os.path.basename(f)[:-5]  # the file name: loot files and portraits use it
        loot = read_enemy_loot(key)
        scene = scene_of.get(path)
        zones = set()
        for t in (path, scene):
            if t:
                zones |= zones_for(t, refs)
        out.append({
            'id': key, 'game_id': eid, 'file': path, 'scene': scene, 'name': r.get('display_name', eid),
            'family': family_of(r, key), 'faction': r.get('faction', ''),
            'named': bool(r.get('named')), 'boss': bool(r.get('boss')),
            'portrait': portrait_for(key),
            'tint': r.get('body_tint', ''),
            'stats': {k: r.get(k) for k in (
                'level', 'max_health', 'armor', 'poise', 'xp', 'walk_speed', 'run_speed', 'turn_speed', 'sight_range',
                'hearing_range', 'aggro_range', 'leash_range', 'attack_range', 'attack_cooldown_min', 'attack_cooldown_max',
                'block_chance', 'counter_chance', 'combo_chance', 'dodge_roll_chance', 'scale', 'phase2_at')},
            'set_in_file': sorted(k for k in own if not isinstance(own[k], (dict, list))),
            'traits': [t for t, on in (
                ('Calls for help', r.get('caller')), ('Shield blocks', (r.get('block_chance') or 0) > 0),
                ('Fights on when allies fall', r.get('martyr_fury')), ('Keeps its distance', (r.get('keep_distance') or 0) > 0),
                ('Ambusher', (r.get('ambush_range') or 0) > 0), ('Two phases', (r.get('phase2_at') or 0) > 0),
                ('Brings adds', bool(r.get('adds_scene')))) if on],
            'attacks': attacks, 'loot': loot, 'zones': sorted(zones),
        })
    return out


def item_stats(path, levels):
    """One line of what a special drop gives at the item levels it drops at (stats grow 10% a level, item_instance.gd)."""
    r = read_tres(os.path.join(ROOT, path))['resource']
    lo, hi = [1.0 + 0.1 * (v - 1) for v in (levels if isinstance(levels, list) else [1, 1])]

    def span(v):
        a, b = int(v * lo + 0.5), int(v * hi + 0.5)
        return str(a) if a == b else '%d–%d' % (a, b)
    out = [{0: 'Common', 1: 'Uncommon', 2: 'Rare', 3: 'Epic', 4: 'Legendary'}[r['min_rarity']]] if r.get('min_rarity') else []
    w = ext_path(r.get('weapon'))
    if w:
        out.append('damage ' + span(read_tres(os.path.join(ROOT, w))['resource'].get('damage', 0)))
    if r.get('armor'):
        out.append('armor ' + span(r['armor']))
    out += ['+%s %s' % (span(v), k) for k, v in (r.get('stats') or {}).items()]
    if r.get('required_level', 1) > 1:
        out.append('for level %d' % r['required_level'])
    if r.get('legendary_text'):
        out.append(r['legendary_text'])
    return ' · '.join(out)


def read_enemy_loot(eid):
    f = os.path.join(ROOT, 'data/loot/enemies', eid + '.tres')
    if not os.path.exists(f):
        return None
    r = read_tres(f)['resource']
    worn = []
    for slot in ('main_hand', 'off_hand', 'head', 'shoulders', 'chest', 'hands', 'legs', 'feet', 'cloak', 'accessory'):
        p = ext_path(r.get(slot))
        if p:
            worn.append({'slot': slot.replace('_', ' '), **item_info(p)})
    extra = []
    for group in ('signature', 'materials', 'consumables'):
        for e in r.get(group, []) or []:
            if isinstance(e, dict) and ext_path(e.get('item')):
                cnt = e.get('count')
                extra.append({'group': group, 'first_time': bool(e.get('first_time_flag')),
                              'stats': item_stats(ext_path(e.get('item')), r.get('item_level')) if group == 'signature' else '', 'chance': e.get('chance', 0.1), 'count': cnt if isinstance(cnt, list) else None,
                              **item_info(ext_path(e.get('item')))})
    return {'file': rel(f), 'worn': worn, 'drops': extra, 'coins': r.get('coins'), 'souls': r.get('souls'), 'item_level': r.get('item_level')}


def portrait_for(eid):
    for ext in ('png', 'jpg', 'webp'):
        p = 'tools/wiki/portraits/%s.%s' % (eid, ext)
        if os.path.exists(os.path.join(ROOT, p)):
            return p
    return None


# ---------- classes, subclasses, factions ----------

def read_classes():
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/classes/*.tres'))):
        r = read_tres(f)['resource']
        out.append({
            'id': r.get('id'), 'file': rel(f), 'name': r.get('display_name'), 'role': r.get('role', ''),
            'description': r.get('description', ''), 'color': r.get('resource_color', ''),
            'portrait': portrait_for(r.get('id', '')),
            'stats': {k: r.get(k) for k in ('strength', 'agility', 'intellect', 'vitality', 'armor')},
            'per_level': {k: r.get(k + '_per_level') for k in ('strength', 'agility', 'intellect', 'vitality', 'armor')},
            'passive': {'name': r.get('passive_name', ''), 'text': r.get('passive_description', '')},
            'abilities': [{'name': a.get('display_name', ''), 'text': a.get('description', ''), 'level': a.get('unlock_level')}
                          for a in r.get('abilities', []) if isinstance(a, dict)],
            'talents': [{'name': t.get('display_name', ''), 'text': t.get('description', '')}
                        for t in r.get('talents', []) if isinstance(t, dict)],
            'start_gear': [item_info(ext_path(i))['name'] for i in r.get('starting_items', []) if ext_path(i)],
        })
    return out


def read_subclasses():
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/subclasses/*.tres'))):
        r = read_tres(f)['resource']
        out.append({k: r.get(k, '') for k in ('id', 'display_name', 'primary_class', 'tagline', 'identity', 'weapon_specialties',
                                               'progression_direction', 'passive_name', 'passive_description', 'planned_abilities',
                                               'available', 'faction', 'initiation_title', 'initiation_story')}
                   | {'file': rel(f), 'abilities': [a.get('display_name', '') for a in r.get('abilities', []) if isinstance(a, dict)]})
    return out


def read_factions():
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/factions/*.tres'))):
        r = read_tres(f)['resource']
        out.append({k: r.get(k, '') for k in ('id', 'display_name', 'tagline', 'description', 'claim', 'truth', 'look', 'color')}
                   | {'file': rel(f), 'subclasses': r.get('associated_subclasses', [])})
    return out


def doc_list():
    docs = []
    for p in sorted(glob.glob(os.path.join(ROOT, '*.md'))) + sorted(glob.glob(os.path.join(ROOT, 'docs', '**', '*.md'), recursive=True)):
        r = rel(p)
        try:
            first = open(p, encoding='utf-8').readline().strip().lstrip('# ').strip()
        except OSError:
            first = r
        docs.append({'path': r, 'title': first or r})
    return docs


def main():
    refs = reference_index()
    content = json.load(open(os.path.join(HERE, 'content.json'), encoding='utf-8'))
    data = {
        'enemies': read_enemies(refs),
        'classes': read_classes(),
        'subclasses': read_subclasses(),
        'factions': read_factions(),
        'docs': doc_list(),
        'content': content,
    }
    sys.stdout.reconfigure(encoding='utf-8')
    json.dump(data, sys.stdout, ensure_ascii=False)


if __name__ == '__main__':
    main()
