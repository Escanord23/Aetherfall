# AETHERFALL — STAGE 21.1

## Android Multitouch Controls Fix

### Summary
Fixed the mobile touch-input system so the virtual joystick and action buttons can be used at the same time. Each finger is now tracked by its touch index. Releasing one finger does not cancel another active control.

### Changes
- `godot/scripts/ui/TouchControls.gd`: replaced Button `pressed` signal handling with manual touch-index tracking.
  - Joystick tracked by `joystick_touch` (-1 when inactive).
  - Action buttons tracked in `button_touches` (touch index -> action).
  - A button already held by one finger cannot be re-triggered by another finger.
  - Per-touch release handling for both joystick and buttons.
  - Screen drag updates only the joystick touch.
  - Button visuals highlighted while pressed.
  - `mouse_filter` set to `MOUSE_FILTER_IGNORE` on joystick base and action buttons to avoid single-touch consumption; desktop mouse clicks still work via `InputEventMouseButton` handling.
- APK rebuilt and signed: `godot/build/Aetherfall.apk`.

### Verified combinations (automated headless test, TouchControls._input driven directly)
- Move + attack: PASS (joystick active while attack button pressed)
- Move + dodge: PASS
- Move + jump: PASS
- Move + heal: PASS
- Move + special: PASS
- Move + elemental switching (ELEM): PASS
- Releasing the attack finger keeps joystick active: PASS
- Releasing the joystick finger resets movement only: PASS
- Drag updates joystick while held: PASS

### Not verified
- Real Android device / emulator touch runtime (no device available in this environment).
- Visual pressed-state on device not viewed.

### Notes
- Desktop keyboard controls unchanged.
- UI layout and button positions preserved.