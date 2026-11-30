# Environment profiles

Environment labels resolve to explicit DB++ equipment vocabulary before
planning. `commercial-gym-general-v1` contains `bands`, `barbell`, `body
only`, `cable`, `dumbbell`, `e-z curl bar`, `exercise ball`, `kettlebells`,
`machine`, and `medicine ball`. It is a common-gym convenience preset, not a
guarantee that every commercial gym has every item.

`bodyweight-only-v1` resolves exactly to `body only`; the conservative
`minimal-equipment-general-v1` resolves to `bands`, `body only`, and
`dumbbell`. These are policy-owned exact sets: changing one requires a new
policy version. Intent `addEquipment`/`removeEquipment` apply after the
preset. Explicit existing TrainingProfile equipment remains authoritative,
then those explicit intent overrides apply. `custom` applies no preset and
requires explicit normalized DB++ equipment.

Environment profiles preserve the upstream equipment vocabulary used by the
PLAN generator. Since v1.20, each exercise also has a multi-valued
`requiredSetup` array from the canonical catalog in
[`resources/equipment.json`](../resources/equipment.json). That catalog adds
setup items such as `bench`, `adjustable_bench`, `squat_rack`, `power_rack`,
`pull_up_bar`, `dip_station`, and support surfaces, with aliases and localized
labels. Use `requiredSetup` for restricted-gym search and recommendations; use
the profile vocabulary for the existing PLAN contract. See
[Required setup and restricted-gym search](REQUIRED-SETUP.md).
