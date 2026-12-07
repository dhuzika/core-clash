# Core Clash

**Download the game (Windows):** [CoreClash.exe](https://github.com/dhuzika/core-clash/releases/latest/download/CoreClash.exe) — just run it. ·
[All releases](https://github.com/dhuzika/core-clash/releases) · How to play a 1v1: see the "1v1 over LAN" section below.


Top-down survival game in Godot 4.7 (3/4 pixel-art view, free League-style
click-to-move, QWER abilities, telegraphed monster attacks) that will become a 1v1 raid game: each player preps their
own world, then attackers try to break the defender's core (early / mid / late
rounds, first to 2 points).

**Current milestone: 1, survival core (single player).**

## Run

```bash
godot --path .                 # play
godot -e --path .              # open in the editor
```

## Controls (League of Legends style)

| Input | Action |
|---|---|
| Right click ground | move there (walks around obstacles) |
| Right click monster | chase it and auto-attack |
| Right click tree / rock / bush | walk over and gather (needs axe / pickaxe) |
| Right click door | open / close |
| Shift + right click your building | dismantle it |
| Left click | inspect whatever is under the mouse |
| Q W E R | your 4 active knight skills, aimed at the mouse |
| Tab (or K) | skill trees (sub-classes + weapon classes) |
| A or X, then left click | attack the monster closest to the click (or attack-move there) |
| S | stop |
| Right click a backpack item | eat / drink / equip — or ready a building, trap, throwable or gear, then left click where to use it |
| Esc | clear target / building / close window |
| B | crafting |
| G | drink the healing potion that fits your wound best |
| C | drink one of every potion in your backpack at once |
| Backpack (unlimited, scrolls) | left click moves stacks; Ctrl + left click adds / removes an item from the PvP tab (your fight loadout: one tile per item, tile n = hotkey n; in the tab, left click two items to swap their places and hotkeys) |

Monsters telegraph their attacks with red shapes (wolf = cone, slime = charge lane,
skeleton archer = arrow line). The direction locks when the warning appears: move or dash out.

## The map (Medieval world)

Different every run, same structure every time (scripts/world/world_layout.gd):

- An island, ~1500x1500 tiles. You spawn on the coast where **forest meets beach**.
- Biome tiers by *walking* distance from spawn, difficulty rising smoothly inside each:
  - **Forest + Beach** (lvl 1-25) - early game
  - **Jungle / Desert / Snow** (lvl 25-50) - 3-5 random patches, snow never touches desert
  - **Hills** (lvl 50-75), then the **Volcano** (lvl 70-100) at the far end with the dragon lair
- Mountain ridges, rivers (with shallow fords) and lakes create many routes; a repair pass
  guarantees everything stays reachable.
- ~80 points of interest per map (bandit camps, cabins, shipwrecks, temples, oases, tombs,
  forts, castles, orc camps, fire shrines) with loot chests scaled to the zone.
- **Caves**: entrances at the far edge of the forest and inside the mid biomes. Right click to go
  underground into a separate dark cave (ores, a treasure chest, a ladder back up).
- Chunks (32x32) are generated only when needed and drawn only near the player.

Preview tool:
```bash
godot --headless --path . -- --preview-map=maps.png --seeds=1,2,3,4,5,6   # overview sheet
godot --headless --path . -- --preview-full=map.png --seed=3              # every tile
godot --path . -- --seed=3 --goto=jungle      # start inside a biome (forest beach jungle desert snow hills volcano cave)
```

## Knight (scripts/player/skills.gd, knight_tree.gd, ui/skills_panel.gd)

- Pick a class at the start: Knight, Archer or Mage, then your starting weapon: every weapon type has an apprentice version (its first skill goes on Q), so you can level the weapon you want from the start.
- **6 weapon classes**: Sword, Spear, Club, Axe, Dagger & Claws, Shield (off-hand; two-handed weapons can't
  use one). Each: 1 starter active + 4 more actives + 4 passives, unlocked by that class's weapon level
  (fight with it to level it, max 10, 1 point per level). Skills only work while holding that class.
- **Q W E**: learned weapon actives. **R**: your order ultimate.
- **Knight Orders** (scripts/player/orders.gd): Bastion (protector), Blood (risk-taker), Constellation
  (mystic, star companions). 75-point paths: a signature passive every 5 points, an ultimate (R) at 25 / 50 / 75
  (each replaces the last). Knight points = level, no respec. Only your Main Order goes past 20 points.
  At 15 points (with the 15-point passive) every order but the Necromancer (which has Raise Dead at 10) gives a
  **mini ultimate**: its 25-point ultimate at half power (Player.ult_power = 0.5) with a 50% longer cooldown, replaced
  by the real one at 25. The Elemental Mage picks its element from 15 points.

## Drops, gear, traps (data/items.json, recipes.json, monsters.gd "drops")

Every creature drops its own materials (common / uncommon / rare). Zombies also roll on a big random
junk table (good things rare); goblins, bandits, trolls and the cyclops drop real weapons.
Working gear made from drops: weapons with different reach/speed, armor with dodge / speed / regen,
a **boots** slot (squirrel boots = immune to ground traps and webs), poison + slime coatings,
smoke bombs, roast turkey / troll tonic regen.
**Traps** (slime puddle = slide, spikes, tripwire = stun, web trap = slow, spiked barricade = thorns) and
**lures** (bone pile, coin pouch, meat bait: draw specific creatures for 45s). Traps hit monsters now;
in raids they'll hit the other player.

## 1v1 over LAN (Radmin VPN works)

Builds: `build/windows/CoreClash.exe` (send this to Windows friends — one file) and `build/linux/CoreClash.x86_64`.
Rebuild: `godot --headless --path . --export-release "Windows" build/windows/CoreClash.exe` (same with "Linux").
1. Both install Radmin VPN and join the same Radmin network (or be on the same LAN).
2. Defender: start the game -> Host 1v1. Note the IP shown (Radmin ones start with 26.). Windows asks about the
   firewall the first time: allow it (tick both private and public networks). Port 7777 UDP.
3. Attacker: Join 1v1 -> type that IP -> Connect. Host presses Start. Both pick a class.
Rules (light version, one raid decides): PREP 30 min (host can change it) each in your own world; the defender gets a
Core to place. STAGING 5 min: attacker is sent near the defender's base into an orange zone (can't leave, can only build
there); defender can't leave the blue ring (14 tiles around the core). RAID 6 min (defender can only place traps now: no walls, doors,
towers or anything else that blocks the way): break the core = attacker wins; otherwise defender wins.
Breaking the core works like a spike defuse: it can't be damaged, the attacker right-clicks it and stays still for
2 phases of 15s. A finished phase stays done; an interrupted one (moving, attacking, a skill, stunned, dying) starts over.
Attacker has 3 lives; defender always respawns but waits 10s, 20s, 30s..., outside the base so they aren't walled in by
their own buildings (press C while dead to respawn at the core instead).
Level cap: in a 1v1 nobody can pass level 30 until the first (early-game) battle ends; extra xp is saved and turns into
levels afterwards (MatchManager.BATTLE_LEVEL_CAPS — mid- and late-game battles will add their own caps).
Attacker's prep: Siege Bombs (500 damage to buildings; medieval: ant powder + coal or fire gland + hide, Blast Powder (coal + gel at the alchemy table, also dropped by bandits and kobold sappers) + hide, or 40 coins + 3 iron ore; sci-fi: volatile charges), Mercenary Contracts bought with coins (Goblin Brute, Bandit
Archer, Goblin Sapper — they come with you when the raid starts), and a Spyglass that shows a scout report of the
defender's base (every 2 min during prep). Building health bars show over damaged walls, the core, and on hover.
Buildings have health now: the attacker breaks walls and defenses (right click; clubs, bombs, area skills and
Wall Breaker hit harder). Monsters attack both players. The defender's computer runs the match (scripts/net/).
Practice modes (main menu): **Arena vs Bot** (1v1 a bot on a flat field) and **Raid vs Bot** (raid a random bot base:
small / medium / large, 6 min, 3 lives, 4 Siege Bombs, the bot defends inside, core broken by right-click 2 × 15s).
Both: pick any build for you and the bot (all six classes: Knight, Archer, Mage, Alien, Android, Human), level 30 with everything maxed, a 20s prep, and a post-fight report of
damage and crowd control per skill. F2 changes the builds.
Dev test: `godot --headless --path . -- --skip-class --nettest=host` + `... --nettest=client` (add `--ntmode=deaths|timeout`).

