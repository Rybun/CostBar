# Changelog

## 2.0
- **Renamed from StancePower to CostBar.** Settings are copied from StancePower the first time; remove the old `StancePower` folder.
- **Any resource:** the cost box now works for every class (mana, rage, energy...), on the bar that shows that resource.
- **Cast-time spells stay reserved** while you cast them, following your mana as it regenerates, and the box goes away when the cast finishes and the cost is paid. Channeled spells pay up front, so they get the regular flash.
- Costs read out of combat are remembered, so the box still knows them when the game hides them in combat.
- Separate options for the stance colors (warrior only) and the cost box, on two pages: **Coste** and **Actitud**.
- Commands are now `/costbar`, `/costbar on|off` and `/costbar debug`.

## StancePower history

### 1.6
- **Fixed:** the cost box now shows for macros that fail before casting (no target, out of range, not enough rage). The macro's spell is read in both the modern and the old action format, falling back to its `#showtooltip`.
- `/stancepower debug` also prints, for each button press, the slot read and the spell resolved.

### 1.5
- **Fixed:** the cost box now shows for targeted instant abilities in combat. Presses are read on the EllesmereUI button itself, right before it acts, besides `UseAction` and the cast event (macros). A press is only counted once.
- **Execute** spends all your rage: the white part covers all the rage you have.
- **Heroic Strike / Cleave** (and abilities with a cast time) stay **reserved** while queued, without fading, and follow your rage until the swing lands or they're cancelled. Other abilities pressed meanwhile only count the free rage.

### 1.4
- The cost box no longer needs to read or compare rage and cost, which can be hidden (secret values) on WoW: Forever: **white** = what you'll spend, **red** = what you're missing.

### 1.3
- The cost box is fixed where you pressed: it no longer follows the bar when the rage is spent.

### 1.2
- Not enough rage: the box starts at the beginning of the bar and goes up to the cost.

### 1.1
- **Cost box:** pressing an ability that costs rage marks its cost at the end of the bar, with a soft-edged whitish box that fades out. Options for colors, duration, edge and opacity.

### 1.0
- Rage bar colored by stance: **yellow** in Battle Stance, **blue** in Defensive, **red** in Berserker; dimmed when the weapons don't match the stance (one-hand + shield for Defensive, two-hander or dual wield for Battle / Berserker).
- Works on EllesmereUI's resource bar and player unit frame power bar.
- Settings page in the EllesmereUI panel and `/stancepower` (`/spower`), `/stancepower on|off`.
