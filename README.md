# BRASSAY STUDIOS: BATTLEZONE

A free, open-source Godot 4 starter project for a grounded, realistic 3D battle-royale prototype.

## Visual direction
- Natural outdoor battlefield with dusty ground, grassland tones, concrete cover and an abandoned outpost.
- Tactical field clothing in muted olive, sand and charcoal colors.
- Daylight, natural shadows and a realistic military-game presentation.
- No neon sci-fi arena, glowing armor, holograms or robot-like character styling.

## Current milestone
- 3D arena generated at runtime.
- Third-person player movement and camera.
- Four simple AI opponents (five combatants total).
- Basic health, damage, elimination and match state.
- Data-driven catalogue of 110 fictional weapon variants across 22 broad global weapon classes.
- Weapon-specific fictional damage, fire interval, magazine size, reserve ammo and range balance values.
- Mobile weapon previous/next controls, current weapon name/class/rarity HUD, and weapon switching.
- Twelve physical weapon pickup stations distributed around the battlefield, with distinct low-poly 3D silhouettes for rifles, shotguns, pistols and launcher-style classes.
- Proximity detection, nearby weapon name prompt, and a mobile PICK UP action that equips the selected catalogue entry.
- Per-weapon magazine and reserve ammunition with timed reload.
- On-screen FIRE button, virtual movement joystick and swipe camera aiming foundation.

## Important status
This is an **offline prototype foundation**, not a finished online multiplayer game. Online matchmaking, authoritative multiplayer servers, anti-cheat, account systems, diamond purchases, and production-ready mobile builds are not implemented yet. Do not sell diamonds or promise online play until payment verification and server-side game logic are implemented and tested.

## Run
1. Install the free Godot 4.x editor.
2. Import this repository as a Godot project (open the folder containing `project.godot`).
3. Run the main scene.

## Controls
- Keyboard: WASD movement and fire action.
- Mobile: hold and drag the lower-left virtual joystick to move; drag the right side of the screen to aim; tap FIRE to shoot and RELOAD to refill the magazine.
- Keyboard: WASD movement, left mouse button fires, and R reloads.
- Touch controls are an early prototype and still require testing on real Android and iPhone devices.

## Planned progression
1. Validate and test the local five-combatant prototype.
2. Add complete mobile movement, aiming and performance testing.
3. Add detailed character assets, animations, weapons and environment art.
4. Build online multiplayer with a dedicated authoritative server.
5. Add accounts, progression, free coins and cosmetics.
6. Add secure diamond purchases only after payment-provider verification.

The project is intended to remain free to develop with Godot. Public online hosting and payment processing may still have operating costs.
