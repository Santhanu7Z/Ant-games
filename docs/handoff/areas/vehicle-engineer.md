# vehicle-engineer

## State
Recovered Claude's vehicle autosave 2c79f61, including models, import files and lineup changes. CartVisual builds from Assembly.layout. Rival builds, wind, sail toggle, damage and shedding are in place. Astra adjusted steering damping and cap rolling resistance, fixed lapped traffic and finish contacts, and moved dropped-part physics out of the renderer. RaceSim now supplies debris positions to RaceLitter, including when no model is loaded.

Assembly.random now checks owned lashings and reserves the tie before picking fittings. Thread stays free. QA reproduced Juniper recommending a missing tie on mission's autosave.

## Checks
Godot 4.3 import and tests/run_tests.gd reported 0 failures and no SCRIPT ERROR. Headless dummy renderer still logs null mesh errors at teardown. tests/suites/racing.gd covers debris, crossings, traffic, replay and a 60 Hz spoon run. Inside line 26.53 s first, throttle only 41.84 s fifth. The old cap-wheel campaign win and braked loss pass. This is one deterministic course, not proof of overall balance.

## Next
1. Visual gate failed. The rear band_drive/static intersects Pip around y 1.19–1.53 cm and z 0.61–1.17. Reroute it behind or beside the seat. Coordinate a seated pose with character-artist. All three starter wheels touch within 0.001 cm.
2. Rebuild the matchstick chassis to fit the actual 4–5 cm match length (currently 5.31). No rescaling. The branch scale check has 24 problems overall, 67 models unlisted. Render the spoon and wrap sail in Godot and get a judge PASS. Xvfb could not open a display here.
3. Check steering and debris with a human driver, more builds and multiple frame rates before balancing set 2. Mission QA also found dropped cargo can return on reload. Mission-designer should save after Mishaps._send_home removes it.

## Tools
Use tools/assets/vehicles/build_parts.py to rebuild and tests/dev/cart_lineup.gd for the lineup. Preserve Cart, Build and Race contracts.
