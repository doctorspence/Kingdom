"""The four Martial skill trees, in one place. Writes the abilities and skills into
data/subclasses/subclass_*.tres and the table in docs/skill_trees/template.html.
Run: python tools/skill_trees/build_trees.py   (then docs/skill_trees/build_tester.py)
Skills, names and unlock order follow Champions of Norrath and Return to Arms (owner, 2026-12-28);
the texts and numbers are ours. "{a,b}" in a text = a at rank 1, b more with every further rank."""
import json, pathlib, re
root = pathlib.Path(__file__).parents[2]
KINDS = re.findall(r"\b[A-Z][A-Z_]+\b", re.sub(r"#.*", "", re.search(r"enum Kind \{(.*?)\n\}", (root / "game/classes/ability_data.gd").read_text(encoding="utf8"), re.S)[1]))

SHOT = dict(anim="Spell_Simple_Shoot", anim_speed=.8, hit_start=.3, hit_end=.32, cancel_time=.5, end_time=.65, poise_mult=1.2, stamina_cost=14.0,
            hit_stop=.09, reach=1.0, arc_degrees=30.0, projectile_speed=50.0, projectile_range=45.0, windup_until=.2)
OVERHEAD = dict(anim="cut/Jump_Slam", anim_speed=1.0, hit_start=.34, hit_end=.5, cancel_time=.95, end_time=1.15, poise_mult=3.0, stamina_cost=22.0,
                hit_stop=.12, reach=2.8, arc_degrees=100.0, lunge_distance=.9, lunge_start=.05, lunge_end=.34)
SHOVE = dict(anim="cut/Guard_Shove", anim_speed=1.0, hit_start=.1, hit_end=.25, cancel_time=.55, end_time=.7, poise_mult=4.0, stamina_cost=10.0,
             hit_stop=.09, reach=1.9, arc_degrees=100.0, lunge_distance=.6, lunge_start=0.0, lunge_end=.2)
SPIN = dict(anim="ual2/Sword_Regular_C", anim_speed=1.2, hit_start=.56, hit_end=.74, cancel_time=1.0, end_time=1.3, poise_mult=2.5, stamina_cost=22.0,
            hit_stop=.08, reach=2.8, arc_degrees=360.0, lunge_distance=.4, lunge_start=.4, lunge_end=.65)
QUICK = dict(anim="ual2/Sword_Regular_A", anim_speed=1.2, hit_start=.15, hit_end=.3, cancel_time=.5, end_time=.7, poise_mult=3.0, stamina_cost=16.0,
             hit_stop=.14, reach=2.4, arc_degrees=80.0, lunge_distance=1.2, lunge_start=0.0, lunge_end=.18)
def cast(anim="Spell_Simple_Shoot", t=.2, lock=.6, **k): return dict(cast_anim=anim, cast_time=t, lock_time=lock, **k)

