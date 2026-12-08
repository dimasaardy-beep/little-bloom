# Little Bloom

A cozy 2D side-scrolling flower-gathering adventure made with **Godot 4** and **GDScript**.

You play as a florist who explores colorful areas, collects flowers, brings them back to the
flower shop, sells them for coins, and unlocks new places to explore.

> **Project status:** Sunny Meadow exploration with player movement, camera limits, cozy
> placeholder scenery, a working flower collection system, and a Tab-toggled inventory
> panel. The shop, selling, coins, and area unlocking are not implemented yet.

---

## Game concept

Little Bloom is a small, relaxing game about wandering through pretty places and picking
flowers. There is no combat or time pressure — the fun comes from exploring, filling your
basket, and growing your shop.

### Core gameplay loop

```
Explore → Collect Flowers → Return to Shop → Sell Flowers → Earn Coins → Unlock New Area
```

### Areas and flowers

| Area             | Flowers                          | Notes                          |
| ---------------- | -------------------------------- | ------------------------------ |
| Sunny Meadow     | Daisy, Tulip, Dandelion          | Starting area, bright and open |
| Whispering Woods | Bluebell, Lavender               | Unlocked with coins            |

### Visual style

- Cozy, colorful pixel art
- Soft, warm palette (sunny yellows, leafy greens, dusty blues)
- Small, readable sprites with a consistent pixel size
- Simple tile-based environments

---

## Engine and project configuration

| Item              | Value                                            |
| ----------------- | ------------------------------------------------ |
| Engine            | Godot **4.7.2 stable** (verified with `--version`) |
| Project format    | `config_version=5`                               |
| Renderer          | GL Compatibility                                 |
| Base resolution   | 640 × 360                                        |
| Window size       | 1280 × 720 (2× integer scale)                    |
| Stretch mode      | `canvas_items`, aspect `expand`, integer scaling |
| Texture filtering | Nearest (project default)                        |
| 2D pixel snapping | Transform and vertex snapping enabled            |
| Language          | GDScript                                         |
| Main scene        | `res://scenes/main/Main.tscn`                    |
| Autoloads         | `Inventory` (flower counts)                      |
| Input map         | `move_left`, `move_right`, `jump`, `interact`, `toggle_inventory` |

### Controls

| Action | Keys                   |
| ------ | ---------------------- |
| Move   | `A` / `D` or `←` / `→` |
| Jump   | `Space`                 |
| Collect flower | `E`            |
| Inventory | `Tab`              |

### Flower collection

Flowers are reusable `Flower.tscn` scenes with an exported `flower_type` (Daisy, Tulip,
or Dandelion). Walk close to a flower to show its `E` prompt, then press `E` to collect it.
The flower disappears and its quantity is added to the `Inventory` autoload:

```gdscript
Inventory.get_count("Daisy")
Inventory.get_all()
Inventory.get_total()
```

There is no shop interface yet. Collected quantities are stored separately for Daisy, Tulip,
and Dandelion.

### Inventory panel

Press `Tab` to open or close a cozy inventory panel. It lists the Daisy, Tulip, and
Dandelion quantities side by side with simple placeholder icons. The panel:

- Starts hidden when the game launches.
- Reads directly from the `Inventory` autoload, so it never keeps a second copy of the
  counts.
- Refreshes immediately when a flower is collected or the inventory is reset, using the
  `inventory_changed` signal.
- Does **not** pause the game — the player can keep moving while it is open.

`InventoryUI.tscn` is instanced once in `Main.tscn` on its own `CanvasLayer`, so it always
draws above the world.

### How to open the project

1. Launch Godot 4.7 (or a compatible 4.x version).
2. Choose **Import**, then select `project.godot` in this folder.
3. Open the project and press **F5** to explore Sunny Meadow.

---

## Project structure

