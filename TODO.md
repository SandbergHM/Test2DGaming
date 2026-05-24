# Roadmap / To-do

Next-phase roadmap for the physics spell roguelike. Previous roadmap (meta progression,
difficulty tiers, hub, legendary relics, crate variants, …) is shipped — this is the
*next* set of work, organized so you can pick a path top-to-bottom or cherry-pick.

> **Recommended path:** Player feel → Status / elemental layer → Daily seed.
> That sequence is "feels better immediately", then "multiplies existing content",
> then "gives the game something to share".

---

## 1. Player feel & movement

Tiny tweaks, outsized impact.

- [x] **Coyote time** — `player.gd`: allow jump for ~0.08 s after walking off a ledge.
- [x] **Jump buffering** — queue a jump press for ~0.1 s before landing.
- [x] **Dash** — `Shift` triggers a horizontal burst with brief i-frames; base movement (not a spell).
  - Future: relic synergy that arms bomb crates the dash passes through.
- [ ] **Wall slide / wall jump** — required for vertical layouts; gate behind a meta unlock.
- [x] **Camera shake & freeze frames** — `HitFeedback` shakes on crit, player hit, bomb,
  overcharge, boss hit, enemy death; brief `Engine.time_scale` hit-stop on crit/bomb/boss/overcharge.

## 2. Status / elemental layer

A shared status system on every damageable body that unlocks content combinatorially.

- [ ] **`StatusController`** node on `PhysicsEnemy` and boss
  - Tracks stacks + duration per element: BURN, SHOCK, FREEZE, WET.
  - Drives tick damage, visual overlay, slow factor.
- [ ] **Tag spells & relics with elements**
  - Bolt → SHOCK, Gravity Well → FREEZE on dwell, Force Burst → WET (small AoE).
  - Grapple impact → BURN on latched target.
- [ ] **Element reactions** (status × status)
  - WET + SHOCK → +50% damage + chain to nearest wet enemy.
  - WET + FREEZE → adds 1 s stun.
  - BURN + FREEZE → "thermal shock" burst damage, clears both.
- [ ] **Status-driven relics** (3 starters)
  - *Conduction Coil* — SHOCK arcs to one extra enemy.
  - *Steam Burst* — WET + BURN consumes both for AoE.
  - *Brittle Frost* — FROZEN enemies take crit damage on next hit.
- [ ] **HUD chips** for active player buffs (e.g. wet from rain modifier, overcharge ready).

## 3. Content drops

- [ ] **Second boss** — appears on a future room (e.g. 16) or replaces room 8 in Hard mode.
  - Behavior idea: splits into shards on phase 2; shards must be funneled into walls.
- [ ] **Two more spells**
  - *Mirror Wall* — projectile that becomes a short-lived reflective surface.
  - *Tether* — links two enemies; damage to one propagates at 40% to the other.
- [ ] **New enemy archetype: Summoner**
  - Stationary, periodically spawns weak minions; rewards prioritization.
- [ ] **Mini-bosses on rooms 4 & 6**
  - Guaranteed encounter; guaranteed Rare+ relic drop.
- [ ] **More room layouts**
  - Target: 4–6 new layouts so the rotation feels fresh past room 5.
  - Include vertical layouts that pay off Wall jump if shipped.

## 4. Hub depth

- [ ] **Quest log (Archivist)**
  - 3 active quests, randomized from a pool. Examples:
    - "Clear room 6 without healing" → 10 shards.
    - "Destroy 30 bomb crates" → unlock cosmetic trail.
    - "Finish a run with 4+ relics from one synergy pair" → 25 shards.
  - Persist progress in `meta_progression.cfg`.
- [ ] **Cosmetic vendor (Quartermaster)**
  - Spend shards on player colors, projectile palettes, hub-only outfits.
  - Pure cosmetic — never affects balance.
- [ ] **Training dummy** in the hub
  - Stationary `PhysicsEnemy` with reset button.
  - Damage-per-second readout, last-hit damage popup.
- [ ] **Codex kiosk**
  - Lists discovered spells, relics, enemies with descriptions.
  - "Locked" entries show silhouette + unlock hint.

## 5. Meta progression v2

- [ ] **Daily seed**
  - `hash("YYYY-MM-DD") → seed`, deterministic enemy/reward rolls.
  - Hub kiosk shows today's seed; end screen shows result (rooms cleared, time).
  - Local leaderboard, optional later.
- [ ] **Achievements**
  - 20+ small goals (first crit, kill 10 enemies with crate impact, beat Hard with no relic skips, etc.).
  - Reward: cosmetics or titles only — never raw power.
- [ ] **Ascension / Heat levels**
  - Stacking modifiers on top of Hard (more enemies, elite chains, cursed crates, …).
  - 10 levels, each tracks a personal best.
- [ ] **Run history**
  - Last 10 runs visible on a hub kiosk: build, rooms cleared, cause of death.

## 6. Polish & QoL

- [ ] **Settings menu**
  - Master / SFX / Music volume sliders, fullscreen toggle, key rebinding.
  - Persisted to `user://settings.cfg`.
- [ ] **Hover tooltips** in `upgrade_picker.gd`
  - Long-form description, current stat preview, synergy chain.
- [ ] **Particle pass** with `GPUParticles2D`
  - Crate destruction (per-variant color), bomb explosion, overcharge ready/fired,
    kinetic impact spark, crit burst.
- [ ] **Audio polish**
  - Hub ambient layer, side-chain music duck on boss hit, distinct cue for overcharge.
  - Spatial 2D mixing for crate explosions far from camera.
- [ ] **Better damage numbers**
  - Stack-then-fade for fast hits (avoid scrolling number wall).
  - Color shifts by element once status layer ships.

## 7. Code / tech debt

- [ ] **Save versioning**
  - Add `version` key to `meta_progression.cfg`, `loadout_settings.cfg`, `difficulty_settings.cfg`.
  - `MetaProgression._load_from_disk` runs migrations.
- [ ] **Unify registries**
  - Spells, relics, upgrades, room modifiers should all expose the same registry shape
    (`get_definition(id)`, `roll(...)`, `list_ids()`). Refactor outliers.
- [ ] **Cache hot lookups**
  - Replace `get_tree().get_first_node_in_group(...)` calls inside `_physics_process`
    with cached references invalidated on phase change.
- [ ] **Headless tests**
  - `tests/` folder with `--headless --script` runners for `RewardPool`, `EnemyRegistry`,
    `RunDifficulty` weight math, `MetaProgression` shard accounting.
- [ ] **Performance profile**
  - Run `--debug-collisions` once, look for over-allocated rigid bodies / particle storms
    in busy rooms. Pool projectiles if needed.
- [ ] **Error logging**
  - Wrap `push_error`/`push_warning` in a `Log` helper that also writes to `user://run.log`
    so end-user bug reports are actionable.

---

## Stretch / "if we have a month"

- [ ] **Character classes** — 2–3 starting kits with different stats and signature relic.
- [ ] **Branching room paths** — choose between two next-room previews (combat / shop / event).
- [ ] **Event rooms** — non-combat encounters with risk/reward choices.
- [ ] **Local co-op** — 2nd player on a gamepad; shared lives.
- [ ] **Steam build** — itch.io first, then Steam page with screenshots from the polish pass.
