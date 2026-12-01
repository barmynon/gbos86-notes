# Getting gbOS86 working on a Dell OptiPlex 7070 Micro (1L)

Every subsystem that needed a fix, what is fixed, and what is still broken

**Document version: 3.0** · published 1st December 2026 · Third edition

- Machine: Dell OptiPlex 7070 Micro (MFF, 1 litre), BIOS 1.35.0, Core i7-9700, 16 GB
- Display: 3840×2160 external monitor on DP-2; there is no built-in panel
- Image: gbOS86, Android 17, build CL3B.260622.276.R5
- Kernel: 6.18.21-gbos-whl #64, Realtek ALC3234 on HDA Intel PCH
- Evidence: boots 8-10 of the 29th November stick and the installed system, 29-30 November 2026
- Scope: one machine, one image; not a survey of gbOS86 or of Dell hardware

gbOS86 is Google's Googlebook OS: Android 17 in laptop clothes. On this box it installs, boots and
drives a 4K desk, but much of it does not work out of the box. This is the full list of what broke,
ticked where a fix has been built and proved on this machine. Everything was read over wireless adb
or from the boot logs; what was not measured is listed in section 6.

## 0. Summary

It is not four problems, it is a dozen. The two serious ones were fixed in the image: a battery that
does not exist (Android read 0% and headed for a critical-battery shutdown) and USB wake (the box
slept and could not be woken from the keyboard). Sound is worked around rather than fixed: the HAL is
suspended at every boot and the image carries an automatic restart that has not yet been proved on
this box. The rest are settings, unproven paths, or limits of the project — Play certification,
on-device AI, root over adb, CPU temperature, OTA updates and the security posture among them.

## 1. What breaks, and what is fixed

✅ works on this box now, after a fix where one was needed · ☐ still open, unproven, or a hard limit

Sound and power:

- ☐ **Sound at boot.** Silent on every cold boot until the audio HAL is restarted; `LIDLESS_AUDIO`
  in the tree does that automatically, but it has not been proved end to end here.
- ☐ **Line-out and headphones.** Never tested; nothing was plugged into either jack.
- ✅ **Bluetooth audio.** A2DP pairs and plays, SBC 44.1 kHz 16-bit only.
- ☐ **DisplayPort / HDMI audio.** Untested; the codec enumerates but nothing has been played to it.
- ✅ **Fake battery.** `FAKE_BATTERY` presents a 90% pack on AC; before it Android read 0%, unplugged.
- ✅ **Suspend.** Enters and leaves s2idle; `suspend_stats/success` increments.
- ✅ **Wake from suspend.** One keypress on the wired keyboard, after `USB_WAKE` arms the ports.
- ☐ **Bluetooth wake.** The ACL is dropped on screen-off; unproven after the property overrides.
- ☐ **Screensaver.** The photo dream holds the screen on indefinitely; the fix is a host-side guard.
- ☐ **Power key as sleep.** One-way trip on an image without USB wake armed.

Desktop:

- ✅ **4K display.** DP-2 at 3840×2160, density 320, 60 Hz.
- ✅ **USB keyboard and mouse.** HID keyboard and the Logitech dongle both bind and survive suspend.
- ✅ **Window snapping.** Caption drag to either edge, exact halves with a 16 px gutter.
- ✅ **Maximise, restore, minimise.** The three caption buttons.
- ✅ **Task switcher.** One desk card with a thumbnail and a close button per window.
- ☐ **Double-click to maximise.** Not implemented; the caption button is the only way.
- ☐ **Meta+arrow window shortcuts.** Not bound.
- ☐ **Second instance of an app.** `am start` reuses the top-most instance.
- ☐ **Pointer resize.** Untested with a real mouse; `am task resize` works.

Network, services and system:

- ✅ **Wi-Fi.** Intel 9560 on iwlwifi, firmware loaded, associates.
- ✅ **Ethernet.** e1000e binds and the installed system runs DHCP on it; the first live-stick boot
  ignored the interface and that cause was never established.
- ✅ **Install and boot.** USB install to the internal disk, boot menu, and update from a stick.
- ☐ **Play certification.** The device is uncertified; registering its GSF ID is the fix, deferred.
- ☐ **On-device AI.** AICore forwarding is disabled and the LLM service fails to bind; no hardware
  key attestation.
- ☐ **Root over adb.** `adb root` is refused and there is no `su`; KernelSU works only after a manual
  Shell grant on the machine.
- ☐ **CPU temperature.** No coretemp thermal zone; only the PCH and the Wi-Fi radio report.
- ☐ **Updates.** USB stick only; there is no over-the-air path.
- ☐ **Hardware security.** SELinux permissive, software Gatekeeper/KeyMint, Secure Boot off — treat
  it as an insecure device.
- ☐ **ARM-only apps.** Anything without an x86_64 build will not install.

## 2. No sound at boot

