# Helldivers 2 Stratagem Mini Game

Practice/Training Mini-game for practicing Helldivers 2 stratagem input sequences.

Supports keyboard/mouse, controller, and mobile touch input. Keyboard and controller controls can be remapped.

The Web export is an installable Progressive Web App. Open the GitHub Pages version online once, then use **Install / Add Offline App** on the main screen. If Brave does not show its install prompt, open the browser menu or share sheet and choose **Install app** or **Add to Home screen**. GitHub release ZIP files are downloads; the installable app comes from the Pages URL. Browser storage can still be cleared or evicted by the operating system, so offline availability is not permanent storage.

On phones and touch devices, the catalogue and practice queue adapt to the screen orientation. Training places a large SVG four-way touch pad below the target in portrait and to the target's left in landscape. Adjust **Settings → General → Touch Buttons** from 80% to 180%. When **Require Holding** is enabled, hold the gold **HOLD INPUT** button with one finger while tapping directions with another.

## Catalogue update, January 1, 2027

The trainer has 125 built-in entries. Search **Buzzard** to practice all three new bomber commands.

| Buzzard command | Input |
| --- | --- |
| Mini-Nuke Strike | ↑ ← ↓ ↓ ↑ ↑ |
| Napalm Barrage | ↑ ← ← → ↓ ↓ |
| Rearm | ↑ ← ↓ → ↑ ↑ |

Eagle Fly By and Orbital Confetti are available for event practice. The Mission section now includes both SSSD Delivery codes, Tactical Video Camera, Portable Comms Relay, Reinforcement Pods and four more drills. SSSD Delivery (Short) starts with three down inputs and SSSD Delivery (Long) starts with five. Upload Data still appears when you search for **Start Upload**. Event and mission commands stay available for practice even when they’re unavailable in game.

On support weapon icons, a backpack in the upper left marks a weapon that uses a pack. A down arrow marks an expendable weapon.

## Practice by Warbond

Open **All stratagems** and choose **Warbonds only** to browse 36 call-ins across 17 Warbonds, or pick one Warbond to focus on. Search by Warbond, stratagem name or category. **Add all** appends the visible results in display order, skips duplicates and keeps your existing queue. **Clear** resets both filters. **Clear List** empties the queue.

The December 2026 catalogue review added these Warbond entries.

| Warbond | Call-ins |
| --- | --- |
| Castellan's Creed | 40-K Meltagun |
| Scope of Authority | AMW-20 Apex, LAS-44 Nova |
| Helldrivers | M-102 Gunner FRV, M-103 Supply FRV, M-104 Incinerator FRV |
| Desert Legionnaires | BOM-30 Stone Burner, DI-2 Shield Piercer |

Helldrivers boosters share the three existing FRV entries, preserving saved selections and stats. The regular catalogue also adds Eagle Gas Airstrike and TD-110 Maelstrom. The input codes for Cremator, Gas Mortar Sentry and the legacy Orbital Illumination Flare have been corrected.

## Training and stats

Each correct input advances the progress bar and raises the pitch of the tick. A complete sequence adds to your streak. A missed input resets the streak and lets you retry. Your best streak lasts for the current session.

Open **Stats** from the catalogue to see all recorded stratagems, or during training to focus on the active queue. Opening Stats pauses the attempt timer. The default order puts the lowest accuracy first. You can also sort by resets, slowest average clear, clears or name.

Accuracy counts completed sequences as a share of all attempts. Average clear time includes only successful attempts. An em dash means there are no results yet for that metric.

## Player-created stratagems

Use **+ Custom Stratagem** on the main screen to add, edit, or delete your own entries. Each entry supports:

- A custom name and category
- A 1–20 direction input code, entered with arrow symbols or `U`, `D`, `L`, and `R`
- PNG, JPG, WebP, or SVG icons up to 3 MB and 2048 × 2048 pixels

Custom entries, icons, practice queues, and stats stay on the player's own system. Desktop builds use Godot's per-user application-data directory. Web builds use the browser's persistent local Godot filesystem (IndexedDB); data is local to that browser profile and device and is not uploaded.

Right-click a custom stratagem icon to edit it quickly.

Made with [Godot Engine](https://godotengine.org/).

## Play Online

https://stmsi.github.io/hd2-stratagems-mini-game-training/

## Screenshots

### Warbond practice

![Warbond catalogue and practice queue](docs/warbonds.png)

### Stats

![Stats screen with example results](docs/stats.png)

### Train Screen

![Training with a streak in progress](docs/training.png)

### Settings

![Settings](Settings_UI.png)

## Test the catalogue

Import the project once with Godot 4.6.1. Run `python script/tests/run.py` with Godot on your PATH, or pass the path to the Godot console executable as the first argument. The test uses a temporary profile for queue and stats writes.

## Credits / Sources

### Fonts

[Barlow and Barlow Condensed](https://github.com/jpt/barlow) by Jeremy Tribby and the Barlow Project Authors, licensed under the [SIL Open Font License](Assets/fonts/OFL.txt).

### SVG icons

The 14 January additions and seven December additions use original trainer drawings. Earlier icons come from the project below, with trainer-specific frames and weapon markers on selected icons.

- https://github.com/nvigneux/Helldivers-2-Stratagems-icons-svg

### Stratagem data source

- https://github.com/k33bs/Helldivers-2-Stratagem-JSON-Generator
- [The Helldivers Wiki catalogue and input codes](https://helldivers.wiki.gg/wiki/Stratagems)
- [Buzzard commands](https://helldiversotl.com/research/buzzard)
- [SSSD Delivery variants](https://helldivers.wiki.gg/wiki/SSSD_Delivery)
- [Backpack and expendable weapon indicators in patch 7.0.0](https://www.playstation.com/en-us/games/helldivers-2/latest-news-and-updates/?article=16mBdGRZ1GAkpMo&blog=JN9kex2X1qlKXB8&slug=patch-notes-devoid-of-liberty-700)
- [Helldrivers FRV support boosters](https://blog.playstation.com/2026/12/01/helldivers-2-announces-new-essential-warbond-helldrivers-out-dec-8/)
- [Desert Legionnaires stratagems](https://blog.playstation.com/2026/12/08/invasion-of-the-automatons-in-helldivers-2s-wings-of-annihilation-major-update-out-now/)
- https://blog.playstation.com/2026/04/21/helldivers-2-the-exo-experts-warbond-drops-april-28/

### Sound effects source

- https://kenney.nl/assets/interface-sounds
- Used in project:
  - `Assets/audio/tick_002.ogg`
  - `Assets/audio/error_006.ogg`
  - `Assets/audio/confirmation_003.ogg`
