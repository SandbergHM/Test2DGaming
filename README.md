# Test2D Gaming — Physics Spell Roguelike

A Godot 4.6 2D action roguelike where combat is driven by **real physics forces** and **run-based progression** across eight rooms.

## Run

Open `test-2-dgaming` in Godot 4.6 and press **F5** (`scenes/run/run_game.tscn`).

## Roguelike loop

1. **Training Hub** — move around, shoot crates, talk to NPCs (E)  
2. **Enter the Run Gate** on the far right to start a run (**ESC** for loadout, difficulty, unlocks)  
3. **Clear the room** — defeat all enemies (or the boss on room 8)  
4. **Pick 1 of 3 rewards** — stat upgrades **or** relics (weighted by rarity)  
5. Repeat for **8 rooms**, then **victory**  
6. On death or victory, review stats and **Return to Hub**  

**Between rooms** you heal a portion of max HP (25% early, scaling up to 30% in rooms 6–7).

## Controls

| Input | Action |
|-------|--------|
| A / D | Move |
| Space | Jump (coyote time + jump buffering) |
| **Shift** | Dash (horizontal burst, brief i-frames) |
| Mouse | Aim |
| Hold LMB | Cast selected spell |
| 1 / 2 / 3 / 4 | Select equipped spell slot |
| **ESC** | Run Settings (loadout, difficulty, unlocks) |
| **E** (near NPC) | Talk |

## Meta progression

Progress persists in `user://meta_progression.cfg`:

- **Shards** — earned at the end of every run (rooms cleared, kills, damage, bonus for victory)
- **Unlocks** — spend shards to permanently unlock spells and relics for loadout and reward pools
- **Bolt** is free; Burst / Well / Grapple cost more; relic costs scale by rarity
- **Profile** — best rooms cleared, lifetime runs/wins on the title screen and end screen

Use **Configure Loadout → Unlocks** to purchase content, then the **Loadout** tab to choose what can drop and what you start with.

## Difficulty

Choose **Normal** or **Hard** on the title screen before each run (saved to `user://difficulty_settings.cfg`).

| | Normal | Hard |
|---|--------|------|
| Elite rooms | Scheduled on rooms 2, 4, 6 | +38% chance for surprise elites on other rooms; 28% double-elite on scheduled elite rooms |
| Relic drops | Standard rarity weights | Lower Epic/Legendary odds; more Normal picks |
| Reward screen | Up to 2 relic options (after room 1) | Max 1 relic option |
| Room modifiers | Standard weights | More Reinforced / Horde / Elite Assault; fewer Low Gravity / Crate Yard |
| Enemy mix | Standard | More shooters, shielders, and bruisers |
| Between-room heal | 25–30% max HP | ~28% weaker heals |
| Meta shards | Standard | +30% bonus |

Hard does **not** rely on blanket enemy HP or damage multipliers — pressure comes from elites, rewards, and room twists.

## Spells

| Spell | Role |
|-------|------|
| **Bolt** | Fast projectile, knockback (starting spell) |
| **Force Burst** | Radial knockback at aim point |
| **Gravity Well** | Pull + damage over time; implodes with Collapsing Well relic |
| **Grapple Hook** | Latch onto terrain and pull yourself to the hook point |

Unlock spells in-run from the upgrade pool (up to 4 equipped; meta-unlocked spells only). Each spell can level to 5 (+15% damage and knockback per level).

## Upgrades (stat progression)

- **Unlock** Burst, Gravity Well, or Grapple Hook  
- **Spell level** — +15% damage and knockback per level  
- **Vitality** — max HP  
- **Swift Boots**, **Quick Cast**, **Arcane Focus**, **Kinetic Mastery**  
- **Keen Aim** — crit chance (caps around 55% total)  
- **Lethal Focus** — crit damage multiplier  

Balance tuning lives in `scripts/run/run_balance.gd`.

## Relics

Relics are **passive** and change how you play. Each can appear only once per run. Reward picks use **rarity weights** (Normal / Rare / Epic / Legendary) with colored names on the HUD.

Some relics only appear after you unlock their spell (e.g. Shrapnel Core requires Force Burst).

| Relic | Rarity | Effect (summary) |
|-------|--------|------------------|
| Chain Lightning | Epic | Bolts can arc to a nearby enemy |
| Piercing Bolt | Rare | Bolts pierce up to 2 enemies |
| Shrapnel Core | Rare | Burst + crate destroys emit shrapnel rings |
| Collapsing Well | Epic | Wells implode on expiry |
| Life Drain | Normal | Heal on kill |
| Thorn Shell | Rare | Contact damage + knockback on touch |
| Volatile Crates | Normal | Destroyed crates explode (stacks with Bomb crates) |
| Brittle Curse | Rare | Fast enemies take bonus spell damage |
| Momentum Cast | Epic | Extra bolt while airborne |
| Glass Cannon | Legendary | +40% spell damage, +25% damage taken |
| Ricochet Paradox | Legendary | Bolts bounce off terrain once at full power |
| Overcharge Core | Legendary | Every 6s, next spell +80% damage and +55% knockback |
| Hookwell Anchor | Legendary | Grapple latch leaves a mini gravity well that pops |
| Kinetic Ram | Legendary | Sprint into enemies to damage and launch them |

## Relic synergies

Owning **both** relics in a pair unlocks a synergy (shown on the HUD and run summary). The reward picker hints when you are one relic away or when a partner relic is on screen.

