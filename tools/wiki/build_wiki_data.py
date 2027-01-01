"""Builds the game wiki's data from the game's own files and prints it as JSON.

The dashboard server runs this whenever the wiki asks (python -I tools/wiki/build_wiki_data.py),
so the wiki always shows what is in the project right now: change an enemy's .tres and the
wiki changes with it. Hand-written text (locations, story characters, canon labels) lives in
tools/wiki/content.json.
"""
import ast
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
        text = open(os.path.join(ROOT, script), encoding='utf-8', errors='replace').read()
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
        elif re.fullmatch(r'Vector2i?\([^()]*\)', v):
            out[m.group(1)] = [float(x) if '.' in x else int(x) for x in v[v.index('(') + 1:-1].split(',')]
        elif re.fullmatch(r'PackedFloat32Array\(\[[^\]]*\]\)', v):
            out[m.group(1)] = [float(x) for x in v[v.index('[') + 1:v.index(']')].split(',') if x.strip()]
    for m in re.finditer(r'@export[^\n]*?var (\w+)\s*:?=\s*(\{[^{}]*\})', text):  # plain dictionaries, which may span lines
        try:
            out[m.group(1)] = json.loads(re.sub(r',\s*\}', '}', m.group(2)))
        except ValueError:
            pass
    return out


# ---------- items ----------

SLOTS = ['Material', 'Head', 'Shoulders', 'Chest', 'Hands', 'Legs', 'Feet', 'Cloak', 'Neck', 'Ring',
         'Main hand', 'Off hand', 'Two-handed', 'Consumable']  # ItemData.Slot, in order (NONE = a material)
CATEGORY = {0: 'materials', 8: 'jewelry', 9: 'jewelry', 10: 'weapons', 11: 'shields', 12: 'weapons', 13: 'consumables'}
STATUS = ['', 'Bleed', 'Poison', 'Frost']  # Effects.Status, in order
RARITY = ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary']
SELL_MULT = [1.0, 1.6, 3.0, 6.0, 12.0]  # ItemInstance.sell_value(), per rarity
_items = {}  # path -> item, filled by read_items()


def load_res(v):
    """The resource a value points at: an ExtResource is read from its file, a SubResource is already a dict."""
    p = ext_path(v)
    if p:
        try:
            return read_tres(os.path.join(ROOT, p))['resource']
        except OSError:
            return {}
    return v if isinstance(v, dict) else {}


def attack_speed(weapon, attack_defaults):
    """Same sum as ItemInstance.attack_speed()."""
    combo = [dict(attack_defaults, **load_res(a)) for a in weapon.get('light_combo', [])]
    if not combo:
        return ''
    pace = sum(a['anim_speed'] / max(a['end_time'], 0.1) for a in combo) / len(combo)
    return 'Fast' if pace >= 1.3 else 'Average' if pace >= 0.95 else 'Slow'


def read_items():
    defaults = gd_defaults('game/items/item_data.gd')
    weapon_defaults = gd_defaults('game/combat/weapon_data.gd')
    shield_defaults = gd_defaults('game/combat/shield_data.gd')
    attack_defaults = gd_defaults('game/combat/attack_data.gd')
    icons = {os.path.basename(p)[:-4]: rel(p) for p in glob.glob(os.path.join(ROOT, 'assets/equipment/InventoryIcons/*/*.png'))}
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/items/**/*.tres'), recursive=True)):
        r = dict(defaults)
        r.update(read_tres(f)['resource'])
        key = os.path.basename(f)[:-5]
        slot = r.get('slot') or 0
        rarity = 0 if slot in (0, 13) else r['min_rarity']  # ItemDB.make_item: materials and consumables are always Common
        item = {
            'id': key, 'file': rel(f), 'name': r['display_name'], 'flavor': r['flavor'], 'slot': SLOTS[slot],
            'category': CATEGORY.get(slot, 'armor'), 'icon': ext_path(r.get('icon')) or icons.get(key), 'color': r.get('icon_color', ''),
            'weight': r['weight'], 'value': r['value'], 'level': r['required_level'], 'tier': r['tier'], 'min_rarity': rarity,
            'sells': max(1, round(r['value'] * SELL_MULT[rarity])),
            'armor': r['armor'], 'stats': r.get('stats') or {}, 'stack': r['stack_max'], 'use': r['use_effect'], 'use_amount': r['use_amount'],
            'legendary': r['legendary_text'], 'weapon': None, 'shield': None, 'sources': [],
        }
        if r.get('weapon'):
            w = dict(weapon_defaults, **load_res(r['weapon']))
            item['weapon'] = {k: w[k] for k in ('damage', 'poise_damage', 'crit_chance', 'crit_multiplier', 'sneak_multiplier', 'block_reduction',
                                                'scaling_strength', 'scaling_agility', 'scaling_intellect', 'armor_pierce')}
            item['weapon'].update(speed=attack_speed(w, attack_defaults), status=STATUS[w.get('status') or 0], status_amount=w['status_amount'])
        if r.get('shield'):
            sh = dict(shield_defaults, **load_res(r['shield']))
            item['shield'] = {k: sh[k] for k in ('block_reduction', 'stamina_per_damage', 'parry_window')}
        # What ItemDB's general pool can hand out: any gear that isn't Legendary-only.
        item['random_gear'] = item['category'] in ('weapons', 'shields', 'armor', 'jewelry') and item['min_rarity'] < 4
        _items[rel(f)] = item


