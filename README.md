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

### Shop

Walk up to the shop counter in the hub and use the prompt. It sells crystals for
shards (only tiers your shockwave can already reach), timed boosts for materials
(x2 training, x2 stomp shards, x1.5 luck), and buys spare materials.

### Research lab

Opposite the shop. One project runs at a time, costs shards and materials, takes
real time (it keeps going offline) and gives a permanent bonus: shockwave power,
training gains, geode income, crystal luck or shorter expeditions.

### Plots

Every player is given one of twelve plots (the **MY PLOT** button teleports you
there). Your team stands on it for others to see. Entities that are *not* on the
team or an expedition rest there and fill the plot's geode with shards, including
while you are offline (up to four hours' worth), so a big collection always pays.

## Preview

These are renders of the parts the game's own hub and model code creates, drawn
outside Roblox, so lighting and materials will look different in Studio.

![Hub overview](docs/preview/hub-overview.png)
![Entities](docs/preview/entities.png)
![A player plot](docs/preview/plot-kay.png)

## What is in this first slice

| Area | Status |
| --- | --- |
| Hub (spawn, stomp arena, 5 training machines) | Built from code at server start |
| Training, stomping, crystal spawning and collection | Playable |
| 4 crystal tiers, 16 species, 6 rarities, mutations, sizes, personalities | Playable |
| Teams, roles, element synergies, levelling | Playable |
| 4 expedition environments | Playable |
| Machine unlocks and 4 upgrades | Playable |
| Shop (crystals, boosts, material trade) | Playable |
| Research lab (5 technologies, timed projects) | Playable |
| Entity models (16 species, 3 mutation looks, team follows its owner) | Built from simple parts |
| Player plots (team display, idle geode, teleport) | Playable |
| Saving (DataStore, autosave, session-only fallback if loading fails) | Basic, no session locking yet |
| Plot decorating, animation, sound | Not started |

Balance numbers are first guesses and all live in `src/shared/Config`.

## Project layout

```
default.project.json     Rojo project
src/shared/Config/       Tunable data: Entities.luau, EntityModels.luau, World.luau
src/shared/EntityModel.luau  Builds an Entity's model from its part list
src/shared/Logic.luau    Pure game rules, shared by server and client
src/shared/Format.luau   Number and time formatting
src/server/              Data, hub + shop builder, plots, training, stomping, action handlers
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
