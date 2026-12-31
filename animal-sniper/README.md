# Animal Sniper (Roblox)

Snipe blocky animals from a wooden lookout. They go BONK, get X eyes and pop into confetti and coins.

![Preview render](preview.png)

## Play it

1. Open `AnimalSniper.rbxl` in Roblox Studio (Windows or Mac).
2. Press **Play**. The map is built by code, so the place looks empty until then.
3. To put it online: **File > Publish to Roblox**. To save coins while testing in Studio, also turn on
   **Game Settings > Security > Enable Studio Access to API Services**.

| | PC | Gamepad | Phone |
|---|---|---|---|
| Shoot | Left click | R2 | BONK |
| Scope | Hold right click | L2 | SCOPE |
| Hold breath | Shift | L3 | - |
| Reload | R | X | LOAD |
| Show off gun | F | D-pad up | - |
| Shop | B | Y | SHOP |

## Change things

- `src/shared/Config.luau`: rifles, prices, boss timer, golden chance, sounds
- `src/shared/Animals.luau`: every animal's coins, HP, speed, colours and shape
- `src/shared/Animator.luau`: all animal animations, one small function each

The scripts are also inside the place file, so you can edit them directly in Studio.
If you edit the files here instead, rebuild with [Rojo](https://rojo.space): `rojo build -o AnimalSniper.rbxl`