def item_info(path):
    """The few facts about an item that a drop line shows."""
    it = _items.get(path)
    if not it:
        name = os.path.basename(path)[:-5]
        return {'id': None, 'name': name, 'flavor': '', 'color': '', 'icon': None}
    return {k: it[k] for k in ('id', 'name', 'flavor', 'color', 'icon')}


def add_source(path, **source):
    if path in _items and source not in _items[path]['sources']:
        _items[path]['sources'].append(source)


def read_entries(entries, group):
    """LootEntry lines: an item, its own chance and how many."""
    d = gd_defaults('game/items/loot_entry.gd')
    out = []
    for e in entries or []:
        e = dict(d, **e) if isinstance(e, dict) else {}
        p = ext_path(e.get('item'))
        if p:
            it = _items.get(p) or {}
            rarity = 0 if it.get('category') in ('materials', 'consumables') else max(e['rarity'], it.get('min_rarity', 0))
            out.append({'group': group, 'path': p, 'chance': e['chance'], 'count': e['count'], 'rarity': RARITY[rarity],
                        'first_time': bool(e.get('first_time_flag')), **item_info(p)})
    return out


def read_table(path):
    """A LootTable: fixed lines, always-drops, and whether it also hands out random gear."""
    r = dict(gd_defaults('game/items/loot_table.gd'), **load_res({'$ext': 'res://' + path}))
    always = [{'group': 'always', 'path': ext_path(i), 'chance': 1.0, 'count': [1, 1],
               'rarity': RARITY[(_items.get(ext_path(i)) or {}).get('min_rarity', 0)], **item_info(ext_path(i))}
              for i in r.get('always', []) if ext_path(i)]
    return {'file': path, 'drops': always + read_entries(r.get('entries'), 'special'), 'random_chance': r['drop_chance'],
            'random_count': r['item_count'], 'coins': r['coins'], 'coins_chance': r['coins_chance'], 'souls': r['souls'], 'item_level': r['item_level']}


def read_chests():
    """Chests placed in the levels: any node with `table = <a loot table>`."""
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, 'levels/**/*.tscn'), recursive=True)):
        text = open(f, encoding='utf-8', errors='ignore').read()
        ext = dict((i, p) for p, i in re.findall(r'\[ext_resource [^\n]*?path="res://(data/loot/[^"]+)" id="([^"]+)"', text))
        if not ext:
            continue
        for name, body in scene_nodes(text):
            m = re.search(r'(?m)^table = ExtResource\("([^"]+)"\)', body)
            if m and m.group(1) in ext:
                label = nice_name(re.sub(r'^Chest(?=[A-Z])', '', name))
                out.append({'name': label, 'zone': zone_of(rel(f)), 'at': node_spot(body), **read_table(ext[m.group(1)])})
    for c in out:
        for d in c['drops']:
            add_source(d['path'], kind='chest', zone=c['zone'], name=c['name'], chance=d['chance'], rarity=d['rarity'])
    return out


