# Known limitations

[简体中文](../LIMITATIONS.md) | **English** · [English home](../../README.en.md)

- Only the pinned game build and UE4SS ABI are supported. A game update can cause version validation to refuse launch.
- The independent-axis model does not fully model aerodynamic coupling, angle of attack, G-loads, stalls or energy management. (This applies to PEACE; WAR uses a reconstructed model of the game's rotation law but does not change aircraft performance.)
- Learning is not guaranteed for every axis or flight and does not persist between game processes. Validated speed-range coverage is incomplete.
- HUD submissions and a 120 Hz target do not guarantee display FPS. The GDI fallback does not show the same text notifications as the GPU renderer; consult console logs.
- Native game bindings can conflict with mod keys. The installer does not change game bindings. See the [flight/camera reference](KEYBINDINGS.md).
- Flight-only mode means this package does not modify missiles; it does not control other mods you have installed.
- Checkpoint appearance repair applies only to recognized local components. Launched missiles with collision enabled, geometry merged into other meshes and unknown material layouts can be skipped.
- Mounted-appearance maintenance checks at most 16 known cached entries every 60 game-thread frames. It does not perform a global scan or repeatedly write stable objects. Timing depends on frame scheduling.
- HMD selection does not bypass weapon locks. Its candidate set is provided by the game, samples expire, and invalid conditions fall back to native selection.
- Steam launching preserves its Cloud workflow but does not resolve pre-existing sync conflicts automatically. Save backups and logs may contain personal information; do not publish them wholesale.
- Known follow-up item: Startup latency on the current candidate build can feel slower than expected; root cause is not yet confirmed and is tracked separately without refactoring the launch architecture.
