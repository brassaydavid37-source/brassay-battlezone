# BRASSAY BATTLEZONE — Online Multiplayer Roadmap

## Target

A realistic third-person battle royale for Android and iPhone. The current five-combatant offline prototype is the gameplay test bed, not the final online service.

## Required server design

- Dedicated authoritative match server owns health, damage, ammunition, pickups, match timers and winner decisions.
- Clients send player input; clients must not be trusted to decide hits, damage, diamonds or inventory.
- Server validates movement speed, fire cadence, ammunition and line-of-sight before applying combat.
- Matchmaking allocates players to a match; reconnect and disconnect handling prevent abandoned sessions.
- Player profiles, progression and cosmetic inventory are stored separately from the live match simulation.
- Premium diamond purchases are verified server-to-server with the payment provider before granting currency.

## Delivery stages

1. **Offline prototype validation** — keep the current five-combatant match playable in the Godot editor and correct runtime errors.
2. **Dedicated server foundation (prototype wired)** — shared NetworkSession RPC endpoint, headless ENet server mode, five-player cap, server-owned player positions/health, bounded movement input, fire-rate limit and server snapshots. The client and server now use the same autoload RPC path. This is still unverified in a real network session and needs end-to-end testing, authentication, robust hit validation and deployment.
3. **Mobile controls and performance** — adaptive touch HUD, aim sensitivity, quality settings, device testing and Android export.
4. **Multiplayer vertical slice** — dedicated server build, authenticated sessions, replicated movement, server-authoritative combat and a small private test match.
5. **Production services** — matchmaking, player profiles, persistence, moderation, telemetry, reconnects and abuse prevention.
6. **Progression and monetization** — free coins earned through play; cosmetic skins bought with diamonds. Skin rarity must not create unfair pay-to-win power advantages.
7. **Release** — signed Android package and iOS archive, store compliance, privacy disclosures, crash monitoring and staged rollout.

## Important limitations

- A GitHub Pages/browser build is not the target and is intentionally not part of this project workflow.
- GitHub Actions project validation is not a mobile release build.
- Public multiplayer requires reachable server infrastructure. Free development tools do not make public hosting, bandwidth, payment processing or app-store publishing automatically free.
- iOS signing and App Store distribution require Apple's supported signing workflow and developer account.
- Do not expose server secrets, payment credentials or signing keys in the repository.