def read_vendors():
    out = []
    d = gd_defaults('game/items/vendor_data.gd')
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/vendors/*.tres'))):
        r = dict(d, **read_tres(f)['resource'])
        currency = 'souls' if r.get('currency') else 'coins'
        goods = [ext_path(i) for i in r.get('always', []) if ext_path(i)]
        for p in goods:
            price = max(1, round(_items[p]['value'] * r['price_mult'])) if p in _items else None
            add_source(p, kind='vendor', name=r['display_name'], price=price, currency=currency)
        out.append({'name': r['display_name'], 'file': rel(f), 'greeting': r['greeting'], 'currency': currency, 'gear_count': r['gear_count'],
                    'gear_item_level': r['gear_item_level'], 'buys': r['buys_items'], 'always': [item_info(p) for p in goods]})
    return out


# ---------- where things are referenced (which zone an enemy appears in) ----------

ZONE_RULES = [  # (regex on the referencing file's path, zone id); first match wins
    (r'gullet', 'gullet'),
    (r'outpost', 'outpost'),
    (r'^levels/highcrown|highcrown|/hc_', 'highcrown'),
    (r'^levels/sallow_mire|mire', 'sallow_mire'),
    (r'^levels/tithelands|tithe|camp_raids', 'tithelands'),
    (r'^levels/witch_hunter', 'witch_hunter'),
]
# The Watcher has no post: the spawn director sends him after players in any of these.
ROAMS = {'enemy_watcher': ['tithelands', 'highcrown', 'sallow_mire', 'witch_hunter']}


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
        if re.match(r'levels/sallow_mire/(fort|wickweir)/', rel(f)):
            continue  # these borrow other enemies' files for their own witches: read_script_enemies
        try:
            text = open(f, encoding='utf-8', errors='ignore').read()
        except OSError:
            continue
        # The network spawner's list of every enemy scene says nothing about where they live.
        text = re.sub(r'(?m)^_spawnable_scenes = .*$', '', text)
        refs[rel(f)] = set(re.findall(r'res://([\w/.\-]+)', text))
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


# ---------- who stands where ----------

def scene_nodes(text):
    """(node name, its property lines) for every node in a .tscn."""
    return re.findall(r'(?m)^\[node name="([^"]+)"[^\n]*\]\n((?:(?!\[).*\n?)*)', text)


def node_spot(body):
    """A node's own position [x, y, z] in metres (x = east, z = south)."""
    m = re.search(r'(?m)^transform = Transform3D\(([^)]*)\)', body) or re.search(r'(?m)^position = Vector3\(([^)]*)\)', body)
    return [round(float(v), 1) for v in m.group(1).split(',')[-3:]] if m else [0.0, 0.0, 0.0]


def nice_name(name):
    """OutpostGateBowW -> Outpost Gate Bow W; B01_Yard_Sword -> Yard Sword."""
    return re.sub(r'(?<=[a-z])(?=[A-Z0-9])|(?<=[A-Z])(?=[A-Z][a-z])', ' ', re.sub(r'^B\d+_', '', name)).replace('_', ' ')


def ext_resources(text):
    out = {}
    for line in re.findall(r'(?m)^\[ext_resource [^\n]*', text):
        p, i = re.search(r'path="res://([^"]+)"', line), re.search(r' id="([^"]+)"', line)
        if p and i:
            out[i.group(1)] = p.group(1)
    return out


def read_places(enemy_of_scene):
    """Spawn points (SpawnPoint) and shrines in the levels, with who can appear at each point and how likely."""
    posts, shrines, tables = [], [], {}

    def table(path):
        if path not in tables:
            r = load_res({'$ext': 'res://' + path})
            scenes, weights, counts = (r.get(k) or [] for k in ('scenes', 'weights', 'counts'))
            weights = [weights[i] if i < len(weights) else 1.0 for i in range(len(scenes))]
            pairs = [counts[i * 2:i * 2 + 2] for i in range(len(counts) // 2)] if counts and not isinstance(counts[0], list) else counts
            tables[path] = [{'enemy': enemy_of_scene.get(ext_path(sc)), 'chance': w / (sum(weights) or 1.0),
                             'count': [int(c) for c in pairs[i]] if i < len(pairs) else [1, 1]}
                            for i, (sc, w) in enumerate(zip(scenes, weights))]
            tables[path] = [t for t in tables[path] if t['enemy'] and t['chance'] > 0 and t['count'][1] > 0]
        return tables[path]
    for f in sorted(glob.glob(os.path.join(ROOT, 'levels/**/*.tscn'), recursive=True)):
        zone = zone_of(rel(f))
        if not zone or '/sandbox/' in rel(f):
            continue
        text = open(f, encoding='utf-8', errors='ignore').read()
        if 'shrine_name' not in text and 'spawn_point.gd' not in text:
            continue
        ext = ext_resources(text)
        for name, body in scene_nodes(text):
            refs = {k: ext.get(i) for k, i in re.findall(r'(?m)^(\w+) = ExtResource\("([^"]+)"\)', body)}
            props = dict(re.findall(r'(?m)^(\w+) = "?([^"\n]*)"?$', body))
            if 'shrine_name' in props:
                shrines.append({'name': props['shrine_name'], 'zone': zone, 'at': node_spot(body)})
            if not (refs.get('script') or '').endswith('spawn_point.gd') or not refs.get('table'):
                continue
            # The Outpost's points are in the Tithelands scene and go by name.
            z = 'outpost' if zone == 'tithelands' and re.match(r'Outpost|Breach|Checkpoint|GateTower', name) else zone
            special = enemy_of_scene.get(refs.get('named_scene'))
            named_chance = float(props.get('named_chance', 0.05)) if special else 0.0
            who = [dict(t, chance=t['chance'] * (1 - named_chance)) for t in table(refs['table'])]
            if special:
                who.append({'enemy': special, 'chance': named_chance, 'count': [1, 1]})
            if who:
                posts.append({'name': nice_name(name), 'zone': z, 'at': node_spot(body), 'who': who, 'min_players': int(props.get('min_players', 1)),
                              'does': 'patrols' if re.search(r'(?m)^patrol = PackedVector3Array\([^)]', body) else
                              {'watch': 'keeps watch', 'sneak': 'sneaks', 'sneak_watch': 'sneaks'}.get(props.get('post'), '')})
    vale_posts(enemy_of_scene, posts, shrines)
    return posts, shrines


