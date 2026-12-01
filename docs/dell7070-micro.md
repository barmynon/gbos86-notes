# Getting gbOS86 working on a Dell OptiPlex 7070 Micro (1L)

The full test list, what has passed, and the three fixes that needed code

**Document version: 4.3** · published 1st December 2026 · Fourth edition

**This is the previous edition.** Sections 1 and 3 render each command pair as a single line here;
the [reviewed edition](gbos86-dell7070-micro-guide.html) fixes that, adds an install guide, and marks
known failures separately from untested items.

- Machine: Dell OptiPlex 7070 Micro (MFF, 1 litre), BIOS 1.35.0, Core i7-9700, 16 GB
- Display: 3840×2160 external monitor on DP-2; there is no built-in panel
- Image: gbOS86, Android 17, build CL3B.260622.276.R5
- Kernel: 6.18.21-gbos-whl #64, Realtek ALC3234 on HDA Intel PCH
- Evidence: boots 8-10 of the 29th November stick and the installed system, 29-30 November 2026
- Scope: one machine, one image; not a survey of gbOS86 or of Dell hardware
- Image credit: gbOS86 — [https://gbos86.com/](https://gbos86.com/) — the project's patched,
  hardware-detecting build of Google's Googlebook OS. This page is one machine's test record of it,
  not the project's own docs.

gbOS86 is Google's Googlebook OS: Android 17 in laptop clothes, running on a mains-powered 1-litre
desktop. It installs, boots and drives a 4K desk; the counter at the head of the list below is the
score so far. Everything not ticked is untested, so treat it as a candidate failure rather than a
known fault. Two faults needed code
in the image and were proved here — the phantom battery and USB wake. The audio HAL is worked around by
a restart, which the image now automates but which has not yet been watched on a cold boot.

## 0. The full test list

**20 of 59 checks pass — 34%** · ✅ works on this box today · ☐ untested, or a known open issue

**Sound** — the boot problem is section 1

- ☐ Sound at boot: silent on every cold boot until the audio HAL is restarted; the image now
  automates the restart, but that has not been watched on a cold boot here
- ✅ Speaker output, once that restart has run
- ✅ Bluetooth audio: A2DP, SBC 44.1 kHz 16-bit
- ✅ HDMI/DP audio out to the monitor, once the HAL restart has run
- ☐ Headset mic on the front jack: record, then a video call
- ☐ Auto-switching between headphones, speaker and Bluetooth
- ☐ Bluetooth audio while on 2.4 GHz Wi-Fi (coexistence stutter)

**Google services** — the Store and sync work uncertified; certification gates Play Integrity and the
apps that refuse an uncertified device

- ☐ Play Protect shows certified after registering user 10's GSF ID
- ✅ Play Store installs and updates, and Google account sync works (contacts, Photos, Drive) —
  confirmed by the owner on 1st December 2026
- ☐ Play Integrity level, checked with an app: basic / device / strong
- ☐ Widevine level, e.g. whether Netflix plays in HD
- ☐ Banking or work apps that refuse to run on uncertified devices
- ☐ Phone pairing, retried after certification with logcat running
- ✅ On-device AI: AICore binds and Gemini and the on-device features run — confirmed on the box on
  1st December 2026

**Multi-user** — the box runs users 0 and 10

- ☐ Switching users, and which user the hub/dream UI ends up in after a reboot
- ☐ Wi-Fi, Bluetooth pairings and audio routing behave the same in both users
- ☐ Notifications and alarms from the background user
- ✅ Time zone and display scaling are device-wide, not per user: one `persist.sys.timezone` and
  one `wm density` (320) for the whole box, read on 1st December 2026. The input method is stored
  per user and is the same LatinIME in users 0, 10 and 11

**Desktop windowing**

- ✅ Free-form windows: snap, maximise/restore, minimise, task switcher
- ☐ Pointer and edge resize with a real mouse
- ✅ Multiple instances of one app
- ☐ Drag and drop of text and files between windows
- ✅ Desktop Chrome: sync, extensions, downloads
- ☐ Keyboard Shortcuts Helper, right-click menus, hover states
- ☐ Windows habits: double-click to maximise, Meta+arrow snap — neither is bound
- ☐ Printing to a network printer — the framework is there (IPP print service
  `com.android.desktop.printservice` and mDNS discovery via `com.android.bips`), but no IPP printer
  answers on the LAN, so nothing has been printed

**Display and graphics**

- ✅ 4K at 60 Hz: 3840×2160 on DP-2, density 320
- ☐ Second monitor: hotplug, mixed scaling, moving windows between screens
- ☐ Booting with the monitor on a different port (DP vs HDMI)
- ☐ Hardware video decode: the hardware Codec2 store registers VA-API decoders for avc, hevc, vp8 and
  vp9 (`c2.cros-codecs.vaapi.*`, secure variants for all but vp8), so VP9 has a hardware path. AV1 does
  not: `c2.android.av1` is software, so an AV1 stream runs on the CPU. A 4K YouTube run with CPU usage
  is still the missing half
- ☐ GLES and Vulkan in a 3D game

**Peripherals**

- ✅ USB keyboard and the Logitech receiver's keyboard and mouse
- ☐ USB webcam in Meet and the Camera app
- ☐ SD card reader, and USB sticks formatted FAT32, exFAT and NTFS: mount and eject
- ☐ Game controller over USB and Bluetooth
- ✅ K780 in Bluetooth mode, and media keys

**Networking**

- ✅ Wi-Fi: Intel 9560 on iwlwifi, firmware loaded, associates
- ✅ Ethernet: e1000e with DHCP on the installed system
- ☐ Ethernet to Wi-Fi failover mid-stream
- ☐ 5 GHz and WPA3 networks — 5 GHz is proved (associating at 5260 MHz, 11ac, 1733 Mbps, read
  1st December 2026); WPA3 is not: the AP advertises `RSN-PSK+SAE` with management-frame protection,
  and the box associates with `wpa2-psk`, so SAE itself has not been exercised
- ☐ Quick Share with the Pixel
- ☐ VPN (always-on) and Private DNS — Private DNS works: a DoT hostname validated on both `eth0`
  and `wlan0` (`ValidatedPrivateDnsAddresses: 1.1.1.1, 1.0.0.1`) with name resolution intact, tested
  1st December 2026. No VPN profile exists on the box, so always-on VPN is untested

**Power and system**

- ✅ Wake from sleep with a keypress on the wired keyboard
- ☐ The rest of the wake: Wi-Fi, Bluetooth and the display all come back
- ✅ The phantom battery never triggers battery saver or a low-battery warning
- ✅ Screensaver reaches a dark screen: the photo dream would hold it on, so the host-side guard fires
  `keyevent 223` after a dwell
- ✅ Clean shutdown and reboot, and power-on after a power loss
- ☐ CPU temperatures readable once coretemp loads at boot
- ☐ Wall power at idle, during sleep and under load, using the smart plug

**Linux Terminal VM**

- ☐ `kvm_intel` loads — the module is loaded and `com.android.virtualization.terminal` is installed
  and enabled for user 10 — but the Settings toggle itself is unproven
- ☐ The Debian VM installs, gets network access, and can share files with Android

**gbos86 port**

- ☐ `/data` and settings survive a reboot when running from the USB stick
- ✅ Install to the internal SSD and boot from it in UEFI
- ☐ Each `gbos.cfg` option actually takes effect (`LOAD_WIFI=0` currently doesn't)
- ☐ The module additions (coretemp, kvm_intel, test_power) and `hook.sh` changes survive an update
- ✅ Updates arrive as a new stick, not a download: the installed disk is virtual A/B (`boot_a`/`boot_b`,
  `super`, `vbmeta_a`/`vbmeta_b`, `ro.build.ab_update=true`), an `update_engine` service runs, but no
  OTA source is configured — no `/system/etc/update_engine`, no Omaha URL — so the path is `install.sh`'s
  Update option from a freshly written stick
- ☐ Where the ~30 s boot stall comes from, under different boot conditions
- ☐ Root from adb: `adb root` is refused, there is no `su`, and KernelSU needs a manual Shell grant

**Before daily use**

- ☐ SELinux enforcing. It is permissive now, so keep banking and work accounts off the box until this
  passes.

## 1. No sound at boot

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

## 2. The fake battery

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

## 3. Sleep and wake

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
restarted, not that the setting failed.

On the 29th November stick, the boot log shows 7 s2idle entries that each exited within 20–40 ms and
one `freezing user space processes aborted ... 805 tasks refusing to freeze`. Those are normal
`EBUSY` aborts, not a broken suspend path.

Stopgap for an image without the arming service — keep the box out of sleep while it is on mains:

    adb shell settings put global stay_on_while_plugged_in 7
    adb shell settings put system screen_off_timeout 2147483647

Undo both (`0` and `900000`) once USB wake is installed, or the box will never sleep at all.

## 4. Windows: snapping, maximise, the desk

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
| Second instance via `am start` | no | a second launch reuses the top-most instance |

The practical points: drag-to-edge is the only snap gesture, the caption button is the only maximise,
and the task switcher is a single card showing every window on the desk, each with its own ✕. A
window dragged to an edge does not get dismissed by the drag — an endpoint at x=2 still snaps,
although a drag that lands on the wrong window scrolls that window instead.

## 5. What is not proven

- **Audio causality** is inferred. Boots 5–8 were silent with the same counters and sound followed
  the restart every time, but there was no controlled boot without the restart. The first HAL
  instance's own log was lost to logcat's ring buffer.
- **`LIDLESS_AUDIO` on this box.** The script exists and is wired into the image build, but the
  automatic restart has not been watched on a cold boot here; the proof is the manual restart.
- **The fake battery is cosmetic.** It gives Android a plausible pack; it does not add power
  management, battery life reporting or a real charge curve.
- **The wake test covers the wired keyboard only.** Bluetooth wake is a separate path and has not
  been proved after the disconnect-on-suspend overrides.
- **One machine, one codec.** The mechanism is cited from an OptiPlex 7040; this Micro is a different
  data point, not a replication.

Published at <https://barmynon.github.io/gbos86-notes/dell7070-micro.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and build gates live in that repository.