## 2v2 over LAN

Main menu -> **Host 2v2** (your team defends) or **Join 2v2** (type the host's IP, then pick DEFENDER or ATTACKER).
The host's lobby lists both teams; Start unlocks with 1 defender + 2 attackers (port 7777 UDP, up to 3 friends).
- **Two islands.** The host's computer runs the defenders' island; defender 2 plays on it from the start (their
  screen mirrors the host's world, like the 1v1 raider's). The FIRST attacker to join runs the attackers' island on
  their computer and attacker 2 plays on it. Each team preps together on its own island.
- **When prep ends** both attackers are sent to the host's island, exactly like the 1v1 raider: same staging zone,
  6-minute raid and core break (right click, 2 × 15s).
- Each attacker has 3 lives; one out of lives stays down while the other fights on. The defenders win if the core
  holds or both attackers run out of lives. Each defender's respawn wait grows on their own.
- Build limits (towers etc.) are per team. Worlds: each island's host picks, or the host locks both islands.
- For now only the player whose computer runs an island can enter its dungeons.
- If someone leaves, their team loses.
Dev test (four copies): `godot --headless --path . -- --skip-class --nettest2=host` + `--nettest2=a1`, `d2`, `a2` (add `--ntmode=deaths`).

## Archer

Pick it on the class screen (dev: `-- --class=archer`). Basic attack = a real arrow you can dodge/miss.
Weapon trees (Q/W/E, need that weapon): Shortbow, Longbow, Crossbow, Sling, Hunting Knife, Quiver (off-hand:
special arrows that are used up: fire / poison / frost / net / tracer, crafted at a workbench). Basic arrows are free.
Orders (75 pts, passive every 5, ultimate on R at 25/50/75), code in scripts/player/archer_kit.gd:
- (Knight) Constellation companions have special attacks: Starfall Volley, Starquake Maul, Venom Spit
- Sylph (wind + fairies): Tailwind, fairy companions, gusts. R: Cyclone / Fairy Court / Wrath of the Sky God
- Outrider (horse): F = mount, Space = jump (with Jump). R: Trample / Nightmare Steed (right click blinks every 0.5s, 10s)
  / Dragon Rider (fireballs + extreme speed, 10s)
- Trickster (traps + poison): venom stacks, trap upgrades, decoys, Trick Chest. R: Puppet Show / Mirage Snare (hunts the
  nearest enemy, blinds 20s, bosses 8s) / Phantom Titan (15s)

## Mage

Pick it on the class screen, then a starting weapon (classic: wand + tome).
Weapon trees (Q/W/E, need that weapon): Staff (big area spells), Wand (fast bolts, Blink), Scepter (melee battlemage),
Ritual Dagger (blood magic: pay health for power), Rune Stones (thrown runes, hidden rune traps), Tome (off-hand:
shields, healing, binds). Code in scripts/player/mage_kit.gd (shared hooks in class_kit.gd).
- Necromancer: every kill gives a soul (no limit). R spends 20 souls to raise your strongest kill that isn't risen yet (no limit on undead, but never the same creature twice at once): Raise Dead from 10 pts, Greater Raise Dead (1.5x stronger) at 25, Lord of Bones (1.5x) at 50, Army of the Dead (all souls: +1 undead per 20 extra) at 75.
  Souls, curses, corpse explosions, Unholy Bond.
- Elemental Mage: passives every 5; at 25 pts choose FIRE / WATER / AIR forever (Tab). R by element:
  Fire: Fireball / Meteor / Phoenix Form · Water: Tidal Wave / Maelstrom / Deluge · Air: Wind Blades / Thunderstorm / Eye of the Hurricane
- Chronomancer: haste, echoes, cooldown tricks. R: Rewind (12s cooldown) / Time Bubble / Time Stop (4s, everything but you)

## Defenses (early game)

Built from the crafting window (Defense tab), placed like walls. They fire on their own at HOSTILE creatures
(scripts/systems/defense_manager.gd); damage grows with your level. Later they'll shoot the raiding player.
- Arrow Tower: quick arrows, 7 tiles, over your own walls
- Ballista: heavy piercing bolts, 10 tiles, slow reload (needs rope)
- Ride your ballista or stone thrower: right click it, then LEFT CLICK fires where you aim (right click / Esc to step off). It stops firing on its own while ridden.
- Stone Thrower: lobbed area rocks, 3-10 tiles, over everything (needs rope)
- Flame Brazier: burns anything next to it, gives light
- Tar Pit: floor trap, slows 3s, never used up
- Watch Bell: rings when enemies come within 10 tiles; defenses within 8 tiles fire 30% faster for 10s
- Palisade: sharpened wall that hurts whatever presses on it
- Frost Tower: icy bolts that slow 2s (limit 2 in a 1v1)
- Venom Spitter: poison globs (limit 2)
- Storm Spire: lightning jumping between up to 3 enemies, stuns the first briefly, hits through walls (limit 1)
- Mending Totem: every 3s repairs your 3 most damaged buildings nearby and heals you if close (limit 1)
- Iron-Bound Wall (1000 health) and Iron Door (800 health, opens/closes)
- Traps: Blast Mine (explodes, hits everything around), Bear Trap (roots 2.5s), Fire Grate (sets you on fire, never used up)
- All buildings are much sturdier: wood wall 220, stone wall 450, door 350, towers 350-650, core 4000. Arrow towers: 2 per 1v1.

## Worlds: Medieval and Sci-fi
Every class lives in a world (Player.CLASS_WORLD). The class screen has a tab per world; picking a class from the
other world swaps the map (Game.swap_world, same seed). In a 1v1 the host picks "Each player picks their world",
"Both Medieval" or "Both Sci-fi" (MatchManager.cfg.world); the attacker loads the defender's world kind.
WorldLayout.kind / World.kind decide biomes, structures, caves and dungeons. `--world=scifi` starts there.
Sci-fi world, early game only so far (levels 1-30):
- Ruined Colony (levels 1-16, the 28% of the land around the spawn), in districts (ChunkGen._colony):
  - overgrown: grass taking the ruins back, mutant trees (wood), overgrown planters (bio gel), dead trees
  - industrial yards: plating, cargo containers (synth fiber), wooden pallets (wood), broken loader mechs (servo
    motors), old generators (power cells)
  - ruins: concrete rubble (stone), dead terminals (circuit boards), scrap piles, wrecked rovers, lamps, ore
- Xeno Wilds (levels 14-30, beyond it; danger climbs fast and tops out halfway out): purple xeno moss, glowing growth,
  bioluminescent pools; glowcaps and spine trees (wood, glow spores), xeno crystals, pod plants (bio gel), giant
  carcasses (chitin, xeno hide), psi blooms (psi membranes).
- Salvage recipes (workbench): Servo Motor, Power Cell, Synth Fiber, Psi Membrane from common parts.
- Colony creatures: Mutant Rat, Maintenance Bot (passive), Scuttle Drone, Junk Crawler (armored), Rad Hound packs,
  Scavengers + Gunners, Bomb Bot (explodes), Medic Drone (heals), Sentry Turret (doesn't move), Security Android
  (shield), Glitched Synth (teleports), Irradiated Husk (night), mini-boss Warden Mech (summons drones).
- Xeno creatures: Lumen Moth and Hexapod Grazer (passive), Spore Puffer, Hive Drone swarms, Acid Spitter, Crystal
  Crawler, Tendril Lurker (roots), Xeno Stalker, Hive Warrior, Psi Floater (stuns, teleports), Spore Behemoth
  (neutral), Void Skitter (night), mini-boss Hive Queen (summons drones).
- Drops: power cells, servo motors, synth fiber, android cores, stim packs (heal), chitin, acid glands, xeno hide,
  psi membranes, spore sacs; Warden Core / Queen Jelly from the bosses. They'll feed the alien weapons and gear.
- **Alien class** (scripts/player/alien_kit.gd, Orders "reptilian" / "grey" / "cephalid", ultimates have "kit_ult"):
  - Reptilian (brute): Hardened Scales, Cold-Blooded Regeneration, Predator, Tail Sweep, Shed Skin, Venom Fangs, Ambush,
    Thick Hide, Blood Frenzy, Crushing Jaws, Apex Predator, Regrowth. R: Primal Roar → Savage Pounce → Titan Form.
  - Grey (psionic): Psi Barrier, Mind Reading, Telekinetic Strikes, Levitation, Psychic Feedback, Clear Mind, Phase Shift,
    Dominate, Echo, Mind Shatter, Ancient Mind, Astral Projection. R: Paralysis Shot → Psychic Storm → Mothership.
  - Cephalid (tentacles): Eight Arms, Ink Jet, Neurotoxin Suckers, Camouflage, Crushing Grip, Regrow, Squeeze, Deep
    Pressure, Venom Master, Chromatophores, Three Hearts, Arms Everywhere. R: Ink Storm → Kraken's Grasp → Leviathan.
  - Weapon types (Skills.ALIEN_CLASSES): Bio-Claws, Plasma Glaive, Plasma Blaster, Psi Focus, Tendril Lash, Carapace
    (off-hand, "shield": true + "class": "carapace"). 4 actives + 2 passives each; only apprentice weapons so far.
- Sci-fi gear: 3 crafted weapons per alien weapon type (scrap → colony tech → xeno), Warden's Arm Cannon and Queen's
  Sting from the bosses, Scavenger Rig / Synth Plating / Chitin Suit, Mag Boots, Xeno Striders, Circuit / Psi rings,
  Warden's Heart and Royal Jelly Charm amulets, Nano Medkits, Plasma Grenades, Spore Bombs.
- Big guarded bases (always a few per world), each with **sealed armories** that open when you take the base's core:
  two pieces of gear a tier above the zone (World._roll_armory):
  - **military outposts** in the colony (walls with gates, sandbag nests, a keep; Colony Marines, Sentry Turrets,
    Heavy Gunners, Medics, Security Androids, a Base Commander; hack the command console)
  - **research stations** in the Xeno Wilds (an overrun lab held by aliens; hack its console)
  - **hive citadels** deep in the wilds (round chitin walls, drones, warriors, spitters and a Hive Queen; kill the hive
    heart)
- **Supply drops** (scripts/systems/supply_drop.gd): every 5-7 minutes a pod comes down 18-30 tiles from you, with a
  warning and its direction; it lands guarded and is a military crate. Gone after 4 minutes.
- Sci-fi loot tiers: 1 colony, 2 colony edge / outer wilds, 3 deep wilds (the top crafted gear); sci-fi elites drop
  sci-fi parts and often gear.
- **Exclusive gear** (items.json "exclusive", World.roll_exclusive): never craftable, rarer than the top crafted tier:
  military outpost armories (Officer's Carbine, Breacher Gauntlet, Confiscated Xeno Blaster, Marine Exo-Plate, Combat
  Jump Boots, Commander's Signet), research station armories (Prototype Railgun, Psi Amplifier, Prototype Plasma
  Thrower, Phase-Weave Suit, Gravity Boots, Quantum Loop), hive citadel caches (Royal Stingers, Hivemind Edge, Royal
  Spore Cannon, Royal Carapace, Hive Crown, Royal Guard Greaves), supply drops (Paratrooper SMG, Sky-Watch Drone,
  Drop-Trooper Glaive, Paratrooper Vest, Airborne Boots, Drop Beacon), elites (Hunter's Trophy, Veteran's Band).
  Drops favor what your class can use.
- **Crashed UFOs** in the Xeno Wilds (right click: 3 waves of aliens — Alien Soldiers,
  Brutes, xeno creatures, then the UFO Overseer — scripts/systems/ufo_event.gd; beat them and it drops alien alloy,
  maybe a UFO core: Alloy Plate Armor, Saucer Core amulet).
- Points of interest: crashed pods and colony ruins (supply crates with sci-fi loot), scavenger camps, drone nests
  (Drone Hub), cargo yards, greenhouses, hives (Hive Mound), crystal groves, spore gardens, xeno wrecks, boneyards,
  psi groves. `--census-scifi` prints what a sci-fi world is made of.
- Items belong to a world (Items.world_of: explicit "world", else gear / potions / bombs = medieval, materials /
  building / defenses / tools = both). The crafting window only shows the world you're in.
- 1v1 staging + raid: about a third of the usual creatures, spawning ~3x slower (Spawner.MATCH_SPAWN_K).
- **Android class** (scripts/player/android_kit.gd, Orders "juggernaut" / "infiltrator" / "exterminator"):
  - Juggernaut (tank): Reinforced Frame, Kinetic Plating, Steady Platform, Shield Matrix, Self-Repair, Mag Anchor,
    Overload Core, Heavy Plating, Retaliation Protocol, Reactor, Failsafe, Crushing Weight.
    R: Missile Barrage → Siege Mode → Titan Mech.
  - Infiltrator (stealth / crits): Targeting AI, Optical Camo, Disruptor, Overclocked Legs, Weak Point Scan, Backstab
    Protocol, Evasion Matrix, Ghost Protocol, Nanoblades, Phase Dodge, Kill Switch, Afterimage.
    R: Cloak → System Hack → Assassination Protocol.
  - Exterminator (relentless hunter): Target Lock, Relentless (no slows), Thermal Vision, Endoskeleton, Adaptive Armor,
    Cold Calculation, Heavy Arsenal, No Pain, Self-Rebuild, Intimidation, Reboot, Exterminate.
    R: Turret Mode → Overkill → Total Annihilation.
  - Weapon types (Skills.ANDROID_CLASSES): Mono-Blade, Power Fist, Rail Rifle, Pulse SMG, Rocket Launcher, Shield
    Generator (off-hand, "shield": true + "class": "shield_gen"); 3 crafted weapons each + Warden's Fist / Queen's
    Railgun from the bosses; Combat Chassis, Stealth Suit, Thruster Boots, Targeting Chip, Power Core Ring, Android
    Heart; Repair Kit, EMP Grenade (stuns), Overclock Chip.
- **Human class** (scripts/player/human_kit.gd, Orders "engineer" / "trooper" / "soldier"):
  - Engineer (robots): Scrap Bot, Battle Robot (20, melee: leaps and smashes), Heavy Bot (55), Field Repair, Reinforced Bots, Weapon Upgrades,
    Self-Destruct, Salvage, Shield Link, Emergency Rebuild, Robot Link. R: Deploy Sentry → Assemble Titan Bot → Robot Army.
  - Trooper (legion soldier): Standard Armor, Drilled Aim, Grenadier, Squad Support (+ Fireteam), Riot Formation,
    Jetpack, Detonators, Veteran, Focus Fire, Last Stand, Squad Leader. R: Suppressive Volley → Drop Pod → Legion Assault.
  - Soldier (guns): Gun Nut, Explosive Rounds, Extended Mag, Incendiary Ammo, Adrenaline, Ricochet, AP Rounds, Tough
    as Nails, Drum Mag, Napalm Mix, Die Hard, Trigger Happy. R: Lead Storm → Grenade Spam → Doomsday Cannon.
  - Weapon types (Skills.HUMAN_CLASSES): Blaster Carbine, Shotgun ("pellets" + "spread"), Minigun ("spin": fires faster
    the longer you shoot, spin lasts 1.5s between bursts), Flamethrower ("flame": a burning cone); both keep firing at the nearest
    foe while you walk (Player.heavy_gun, 20% / 10% slower while firing), Riot Shield (off-hand), and the engineer's machines: Drone / Battle Robot / Aircraft ("machine": the item
    is a machine that flies or walks with you; your basic attacks and its "kit" skills are what it does).
- No caves or dungeons yet.
- Medieval creatures never spawn there (Monsters.world_of + Spawner); wood / stone / ores still drop so building works.

## Champions, epic monsters and constructions (content pack)

- **Champions** (monsters.gd, trait "champion"): overworld mini-bosses, each living in its own lair (structures.gd).
  The lair's **locked hoard** (Æ) opens when the champion dies (trait "unseals"): rich loot plus two pieces of gear.
  Each champion drops world gear and often one of its two unique pieces. Champions leash to their lair; lairs respawn
  after 15 minutes. Every world gets each lair once (WorldLayout.GUARANTEED).
  - Medieval: Gorehorn (boar wallow), Old Greymane (wolf den), the Black Knight (castle ruins, with guards and
    archers), the Bandit Warlord (bandit fort), the Goblin King (goblin stronghold), the Bog Witch (witch hut).
  - Sci-fi: the Raider King (raider fortress), the Scrap Titan (mech graveyard), the Stalker Prime (stalker den),
    the Spore Matriarch (fungal heart). Their hoards are sealed armories.
- **Epic monsters** (scripts/systems/epic_hunt.gd): every 9-13 minutes (first after 7, zone 6+) an epic world boss
  turns up 22-32 tiles from you, announced with its direction and reminders; left alone for 5 minutes it moves on.
  Forest Colossus, Wyvern, Werewolf Lord (night only) in the medieval world; Void Leviathan and Rampant Warmech in
  the sci-fi world. Each has two unique drops plus world gear and a pile of loot.
- **Constructions without a boss**: watch forts (castle guards + archers), old mines (ore rocks, claim jumpers),
  comms relays (drones, a turret).
- **World gear**: ordinary chests out in the world hold a piece of gear 30% of the time (World.WORLD_GEAR in the
  medieval world, the sci-fi gear tiers there). 48 new items: champion / epic uniques and chest gear with bleed,
  stun, poison, lifesteal, crit, thorns and more. Icons are recoloured in tools/art_v2.py (ICON_RECOLORS).
- **Summons only join your fights**: star companions, fairies, undead, mercenaries and machines attack something only after
  you hit it, it hits you, or it hits one of them (Player.is_foe, 10s memory). The Phantom Titan still hunts on its own.
  Test: `ONLY_SUMMON=1`.
- **Necromancer souls**: a raise costs 20 souls, plus 10 for each undead already walking with you (MageKit.raise_cost; the
  HUD shows souls / next cost). Army of the Dead pays the rising price for every extra rise.
- **Aggro is harder to shake**: a chase drags a monster up to 16 tiles from its territory (guards 20), it keeps hunting
  7s out of sight and only drops you past 1400px or 2.8x its aggro range once calm (Enemy.LEASH_TILES etc.). Test: `ONLY_AGGRO=1`.
- World events (supply drops, epics) also run during a 1v1's prep phase; they stay off in staging, raids, practice.
- Test: `ONLY_CONTENT=1`.

## Snow biome (levels 25-50)
The first mid-level biome with its own creatures; the Desert and the Jungle have theirs too (below).
Snow creatures only spawn in the snow (monsters.gd `"biome": "snow"`, Monsters.BIOME_ROSTERS):
- Passive: Snow Hare, Caribou. Neutral: Musk Ox (charges), Polar Bear, Mammoth (rare giant).
- Hostile: Snow Wolf packs (slowing bite), Ice Slime (shoots frost, splits), Frost Imp (ranged, teleports),
  Frost Raiders (melee + archers), Yeti (elite: snowball slows, slam, regenerates). Night: Ice Wraith.
- Mini-boss: Frost Giant (ice blast stuns): drops the Frost Giant Heart and sometimes Frostbrand.
- Crafts (workbench): Frost Pelt / Polar Bear / Yeti Hide armor, Snowshoes, Mammoth Shield, Ice Crystal Ring,
  Heart of Winter; Frostbite Sword, Glacier Spear, Mammoth Maul, Antler Longbow, Frost Crossbow, Frost Wand,
  Glacial Staff, Yeti Tome, Frost Axe, Icicle Dagger, Caribou Bow, Frost Sling, Horn Knife, Frost Quiver, Frost Scepter,
  Frozen Ritual Dagger, Frost Rune Stones: every weapon type (frost weapons slow).

## Desert biome (levels 25-50)
- Passive: Sand Lizard, Camel. Neutral: Sand Rhino (armored, charges).
- Hostile: Jackal packs (poison bite, hit and run), Vulture, Giant Scarab (armored), Giant Scorpion (poison),
  Sand Raiders (melee + archers), Djinn (fire spray, teleports), Basilisk (elite: petrifying gaze stuns). Night: Mummy (weakens).
- Mini-boss: Sphinx (summons jackals, leaps): drops the Sphinx Heart and sometimes the Sunblade.
- Crafts: Scarab / Rhino Hide armor, Nomad Robes, Lizard Boots, Scorpion Ring, Eye of the Sphinx, and a desert weapon
  for every weapon type (poison, bleed, crits).

## Jungle biome (levels 25-50)
- Passive: Toucan, Tapir. Neutral: Gorilla (enrages).
- Hostile: Crocodile (lurks near water, grabbing lunge), Jaguar (pounces, bleeding bite), Poison Dart Frog (poison spit),
  Jungle Widow (rooting web, poison), Man-Eater Plant (doesn't move: rooting vines + a long bite), Headhunters (melee +
  poison blowgunners), Silverback (elite: leaps, stuns, enrages). Night: Shadow Panther.
- Mini-boss: Temple Golem (armored, charges, rooting blast): drops the Golem Core and sometimes the Jade Blade.
- Crafts: Crocodile / Jaguar / Silverback armor, Vine Sandals, Jade Ring, Heart of the Temple, and a jungle weapon
  for every weapon type.

## Dungeons (forest)

10 per map in the forest: 6 small (mini-boss), 3 medium (boss), 1 large ("The Sunken Keep", 2 mini-bosses + The Hollow King).
Need level 15. Purple diamonds on the minimap mark them; an arrow at its edge points to the nearest one. Each interior is its own sealed room-and-corridor layout (scripts/world/dungeons.gd), different every map.
Themes: Kobold Warren / Forgotten Crypt / Fungal Hollow. Rooms fill with monsters as you approach (scripts/systems/dungeon_manager.gd).
- Gated treasure rooms: locked iron door (Rusty Key from a chest), cracked wall (pickaxe), rotten barricade (axe), chasm (hook / glider)
- Sealed vault under a deep pit: needs a Rope
- Traps: spike plates (boots halve, squirrel/ironshod boots ignore), arrow slits, gas vents; bog floors slow you without boots
- Dark: braziers, torches, Night-Eye potion, Wisp Lantern. Shrines bless you, sarcophagi hold loot... or skeletons
- New creatures: kobolds (spear / trapper / sapper), giant rats, cave bats, skeleton warriors (shield: hit from the side,
  while they attack, when stunned, or with a club), ghouls, cultists, wisps (explode), mimics, animated armor, gelatinous cubes,
  myconids, gargoyles (statues), spiderlings
- Bosses with phases: Kobold Chieftain, Grave Warden, Myconid Elder, Ogre Warlord, Bone Lord, Broodmother, The Hollow King
- Boss dead: dungeon cleared, bonus xp, boss chest + exit portal. Refills 10 min (game time) later
- Dungeon-only loot by rarity (uncommon / rare / epic / legendary): chests are mostly weapons (every knight, archer and
  mage weapon class has dungeon-only ones, e.g. Barrow Sabre, Batwing Bow, Spore Wand, Cultist Grimoire), armor, boots, shields,
  and less often rings (2 slots) and amulets. Boss uniques. New crafts: rope, kobold scale armor, ratskin boots, greater healing potion,
  escape scroll, holy water (4x vs undead), wisp lantern, bone plate
- Dev: `--dungeon=small|medium|large|0-4`, `--boss-room`, `--outside`; creative panel World tab has dungeon buttons

## Creative mode

Tick "Creative mode" on the class screen (or run with `-- --creative`). **F1** opens the panel, **T** teleports to the mouse.
Player: level, order points (0–75), max weapon levels, unlock all skills, heal / food, god mode,
no cooldowns, fly, fast move, free crafting. Items: every item (search + categories), click for a stack. The crafting window (B) also has a search bar (name or ingredient).
Creatures: spawn any creature at a chosen level, kill all. World: time of day, time speed, stop spawns,
teleport to biomes / structures / spawn. Dev: `--creative-tab=items` opens the panel at start.

## Alchemy + gear (crafting)

Alchemy Table: swiftness / strength / stoneskin / night-eye potions, brain tonic (weapon XP), unicorn elixir,
fire bombs and poison flasks. Movement gear with cooldowns: glider (over anything), grappling hook (pull to a
tree / rock / wall), climbing claws (over ridges and walls). Digging claws, darts, lucky charm. Weapons with
properties: unicorn lance (heal on hit), werewolf claws (lifesteal), dire fang blade (bleed), heartwood maul
(stun), heartwood shield (regen). Crafting window has category tabs and only lists your own class's weapons and gear (shields = knight; bows, quivers, arrows = archer; wands, staffs, tomes = mage); copper / iron axes stay craftable for everyone for chopping.

## Forest nature + structures (scripts/world/structures.gd, chunk_gen.gd)

- **Vegetation**: trees placed with even spacing (one candidate per 2x2 block), grove noise makes dense
  woods and open meadows; oak / young oak / birch / pine / ancient oak / fallen logs. Under trees:
  mushrooms, ferns, bushes, saplings. Meadows: flower patches, tufts. Rock fields hold the ores.
  Lakes get reeds and lily pads. Ground types blend with soft, wobbly edges.
- **~40 forest structures per map**, ~30 designs, each randomised (variant, mirror/rotate, ruin damage,
  trodden ground, scattered props) and spaced apart (the same kind never near itself).
  - **Creature homes** keep their creatures and refill them: wolf den, bear cave, spider nest, ant colony,
    goblin camp, bandit hideout, graveyard (night), fairy ring, ancient grove (ents), slime pond,
    boar wallow, troll bridge. Homes with a core (den, egg sac, totem, queen mound, fairy stone,
    bear cave) can be **destroyed** (right click) for loot + XP and stop respawning.
  - **Random places**: abandoned cabin, hunter lodge, ruined tower, stone circle, shrine, well, farm,
    broken wagon, lumber camp, old campsite, fallen giant. Sometimes (rarely) someone is there.
- **Trails** connect spawn and places; rivers get some **bridges**. Spider webs slow you down.

## Forest creatures (scripts/entities/monsters.gd)

33 creatures defined as data (level range, stats, behaviour, attacks, traits, habitat, groups):

- **Calm** (run away): frog 1, squirrel 1-2, turkey 1-3, deer 2-5
- **Neutral** (fight back when hit): boar 3-9 (charge; stunned if it hits a tree), porcupine 5-10
  (quills punish melee), black bear 10-16 (enrages), unicorn 15-22 (very rare, flees when hurt)
- **Hostile**: slime 1-8, big slime 5-10 (splits), fox 2-6 (hit & run), owl 3-6 (night, dives),
  salamander 4-9 (water, spits fire), wolf 4-10 (packs), monkey 5-10 (throws rocks), zombie 5-12 (night, slows),
  huge ant 6-12 (anthills), goblins 6-18 (goblin / archer / shaman healer / brute), bandits 8-18 (+ chief at camps),
  skeletons 8-14 (night), fairy 8-14 (teleports), giant spider 10-16 (webs slow you), dire wolf 14-20 (howl buffs pack)
- **Rare elites** (deep forest): troll 18-24 (regenerates - abilities stop it), ent 18-25 (disguised as a tree,
  roots you), werewolf 20-25 (night), cyclops 22-25 (boulders)

**Aggro**: hostile monsters notice you first (yellow "?", ~1s) and only charge ("!") if you stay; walls and
trees block their sight. Each has a home territory: dragged ~10 tiles away (or out of sight for 3s) it
gives up, walks home and heals. Only 2 melee + 2 ranged monsters attack at once; the rest circle.

Spawns depend on habitat (water, dense trees, open ground, anthills), zone danger level, day/night and a
slow "local favourite" map per creature. Bandit and goblin camps have guards that come back after a while.

**Leveling**: kills give XP (less for monsters far below you). Each level: +14 max HP, +7% damage. There is no stamina or mana: skills are limited only by their cooldowns.
Creatures by world: medieval ones have 40% less health and deal 20% less damage; sci-fi ones are 10% tougher (health and damage).
Sci-fi traps: spike trap, tripwire, slime puddle, tar pit, web trap, blast mine, fire grate and spiked barricade can be crafted from scrap metal, synth fiber, bio-gel, power cells, volatile charges and acid glands.
Tuned toward ~level 25 at the 1:30 early fight.

## Survival loop

- **Food** drains over time. You only regenerate HP while fed; at 0 you starve.
- Trees regrow, berry bushes refill, rocks don't.
- Day: slimes and wolves. Night: skeletons too. Lights (campfire, torch, furnace) matter at night.
- Progression: wood → workbench → stone walls/floors, furnace → copper/iron bars → anvil →
  better tools, swords and armor. Wolves drop hide (leather armor) and meat (cook at a campfire).

## Layout

```
data/items.json, recipes.json   all items + recipes (add content here)
scripts/world/defs.gd           ground + object definitions (harvest, block, station, light)
scripts/world/world_layout.gd   the big picture: island, regions, biome tiers, levels, ridges, rivers, POIs, caves
scripts/world/chunk_gen.gd      per-chunk detail: biome painters, POI templates, cave interiors
scripts/tools/map_preview.gd    renders maps to PNG
scripts/world/world.gd          map state; every edit goes through set_object()/set_ground()
scripts/entities/creature.gd    shared free movement + pathing, HP, damage
scripts/entities/projectile.gd  skillshots / arrows;  effect.gd = rings, bursts, telegraphs
data/abilities.json             Q W E R ability numbers
scripts/player/                 player controls + inventory
scripts/entities/enemy.gd       monsters (stats in KINDS)
scripts/ui/hud.gd               side panel, hotbar, messages, crafting
tools/gen_art.py                draws the base pixel art (python3 tools/gen_art.py)
tools/art_v2.py                 art pass 2, painted into the atlases: natural ground textures + rounded
                                edges (12 per ground), redrawn trees / rocks / bushes, outline + shading
                                pass on every creature sheet (reads tools/art_src/creatures); --humanoids re-renders the
                                85 humanoid sheets with the new body (draw_humanoid_v2) into art_src
shaders/ground.gdshader         big soft light / dark patches over the ground in world space
```

## Dev tools

```bash
godot --headless --path . -- --selftest --seed=42   # automated gameplay checks
godot --path . -- --shot=out.png --frames=120       # screenshot
#   extra flags: --seed=N --night --give --base --enemies --fight --craft --zoo --goto=<biome> --poi=<structure>
godot --headless --path . -- --preview-area=area.png --seed=3   # top-down view around spawn
godot --headless --path . -- --census --seed=3        # count live monsters around the player
```

After changing art: `python3 tools/art_v2.py && godot --headless --path . --import`.
Re-running gen_art.py reshuffles every image (one shared random stream); if you must, copy the new creature
sheets into tools/art_src/creatures and run art_v2.py after it. art_v2.py seeds each sprite by its name.