def vale_posts(enemy_of_scene, posts, shrines):
    """Blackthorn Vale places its enemies from a list in its script (POSTS), in map metres: x east, y north from the south-west corner."""
    text = open(os.path.join(ROOT, 'levels/witch_hunter/vale.gd'), encoding='utf-8').read()

    def spot(x, y):
        return [round(x - 180.0, 1), 0.0, round(180.0 - y, 1)]
    for row in re.findall(r'(?m)^\t\{"node": .*(?:\n\t\t\t.*)*', text):
        node, who = (re.search(r'"%s": "([^"]+)"' % k, row).group(1) for k in ('node', 'who'))
        pairs = {k: (float(a), float(b)) for k, a, b in re.findall(r'"(at|count)": Vector2\(([\d.]+), ([\d.]+)\)', row)}
        chance = re.search(r'"chance": ([\d.]+)', row)
        enemy = enemy_of_scene.get('game/enemies/%s.tscn' % who)
        if enemy:
            posts.append({'name': nice_name(node), 'zone': 'witch_hunter', 'at': spot(*pairs['at']), 'min_players': 1,
                          'who': [{'enemy': enemy, 'chance': float(chance.group(1)) if chance else 1.0, 'count': [int(v) for v in pairs.get('count', (1, 1))]}],
                          'does': 'only at night' if '"night": true' in row else 'patrols' if '"patrol"' in row else 'keeps watch' if '"post": "watch"' in row else ''})
    layout = json.load(open(os.path.join(ROOT, 'levels/witch_hunter/source/layout.json'), encoding='utf-8'))
    shrines += [{'name': sh['title'], 'zone': 'witch_hunter', 'at': spot(sh['x'], sh['y'])} for sh in layout.get('shrines', [])]


# ---------- enemies ----------

STATS = ('level', 'max_health', 'armor', 'poise', 'xp', 'walk_speed', 'run_speed', 'turn_speed', 'sight_range',
         'hearing_range', 'aggro_range', 'leash_range', 'attack_range', 'attack_cooldown_min', 'attack_cooldown_max',
         'block_chance', 'counter_chance', 'combo_chance', 'dodge_roll_chance', 'scale', 'phase2_at')


def family_of(r, eid):
    fac = r.get('faction') or r.get('call_family') or ''
    if fac in ('white_knights',) or eid.startswith(('enemy_wk_', 'enemy_hc_')):
        return 'white_knights'
    if fac == 'dark_ages' or eid.startswith('enemy_da_') or eid == 'enemy_marauder':
        return 'dark_ages'
    if fac == 'mire':
        return 'mire'
    if fac == 'coven':
        return 'coven'
    if fac == 'none':
        return 'loners'
    if fac == 'bandits' or eid in ('enemy_harl', 'enemy_hobb'):
        return 'bandits'
    if eid in ('enemy_tallow', 'enemy_acolyte'):
        return 'old_gullet'
    return 'beasts'


def attack_tags(a):
    """How to answer an attack and what else it does, from AttackData's own fields."""
    if a.get('grip'):
        return ['Charges its next attack']
    if a['burst_radius'] > 0:  # StoneBurst: rings marked on the ground, spikes a moment later
        return ['Get off the ring'] + (['%d rings' % a['burst_waves']] if a['burst_waves'] > 1 else [])
    tags = ['Dodge it' if a['unblockable'] else 'Block or parry' if a['parryable'] else 'Block only']
    if a['projectile_speed'] > 0:
        tags.append('Ranged, %g m' % a['projectile_range'])
    if a.get('status') and a['status_amount'] > 0:
        tags.append('%s %g' % (STATUS[a['status']], a['status_amount']))
    if a['slow'] > 0:
        tags.append('Slows %d%% for %g s' % (round(a['slow'] * 100), a['slow_time']))
    if a['fire_radius'] > 0:
        tags.append('Burning ground %g s' % a['fire_time'])
    return tags


def look_rows(paths):
    """Each look: its picture and the gear it carries. The outfit's name comes from its model file."""
    out = []
    for p in paths:
        r = load_res({'$ext': 'res://' + p})
        key = os.path.basename(p)[:-5]
        pic = 'tools/wiki/portraits/looks/%s.png' % key
        outfit = re.sub(r'(?i)^(BD_)?WK_|\.scn$', '', os.path.basename(ext_path(r.get('outfit')) or '')).replace('_', ' ')
        gear = [item_info(ext_path(r[s])) for s in ('main_hand', 'off_hand', 'chest', 'hands', 'legs', 'feet') if ext_path(r.get(s))]
        out.append({'id': key, 'name': outfit.capitalize(), 'gear': gear, 'portrait': pic if os.path.exists(os.path.join(ROOT, pic)) else None})
    return out