Media reports PLAYING, the volume is 15 of 15, master mute is off and the output thread is not in
standby — yet nothing is audible on speaker, line-out or headphones. The tell is in the codec: while
music plays, every `Converter: stream=` tag on both codecs reads 0. Samples are being pushed into a
codec that was never told to listen.

The cause is the missing lid. Enumerating the input devices finds a sleep button, power buttons, the
Dell hotkeys and the HDA jacks, but no lid switch; `/sys/class/switch/` is empty. Android therefore
reports `LID_ABSENT`, `DesktopPowerService` treats it as a closed lid and sends `notifySuspend(true)`
to the audio HAL, and the HAL stays suspended and muted. The upstream account and fix are in
gbos86.com/forum/t/71 (22nd November 2026); the same defect was first found on an OptiPlex 7040 with
the same ALC3234 codec.

**On a fixed image** — kernel with `CONFIG_INPUT_GBOS_VIRTUAL_LID`, `audio/lidless_audio.sh`,
`LIDLESS_AUDIO=auto` — nothing needs doing. To check a stick: `ls /sys/class/switch/` should list a
lid, `/postinstall/gbos/audio/lidless_audio.sh` should exist, and a `Lid closed` line in the boot log
means the fix is not active.

**On this image**, restart the HAL once after boot. Sound returns for the rest of the session:

    adb shell 'grep -c "stream=1" /proc/asound/card0/codec#0'   # 0 while playing = silent HAL
    adb shell 'killall audioserver'

If that has to be automatic, run it from `hook.sh` a few minutes after `boot_completed`, gated on the
converter count still being 0. It costs one audio blip per boot and should be deleted as soon as the
image is updated.

## 3. The fake battery

A desktop has no ACPI battery, so `/sys/class/power_supply` holds nothing the health HAL recognises.
`dumpsys battery` then reports `present: false`, `level: 0`, and AC, USB and wireless all false, even
though the box is on mains. The HAL logs the same pair every 30 seconds:

    Failed to read smart battery info from ec-executor: '-2: Failed to initialize EC device:'
    Battery Debug: Level=0% Status=1 CurrentUA=0 AC=0 USB=0 PluggedIn=0

Android treats that as a flat, unplugged battery: Settings shows 0%, Play services complain that
`RequiredBatteryLevel is missing`, and the health HAL's `CriticalBattery` path is one step away from a
shutdown. That path is real — a pack made to read empty took the box down with
`ro.boot.bootreason=shutdown,battery`. It is also why `dumpsys battery set ...` must never be used as
a probe: it takes system_server with it.

The fix is to give Android a pack to read. An init service on `post-fs`, before the HAL class starts,
builds a tmpfs holding a `battery/` supply and an `AC/` supply and bind-mounts it over
`/sys/class/power_supply`. It is seeded high and on mains (`capacity 90`, `status Charging`,
`AC online=1`), because the first read is the one the HAL acts on.

Keys in `gbos.cfg`: `FAKE_BATTERY=auto|1|0`, `FAKE_BATTERY_LEVEL=90`, `FAKE_BATTERY_STATUS=Charging`,
`FAKE_BATTERY_AC=1`. Readback goes to `logs/boot-N/fake-battery.txt`. After it is installed,
`dumpsys battery` reports the pack as real:

    AC powered: true   present: true   level: 90   status: 2 (charging)   technology: Li-ion

Two consequences worth knowing. The mount hides every other supply, so the Logitech receiver's mouse
battery disappears from Android — cosmetic, but it looks like a regression. And the values are file
contents, so the pack can be driven at runtime (`echo 55 >/sys/class/power_supply/battery/capacity`)
without touching the framework.

## 4. Sleep and wake

The idle path is ordinary Android: after `screen_off_timeout` (15 minutes here) the box enters
`Dreaming` and runs the photo screensaver. The screen stays lit for as long as the dream runs, which is
why a host-side guard fires `keyevent 223` after a dwell rather than trusting the timeout alone.

Suspend itself works on this machine, and it is s2idle only. Keep **Block Sleep enabled** in the
BIOS: with it off the firmware advertises S3, the kernel selects `deep`, and with no wake source armed
the next sleep is a one-way trip. An entered s2idle cycle reads
`PM: suspend entry (s2idle)` → `PM: suspend exit`, with `suspend_stats/success` going 0 → 1.

The catch is waking it. On a stock image the power key takes the box off the LAN within a few seconds
and nothing brings it back; recovery is a 5–10 second hold of the power button. Arming USB wake fixes
that: `usb/wake_on_suspend.sh` (service `gbos_usb_wake`, `USB_WAKE=auto`) writes `enabled` to
`power/wakeup` and `on` to `power/control` on every USB device **and interface**, plus the xHCI
controllers. After that, one keypress on the wired keyboard resumes the box.