```
little-bloom/
├── project.godot            # Godot project settings
├── icon.svg                 # Project icon
├── README.md                # This file
│
├── assets/                  # Raw source art, audio, and fonts
│   ├── sprites/
│   │   ├── characters/      # Player / NPC sprites
│   │   ├── flowers/         # Flower sprites (Daisy, Tulip, ...)
│   │   ├── environments/    # Tilesets, backgrounds, props
│   │   └── ui/              # Buttons, panels, icons
│   ├── audio/
│   │   ├── music/           # Background music
│   │   └── sfx/             # Pickup, sell, UI sounds
│   └── fonts/               # Pixel fonts
│
├── scenes/                  # Godot scenes (.tscn)
│   ├── main/                # Main scene / game entry point
│   │   └── Main.tscn        # Loads the Sunny Meadow area
│   ├── player/              # Player scene
│   │   └── Player.tscn      # CharacterBody2D with placeholder florist art
│   ├── areas/               # Sunny Meadow, Whispering Woods, ...
│   │   └── SunnyMeadow.tscn # 2560 px (4-screen) exploration area
│   ├── flowers/             # Flower visuals and reusable pickup
│   │   ├── Daisy.tscn
│   │   ├── Tulip.tscn
│   │   ├── Dandelion.tscn
│   │   └── Flower.tscn      # Area2D pickup with type export and prompt
│   ├── shop/                # Flower shop scene
│   └── ui/                  # HUD and menus
│       └── InventoryUI.tscn # Tab-toggled flower quantity panel
│
├── scripts/                 # GDScript files (.gd)
│   ├── player/              # Player movement and interaction
│   │   └── player.gd        # Walking, gravity, jumping, facing direction
│   ├── areas/               # Area-specific logic
│   │   └── sunny_meadow.gd  # Applies the camera bounds for the meadow
│   ├── flowers/             # Flower pickup behavior
│   │   └── flower.gd        # Proximity prompt, E collection, duplicate guard
│   ├── shop/                # Selling and shop logic
│   ├── ui/                  # UI behavior
│   │   └── inventory_ui.gd  # Reads Inventory and toggles the panel with Tab
│   └── autoload/            # Global singletons
│       └── inventory.gd     # Daisy, Tulip, and Dandelion quantities
│
└── resources/               # Custom Resource files (.tres)
    ├── flowers/             # FlowerData resources (name, price, sprite, ...)
    └── areas/               # AreaData resources (name, unlock cost, ...)
```

Empty folders contain a `.gitkeep` file so that Git tracks them. Godot ignores dotfiles,
so these placeholders do not appear in the editor's FileSystem dock.

### Where things should go later

- **Player animations and interaction** → `scenes/player/`, `scripts/player/`
- **Sunny Meadow / Whispering Woods** → `scenes/areas/`, `scripts/areas/`, artwork in
  `assets/sprites/environments/`
- **Flower pickups** → implemented in `scenes/flowers/Flower.tscn`; future flower data
  resources can live in `resources/flowers/`
- **Shop and selling** → `scenes/shop/`, `scripts/shop/`
- **HUD and menus** → `scenes/ui/`, `scripts/ui/`
- **Coins and unlocked areas** → future game-state autoload in `scripts/autoload/`

---

## Conventions

- **Folders and files:** `snake_case` (e.g. `sunny_meadow.tscn`, `flower_data.gd`).
- **Nodes and classes:** `PascalCase` (e.g. `Player`, `FlowerData`).
- **Variables and functions:** `snake_case`.
- **Constants:** `UPPER_SNAKE_CASE`.
- **Paths:** always use `res://` paths.
- **Tabs** for indentation, UTF-8 encoding (already configured by `.editorconfig`).
- Keep scenes small and reusable; move shared behavior into scripts or custom Resources.

### Pixel art configuration

The project is already set up for crisp pixel art:

- **Base viewport** 640 × 360, with the window opening at 1280 × 720 (exactly 2×).
- **Stretch** `canvas_items` with `expand` aspect and **integer** scale mode, so pixels
  stay square and sharp at any supported window size.
- **Default texture filter** set to **Nearest**, which applies to all newly imported
  sprites unless a texture overrides it.
- **2D snapping** enabled for both node transforms and vertices, keeping sprites aligned
  to the pixel grid.
- **GL Compatibility** renderer retained for broad desktop support.

When importing new art, keep the texture filter on **Nearest** and avoid scaling sprites
by non-integer amounts. If an asset looks blurry, check its import settings under the
**Filter** option.

---

## Next steps

1. Add pickup feedback such as a sparkle effect or sound.
2. Add the flower shop selling flow.
3. Add coins, area unlocking, and the Whispering Woods.
4. Replace placeholder shapes with pixel-art assets (the project already uses
   nearest-neighbor filtering).
5. Add music, sound effects, and cozy visual polish.
