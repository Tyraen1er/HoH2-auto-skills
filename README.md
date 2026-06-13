# Heroes of Hammerwatch 2 - Auto Skills Mod

A mod that enables automatic casting for active weapon skills and spells by double-tapping their input keys.

## Description

The **Auto Skills** mod introduces an automated casting option for active weapon skills (MainHand/OffHand) and spells in *Heroes of Hammerwatch 2*. Instead of manually pressing skill buttons as soon as cooldowns and resource pools permit, players can configure a skill to cast automatically as soon as it becomes available.

Key Features:
- **Seamless Intercalation**: Auto-use casting will briefly interrupt and slip in between basic attacks (primary weapon inputs), resuming your active basic attacks immediately after the cast completes.
- **Continuous Skill Protection**: The mod automatically detects if you are currently using or channeling a non-primary active skill (like axe whirlwind or triple arrow) and will NOT interrupt it, protecting your channelled abilities.
- **Aiming Confirmation Bypass**: Targeting skills (like Meteor or AOE attacks) will bypass manual aim confirmations and cast instantly at your current cursor or aim direction.
- **Single Active Auto-Skill**: Restricts auto-use to one skill at a time. Enabling auto-use on a new skill automatically disables it on the previous one.
- **Delayed Notifications**: Floating text notifications are queued and displayed with a 0.5-second delay to ensure they remain clearly readable (e.g. showing `[New Skill] : AUTO` and `[Old Skill] : MANUAL`).

## How to Use

1. **Activation**:
   - Double-tap the hotkey of any weapon skill or spell quickly (under 300 ms, similar to double-clicking a mouse).
   - A floating text `[Skill Name] : AUTO` will drift up above your character and a sound will play, indicating auto-use is enabled.
2. **Deactivation**:
   - Double-tap the hotkey of the auto-use skill again.
   - A floating text `[Skill Name] : MANUAL` will appear, indicating it has reverted to manual use.
3. **Switching Skills**:
   - Simply double-tap a different skill's hotkey. The previous auto-use skill will toggle to `MANUAL` and the new one will toggle to `AUTO`, with notifications appearing in sequence.
