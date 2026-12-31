# Dino Dunk (Roblox)

Throw basketballs down a long canyon at dinosaurs that dribble. Every dino you dunk on joins your pen and earns
money every second. Buy cooler balls, reach further zones and find the rare versions.

![Preview render](preview.png)

*The picture was rendered outside Roblox from the game's own models and map, so Roblox will look a bit different.*

## Play it

1. Open `DinoDunk.rbxl` in Roblox Studio (Windows or Mac).
2. Press **Play**. The map is built by code, so the place looks empty until then.
3. To put it online: **File > Publish to Roblox**, then do the step below.
4. To save progress while testing in Studio, turn on **Game Settings > Security > Enable Studio Access to API Services**.

### Turn this on, or the dinosaurs will look simple

The realistic dinosaurs are built by code while the game starts. Roblox blocks that in published games until the owner
allows it: **Game Settings > Security > Allow Mesh / Image APIs** (on the Creator Dashboard it is in the experience's
settings). Roblox may ask you to verify your account first. Without it the game still works, but the dinosaurs are
made of smooth ovals, and you (only you) get a message on screen about it.

### Not tested in real Roblox yet

This was written without Roblox Studio. Every script was type-checked and the whole game was run in a stand-in for
Roblox, but play it yourself in Studio before you show it to anyone.

| | PC | Gamepad | Phone |
|---|---|---|---|
| Throw | Left click | R2 | THROW |
| Aim | Hold right click | L2 | AIM |
| Steady | Shift | L3 | - |
| Grab more balls | R | X | GRAB |
| Overhead view of your pen | V | D-pad down | View |
| Ball shop | B | Y | Shop |
| Dino index | N | D-pad left | Index |
| Rebirth | G | D-pad right | Rebirth |
| Free chest | C, or walk up to it | walk up to it | walk up to it |
| Finger spin | F | D-pad up | - |

## How it works

- **8 zones.** Further away means rarer, tougher dinos that earn more.
- **10 pen slots.** When the pen is full, a better dino replaces your weakest one, which is sold.
- **Rare versions:** Silver x1.5, Golden x2, Ruby x3, Diamond x5, Rainbow x10.
- **Mega Rex** visits every few minutes. Beat it and everyone gets 5x luck for a while.
- **Rebirth** starts you over with a permanent money boost.

## Change things

- `src/shared/Config.luau`: balls, prices, zones, rare versions, timers, sounds
- `src/shared/Dinos.luau`: every dinosaur's zone, income, HP and speed
- `tools/sculpt/species.py`: every dinosaur's body shape and skin (see below)
- `src/shared/BallModel.luau`: how each basketball looks
- `src/shared/Animator.luau`: all dinosaur animations, one small function each
- `src/server/MapBuilder.luau`: the canyon, plaza and pens

The scripts are also inside the place file, so you can edit them directly in Studio.
If you edit the files here instead, rebuild with [Rojo](https://rojo.space): `rojo build -o DinoDunk.rbxl`

### The dinosaur bodies

`tools/sculpt` sculpts each dinosaur from its skeleton: bones, muscles, scales, teeth, claws and skin colours. It writes
one smooth mesh, a colour picture and a bump picture per species into `src/shared/Sculpts`, and `src/client/Sculpt.luau`
turns those into Roblox meshes with bones when the game starts. To change a dinosaur's body, edit `species.py` and run:

    cd tools/sculpt
    pip install -r requirements.txt
    python build.py Rex        # or no name for all of them
