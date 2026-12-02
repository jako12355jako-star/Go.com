# Animation Resume Brief — READ FIRST when animation work resumes after the audit

Status 2026-12-02: AN1/AN2/AN3 were STOPPED and closed for the hard audit + fix pass.
No new animation work lands until the audit's wiring proof exists.
When animation work resumes, the FIRST task for each returning/new animation
specialist is to read the research file below in full — do not start from the
old briefs alone.

## Research file (verified on disk)

`~/workspace/battle-royale/research-reference/weapons-animation.md`
- 37,610 bytes, 273 lines, written 2026-12-02 18:48.
- Public sources only (URLs + written specs). Nothing was downloaded or copied
  into the project — no art, no models, no code, no game assets.
- Weapon names in the file are the real-world / game names used by the sources;
  Desert Storm must use ORIGINAL names and ORIGINAL models (same shape
  families, different branding, no copied art).

## Contents (by section)

- §1 Weapons catalogue: 9 families (AR, sniper/bolt-action, DMR, SMG, shotgun,
  LMG, pistol, rocket launcher, crossbow) — shape, parts, hold, fire; plus
  fictional/film weapons for the Forge fantasy tier; part slots
  (receiver, barrel, muzzle, handguard, magazine, stock, rear grip,
  sight/optic, laser, side rail).
- §2 Bombs & grenades: throwables table with fuses (frag ~5 s, smoke ~2–2.5 s
  start / 25–30 s duration, flashbang ~2–2.5 s, molotov on impact / 10–15 s,
  C4 remote detonation, claymore directional, anti-tank mine on pressure);
  three visible states per throwable (in-hand pin in / pin pulled / thrown).
- §3 Knife strikes (strike table — read the file).
- §4 Gunsmith / attachment spec: 10 slots; exact scope-on-sniper attach flow
  with a 1.2 s animation.
- §5 Per-weapon animation table (core deliverable): stance / grip / fire /
  recoil / step-by-step reload with finger work, per family.
- §6 Full-body checklist: fingers, legs, FACS face, bone-chain hair.
- §7 Wet/dry/sand state spec.
- §8 Free/licensed animation sources the Blender/Godot pipeline may legally use.
- §9–§10 Video and image references.

## Honest caveat (must be labelled honestly in the README)

True soft-body cloth / per-strand hair is PC/console tech. The file specifies
the phone-feasible approximation: bone chains + shader states. The README
Animation section must say exactly that — never claim real soft-body or
per-strand hair simulation on mobile.

## Resume order (unchanged)

1. Rig with finger/face bones first (A3's Blender work must include these
   bones — see docs/rig-spec.md when AN3 writes it).
2. Per-weapon animations.
3. Gunsmith.
4. Hair/cloth/sand states.
