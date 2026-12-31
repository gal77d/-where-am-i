# Dino Dunk (Roblox)

Blocky dinosaurs dribble basketballs around a valley. You stand on a wooden lookout and throw basketballs at them.
They get DUNKED ON, go X-eyed and pop into confetti and coins. Spend the coins on fancier balls.

![Preview render](preview.png)

## Play it

1. Open `DinoDunk.rbxl` in Roblox Studio (Windows or Mac).
2. Press **Play**. The map is built by code, so the place looks empty until then.
3. To put it online: **File > Publish to Roblox**. To save coins while testing in Studio, also turn on
   **Game Settings > Security > Enable Studio Access to API Services**.

| | PC | Gamepad | Phone |
|---|---|---|---|
| Throw | Left click | R2 | THROW |
| Aim | Hold right click | L2 | AIM |
| Steady | Shift | L3 | - |
| Grab more balls | R | X | GRAB |
| Finger spin | F | D-pad up | - |
| Ball shop | B | Y | SHOP |

## Change things

- `src/shared/Config.luau`: balls, prices, boss timer, golden chance, sounds
- `src/shared/Dinos.luau`: every dinosaur's coins, HP, speed, colours and shape
- `src/shared/BallModel.luau`: how each basketball looks
- `src/shared/Animator.luau`: all dinosaur animations, one small function each

The scripts are also inside the place file, so you can edit them directly in Studio.
If you edit the files here instead, rebuild with [Rojo](https://rojo.space): `rojo build -o DinoDunk.rbxl`
