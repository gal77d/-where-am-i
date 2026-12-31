# Dino Dunk (Roblox)

Throw basketballs down a long canyon at dinosaurs that dribble. Every dino you dunk on joins your pen and earns
money every second. Buy cooler balls, reach further zones and find the rare versions.

![Preview render](preview.png)

## Play it

1. Open `DinoDunk.rbxl` in Roblox Studio (Windows or Mac).
2. Press **Play**. The map is built by code, so the place looks empty until then.
3. To put it online: **File > Publish to Roblox**. To save progress while testing in Studio, also turn on
   **Game Settings > Security > Enable Studio Access to API Services**.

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
- `src/shared/Dinos.luau`: every dinosaur's zone, income, HP, speed, colours and shape
- `src/shared/BallModel.luau`: how each basketball looks
- `src/shared/Animator.luau`: all dinosaur animations, one small function each
- `src/server/MapBuilder.luau`: the canyon, plaza and pens

The scripts are also inside the place file, so you can edit them directly in Studio.
If you edit the files here instead, rebuild with [Rojo](https://rojo.space): `rojo build -o DinoDunk.rbxl`