# name: kind, icon color, cooldown, strike or cast, other fields
A = {
 "shield_slam": ("SHIELD_SLAM", (.45,.42,.36), 9, (SHOVE, 1.0), dict(needs_shield=True, threat_mult=1.5)),
 "valiant_strike": ("VALIANT_STRIKE", (.62,.52,.3), 10, (OVERHEAD, 1.7), {}),
 "answer_in_kind": ("ANSWER_IN_KIND", (.38,.42,.5), 30, None, cast("ual2/Sword_Block", .15, .4, power=.5, duration=8.0, value=.15)),
 "hammer_of_wrath": ("HAMMER_OF_WRATH", (.56,.46,.2), 16, None, cast(t=.35, lock=.7, power=1.6, radius=1.6, ability_range=14.0, value=40.0)),
 "healing": ("HEALING", (.26,.42,.3), 40, None, cast(t=.4, lock=.8, power=.2)),
 "blinding_light": ("BLINDING_LIGHT", (.62,.58,.4), 24, None, cast(t=.25, power=1.5, radius=8.0, duration=6.0, value=.2)),
 "knights_charge": ("KNIGHTS_CHARGE", (.5,.2,.16), 25, None, cast("ual2/Shield_Dash", 0.0, .65, power=1.6, ability_range=9.0, value=45.0, knockdown_chance=1.0)),
 "slam": ("SLAM", (.5,.32,.2), 8, (OVERHEAD, 1.5), {}),
 "cleave": ("CLEAVE", (.55,.3,.15), 12, (SPIN, 1.1), {}),
 "ground_breaker": ("GROUND_BREAKER", (.4,.27,.16), 16, None, cast("cut/Jump_Slam", .42, .95, needs_two_handed=True, power=1.4, radius=3.5, value=40.0)),
 "ancestral_call": ("ANCESTRAL_CALL", (.6,.36,.12), 60, None, cast(power=.2, radius=8.0, duration=15.0, value=.2)),
 "multi_fire": ("MULTI_FIRE", (.36,.36,.24), 7, (SHOT, .5), dict(needs_bow=True)),
 "cold_arrow": ("COLD_ARROW", (.24,.38,.5), 10, (SHOT, .9), dict(needs_bow=True, status=3, status_amount=40.0, value=.35, duration=3.0)),
 "pitch_arrow": ("PITCH_ARROW", (.5,.24,.1), 12, (SHOT, 1.2), dict(needs_bow=True, value=.5, duration=5.0)),
 "venom_arrow": ("VENOM_ARROW", (.24,.34,.14), 12, (SHOT, .8), dict(needs_bow=True, status=2, status_amount=25.0)),
 "explode_arrow": ("EXPLODE_ARROW", (.56,.3,.14), 18, (SHOT, 1.3), dict(needs_bow=True, radius=2.5)),
 "entangle": ("ENTANGLE", (.28,.32,.18), 20, None, cast(t=.3, value=.95, duration=3.0, ability_range=18.0)),
 "vanish": ("VANISH", (.2,.2,.24), 35, None, cast(t=.1, lock=.3, duration=5.0)),
 "disease_bolt": ("DISEASE_BOLT", (.3,.36,.14), 8, (SHOT, .9), dict(status=2, status_amount=30.0)),
 "engulfing_darkness": ("ENGULFING_DARKNESS", (.2,.17,.26), 18, None, cast(t=.3, power=.8, radius=2.5, ability_range=14.0, duration=5.0, value=.15)),
 "disease_trail": ("DISEASE_TRAIL", (.3,.34,.2), 28, None, cast(t=.15, lock=.35, radius=1.6, duration=8.0, value=14.0)),
 "disease_shield": ("DISEASE_SHIELD", (.24,.36,.24), 35, None, cast(t=.2, lock=.45, power=.12, radius=3.0, duration=10.0, value=7.0)),
 "harm_touch": ("HARM_TOUCH", (.42,.1,.14), 60, (QUICK, 3.0), {}),
}
CHARGE = ("Knocks down everyone near where you stop.",)
# id, name, icon or *ability, level, parents, x%, row, text, {effect: per rank}, rank 5, rank 10
T = {
"knight": ("knight", "The Sworn Blade", "shield and hammer on the left, sword on the right", [
 ("k_blunt","Blunt Weapons","mace",10,"",20,0,"Maces and hammers deal {1.5,1.5}% more damage.",{"blunt_damage_mult":.015}),
 ("k_slashing","Slashing Weapons","sword",10,"",80,0,"Swords and axes deal {1.5,1.5}% more damage.",{"slashing_damage_mult":.015}),
 ("shield_slam","Shield Bash","*shield_slam",10,"k_blunt",20,1,"Drive your shield into one enemy for {1,.05}x weapon damage. Heavy on balance. Needs a shield.",{"shield_slam_damage_mult":.05},"The blow stuns for a moment.","Hits up to three enemies."),
 ("answer_in_kind","Holy Armor","*answer_in_kind",11,"k_blunt k_slashing",50,1,"For 8 s you take 15% less damage, and every blow you block or deflect makes your next hit {50,5}% stronger.",{"answer_in_kind_bonus_add":.05},"Lasts 11 s.","Friends within 8 m also take 10% less damage."),
 ("valiant_strike","Holy Strike","*valiant_strike",10,"k_slashing",80,1,"A two-handed blow from overhead for {1.7,.08}x weapon damage. Very heavy on balance.",{"valiant_strike_damage_mult":.047},"Knocks smaller enemies down.","The blow also hits everyone right around the target."),
 ("k_endurance","Endurance","torso",12,"shield_slam",10,2,"+{1.5,1.5}% stamina.",{"max_stamina_mult":.015}),
 ("hammer_of_wrath","Hammer of Wrath","*hammer_of_wrath",14,"shield_slam",30,2,"A hammer of light falls on an enemy up to 14 m away for {1.6,.08}x weapon damage.",{"hammer_of_wrath_damage_mult":.05},"Stuns what it hits.","Strikes everyone within 3 m of the target."),
 ("healing","Healing","*healing",13,"answer_in_kind",50,2,"Heal yourself for {20,2}% of your health.",{"healing_add":.02},"Also heals friends within 6 m.","Reaches friends within 12 m."),
 ("k_stance","Strong Stance","boot",12,"valiant_strike",70,2,"+{3,3}% balance: harder to stagger.",{"poise_mult":.03}),
 ("k_bind","Bind Wound","bandage",13,"valiant_strike",90,2,"You heal {.5,.5}% of your health every 10 s, even in a fight.",{"health_regen_add":.005}),
 ("k_resist","Natural Resistance","armor",15,"k_endurance",10,3,"Bleeding, poison and frost build up {3,3}% slower on you.",{"status_resist_add":.03}),
 ("blinding_light","Blinding Light","*blinding_light",17,"hammer_of_wrath",30,3,"A flash that staggers every enemy within 8 m for {1.5,.1} s. Bosses shrug it off.",{"blinding_light_time_add":.1},"Those it catches deal 20% less damage for 6 s.","Reaches 12 m."),
 ("k_blessed","Blessed","crown",17,"healing",50,3,"You and friends within 8 m deal {1,1}% more damage and take {1,1}% less. Always on.",{"blessed_add":.01}),
 ("k_riposte","Riposte","riposte",15,"k_stance",70,3,"{3,3}% chance that an enemy who lands a blow on you takes the same damage back.",{"riposte_chance_add":.03}),
 ("knights_charge","Charge","*knights_charge",20,"k_blessed",50,4,"Charge 9 m. The first enemies you reach take {1.6,.08}x weapon damage and are knocked flat. Bosses only lose balance.",{"knights_charge_damage_mult":.05},"You can steer while charging.",*CHARGE)]),
"warrior": ("warrior", "The Berserker", "blunt weapons on the left, blades and speed on the right", [
 ("w_blunt","Blunt Weapons","mace",10,"",20,0,"Maces and hammers deal {1.5,1.5}% more damage.",{"blunt_damage_mult":.015}),
 ("w_slashing","Slashing Weapons","sword",10,"",80,0,"Swords and axes deal {1.5,1.5}% more damage.",{"slashing_damage_mult":.015}),
 ("slam","Slam","*slam",10,"w_blunt",20,1,"A crushing blow for {1.5,.07}x weapon damage.",{"slam_damage_mult":.047},"Goes straight through shields and guards.","A kill lets you use it again at once."),
 ("w_bind","Bind Wound","bandage",10,"w_blunt w_slashing",50,1,"You heal {.5,.5}% of your health every 10 s, even in a fight.",{"health_regen_add":.005}),
 ("w_dodge","Dodge","winged_boot",11,"w_slashing",80,1,"{3,3}% chance that an arrow or a throw misses you.",{"dodge_ranged_add":.03}),
 ("w_endurance","Endurance","torso",12,"slam",20,2,"+{1.5,1.5}% stamina.",{"max_stamina_mult":.015}),
 ("shield_slam","Shield Bash","*shield_slam",12,"w_bind",50,2,"Drive your shield into one enemy for {1,.05}x weapon damage. Heavy on balance. Needs a shield.",{"shield_slam_damage_mult":.05},"The blow stuns for a moment.","Hits up to three enemies."),
 ("w_critical","Critical Hit","crit",12,"w_dodge",80,2,"+{.8,.8}% critical chance.",{"crit_chance_add":.008}),
 ("ground_breaker","Ground Pound","*ground_breaker",15,"w_endurance",10,3,"Smash the ground: {1.4,.07}x weapon damage to everything within 3.5 m. Needs a two-handed weapon.",{"ground_breaker_damage_mult":.05},"Reaches 5 m.","Stuns everything it hits."),
 ("knights_charge","Charge","*knights_charge",15,"w_endurance",30,3,"Charge 9 m. The first enemies you reach take {1.6,.08}x weapon damage and are knocked flat. Bosses only lose balance.",{"knights_charge_damage_mult":.05},"You can steer while charging.",*CHARGE),
 ("ancestral_call","Ancestral Call","*ancestral_call",20,"shield_slam",50,3,"Call on your forebears: for {15,1} s you deal 20% more damage and attack 20% faster.",{"ancestral_call_duration_add":1.0},"Friends within 8 m share it.","Blows can't stagger you while it lasts."),
 ("cleave","Cyclone","*cleave",14,"w_critical",70,3,"Spin round, hitting everything around you for {1.1,.05}x weapon damage.",{"cleave_damage_mult":.0455},"Spins a second time for half the damage.","Knocks smaller enemies down."),
 ("w_stunning","Stunning Strike","fist",15,"w_critical",90,3,"{1.5,1.5}% chance that a blow stuns.",{"stun_chance_add":.015}),
 ("w_rage","Berserker Rage","rage",18,"ancestral_call",50,4,"Below 40% health you deal {2.5,2.5}% more damage.",{"last_stand_damage_mult":.025}),
 ("w_riposte","Riposte","riposte",17,"cleave",70,4,"{3,3}% chance that an enemy who lands a blow on you takes the same damage back.",{"riposte_chance_add":.03})]),
"ranger": ("ranger", "The Marksman", "roots on the left, special arrows in the middle, healing on the right", [
 ("r_slashing","Slashing Weapons","sword",10,"",12,0,"Swords and axes deal {1.5,1.5}% more damage.",{"slashing_damage_mult":.015}),
 ("r_archery","Archery","bow",10,"",50,0,"Bows deal {1.5,1.5}% more damage.",{"bow_damage_mult":.015}),
 ("r_blunt","Blunt Weapons","mace",10,"",88,0,"Maces and hammers deal {1.5,1.5}% more damage.",{"blunt_damage_mult":.015}),
 ("r_endurance","Endurance","torso",11,"r_slashing",12,1,"+{1.5,1.5}% stamina.",{"max_stamina_mult":.015}),
 ("multi_fire","Multi Fire","*multi_fire",10,"r_archery",50,1,"Loose three arrows at once, {.5,.02}x weapon damage each. More than one in the same enemy does less. Needs a bow.",{"multi_fire_damage_mult":.04},"Five arrows.","Seven arrows."),
 ("r_critical","Critical Hit","crit",11,"r_blunt",88,1,"+{.8,.8}% critical chance.",{"crit_chance_add":.008}),
 ("entangle","Entangle","*entangle",12,"r_endurance",12,2,"Roots hold an enemy up to 18 m away for {3,.25} s. Bosses are only slowed.",{"entangle_time_add":.25},"Also holds everyone within 3 m of it.","Reaches 5 m around it."),
 ("cold_arrow","Cold Arrow","*cold_arrow",11,"multi_fire",38,2,"A freezing arrow for {.9,.045}x weapon damage. It slows by 35% for 3 s and adds frost. Needs a bow.",{"cold_arrow_damage_mult":.05},"Chills everyone within 2.5 m too.","Freezes smaller enemies solid for 2 s."),
 ("pitch_arrow","Fire Arrow","*pitch_arrow",13,"multi_fire",62,2,"A burning arrow for {1.2,.07}x weapon damage. The target burns for half as much again over 5 s. Needs a bow.",{"pitch_arrow_damage_mult":.0583},"Leaves a patch of fire where it lands.","Burns twice as long."),
 ("r_regeneration","Regeneration","wind",15,"r_critical",88,2,"Stamina refills {2,2}% faster.",{"stamina_regen_mult":.02}),
 ("r_penetrating","Penetrating Arrows","arrow",16,"entangle",12,3,"{3,3}% chance that an arrow goes through an enemy and hits the next.",{"arrow_pierce_add":.03}),
 ("venom_arrow","Poison Arrow","*venom_arrow",15,"cold_arrow",38,3,"A shot for 0.8x weapon damage that adds {25,4} poison buildup. Needs a bow.",{"venom_arrow_poison_add":4.0},"Leaves a cloud of poison where it lands.","The cloud is twice as wide."),
 ("explode_arrow","Explode Arrow","*explode_arrow",20,"pitch_arrow",62,3,"An arrow that bursts, hitting everyone within 2.5 m for {1.3,.08}x weapon damage. Needs a bow.",{"explode_arrow_damage_mult":.0615},"Knocks smaller enemies down.","Bursts over 4.5 m."),
 ("healing","Healing","*healing",20,"r_regeneration",88,3,"Heal yourself for {20,2}% of your health.",{"healing_add":.02},"Also heals friends within 6 m.","Reaches friends within 12 m.")]),
"assassin": ("rogue", "The Quiet Knife", "shadows on the left, disease in the middle, blades on the right", [
 ("vanish","Vanish","*vanish",10,"",14,0,"For {5,.35} s enemies lose you (bosses do not). Your next hit is a sure critical, and a sneak attack on anything that lost you. Striking gives you away.",{"vanish_duration_add":.35},"You move a quarter faster while hidden.","Friends within 6 m are hidden too, for 3 s."),
 ("a_blade","Disease Blade","poison",10,"",50,0,"Your blows add {2.5,2.5} poison buildup.",{"poison_per_hit":2.5}),
 ("a_slashing","Slashing Weapons","dagger",10,"",86,0,"Daggers, swords and axes deal {1.5,1.5}% more damage.",{"slashing_damage_mult":.015}),
 ("a_backstab","Backstab","twin_dagger",11,"vanish",14,1,"Hits from behind deal another {2,2}% of your weapon damage.",{"flank_damage_add":.02}),
 ("disease_bolt","Disease Bolt","*disease_bolt",10,"a_blade",50,1,"A foul bolt for {.9,.05}x weapon damage that adds a good dose of poison. Any weapon.",{"disease_bolt_damage_mult":.055},"Leaves a cloud of poison where it lands.","Seeks out enemies by itself."),
 ("a_lifetap","Life Tap","drop",11,"a_slashing",86,1,"Every kill heals {.8,.8}% of your health.",{"kill_heal":.008}),
 ("engulfing_darkness","Engulfing Darkness","*engulfing_darkness",12,"a_backstab",14,2,"Darkness closes on an enemy up to 14 m away and all within 2.5 m: {.8,.04}x weapon damage, as much again over 5 s, and they deal 15% less.",{"engulfing_darkness_damage_mult":.05},"Leaves them reeling, confused.","Spreads over 4 m."),
 ("disease_trail","Disease Trail","*disease_trail",12,"disease_bolt",38,2,"For {8,.4} s you leave poison clouds behind you.",{"disease_trail_duration_add":.4},"The clouds are half as wide again.","You move 15% faster while it lasts."),
 ("disease_shield","Disease Shield","*disease_shield",15,"disease_bolt",62,2,"For {10,.5} s foul fumes hurt and poison every enemy within 3 m.",{"disease_shield_duration_add":.5},"Reaches 4.5 m.","You also take 15% less damage."),
 ("a_critical","Critical Hit","crit",12,"a_lifetap",86,2,"+{.8,.8}% critical chance.",{"crit_chance_add":.008}),
 ("a_dark","From the Dark","owl",15,"engulfing_darkness",14,3,"Sneak attacks deal another {7,7}% of your weapon damage.",{"sneak_damage_add":.07}),
 ("harm_touch","Harm Touch","*harm_touch",20,"disease_trail disease_shield",50,3,"One terrible blow for {3,.15}x weapon damage. A long wait before the next.",{"harm_touch_damage_mult":.05},"Goes straight through shields and guards.","Heals you for a third of the damage."),
 ("a_riposte","Riposte","riposte",15,"a_critical",86,3,"{3,3}% chance that an enemy who lands a blow on you takes the same damage back.",{"riposte_chance_add":.03})]),
}
NAMED = {"StringName": ("anim", "cast_anim")}