| Synergy | Pair | Bonus |
|---------|------|--------|
| Storm Bolts | Chain + Piercing | Chain bolts pierce once |
| Overcharged Arc | Chain + Glass Cannon | 55% chain chance |
| Implosion Shrapnel | Shrapnel + Collapsing Well | Extra shrapnel on well implode |
| Razor Thorns | Brittle + Thorn Shell | +75% thorn damage |
| Kinetic Pierce | Momentum + Piercing | +1 pierce (3 total) |
| Volatile Cascade | Volatile Crates + Shrapnel | Bigger crate explosions |
| Blood Pact | Life Drain + Glass Cannon | 8 HP/kill, softer glass penalty |
| Thermal Runaway | Overcharge + Glass Cannon | Overcharge charges every 4.5s |
| Anchored Collapse | Hookwell + Collapsing Well | Hookwell wells full implode |
| Ramming Momentum | Kinetic Ram + Momentum Cast | Ram at lower sprint speed |
| Ricochet Prism | Ricochet + Piercing Bolt | +1 terrain ricochet |
| Leeching Implosion | Life Drain + Collapsing Well | Heal per enemy hit by implode |
| Brittle Shrapnel | Brittle + Shrapnel | Wider, stronger shrapnel rings |

## Critical hits

- **10%** base crit chance (upgrades + relics, capped ~55%)  
- **2.1×** base crit damage (upgradeable)  
- Crits use a larger popup, **CRIT!** label, screen shake, and distinct SFX  

## Enemy types

| Type | Behavior |
|------|----------|
| **Grunt** | Chases |
| **Skitter** | Chases, flees when rushed |
| **Bruiser** | Telegraphed lunge |
| **Shooter** | Kites and fires projectiles |
| **Shielder** | Blocks damage from the front (~55% reduction) |

### Elites (rooms 2, 4, 6)

| Elite | Twist |
|-------|--------|
| **Stalker** | Faster skitter |
| **Armored Bruiser** | Damage reduction, heavy lunge |

### Boss (room 8)

**Gravity Warden** — solo fight with pull and telegraphed slam attacks (~1,300 HP).

## Room modifiers

From room 2 onward, each room rolls one modifier (not on room 1 or the boss):

Low / heavy gravity, crate yard, reinforced enemies, horde, swift foes, or elite assault.

## Crates

Crates are physics props. Four variants spawn in combat rooms (one slot per room
is always a Normal crate so layouts stay readable):

- **Normal** (brown) — your everyday box.
- **Heavy** (slate gray) — slow but massive; hurled crates deal big kinetic damage.
- **Bomb** (red, gold core) — explodes on destruction, damaging and knocking back nearby enemies.
- **Health** (green, light core) — heals the player on destruction.

Any crate moving fast enough into an enemy deals **kinetic impact damage** scaled by speed
and mass. Use Force Burst, Gravity Wells, or Grapple swings to turn the arena into ammo.

## Room layouts

Five layouts ship in `scenes/rooms/layouts/`, picked at random each room:

- **The Bowl** — concave arena with stepped sides; everything funnels toward the center.
- **Pillars Hall** — three vertical columns plus a top connector for sniping over cover.
- **Bridge Crossing** — central pit hazard with a wooden bridge above and side ledges.
- **Sky Terrace** — multi-level vertical play; great for grapple/dash mobility.
- **Spike Yard** — twin spike strips and elevated platforms; knock enemies into the spikes.

To add a new layout: create a `Node2D` scene with `PlayerSpawn` (Marker2D), `EnemySpawnPoints`
(Node2D of Marker2D), and `PropSpawnPoints` (optional Node2D of Marker2D), then drop it into
the `LAYOUTS` array in `scripts/run/room_layout_registry.gd`.

If the registry is empty the hub overlay shows a notice and the Run Gate becomes inert.

| Room | Design |
|------|--------|
| **Open** | Wide main floor + side ledges and center block |
| **Split** | West/east floors, mid ledges, and a high sky bridge |
| **Pillars** | Wide floor, three pillars, and a top walkway |
| **Terrace** | Cascading terraces down into an east base floor |
| **Highline** | Low center pit, corner balconies, lifts, and a long catwalk |

Optional hazards: instance `pit_hazard.tscn` / `spike_hazard.tscn` manually in the editor.

**Leaving the arena** (void below ~Y 278 or past the side walls): enemies die as environmental kills; the player takes fall damage and respawns at `PlayerSpawn` (minimum 1 HP).

## Audio

SFX are `.wav` files in `assets/audio/sfx/`. Regenerate placeholders with:

```bash
py tools/generate_sfx.py
```

## Architecture

```
RunGame           — menu → combat → reward pick → win/lose
RunManager        — autoload: run state, spells, relics, room index
RunBalance        — HP counts, crit caps, heal ratios
CombatRoom        — layout, enemies, props, hazards
RewardPool        — weighted relic + upgrade rolls
RelicRegistry     — relic definitions + spell gates
RelicSynergyRegistry / RelicEffects
SpellRegistry     — spell scenes
GameAudio         — SFX playback
```

## Project layout

```
scripts/run/       — run_manager, combat_room, run_balance, reward_pool
scripts/relics/    — relic + synergy registries, effects
scripts/enemies/   — enemy + boss AI
scripts/props/     — crates, environmental hazards
scripts/ui/        — HUD, damage numbers, picker, end screen
scripts/audio/
assets/audio/sfx/
scenes/run/        — run_game.tscn (main scene)
scenes/rooms/      — combat_room + layouts
```