def read_enemies(refs):
    defaults = gd_defaults('game/enemies/enemy_data.gd')
    attack_defaults = gd_defaults('game/combat/attack_data.gd')
    scene_of = {}
    for sc in glob.glob(os.path.join(ROOT, 'game/enemies/*.tscn')):
        m = re.search(r'res://(data/enemies/[\w]+\.tres)', open(sc, encoding='utf-8', errors='ignore').read())
        if m:
            scene_of.setdefault(m.group(1), rel(sc))
    # Godot leaves a value out of the file when it equals the script's default, so start from those.
    rules = dict(gd_defaults('game/items/enemy_loot_rules.gd'), **load_res({'$ext': 'res://data/balance/enemy_loot_rules.tres'}))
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
                       'reach': ad.get('reach'), 'telegraph': ad.get('telegraph_time'), 'phase2': phase2, 'tags': attack_tags(ad)}
                if not ad['base_damage'] and ad['burst_radius'] > 0:
                    row['damage'] = ad['burst_damage']  # the blow itself does nothing: the spikes do
                key = json.dumps(row, sort_keys=True)
                if key in seen:
                    continue
                seen.add(key)
                attacks.append(row)
        key = os.path.basename(f)[:-5]  # the file name: loot files and portraits use it
        loot = read_enemy_loot(key, [load_res(k) for k in r.get('looks', [])], rules)
        for d in (loot['worn'] + loot['drops']) if loot else []:
            if d['chance'] > 0:
                add_source(d['path'], kind='enemy', id=key, name=r.get('display_name', eid), chance=d['chance'], rarity=d.get('rarity', ''),
                           how='own gear' if d.get('slot') else d['group'])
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
            'stats': {k: r.get(k) for k in STATS},
            'set_in_file': sorted(k for k in own if not isinstance(own[k], (dict, list))),
            'traits': [t for t, on in (
                ('Calls for help', r.get('caller')), ('Shield blocks', (r.get('block_chance') or 0) > 0),
                ('Fights on when allies fall', r.get('martyr_fury')), ('Keeps its distance', (r.get('keep_distance') or 0) > 0),
                ('Ambusher', (r.get('ambush_range') or 0) > 0), ('Two phases', (r.get('phase2_at') or 0) > 0),
                ('Brings adds', bool(r.get('adds_scene')))) if on],
            'attacks': attacks, 'loot': loot, 'zones': sorted(zones), 'looks': look_rows([ext_path(k) for k in r.get('looks', []) if ext_path(k)]),
        })
    return out


LOOT_SLOTS = ('main_hand', 'off_hand', 'head', 'shoulders', 'chest', 'hands', 'legs', 'feet', 'cloak', 'accessory')


def dressed_for(r, look):
    """The gear an enemy carries in one of its looks (same swaps as EnemyLook.loot())."""
    gear = {s: ext_path(r.get(s)) for s in LOOT_SLOTS}
    if look:
        if not look.get('keep_main_hand'):
            gear['main_hand'] = ext_path(look.get('main_hand'))
            if not look.get('keep_off_hand'):
                gear['off_hand'] = ext_path(look.get('off_hand'))
        gear.update(head=None, shoulders=None, cloak=None)
        gear.update({s: ext_path(look.get(s)) for s in ('chest', 'hands', 'legs', 'feet')})
    return {s: p for s, p in gear.items() if p}


def item_stats(path, levels):
    """One line of what a special drop gives at the item levels it drops at (stats grow 10% a level, item_instance.gd)."""
    r = read_tres(os.path.join(ROOT, path))['resource']
    lo, hi = [1.0 + 0.1 * (v - 1) for v in (levels if isinstance(levels, list) else [1, 1])]

    def span(v):
        a, b = int(v * lo + 0.5), int(v * hi + 0.5)
        return str(a) if a == b else '%d–%d' % (a, b)
    out = []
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


