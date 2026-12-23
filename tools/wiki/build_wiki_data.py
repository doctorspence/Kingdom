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
            out.append({'group': group, 'path': p, 'chance': e['chance'], 'count': e['count'], 'rarity': RARITY[rarity], **item_info(p)})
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
        for name, body in re.findall(r'(?m)^\[node name="([^"]+)"[^\n]*\]\n((?:(?!\[).*\n?)*)', text):
            m = re.search(r'(?m)^table = ExtResource\("([^"]+)"\)', body)
            if m and m.group(1) in ext:
                label = re.sub(r'(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])', ' ', re.sub(r'^Chest(?=[A-Z])', '', name))
                out.append({'name': label, 'zone': zone_of(rel(f)), **read_table(ext[m.group(1)])})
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
                       'reach': ad.get('reach'), 'telegraph': ad.get('telegraph_time'), 'phase2': phase2}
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
    for p in sorted(glob.glob(os.path.join(ROOT, '*.md'))) + sorted(glob.glob(os.path.join(ROOT, 'docs', '**', '*.md'), recursive=True)):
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
    data = {
        'enemies': read_enemies(refs),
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
