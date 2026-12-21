# Crystalquake

A Roblox simulator where you train your stomp, send shockwaves through the
ground to uncover crystals, and discover the Entities hidden inside them.

Unlike most collection simulators, every Entity is meant to stay useful: low
rarities are far cheaper to level, every Entity can fill a specialised role, and
anything not on your team can be out on an expedition.

## Core loop

1. **Train** – stand on a training machine in the hub to gain strength automatically.
2. **Stomp** – stomp in the arena (button or `F`) to send out a shockwave. It pays
   shards and can uncover crystals; more power reaches better crystal tiers.
3. **Discover** – walk into your crystals to collect them, then open them on the
   Quake-Pad (`G`) for shards, materials and Entities.
4. **Collect** – Entities roll a species (rarity + element), mutation, size and personality.
5. **Develop** – level Entities, assign roles (Stomper, Trainer, Prospector,
   Explorer) and build a team. Matching or mixing elements triggers synergies.
6. **Explore** – send up to three Entities on timed expeditions for materials,
   crystals and XP. Expeditions keep running while you are offline.
7. **Upgrade** – unlock stronger machines and buy upgrades with shards and materials.

Everything outside the hub is managed from the Quake-Pad, so there are no huge
maps to cross.

## What is in this first slice

| Area | Status |
| --- | --- |
| Hub (spawn, stomp arena, 5 training machines) | Built from code at server start |
| Training, stomping, crystal spawning and collection | Playable |
| 4 crystal tiers, 16 species, 6 rarities, mutations, sizes, personalities | Playable |
| Teams, roles, element synergies, levelling | Playable |
| 4 expedition environments | Playable |
| Machine unlocks and 4 upgrades | Playable |
| Saving (DataStore, autosave, session-only fallback if loading fails) | Basic, no session locking yet |
| Shops, research facilities, player plots, Entity models, sound | Not started |

Balance numbers are first guesses and all live in `src/shared/Config`.

## Project layout

```
default.project.json     Rojo project
src/shared/Config/       Tunable data: Entities.luau, World.luau
src/shared/Logic.luau    Pure game rules, shared by server and client
src/shared/Format.luau   Number and time formatting
src/server/              Data, hub builder, training, stomping, action handlers
src/client/              HUD, stomp input, effects, Quake-Pad UI
```

The server owns all state. The client sends requests through one `Action`
remote and every handler validates its arguments.

## Running it

Requires [Rojo](https://rojo.space) 7.

```sh
rojo build -o Crystalquake.rbxl   # then open the file in Roblox Studio
# or
rojo serve                        # and connect with the Rojo Studio plugin
```

To test saving in Studio, publish the place and turn on
*Game Settings → Security → Enable Studio Access to API Services*. Without it
the game still runs, but progress is session-only.