def read_enemy_loot(eid, looks, rules):
    f = os.path.join(ROOT, 'data/loot/enemies', eid + '.tres')
    if not os.path.exists(f):
        return None
    r = dict(gd_defaults('game/items/enemy_loot.gd'), **read_tres(f)['resource'])
    tier = r.get('tier') or 0

    def chance(field):  # -1 means "use the rules file's number for this tier"
        return r[field] if r[field] >= 0 else rules[field][min(tier, len(rules[field]) - 1)]
    # One piece at most per roll, picked by slot weight; with several looks the chance is their average.
    gear_chance = min(1.0, chance('equipment_chance') + chance('uncommon_chance')) if r.get('kind') != 1 else 0.0
    weights = rules.get('slot_weights', {})
    outfits = [dressed_for(r, k) for k in (looks or [None])] if r.get('kind') != 1 else []
    worn = {}
    for gear in outfits:
        total = sum(weights.get(s, 1.0) for s in gear) or 1.0
        for s, p in gear.items():
            w = worn.setdefault((s, p), {'slot': s.replace('_', ' '), 'path': p, 'chance': 0.0, 'looks': 0, **item_info(p)})
            w['chance'] += min(1.0, gear_chance * r['max_equipment'] * weights.get(s, 1.0) / total) / len(outfits)
            w['looks'] += 1
    worn = sorted(worn.values(), key=lambda w: LOOT_SLOTS.index(w['slot'].replace(' ', '_')))
    drops = read_entries(r.get('signature'), 'special')
    for d in drops:
        d['stats'] = item_stats(d['path'], list(r['item_level']))
    table = read_table(ext_path(r['signature_table'])) if ext_path(r.get('signature_table')) else None
    if table:
        drops += table['drops']
    drops += read_entries(r.get('materials'), 'materials') + read_entries(r.get('consumables'), 'consumables')
    money = {k: list(r[k]) for k in ('coins', 'souls')}
    coins_chance = chance('coins_chance')
    if table:
        money['souls'] = [a + b for a, b in zip(money['souls'], table['souls'])]
        if not coins_chance:
            money['coins'], coins_chance = table['coins'], table['coins_chance']
    return {'file': rel(f), 'worn': worn, 'outfits': len(outfits), 'gear_chance': gear_chance, 'uncommon_chance': chance('uncommon_chance'),
            'drops': drops, 'coins': money['coins'] if coins_chance else None, 'coins_chance': coins_chance, 'souls': money['souls'],
            'item_level': r['item_level']}


def portrait_for(eid):
    for ext in ('png', 'jpg', 'webp'):
        p = 'tools/wiki/portraits/%s.%s' % (eid, ext)
        if os.path.exists(os.path.join(ROOT, p)):
            return p
    return None


# ---------- enemies made in a script (the Mire's two dungeons) ----------

def gd_value(text):
    """A number, string, list or Vector2i written in GDScript."""
    text = re.sub(r'&"', '"', text.split('#')[0].strip())
    text = re.sub(r'Vector2i?\(([^()]*)\)', r'[\1]', text)
    text = re.sub(r'(?<![\d.])\.(\d)', r'0.\1', text)
    try:
        return ast.literal_eval(text)
    except (ValueError, SyntaxError):
        return None


def script_enemy(defaults, values, key, file, zone, attacks, loot):
    r = dict(defaults, **values)
    return {
        'id': key, 'game_id': r.get('id', key), 'file': file, 'scene': None, 'name': r.get('display_name', key),
        'family': 'coven', 'faction': '', 'named': bool(r.get('named')), 'boss': bool(r.get('boss')), 'portrait': portrait_for(key),
        'tint': '', 'stats': {k: r.get(k) for k in STATS}, 'set_in_file': sorted(values),
        'traits': ['Two phases'] if r.get('phase2_at') else [], 'attacks': attacks, 'loot': loot, 'zones': [zone], 'looks': []}


def table_loot(t, file):
    return {'file': file, 'worn': [], 'outfits': 0, 'gear_chance': 0, 'uncommon_chance': 0, 'drops': t.get('drops', []),
            'random_chance': t['random_chance'], 'random_count': t['random_count'], 'coins': t['coins'], 'coins_chance': t['coins_chance'],
            'souls': t['souls'], 'item_level': t['item_level']}