Bluetooth is a separate path and is *not* covered. On screen-off Android enters `SuspendedState` with
`bluetooth.power.suspend.disconnect_acl.enabled=true`, so the ACL link is dropped and a BT mouse has
no link left to wake from. Setting the `persist.bluetooth.power.suspend.*` overrides only seeds them
at the next boot, and the stack reads them when Bluetooth starts — so a `getprop` reading `false`
beside a state machine still saying `Disconnect ACL on suspend=true` means Bluetooth has not been
restarted, not that the setting failed. BT wake is unproven.

On the 29th November stick, the boot log shows 7 s2idle entries that each exited within 20–40 ms and
one `freezing user space processes aborted ... 805 tasks refusing to freeze`. Those are normal
`EBUSY` aborts, not a broken suspend path.

Stopgap for an image without the arming service — keep the box out of sleep while it is on mains:

    adb shell settings put global stay_on_while_plugged_in 7
    adb shell settings put system screen_off_timeout 2147483647

Undo both (`0` and `900000`) once USB wake is installed, or the box will never sleep at all.

## 5. Windows: snapping, maximise, the desk

This is a desktop build: `ro.build.characteristics=desktop`, the root task is `Desk` in freeform
mode, the desk is 3840×2160 at density 320 on the external monitor, and the taskbar is 194 px tall.
Every app opens as a freeform window with a caption: title, then minimise `–`, maximise/restore `□`
and close `✕`, about 88 px apart — close enough that aiming at restore and hitting close is easy.

Two identification traps are worth knowing here. The chassis reports `product_name=OptiPlex 7070`
with SMBIOS type 3, and the kernel loads `dell_wmi_aio` and registers a `Dell AIO WMI hotkeys` input
device even though this machine has no built-in screen — so neither is evidence of an all-in-one. The
DMI board part number is what settles it: `0Y3R3K` is the OptiPlex 7070 MFF board, and the 4K panel
above is an external monitor on DP-2.

| Action | Works | How it behaves |
|---|---|---|
| Snap left or right half | yes | drag the caption to a screen edge; exact halves, 16 px gutter |
| Maximise / restore | yes | the `□` caption button; full width, taskbar auto-hides |
| Maximise by double-click | no | two taps on the caption do nothing |
| Restore a snapped window | yes | `□` returns the pre-maximise geometry, which after a snap is full width |
| Minimise | yes | `–`; the task moves to `MinimizedDesk_6` |
| Task switcher | yes | `input keyevent 187` gives one desk card, not phone recents |
| Meta+arrow snap | no | keyboard window shortcuts are not bound |
| Resize by dragging a corner | unproven | injected touch does nothing; `am task resize` works |
| Second instance of an app | not via `am` | a second launch reuses the top-most instance |

The practical points: drag-to-edge is the only snap gesture, the caption button is the only maximise,
and the task switcher is a single card showing every window on the desk, each with its own ✕. A
window dragged to an edge does not get dismissed by the drag — an endpoint at x=2 still snaps,
although a drag that lands on the wrong window scrolls that window instead.

## 6. What is not proven

- **Audio causality** is inferred. Boots 5–8 were silent with the same counters and sound followed
  the restart every time, but there was no controlled boot without the restart. The first HAL
  instance's own log was lost to logcat's ring buffer.
- **`LIDLESS_AUDIO` on this box.** The script exists and is wired into the image build, but the
  automatic restart has not been watched on a cold boot here; the proof is the manual restart.
- **Line-out and headphones** are untested; the verified outputs are the internal speaker and
  Bluetooth.
- **BT wake** after the disconnect-on-suspend overrides is unproven; the state machine has not been
  re-read after a Bluetooth restart with them in place.
- **Pointer resize and multiple instances** were not tested with a real mouse or through the Overview
  card's multi-instance icon.
- **The fake battery is cosmetic.** It gives Android a plausible pack; it does not add power
  management, battery life reporting or a real charge curve.
- **One machine, one codec.** The mechanism is cited from an OptiPlex 7040; this Micro is a different
  data point, not a replication.

## 7. Document history

| Version | Date | Change |
|---|---|---|
| 3.0 | 1st December 2026 | Replaced the "four problems" framing with a tick list of every subsystem checked on this box, split into fixed and open. |
| 2.1 | 1st December 2026 | Retitled. Machine corrected to OptiPlex 7070 Micro (MFF) after the owner confirmed there is no built-in screen; the `dell_wmi_aio` hotkey device is recorded as a false all-in-one signal. Page moved to `dell7070-micro.html`; the old URL redirects. |
| 2.0 | 1st December 2026 | Rewritten for length: five evidence tables and the per-boot narrative removed. Added the fake battery, sleep and wake, and window management sections. |
| 1.0 | 29th November 2026 | First edition, audio only. Built from live reads on boot 8 and the boot-5 and boot-7 evidence. |

Published at <https://barmynon.github.io/gbos86-notes/dell7070-micro.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and build gates live in that repository.
