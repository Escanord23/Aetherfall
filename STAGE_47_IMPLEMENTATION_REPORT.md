# Stage 47 Implementation Report: Sunken Ruins

## Summary
Stage 47 expands Region 2 (`r2_sunken`, "The Sunken Reach") with the underwater civilization of Nerathis and surrounding settlements, plus the Drowned Sanctum dungeon and the Drowned Sovereign (Tideking) boss. Integration was applied directly to the existing autoload, world, UI, and data systems; Stage 46 remains preserved on its own branch.

## Areas and World Integration
- 26 total areas registered (9 new Sunken Ruins areas: nerathis, nerathis_library, nerathis_palace, pearlhaven, oldwater, hidden_quarter, drowned_sanctum, sanctum_deep, sanctum_core).
- 26 legacy map nodes and 26 links.
- 39 world-map locations, 41 routes.
- World map progression updated; entrances, exits, and transitions handled by existing World.load_area flow.

## City and Settlements
- Nerathis: central hub with marketplace, residential districts, palace/council, harbor, blacksmith, library, hidden passages.
- Tidewatch: fishing/farming community.
- Pearlhaven: trading settlement.
- Oldwater: traditional village with ancient knowledge.
- Hidden Quarter: secret settlement discovered through exploration.

## People
- 15 new NPCs with base data, foot sprites, lore, and portrait entries (captain_orla, mira_vell, brannoch, little_pell, farmer_odo, netmender_sila, broker_jessa, hunter_rook, keeper_maelin, weaver_ysra, drummer_halden, elder_nyx, wren, archivist_thal, chancellor_vessa).

## Story and Quests
- 10 new sr_ quests registered (sr_hunt, sr_market, sr_smith, sr_lost, sr_salt, sr_pearls, sr_smuggle, sr_water, sr_sanctum, sr_oldways); 27 total quests.
- Quest metadata, choice definitions, affinity, and goals added to Data.gd.

## Dungeon: The Drowned Sanctum
- Multi-section layout: drowned_sanctum, sanctum_deep, sanctum_core.
- Mini-bosses: coral_warden and abyssal_gatekeeper.
- Main boss: tideking (Drowned Sovereign), reusing Warden-style frames with tk_ prefixes and a _king_step delegate.

## Technical Changes
- Data.gd: quests, NPC data, enemy frames, boss prefix/counts/rates, quest goals.
- Timeline.gd: Stage 47 events and sync handling.
- World.gd: sr props/signs/chests/NPCs keep-point and build handling, boss-down handling.
- Enemy.gd: tideking branch and _king_step; robust trig access.
- HUD.gd: "The Drowned Sovereign" boss label.
- PortraitArt.gd: 15 new CHARS entries and char_for_title mappings.
- enemies.json: added coral_warden, abyssal_gatekeeper, tide_well, tideking types; trig fields for melee mini-bosses.

## Build
- Signed Android APK: build/Aetherfall.apk
- APK size: 93 MB
- SHA-256: b046c2c657c721bd39e25160fb134500687aa9e6bc255b1f2efc7a5da1a38485

## Branch
- Branch: stage47-sunken-ruins
- Base commit: b64c523 (Stage 46 head)