def read_script_enemies():
    """The Wickweir's and the buried fort's witches have no .tres file: their scripts set the numbers. Read them there."""
    enemies, posts = [], []
    defaults = gd_defaults('game/enemies/enemy_data.gd')
    blow = gd_defaults('game/combat/attack_data.gd')
    loot_defaults = gd_defaults('game/items/loot_table.gd')

    def source(path):
        return open(os.path.join(ROOT, path), encoding='utf-8').read()

    # The Wickweir: "data.level = 20 if mother else 17"
    path = 'levels/sallow_mire/wickweir/witch.gd'
    text = source(path)
    for mother, key in ((False, 'swamp_witch'), (True, 'coven_matriarch')):
        def pick(v):
            m = re.fullmatch(r'(.+?) if mother else (.+)', v.strip())
            return mother if v.strip() == 'mother' else gd_value(m.group(1 if mother else 2) if m else v)
        values = {k: pick(v) for k, v in re.findall(r'(?m)^\tdata\.(\w+) = ([^\n]+)', text)}
        loot = dict(loot_defaults, **{k: pick(v) for k, v in re.findall(r'(?m)^\tloot_table\.(\w+) = ([^\n]+)', text)})
        if mother:
            loot.update({k: pick(v) for k, v in re.findall(r'(?m)^\t\tloot_table\.(\w+) = ([^\n]+)', text)})
        attacks = []
        for only_mother, name, delay, damage, physical in re.findall(r'(?m)^\t(\t?)data\.attacks\.append\(_blow\("([^"]+)", ([\d.]+), ([^,]+), (true|false)\)\)', text):
            if only_mother and not mother:
                continue
            tags = ['Block or parry' if physical == 'true' else 'Dodge it']
            dmg = pick(damage)
            cast = {'Briar grasp': 'ROOTS', 'Nightshade bloom': 'NIGHTSHADE'}.get(name, '-')
            extra = {k: pick(v) for k, v in re.findall(r'(?m)^\tdata\.attacks\[Cast\.%s\]\.(\w+) = ([^\n]+)' % cast, text)}
            if extra.get('status_amount'):
                tags.append('Poison %g' % extra['status_amount'])
            if extra.get('slow'):
                tags.append('Slows %d%% for %g s' % (round(extra['slow'] * 100), extra['slow_time']))
            attacks.append({'name': name, 'damage': dmg, 'poise': round(dmg * 0.52, 1), 'reach': 3.3 if physical == 'true' else 18.0,
                            'telegraph': float(delay), 'phase2': False, 'tags': tags})
        t = {'random_chance': loot['drop_chance'], 'random_count': loot['item_count'], 'coins': loot['coins'], 'coins_chance': loot['coins_chance'],
             'souls': loot['souls'], 'item_level': loot['item_level']}
        enemies.append(script_enemy(defaults, values, key, path, 'wickweir', attacks, table_loot(t, path)))
    weir = source('levels/sallow_mire/wickweir/weir.gd')
    for who, x, y, z, room in re.findall(r'_guard\(([\w\[\]]+),Vector3\(([-\d.]+),([-\d.]+),([-\d.]+)\),Plan\.(\w+)', weir):
        posts.append({'name': {'ENTRY': 'Entrance', 'YARD': 'Herb Yard', 'MILL': 'Crooked mill', 'CHAPEL': 'Reed Chapel', 'LOOMS': 'Looms',
                               'FLOOD': 'The Flood', 'SANCTUM': 'Behind the bell tower'}.get(room, room.capitalize()),
                      'zone': 'wickweir', 'at': [float(x), float(y), float(z)], 'min_players': 1, 'does': '',
                      'who': [{'enemy': 'coven_matriarch' if who == 'MOTHER' else 'swamp_witch', 'chance': 1.0, 'count': [1, 1]}]})

    # The fort: "data.level = [16,16,19][kind]"
    path = 'levels/sallow_mire/fort/witch.gd'
    text = source(path)
    moves = read_tres(os.path.join(ROOT, 'data/enemies/enemy_acolyte.tres'))['resource']
    table = read_table(ext_path(moves['loot_table']))
    keys = gd_value(re.search(r'data\.id = (\[[^\]]+\])', text).group(1))
    base = gd_value(re.search(r'move\.base_damage = (\[[^\]]+\])', text).group(1))
    for kind, key in enumerate(keys):
        values = {k: gd_value(v)[kind] for k, v in re.findall(r'(?m)^\tdata\.(\w+) = (\[[^\]]+\])\[kind\]', text)}
        values.update({k: gd_value(v) for k, v in re.findall(r'(?m)^\tdata\.(\w+) = ([\d.]+)$', text)})
        values['attack_range'] = 2.55 if kind == 2 else 2.05
        if kind == 2:
            values.update(boss=True, **{k: gd_value(v) for k, v in re.findall(r'(?m)^\t\tdata\.(phase2_\w+) = ([^\n]+)', text)})
        attacks = []
        for i in range(2):
            a = dict(blow, **moves['attacks'][i])
            poison = kind == 1 or (kind == 2 and i == 1)
            a.update(base_damage=base[kind] + 6 * i, status=0, status_amount=0, reach=round(values['attack_range'] - 0.25 + 0.2 * i, 2))
            attacks.append({'name': a['display_name'], 'damage': a['base_damage'], 'poise': a['base_poise_damage'], 'reach': a['reach'],
                            'telegraph': a['telegraph_time'], 'phase2': False, 'tags': attack_tags(a) + ['Poison 53' if poison else 'Bleed 28']})
        enemies.append(script_enemy(defaults, values, key, path, 'buried_fort', attacks, table_loot(table, table['file'])))

    def post(label, c, off, kind, reserve):
        posts.append({'name': nice_name(label), 'zone': 'buried_fort', 'at': [c[0] + off[0], c[1], c[2] + off[1]], 'min_players': 1,
                      'does': 'comes when the alarm rings' if reserve else '', 'who': [{'enemy': keys[kind], 'chance': 1.0, 'count': [1, 1]}]})
    coven = source('levels/sallow_mire/fort/coven.gd').split('func _ready')[1].split('func _pair')[0]
    for call, label, c, off, kind, reserve in re.findall(r'_(pair|post)\("(\w+)", Vector3\(([^)]*)\)(?:, Vector2\(([^)]*)\), (\d))?(, true)?\)', coven):
        c = [float(v) for v in c.split(',')]
        if call == 'pair':
            post(label + 'Hook', c, (-3, 2), 0, False)
            post(label + 'Thorn', c, (3, -3), 1, False)
        else:
            post(label, c, [float(v) for v in off.split(',')], int(kind), bool(reserve))
    return enemies, posts