def num(v): return str(v).lower() if isinstance(v, bool) else repr(round(v, 4)) if isinstance(v, float) else str(v)
def plain(text):
    amounts = []
    def put(m): amounts.append((float(m[1]), float(m[2]))); return "{%d}" % (len(amounts) - 1)
    return re.sub(r"\{([\d.]+),([\d.]+)\}", put, text), amounts
def flat(text): return re.sub(r"\{([\d.]+),[\d.]+\}", lambda m: f"{float(m[1]):g}", text)
def field(k, v): return f'{k} = &"{v}"' if k in ("anim", "cast_anim") else f"{k} = {num(v)}"

def tree(key):
    path, tag, sub, skills = T[key]
    out, order, js = [], [], []
    for sid, name, icon, level, parents, x, row, text, mods, *bonus in skills:
        words, amounts = plain(text)
        sub_id = "S_" + sid
        order.append(sub_id)
        if icon[0] == "*":
            a = icon[1:]; kind, color, wait, strike, rest = A[a]
            if strike:
                base, mult = strike
                d = dict(base); d["damage_mult"] = mult
                for k in ("lunge_distance", "lunge_start", "lunge_end"): d.setdefault(k, 0.0)
                out.append(f'[sub_resource type="Resource" id="Strike_{a}"]\nscript = ExtResource("4_attack")\ndisplay_name = "{name}"\nchain_time = 9.0\nextra_hits = null\n' + "\n".join(field(k, v) for k, v in d.items()))
            out.append(f'[sub_resource type="Resource" id="A_{a}"]\nscript = ExtResource("2_ability")\nid = &"ability_{a}"\ndisplay_name = "{name}"\ndescription = "{flat(text)}"\nkind = {KINDS.index(kind)}\n'
                       f'unlock_level = {level}\ncooldown = {float(wait)}\nicon_color = Color({", ".join(map(str, color))}, 1)\n' + "\n".join(field(k, v) for k, v in rest.items()) + (f'\nattack = SubResource("Strike_{a}")' if strike else ""))
        s = [f'[sub_resource type="Resource" id="{sub_id}"]\nscript = ExtResource("3_skill")\nid = &"skill_{sid}"\ndisplay_name = "{name}"\ndescription = "{words}"']
        if icon[0] != "*": s.append(f'icon = "{icon}"')
        s.append(f"max_rank = 10\nrequired_level = {level}")
        if parents: s.append("requires = Array[StringName]([" + ", ".join(f'&"skill_{p}"' for p in parents.split()) + "])")
        s.append(f"across = {x / 100}\nrow = {row}")
        if icon[0] == "*": s.append(f'ability = SubResource("A_{icon[1:]}")')
        s.append("mods = {\n" + ",\n".join(f'"{k}": {num(float(v))}' for k, v in mods.items()) + "\n}")
        s.append("amounts = Array[Vector2]([" + ", ".join(f"Vector2({a}, {b})" for a, b in amounts) + "])")
        if bonus: s.append(f'bonus_5 = "{bonus[0]}"\nbonus_10 = "{bonus[1]}"')
        out.append("\n".join(s))
        js.append(json.dumps([sid, name, "ability_" + icon[1:] if icon[0] == "*" else icon, int(icon[0] == "*"), level, parents, x, row, text, *bonus], separators=(",", ":")))
    f = root / f"data/subclasses/subclass_{path}.tres"
    old = f.read_text(encoding="utf8")
    head, tail = old[:old.index("[sub_resource")], old[old.index("[resource]"):]
    learned = ", ".join(f'SubResource("A_{s[2][1:]}")' for s in skills if s[2][0] == "*")
    tail = re.sub(r"\nabilities = .*", lambda m: f'\nabilities = Array[ExtResource("2_ability")]([{learned}])', tail)
    tail = re.sub(r"\nskills = .*", lambda m: '\nskills = Array[ExtResource("3_skill")]([' + ", ".join(f'SubResource("{o}")' for o in order) + "])", tail)
    f.write_text(head + "\n\n".join(out) + "\n\n" + tail, encoding="utf8", newline="\n")
    return f'{key}:{{name:"{key.title()}",tag:"{tag}",sub:"{sub}",s:[\n' + ",\n".join(js) + "]}"

page = root / "docs/skill_trees/template.html"
src = page.read_text(encoding="utf8")
start, end = src.index("const T={"), src.index("for(const k in T)T[k].s=")
page.write_text(src[:start] + "const T={\n" + ",\n".join(tree(k) for k in T) + "};\n" + src[end:], encoding="utf8", newline="\n")
print({k: len(v[3]) for k, v in T.items()})
