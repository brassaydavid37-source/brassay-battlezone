# BRASSAY BATTLEZONE

A mobile-first 3D battle-royale game project built with Godot 4.

## Game direction

- Grounded, realistic battlefield presentation — not a neon or AI-looking game.
- Android-first controls, with Android and iPhone as target platforms.
- Five combatants in the current offline prototype: one player and four AI opponents.
- Third-person movement, aiming, firing, health, reloads and weapon pickups.
- A fictional game-balance catalogue with 110 weapon variants across 22 broad classes.
- Free in-game coins for gameplay progression; premium diamonds are planned for cosmetics.

## Current implementation status

The repository currently contains an **offline prototype foundation**. The 3D arena, player controller, mobile joystick, HUD, weapon pickup loop and basic AI opponents are present.

It is **not yet a finished online multiplayer game**. The following are still required:
1. Real character models, animation sets, weapon models, sound, effects and polished maps.
2. Mobile performance, touch-layout and device testing.
3. An authoritative dedicated multiplayer server, replicated player movement, combat validation, matchmaking, reconnect handling and server-side match state.
4. Secure player accounts, inventory, progression and cloud saves.
5. Server-verified diamond purchases and cosmetic inventory grants.
6. Signed Android release builds and an iOS build tested and signed with Apple's required tooling.

Do not advertise live multiplayer or sell diamonds until the server, account and payment systems are implemented and tested.

## Build and test

1. Install the free Godot 4.x editor.
2. Import this repository by opening the folder containing `project.godot`.
3. Run `scenes/main.tscn` to test the current offline prototype.

The repository CI checks that Godot can import and parse the project. The shared NetworkSession autoload now provides the same RPC endpoint on clients and the dedicated server. Start the headless prototype server with `godot --headless --path . res://scenes/server.tscn -- --server --port=2456`. This is still an early networking foundation, not a production service or a completed playable network match. No browser game is published and no signed mobile release is produced.

## Controls

- Keyboard: WASD movement, left mouse button fires, R reloads.
- Touch: virtual joystick movement, swipe on the right side to aim, and on-screen FIRE / RELOAD buttons.

Touch controls still need testing on real Android and iPhone devices.

## Multiplayer architecture

See [MULTIPLAYER_ROADMAP.md](MULTIPLAYER_ROADMAP.md) for the staged plan. A production online battle royale needs an authoritative server; a phone acting as the host is not a reliable public matchmaking service.

## Cost and platform notes

Godot is free to use. GitHub CI can validate the project without purchasing AI credits. Public dedicated-server hosting, payment processing, Google Play distribution and Apple's developer/signing requirements can involve costs. The project must not pretend those services are free or already configured.