# ---------- classes, subclasses, factions ----------

def ability_rows(abilities):
    d = gd_defaults('game/classes/ability_data.gd')
    out = []
    for a in abilities or []:
        a = dict(d, **load_res(a))
        icon = 'assets/ui/abilities/%s.svg' % a['id']
        out.append({'name': a['display_name'], 'text': a['description'], 'level': a['unlock_level'], 'cooldown': a['cooldown'], 'cost': a['cost'],
                    'icon': icon if os.path.exists(os.path.join(ROOT, icon)) else None})
    return out


def read_classes():
    out = []
    defaults = gd_defaults('game/classes/class_data.gd')
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/classes/*.tres'))):
        r = dict(defaults, **read_tres(f)['resource'])
        start = [ext_path(i) for i in r.get('starting_items', []) if ext_path(i)]
        for p in start:
            add_source(p, kind='start', id=r['id'], name=r['display_name'])
        out.append({
            'id': r['id'], 'file': rel(f), 'name': r['display_name'], 'role': r['role'],
            'description': r['description'], 'color': r.get('resource_color', '#b3b3bf'), 'resource': r['resource_label'],
            'portrait': portrait_for(r['id']),
            'stats': {k: r[k] for k in ('strength', 'agility', 'intellect', 'vitality', 'armor')},
            'per_level': {k: r[k + '_per_level'] for k in ('strength', 'agility', 'intellect', 'vitality', 'armor')},
            'passive': {'name': r['passive_name'], 'text': r['passive_description']},
            'abilities': ability_rows(r.get('abilities')),
            'talents': [{'name': t.get('display_name', ''), 'text': t.get('description', ''), 'row': t.get('row', 1)}
                        for t in map(load_res, r.get('talents', []))],
            'start_gear': [item_info(p) for p in start],
        })
    return out


def read_subclasses():
    out = []
    defaults = gd_defaults('game/classes/subclass_data.gd')  # e.g. a blank primary_class means Martial
    for f in sorted(glob.glob(os.path.join(ROOT, 'data/subclasses/*.tres'))):
        r = dict(defaults, **read_tres(f)['resource'])
        out.append({k: r.get(k, '') for k in ('id', 'display_name', 'primary_class', 'tagline', 'identity', 'weapon_specialties',
                                               'progression_direction', 'passive_name', 'passive_description', 'planned_abilities',
                                               'available', 'initiation_title', 'initiation_story')}
                   | {'file': rel(f), 'abilities': ability_rows(r.get('abilities'))})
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
    for p in sorted(glob.glob(os.path.join(ROOT, '*.md'))) + sorted(glob.glob(os.path.join(ROOT, 'docs', '**', '*.md'), recursive=True)) \
            + sorted(glob.glob(os.path.join(ROOT, 'levels', '*', '*.md'))):
        r = rel(p)
        try:
            first = open(p, encoding='utf-8', errors='replace').readline().strip().lstrip('# ').strip()
        except OSError:
            first = r
        docs.append({'path': r, 'title': first or r})
    return docs


def main():
    refs = reference_index()
    content = json.load(open(os.path.join(HERE, 'content.json'), encoding='utf-8'))
    read_items()  # first: everything below looks items up and notes where they come from
    enemies = read_enemies(refs)
    posts, shrines = read_places({e['scene']: e['id'] for e in enemies if e['scene']})
    for e in enemies:
        e['zones'] = sorted(set(e['zones']) | set(ROAMS.get(e['id'], [])))
    made, made_posts = read_script_enemies()
    enemies += made
    posts += made_posts
    for e in enemies:  # a spawn point is the surest sign of where it lives
        e['zones'] = sorted(set(e['zones']) | {p['zone'] for p in posts if any(w['enemy'] == e['id'] for w in p['who'])})
    data = {
        'enemies': enemies,
        'posts': posts,
        'shrines': shrines,
        'chests': read_chests(),
        'vendors': read_vendors(),
        'classes': read_classes(),
        'subclasses': read_subclasses(),
        'factions': read_factions(),
        'docs': doc_list(),
        'content': content,
        'items': list(_items.values()),
    }
    sys.stdout.reconfigure(encoding='utf-8')
    json.dump(data, sys.stdout, ensure_ascii=False)


if __name__ == '__main__':
    main()
