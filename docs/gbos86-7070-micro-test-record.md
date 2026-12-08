# gbOS86 on a Dell OptiPlex 7070 Micro: the test record

75 checks, one line each, with the measurements behind the awkward ones. The install guide — BIOS, the
desktop quirks and their fixes, `gbos.cfg`, certification, security, recovery — is
[the guide](gbos86-7070-micro-guide.html).

**Document version: 7.50** · 8th December 2026

## 1. How to read this

**45 of 75 checks pass — 60%** · ✅ 45 proved on this box · ⚠ 5 partial · ❌ 10 known failures ·
N/A 4 out of scope · ☐ 11 not tested

- **†** marks a result that came from hands, eyes or the installer rather than from an adb read-out.
  Thirty-two rows carry it; every other tick was read over wireless adb on this machine.
- **N/A** rows are listed but not held against gbOS86: they describe something this chassis or the Android
  platform cannot do at all, so no image could pass them. Counting them as failures would misprice the image.
- Long evidence sits in a `<details>` block under its group or in Appendix B, so a row stays a row.
- Section references: the two measured sections of Appendix C are **C.1** (screensaver and lock) and **C.2**
  (wall power). Changelog entries written before 7.36 call the same two sections C.4 and C.5.
- Counters behind the ticks: `dumpsys display` (mode, density), `dumpsys audio` and
  `dumpsys media.audio_policy`, `cmd wifi status` / `list-scan-results`, `iw dev wlan0 link`,
  `dumpsys connectivity` for `ValidatedPrivateDnsAddresses`, `dumpsys
  android.hardware.media.c2.IComponentStore/default` for the decoder list, `settings --user N get secure
  android_id`, and `wm size` / `wm density`. Two came from the kernel: RAPL
  `constraint_0_power_limit_uw` = 65 W and `constraint_1_power_limit_uw` = 100 W, and thermal zones
  `pch_cannonlake` (42 °C idle) and `iwlwifi_1`, with no coretemp platform device because
  `CONFIG_SENSORS_CORETEMP` and `CONFIG_X86_MSR` are both unset.

## 2. The checklist

### Sound

- ⚠† Wired analog audio at boot — audible on three of the four boots measured (4th December, the 9.7-hour boot
  on 5th, and a fresh reboot on 5th through the internal speaker), mute on 2nd December. The three that played
  are the three where init restarted `audioserver` 40–43 s in; the mute boot is the one that was still running
  its first instance at 26 minutes, so in this sample the restart tracks audibility — a correlation across four
  boots, not a proven cause ([guide 5.1](gbos86-7070-micro-guide.html#s5-1))
- ⚠ Speaker output — the same codec path; clearing it by hand needs root
- ✅† Bluetooth audio: A2DP, SBC 44.1 kHz 16-bit, A2DP offload disabled
- ✅† HDMI/DP audio to the monitor: 2-channel LPCM over DisplayPort on a cold boot, no HAL restart
- ☐ Headset mic on the front jack: record, then a video call
- ⚠ Output switching — wired works both ways, Bluetooth does not: media moves to `WIRED_HEADPHONES` on
  plug-in and back to `BUILTIN_SPEAKER` on pull-out, but stayed on the built-in speaker on 2nd December with
  an A2DP sink connected and playing
- ☐ Bluetooth audio while on 2.4 GHz Wi-Fi (coexistence stutter)

### Google services

- ☐ Play Protect shows certified — Store About still reads "Device is not certified" (6th December 2026), and
  the retest is blocked at its first step: the GSF ID cannot be read. GMS 26.48.31 logs
  `GservicesPersistence: Package <pkg> is not approved to access the device ID` for two independent Device ID
  apps (one printed `GSF ID: Unknown`), Store About prints only the certification state, `gservices.db` is
  root-only and there is no `su` — so a KernelSU grant is the only route left. The earlier attempt registered
  an `android_id`, which is scoped per app signing key and so meant nothing
  ([guide 7](gbos86-7070-micro-guide.html#s7))
- ✅† Play Store installs and updates, and Google account sync works (contacts, Photos, Drive)
- ❌ Play Integrity: `UNEVALUATED` in all four fields, with `deviceAttributes` empty

```{details} Output switching — the plug test, 5th December 2026
Media playing (a YouTube stream, `AudioPlaybackConfiguration piid:359`, `usage=USAGE_MEDIA`, 48 kHz stereo),
then a 3.5 mm plug into the front jack and out again, read over adb at each step:

| Step | `get-current-output-device` | `get-connected-output-devices` | Policy | Codec |
|---|---|---|---|---|
| playing, no plug | `BUILTIN_SPEAKER` | `[BUILTIN_SPEAKER, HDMI]` | speaker outputs | 0 converters at `stream=1` |
| plug in | `WIRED_HEADPHONES` | `[BUILTIN_SPEAKER, WIRED_HEADPHONES, HDMI]` | three outputs re-select `AUDIO_DEVICE_OUT_WIRED_HEADPHONE` | 2 at `stream=1` |
| pull out | `BUILTIN_SPEAKER` | `[BUILTIN_SPEAKER, HDMI]` | zero outputs left on the headphone device | 2 at `stream=1` |

The stream never left `state:started` and no player was restarted, so the framework re-routed the live stream
rather than an app re-opening it. Owner-confirmed by ear at the box in both directions. Bluetooth is the case
that does not switch: with an A2DP sink connected and playing on 2nd December, media stayed on the built-in
speaker — which on a silent boot is the one output that is muted, so both paths look dead at once.
```

```{details} Play Integrity — the verdict and the device state behind it
Play Integrity API Checker 2.2, installed from Play in user 10, draws a red cross against all four fields it
reports, and the raw response is `UNEVALUATED` in every one: `appRecognitionVerdict`,
`recentDeviceActivity.deviceActivityLevel`, `appLicensingVerdict`, `playProtectVerdict`. The device side, read
the same session on 2nd December 2026: `ro.boot.verifiedbootstate=orange`, `ro.boot.flash.locked=0`,
`ro.build.type=user`, `ro.debuggable=0`, SELinux `Permissive`. An attestation service that cannot verify the
boot chain returns no verdict rather than a bad one, which is why the answer is "no level" and not "failed".
```

- ❌ Widevine HD — a software CDM at L3 (`soc_model: Software`, `tee_os: none`, `fused: false`), so Netflix
  and the other HD-gated services cap at SD; the secure VP9 decoder beside it does not lift that, because L1
  needs keys held in a TEE
- ☐ Banking or work apps that refuse to run on uncertified devices
- ❌ Phone pairing — the QR code opens the phone's own pairing toggles and the 7070 never answers; retried
  with logcat running, still stalled
- ✅† On-device AI: AICore binds and Gemini and the on-device features run

### Multi-user

- ✅† Switching users, and which user the hub lands in after a reboot — `am switch-user 10` 26 s into the
  boot, `am get-current-user` reads 10
- ✅ Wi-Fi, Bluetooth pairings and audio routing are device-wide: one association, `Bonded devices: 2`, one
  `AudioService`; the only per-user difference is which saved Wi-Fi entry a user holds
- ✅† Alerts from the background user stay in their own user, and make no sound: three posts into user 0 — one
  on its own, then a pair eight seconds apart — produced nothing audible, while two posts from user 10 on the
  same channel and volume chirped immediately before and after

```{details} Background-user alerts — counters, then ears
A notification posted into user 0 (`cmd notification post -u 0`) is held in user 0's records:
`cmd notification list` prints the user id as each key's first field, 2 keys for user 0 against 13 for user
10, and the launcher's listener and the AI assistant are bound as user 10 only, so none of it reaches the
foreground shade. Its alarms still run while it is in the background — `dumpsys alarm` read
`u0a208:com.google.android.gms +611ms running, 21 wakeups` at 19:19 on 1st December 2026, one delivery more
than the 20 at 19:18 with user 10 current, and the same sample drops user 0's pending count 8 → 7 as the
delivered alarm leaves the queue.

The sound half was measured at the box on 5th December 2026, with the sequence that makes it a control rather
than an anecdote. All four posts use the same `com.android.shell` channel (`shell_cmd`, importance 3,
`mSound=content://settings/system/notification_sound`), notification volume at index 15, ringer not silenced,
Do Not Disturb off:

| Post | User | Heard |
|---|---|---|
| 1 | 10 | chirped |
| 2, six seconds later | 0 | nothing |
| 3 and 4, eight seconds apart | 0, 0 | nothing, nothing |
| 5 | 10 | chirped |

So the background user's notification is held in its own records and its sound is not played to the console —
the person at the box neither sees it nor hears it. A clock app in user 0 would be the sharper test (an alarm
has its own audio stream), and none is installed
(`cmd package query-activities -a android.intent.action.SET_ALARM --user 0` finds none).
```

- ✅ Time zone and display scaling are device-wide, not per user: one `persist.sys.timezone` and one
  `wm density` (320). The input method is stored per user and is the same LatinIME in users 0, 10 and 11

### Window management

The table is the whole of what was measured; each row above it carries the verdict.

| Action | Works | How it behaves |
|---|---|---|
| Snap left or right half | yes | drag the caption to a screen edge; exact halves with a 16 px gutter |
| Maximise / restore | yes | the caption button; full width, taskbar auto-hides |
| Maximise by double-click | yes | with a real mouse; two injected taps on the same caption do nothing |
| Restore a snapped window | yes | returns the window to the frame it held before it was maximised — after a snap, the full-width snapped frame |
| Minimise | yes | the task moves to the minimised desk and focus drops to the window underneath |
| Task switcher | yes | `input keyevent 187` gives one desk card with per-window close buttons, not phone recents |
| Meta+arrow snap | no | an injected `META_LEFT`+`DPAD_LEFT` on the focused maximised window changed nothing |
| Resize by dragging a corner | yes | with a real mouse; injected touch does nothing, `am task resize` works |
| Drag text or files between windows | yes | owner-confirmed at the box; no adb path, since the drag carries a pointer source |
| Right-click menus, hover states, Shortcuts Helper | yes | owner-confirmed at the box — all pointer affordances, so nothing here is an adb read-out |
| Second instance via `am start` | no | a second launch reuses the top-most instance — the desk's own multi-instance control is the only way to get one |

- ✅† Free-form windows: snap, maximise and restore, minimise, task switcher
- ✅† Pointer and edge resize with a real mouse; injected touch cannot produce it, which is why this was ☐
  until a mouse was used
- ✅ Multiple instances of one app, from the desk; `am start` deliberately reuses the top-most instance
- ✅† Drag and drop of text and files between windows
- ✅† Desktop Chrome: sync, extensions and downloads, read in Chrome's own UI because the profile is outside
  adb's reach
- ✅† Keyboard Shortcuts Helper, right-click menus, hover states
- ✅† Double-click a caption to maximise it
- ❌ Meta+arrow snap: not bound, and an injected `META_LEFT`+`DPAD_LEFT` left the focused maximised window's
  frame unchanged at `[0,72][3840,2159]`
- ✅† Printing to a network printer: the desktop IPP service (`com.android.desktop.printservice`) discovered
  the LAN's Canon TR4600 over Bonjour, bound to it and completed a one-page **colour** A4 job at 600 × 600 —
  `dumpsys print` moved `state=3` (started) to `state=5` (completed) within a few minutes, job
  `6c7c5e0a…`, `test_page.pdf`, 47,544 bytes, `color_mode=2` (colour), `duplex_mode=1`, and the owner confirms
  the sheet came out in colour. `com.android.bips` is installed beside it; the desktop service is the one that
  ran the job

One trap worth knowing: a drag that lands on the wrong window scrolls that window instead of snapping the one
you meant. Confirm `mCurrentFocus` names the target package before dragging.

### Display and graphics

- ✅ 4K at 60 Hz: 3840×2160 on DP-2, density 320
- ⚠† Second monitor — hotplug works and the desktop moves to the panel; two of four attach/detach attempts
  hung the box, which is what keeps this partial
- ❌† Two displays at once — mirror or extend, with mixed scaling and windows moving between screens; the box
  drives one output at a time

```{details} The second display — what was measured, and both hangs
Measured on 3rd December 2026 with a 3840×2400 USB-C touch panel. With the panel attached at cold boot the
BenQ on DP-2 is the output that comes up and the hand-over happens later, once the session is running; plugged
in afterwards the panel takes the desktop over — DisplayManager flips the BenQ's DP-2 output to OFF 27 ms after
the panel reports ON, and the one logical display is re-homed onto it, touch digitizer included, with the two
panels mirroring briefly during that boot before the BenQ went dark. The panel's app space comes up as
4117×2400, a synthesised anisotropy-corrected mode that stretches the image about 7% wide over its 3840×2400.

Against that, two of the four display transitions that afternoon ended in a hang — attaching with
`force_desktop_mode_on_external_displays=1` set, and detaching with it at 0 — each leaving no display, no
network on either address and a dead keyboard, with nothing in `persist.sys.boot.reason.history` until the
power button, so a hang and not a reset. Recovery is the panel out, ~10 s on power, then boot.

Two displays at once is settled by the same session: with both cables in, `card1-DP-2` and `card1-DP-3` both
read `connected`, but only the active one is `enabled` with `dpms=On`; the other reads `enabled=disabled`,
`dpms=Off`. So a dark monitor is an output the box stopped driving, not a monitor saving power, and exactly
one logical display exists throughout. Nothing exposes a choice: Settings → Display offers no mirror or extend
option with the panel attached (owner-checked), `wm` and `cmd` carry no multi-display switch, and the one
documented setting hung the box at the next hotplug.
```

- ✅† Booting with the monitor on a different port works, owner-confirmed at the box. One DRM device —
  `ls /sys/class/drm` lists `card1` and `renderD128` only — with six connectors, `card1-DP-1/-2/-3` and
  `card1-HDMI-A-1/-2/-3`, of which only the port in use reads `connected`
- ✅ Video over USB-C (DP Alt Mode) on the optional rear bay: `card1-DP-3` flipped from `disconnected` to
  `connected` with modes the moment the cable went in, EDID `HG560T34`. Alt-mode negotiation stays below
  Android's view — `/sys/class/typec/` is empty and `dmesg` carries no `tcpm` driver — so the verdict rests on
  the connector and the EDID
- ✅ VP9 hardware decode is registered: the Codec2 store offers cros-codecs VA-API decoders for vp9, avc and
  hevc, with secure variants for all three
- ✅† 4K playback on YouTube holds up, carried by the cros-codecs VA-API VP9 decoder rather than the software
  `c2.android.vp9` path
- N/A AV1 hardware decode: Coffee Lake's UHD 630 has no AV1 decoder in silicon, so no image could offer one;
  `c2.android.av1` here is software. Dropped from the tally at 7.0

### Memory

- ☐ 32 GB (2 × 16 GB): the kernel is x86_64 and takes `MemTotal` straight from the modules, so the count
  should follow the sticks. What to watch is zram — `mmd.zram.enabled` is true with `mmd.zram.size` at 150%,
  though no device is configured today (`/sys/block/zram0/disksize` reads 0)
- ☐ 64 GB (2 × 32 GB): Dell's table rates the chassis at 32 GB, third-party upgrade pages and this unit's own
  history say 64 GB works, and the image cannot even report the slot inventory
  (`/sys/firmware/dmi/tables/DMI` is root-only and there is no `su`), so the test is a boot with the sticks
  fitted, then `MemTotal` against `dumpsys meminfo`

### Peripherals

- ✅ USB keyboard and the Logitech receiver's keyboard and mouse
- ☐ USB webcam in Meet and Camera: `uvcvideo` and `snd-usb-audio` are both registered, so the image is not
  the blocker; no camera has been plugged in
- N/A SD card reader: the chassis has no reader — `lspci -nn` lists no Realtek device at all and
  `/sys/class/mmc_host` is empty even though `rtsx_pci_sdmmc` is loaded. Dropped from the tally at 7.0
- ✅† USB sticks — exFAT reads a file past the FAT32 ceiling, HFS+ is not mountable: a 28.9 GiB Toshiba
  stick written as one exFAT partition took the 6.25 GiB gbOS86 image on 6th
  December, vold mounted it (`fsck.exfat` `Check OK`), and Files copied the whole file to internal storage
  at ~27 MB/s where its sha256 read back identical to the source's — a >4 GiB file read end to end, not
  merely listed, which FAT32 cannot even hold. The 14.3 GiB Ventoy stick mounted as `exfat`, took a new
  folder, unmounted clean, kept it across a remount and survived an unannounced pull; the other stick here
  is HFS+ (`GALLIUMOS`), which vold refuses as an unsupported filesystem. No plain FAT32 stick has been
  available, so FAT32 sits outside this verdict rather than being passed by it
- ❌ USB sticks formatted NTFS: no driver at all — `/proc/filesystems` lists no `ntfs` or `ntfs3`, and the
  image carries no `ntfs-3g`, so the stick cannot mount
- ✅† Game controller detected and delivering input, both ways. **USB**: a wired Xbox 360 pad (`045e:028e`)
  bound by `xpad` to event17, 11 buttons — A/B/X/Y, both bumpers, Select, Start, Mode, both stick clicks — and
  8 axes (sticks ±32767, triggers 0–255, d-pad), every one of them exercised. **Bluetooth**: a Switch Pro
  Controller bonded over BR/EDR (ACL up, encrypted, keySize 16) delivered 140 key events from 12 buttons in 50 s,
  with sticks, d-pad and an IMU node; its triggers arrive as digital `BTN_TL2`/`BTN_TR2` rather than analogue.
  Android classified both as `GAMEPAD|JOYSTICK`, controller number 1. Captures in C.3
- ☐ A game responding to a controller: detection and event delivery are proved above, but nothing here has run a
  game or launcher that consumes them
- ☐ Second internal disk, and dual boot: both bays can be populated, and the boot does not care which disk
  answers (`gbos-stage0` finds `LABEL=GBOSSYS`), but whether Android surfaces a second disk as storage is
  untested — the 512 GB drive this unit shipped with is not fitted. A Linux install on that disk is the
  intended use
- ✅ K780 in Bluetooth mode: types, and coexists with the receiver's keyboard and mouse
- ✅ Media keys: the K780's own input node reports the printed set and the framework acts on it — an injected
  `KEY_VOLUME_DOWN` moved `STREAM_MUSIC` 5 → 4 and `KEY_VOLUME_UP` put it back. Physical presses and the
  keyboard's fn+Esc smart-key mode were not exercised

### Networking

- ✅ Wi-Fi: Intel 9560 on iwlwifi, firmware loaded, associates. 5 GHz throughout at 1733 Mb/s — VHT-MCS 9,
  160 MHz, two streams, −23 dBm — with the channel a snapshot rather than a fact: 5260 MHz at the
  1st December measurement, 5520 MHz on 5th December. The rate is what repeats; the channel is the AP's choice
- ✅ Ethernet: e1000e (Intel I219-LM) at 1000 Mb/s full duplex, 117.6 MB/s measured — about 94% of line rate
- ✅† Ethernet to Wi-Fi failover, measured in both directions: one lost request and about 5 s without a working
  path when the cable came out, DHCP and the default route back 4–6 s after the re-seat, 64 of 64 requests
  served over `eth0` with Wi-Fi off (Appendix B.1)
- N/A ADB over a USB cable: the board has no USB device controller — `/sys/class/udc` is empty, no `dwc3`
  device is instantiated, and the image carries no `android.hardware.usb.gadget.IUsbGadget`. Every port hangs
  off the one host-only xHCI, so an A-to-A cable produces a config-error loop at both ends and no UDC. Dropped
  from the tally at 7.0
- ✅ WPA3: associates with SAE, proved while the AP was in SAE-only mode (Appendix B.3)
- ☐ Quick Share with the Pixel
- ✅ Private DNS: a DoT resolver is set and validated — `UsePrivateDns: true`,
  `ValidatedPrivateDnsAddresses: 8.8.4.4` on the Ethernet network. The setting carries an IP literal, not a
  hostname
- ✅ Always-on VPN: a `VpnService` tunnel carries traffic and the setting is enforced at user unlock, measured
  twice; the rig was torn down afterwards, so the box carries no `always_on_vpn_app` now (Appendix B.4)

```{details} USB storage — three filesystems and what vold did with each, 5th December 2026
Two sticks in at once, read from `sm list-volumes all`, `/proc/mounts`, the vold log and the Files window:

| Stick | Partition | Filesystem | Result |
|---|---|---|---|
| SanDisk Cruzer Glide, 14.3 GiB (`sdc`) | `sdc1` | exFAT, label `Ventoy`, UUID `4E21-0000` | mounted at `/mnt/media_rw/4E21-0000`, `fsck.exfat` Check OK, appears in the Files sidebar as **Ventoy** with an eject badge, lists `System Volume Information` and `bluemoon-3.2-cinnamon-4bit.iso` (3.09 GB) |
| SanDisk Cruzer Glide (`sdc`) | `sdc2` | FAT16, 32 MB (the EFI partition) | not offered as storage, which is correct for an ESP |
| Generic USB DISK 2.0, 3.8 GiB (`sdb`) | `sdb3` | HFS+, label `GALLIUMOS` | `vold: public:8,19 unsupported filesystem hfsplus` — refused, and correctly: Android mounts no HFS+ |
| Generic USB DISK 2.0 (`sdb`) | `sdb1` | not recognised | `vold: public:8,17 unsupported filesystem` |

Write and eject, three ways, all on 5th December 2026. A folder created in Ventoy through Files
(`gbos-probe`, 09:24) survived `sm unmount public:8,33` and the remount that followed, with `fsck.exfat`
reading `Check OK` on each mount. The stick was then **pulled out while the volume was mounted**, no eject
first: `dmesg` logged `usb 1-6: USB disconnect, device number 6`, the volume left `sm list-volumes all`, no
`4E21` line survived in `/proc/mounts`, and `StorageNotification` posted the removal — nothing was left
stale. On re-insertion `fsck.exfat` ran again and answered `Check OK`, and `gbos-probe` was still in the
listing beside the ISO. So a surprise pull costs nothing here: exFAT is journalled enough for this filesystem
check to pass, the framework removes the volume cleanly, and nothing warns you before you pull.

FAT32 itself was not exercised: with no FAT32 stick to hand, the row stays partial rather than passing on the
strength of its sibling.

One testing note that cost time here: a public volume is not visible from the shell. `/storage` holds only
`emulated` and `self`, `/mnt/media_rw/4E21-0000` is `Permission denied` to `shell`, and
`content query --uri content://com.android.externalstorage.documents/root` prints only `primary` — while the
Files window lists **Ventoy** and browses it. Judge exposure from the Files UI, not from a shell query.
```

```{details} Ethernet — the numbers, and what caps at 1 GbE
Three consecutive 300 MB fetches from a host on this LAN measured 117,579,374 / 117,556,130 / 117,583,462 bytes
per second — 117.6 MB/s, about 940 Mb/s or 94% of line rate — with `rx_errors`, `tx_errors` and
`rx_crc_errors` all 0 and 4 TCP retransmits across 314 MB. Both ends cap at 1 GbE: `ethtool eth0` on the box
lists `Supported link modes` and `Advertised link modes` ending at `1000baseT/Full` with nothing above it, and
the far end advertises `1000baseT/Full` too, so the I219-LM's own PHY is the ceiling and 94% is measured
against it. Re-read on 5th December 2026: `Speed: 1000Mb/s`, `Duplex: Full`, `Link partner advertised link
modes: … 1000baseT/Full`.
```

### Remote access

- N/A Chrome Remote Desktop as a host: CRD ships a host for Windows, macOS, Linux and ChromeOS and never for
  Android. The Play listing is a Trusted Web Activity (`versionName=TWA 1.5.2`, no native libraries), and the
  one inbound path needs `getDisplayMedia`, which on this build opens a tab picker and can never reach the
  desktop. Dropped from the tally at 7.0
- ✅† Remote desktop over VNC, no root: droidVNC-NG 2.22.3 serves RFB on 5900 behind a password plus its own
  noVNC page on 5800, and starts itself after a reboot with no consent tap. Sessions that start at boot run
  software fallback capture until the "upgrade to fast mode" prompt is accepted on the box, which is the only
  hand work in the chain. See [guide 8](gbos86-7070-micro-guide.html#s8) on what that exposes

### Power and system

- ✅† Wake from sleep with a keypress on the wired keyboard ([guide 5.3](gbos86-7070-micro-guide.html#s5-3))
- ✅† The rest of the wake: after an 81 s suspend (`power_screen_state` `[0,2,0,0,241]` at 17:06:23,
  `[1,0,0,0,226]` at 17:07:44, woken by a keypress on the wired keyboard) Wi-Fi re-associated on its own
  within ~7 s — twice, first to `…8a:28` at 17:08:05 and then to `…8a:2c` at 17:08:12 — with one DNS probe
  failing in between, and was reachable afterwards (ping 1.1.1.1 4.5 ms, 866 Mb/s, RSSI -44 against -20
  before the sleep). The display came back at 3840 × 2160 mode 43 (59.9966 Hz), state ON, and Bluetooth came
  back with the radio ON and both bonds intact (Pixel 7 Pro, Studio Eclipse) — though nothing was connected
  to it at either end, the K780 running on its USB receiver (`usb-0000:00:14.0-1/input2:4`), so this proves
  the stack resumes, not that a live BT link survives. Ethernet stayed at 1000 Mb/s and the box did not
  reboot (uptime 114,948 → 115,200 s), but adbd did not survive the resume: the wireless-debugging port
  moved 41631 → 34105 and the old transport still listed as `device` while every command hung
- ✅ The phantom battery never triggers battery saver or a low-battery warning
- ⚠ Screensaver starts and keeps running, and while it runs nothing darkens the panel: the dream holds both
  suspend blockers for as long as it is up (~50 minutes measured), so the box neither blanks nor suspends. With
  `screensaver_enabled=0` the idle path does blank and suspend, and a keypress resumes it — measured, C.1. The
  row stays partial because refusing to blank is what this screensaver *does*, not a missing capability
- ✅† Clean shutdown and reboot, and power-on after a power loss
- ❌ CPU die temperature: nothing in this kernel can read it — `CONFIG_SENSORS_CORETEMP` and `CONFIG_X86_MSR`
  are unset — so only the PCH and the Wi-Fi chip report
- ✅† Wall power, at the socket with an in-line meter: **2.59 W suspended, 13.5–15.4 W idle, 56.41 W at three
  cores, 88.5–94.5 W at six, 87.5–90.5 W at eight, 95.98 W adding a 1 GiB write.** Suspend cuts idle draw by
  81–83 %. RAPL caps the package at 65 W, so six cores cost no less at the wall than eight — the last two are
  visible only in package power (61.5 → 65.7 W). No panel-off saving is claimed: the 13.32 W reading is within
  0.2 W of the lowest panel-on idle frame (13.53 W). Method, ranges and the transient readings: C.2

### Linux Terminal VM

- ✅ `kvm_intel` is loaded, and `com.android.virtualization.terminal` is installed and enabled for user 10
- ✅† The Linux development environment toggle appears in Settings
- ✅† The Debian VM installs, gets network access and shares files with Android — the toggle and the guest live
  in Settings and the VM's own window, which is why neither half can be read over adb

### gbOS86 port

- ✅† `/data` and settings survive a reboot when running from the stick; the stick's own install keeps `/data`
  on the medium, which is why the check is per medium
- ✅† Install to the internal SSD and boot from it in UEFI
- ❌ Every `gbos.cfg` key takes effect: `LOAD_WIFI=0` does not — Wi-Fi still loads
  ([guide 6](gbos86-7070-micro-guide.html#s6))
- ☐ The `kvm_intel` module addition and the `hook.sh` changes survive an update. `coretemp` is not in this
  list: the kernel has no coretemp at all (`CONFIG_SENSORS_CORETEMP` unset), so there is no addition to
  survive. The file half is now proved — the 8th December update listed `ok` for `hook.sh`,
  `wake_on_suspend.sh`, `fake_battery.sh` and all fifteen `gbos/audio/` files (Appendix C) — but whether
  `kvm_intel` still loads after an update needs a booted box, so the row stays open
- ✅† Updating works, and only by stick: a re-install, not a download. Virtual A/B is on disk and an
  `update_engine` service runs, but no OTA source is configured — no `update_engine` config directory, no
  Omaha URL. A second instance on 8th December: the 7th-December build, mode 1 (Update) on the install
  already there, 1172 s, every file `ok` in `install.log`, no `verify failed`, ending `Update done.` The
  procedure, the three refusal strings and the three reads that confirm the tree landed are
  [guide 4.1](gbos86-7070-micro-guide.html#s4-1)
- ✅† Where the boot time goes — there is no ~30 s stall in the image: a boot reaches the desktop at 19.9 s
  (`boot_progress_enable_screen` 19,859 ms), and the pieces are fixed and reproducible. Stage0 holds 5.0 s on
  purpose, waiting for a GBOS volume (`USB settled (17 devices, no GBOS stick) after 5 s`); hwdetect then
  spends 4.8 s binding a 425-module tree and running three coldplug passes (15 → 59 → 69 → 71 modules loaded)
  and writing its report; `hook.sh` takes 4.2 s (FAT check, zram, module masking, five patches, audio config,
  bootdisk loop); Android itself takes 3.5 s (`boot_progress_start` 16,365 → `enable_screen` 19,859). Those
  stages add to 17.5 s against the 19.9 s total, so 2.4 s is missing: it lies between `hook.sh` finishing at
  about 14.0 s and `boot_progress_start` at 16.4 s, and `servicemanager` logging at 14.7 s accounts for roughly
  0.7 s of it. A cold
  power-on and an `adb reboot` agreed within 0.2 s at every checkpoint — 5.42/5.43 s for the settle,
  14.22/14.39 s for switch-root, 14.67/14.85 s for servicemanager — so boot conditions barely move it, and the
  remainder of a ~30 s power-on is firmware POST, which is outside anything the image reads. The `adb reboot`
  leg also logged `FAT-CHECK … previous shutdown NOT clean`, adding a read-only `fsck.fat` pass (0.1 s)
- ❌ Root from adb: `adb root` is refused, there is no `su`, and the KernelSU grant has not been made here
  ([guide 5.1](gbos86-7070-micro-guide.html#s5-1))

### Before daily use

- ❌ SELinux enforcing. It is permissive now — [guide 8](gbos86-7070-micro-guide.html#s8) lists what that
  leaves open, with the wireless debug port and VNC on the LAN beside it

## Appendix A. Device and desktop detail

The measurements that do not change a decision.

- **CPU**: i7-9700, 8 cores / 8 threads, 3.0 GHz base, PL1 65 W and PL2 100 W (RAPL `long_term` /
  `short_term`) with a 7.99 s PL1 window. Dell's own Micro table lists the 65 W parts beside the 35 W ones,
  so this is an official configuration; the PL1/PL2 read-out is what confirms which build this unit is.
- **Thermal**: two zones only, `pch_cannonlake` (42 °C at idle) and `iwlwifi_1` (33 °C). No coretemp, no
  acpitz (`CONFIG_ACPI_THERMAL` unset), no DPTF tables in the firmware, no IPMI device.
- **Caption geometry**: the three caption buttons sit about 88 px apart, close enough that aiming at restore
  and hitting close is easy. Zoom the corner before tapping it.
- **Taskbar**: a 194 px navigation-bar window; it auto-hides when a window is maximised.
- **Minimised tasks** land in a separate minimised desk (`MinimizedDesk_6`), `visible=false`; relaunching the
  app or picking it in Overview brings it back.
- **Task ids change on relaunch**, so match windows by package name, not by id.
- **Virtual A/B**: `boot_a`/`boot_b`, `init_boot_a`/`init_boot_b`, `vendor_boot_a`/`vendor_boot_b`, `super`,
  `vbmeta_a`/`vbmeta_b`; `ro.build.ab_update=true`, `ro.virtual_ab.enabled=true`, booted slot `_a`,
  `verifiedbootstate=orange`.
- **Codecs**: hardware store — `c2.cros-codecs.vaapi.{avc,hevc,vp8,vp9}.decoder` (secure for avc, hevc and
  vp9), encoders for avc and hevc; software store — `c2.android.av1`, `vp9`, `vp8`, `hevc`, `avc`. No AV1
  hardware path, and none is possible on this silicon.
- **Bug-report hygiene**: the `.sha256` beside the image describes the image only until something boots it.
  Booting the build artifact in a VM writes `gbos/logs/boot-N/` into its volume and silently changes its
  hash, so boot a copy and re-hash before flashing.

## Appendix B. Measurements behind the checklist

### B.1 Ethernet to Wi-Fi failover, 1st December 2026

A device-side logger fetched this host over HTTP and recorded which local address each connection sourced, so
every sample names the transport in use. Its loop is `curl -m 3` then `sleep 2`, which is why a probe that
hangs stretches the gap between samples to about 5 s.

| When | What happened |
|---|---|
| 14:54:22 | last wired sample: HTTP 200, sourced `eth0` |
| 14:54:24 | the probe that started here died on its own 3 s timeout; the loop slept 2 s |
| 14:54:29 | first sample to source `wlan0`; from here it never failed again — 12 consecutive 200s, 4.0–9.9 ms |
| 14:55:39 | cable back: carrier up, one bounce as it renegotiated |
| 14:55:43 | DHCP back |
| 14:55:45 | default route returned to `eth0`; no request failed across those samples |

One lost request, about 5 s without a working path, counted from the lost probe's start. The counter pair
afterwards reads `carrier_up_count` 3 and `carrier_down_count` 2 — the boot edge, the pull, the re-seat and
one renegotiation bounce. Wired latency is ~2.2 ms against 4–10 ms over Wi-Fi. `adb` fails over with the data
path: its transport on the `eth0` address died with the link and a fresh one on the `wlan0` address took over.
That run's sampler log was not kept, so the seconds above are the session record.

The Wi-Fi-off half: 64 of 64 HTTP 200s at a 2.59 ms mean over 2 min 10 s with `eth0` holding its lease.
Nothing moved because Ethernet was already the default, which is the point. The reverse is not symmetric for
`adb`: switching Wi-Fi off takes the TLS listener with it, so that direction can only be observed from a
device-side logger, never driven over `adb`.

### B.2 Multi-user: Wi-Fi, Bluetooth and audio, 2nd December 2026

Wi-Fi is one client-mode manager for the whole box. Under user 11 `cmd wifi status` read the same SSID
(withheld, as the addresses are) on the same BSSID, the same LAN address (withheld) and `Supplicant state:
COMPLETED`, and `cmd wifi list-networks` listed the same saved network in both users. The status line differs
in one field only: user 10 reported `Security type: 2` (wpa2-psk) and user 11 `Security type: 4` (wpa3-sae),
the two entries of this transition-mode AP — so which saved entry a user holds is per-user while the
association underneath is shared.

Bluetooth pairing is device-wide: `State: ON` and `Bonded devices: 2` under both users, the pairing database
sitting outside the per-user store. Audio is one `AudioService` (pid 2516) over one `audioserver`, and its
`STREAM_MUSIC` block read identically under both — `Current: 2 (speaker): 8, 80 (bt_a2dp): 11, 400 (hdmi):
15, 40000000 (default): 5` with `Devices: hdmi(400)`.

An app in user 11 was not part of that: the account holds no configuration of its own, so what the tick rests
on is that there is no per-user variant of the path at all. The K780's ACL dropped at the switch and had not
returned when the box was left unattended, which is not attributable either way: the keyboard drops its own
link when idle, and its log earlier the same day shows a `reason:22` disconnect followed by a reconnection
four seconds later.

### B.3 WPA3, 1st December 2026

At 19:51 a scan found a single BSSID on 5500 MHz advertising `[RSN-SAE-CCMP-128][ESS][MFPR][MFPC]` — no PSK
left to fall back to at that moment — and the box came up on it: `cmd wifi status` read `Security type: 4`
(SAE) with `Supplicant state: COMPLETED`, `dumpsys wifi` gave `mCandidateSecurityParams … KeyMgmt: SAE,
RequirePmf: true`, and the connection event was `networkType=TYPE_WPA3` with `connectionResult=1` in 321 ms.
It carried traffic: `iw dev wlan0 link` read 5500 MHz, 866.7 Mbit/s, VHT-MCS 9, 80 MHz, and a
`curl --interface wlan0` of this page returned 200. The AP has since been returned to WPA2/WPA3 transition
mode (`[WPA2-PSK][RSN-PSK+SAE][ESS][MFPC]`) and the box sits on WPA2-PSK again at 1733 Mbit/s, so this is a
completed test rather than the steady state. The two attempts during the changeover failed
(`AUTHENTICATION_FAILURE` first, `ROAM_TIMEOUT` after 15 s second), so expect a retry or two right after a
mode flip.

### B.4 WireGuard: what the re-test showed, and what it did not

The rig: server 10.9.9.1/24, the box at 10.9.9.2/32, tunnel `dell7070-wg`, peer `AllowedIPs = 10.9.9.0/24`,
no DNS, no persistent keepalive, split tunnel. Proved end to end on 1st December 2026 and rebuilt and re-run
on 3rd December, when `always_on_vpn_app=com.wireguard.android` brought the tunnel up by itself — `Bringing
tunnel dell7070-wg UP` 37 s after one boot and 11 s after the switch to the user on another, then `Established
by com.wireguard.android on tun0` with no input to the app. The enforcement point is user unlock, not the
boot: with the box parked at the user-selection screen there is no tunnel and no network until a user is
chosen. The rig was torn down after those runs, so the box carries no `always_on_vpn_app` now — this is
enforcement the box has demonstrated, not a setting it carries.

The 3rd December run also reproduced a failure worth recording: the Play app looped for twenty-five minutes
without forming a session, re-keying 2 ms after every response, with the response's receiver index matching
the initiation's sender index (`0xae72c306` → `0xae72c306`) — the server was answering the live handshake and
the app was discarding the answer. A kernel client on the same host, holding the app's own private key,
handshook against that server in under a second throughout. Rebooting the box cleared it: the tunnel came up
on its own, `ping` through it returned 1.2 ms and `wg show` read a handshake two seconds old. Same settings,
same image, same kernel, same server — so the rig and the tunnel are sound, and the app can wedge into a state
that only a reboot clears. Its cause is not identified.

Three corrections came out of that session, and they matter to anyone repeating it. A `ping` or `curl` run from
`adb shell` is not a tunnel measurement at all: the shell uid sits outside the VPN's `uidrange
1000000-1099999` rule, and the server answers its tunnel address over the plain LAN too, so a shell-side 200
is a false positive — the proof has to be app traffic, or a fetch pinned with `--interface tun0`. The
setting's enforcement point is user unlock, not the boot. And the resets seen while this was being measured
were `adb reboot` from the host, not the box: `persist.sys.boot.reason.history` reads `reboot,shell` for every
entry, `/proc/uptime` never restarted, and `/sys/fs/pstore` stayed empty.

Why the split tunnel also leaves the debug transport alone: the framework registers `10.9.9.0/24 → tun0` and
nothing else, and `ip rule` sends only `uidrange 1000000-1099999` into it, so an app cannot drag `adb` — a
native daemon on uid 2000 — into the tunnel.

## Appendix C. The 7th December build, and what was checked without hands

**The image.** `gbOS86-20261207.img`, 6,712,983,552 bytes, sha256 `a6f41746…4768d44e5`: GPT with a 256 MB
EFI system partition carrying `EFI/BOOT/BOOTX64.EFI` (33,547,264 bytes) and a 6 GB FAT32 partition labelled
GBOS holding `GBOS/super.img` (3,785,359,360 bytes). `fsck.fat -n` on the second partition is clean — 7299
files, 1,138,520 of 1,569,788 clusters used, no chain-length errors, which is the failure mode that killed
the 29th-November stick.

**Which Google release it is.** Dumped out of the image rather than inferred — `dump.erofs` against
`/system/build.prop` inside `super.img`: `ro.build.id=CL3B.260622.286.R2`,
`ro.build.version.incremental=16833189`, `ro.build.version.security_patch=2026-11-01`,
`ro.system.build.date=Wed Nov 4 20:56:25 UTC 2026`, and the vendor half reports
`ASUS/lapis/lapis:17/CL3B.260622.286.R2/16833189`. Google has been rolling out
`17.CL3B.260622.301.R2` since 3rd December 2026 — the December update, with virtual-desk dragging, AAC for
Bluetooth audio, gamepad support for Game Controls and remappable G / Quick Insert keys — so this build is one
release behind, and the security patch is a month old. Two separate reasons it stays that way: there is no OTA
client on the box (no `update_engine` config, no Omaha URL), and the public `lapis` recovery image is still
286.R2 — the build pinned in `lapis/BUILD`, which is what a rebuild starts from. A newer recovery image is the
gate on the December release, not the installer. The three images published so far appeared on 5th October,
6th November and 3rd December 2026 — monthly, each trailing its own update by about a cycle, so `301.R2`
becomes buildable around the January slot. The shipped kernel is its own artefact: `usb/out/BOOTX64.EFI`
is dated 25th November 2026, built from `android17-6.18` with the local patches, and the kernel inside it
reports itself as `6.18.21-gbos-whl` build #64 compiled on 23rd November 2026 (`/proc/version`) — the image
was assembled two days after its kernel was compiled, so the two dates describe different things.

**What it adds over that image.** Three scripts that had lived outside the public tree are now staged under
`GBOS/`, each with the init service that runs it and the `gbos.cfg` keys that gate them:

| File | Service (`hook.sh`) | Keys | What it does |
| --- | --- | --- | --- |
| `gbos/audio/lidless_audio.sh` | `gbos_lidless_audio` | `LIDLESS_AUDIO` | waits for `sys.boot_completed`, settles 20 s, then restarts `audioserver` once if no codec converter is streaming; skips itself when an input device reports `SW_LID` |
| `gbos/wake_on_suspend.sh` | `gbos_usb_wake` | `USB_WAKE`, `USB_WAKE_ALARM` | sets `power/wakeup=enabled` on every USB device and interface and on the xHCI controllers, and `power/control=on` on the devices, so a keypress reaches the kernel in s2idle |
| `gbos/fake_battery.sh` | `gbos_fake_battery` | `FAKE_BATTERY`, `_LEVEL`, `_STATUS`, `_AC` | bind-mounts a tmpfs pack and AC supply over `/sys/class/power_supply`, seeded 90 % / Charging / AC online |

**The kernel carries none of the driver half.** The config extracted from `BOOTX64.EFI` — 9665 symbols —
contains no `CONFIG_INPUT_GBOS_VIRTUAL_LID` at all, and `CONFIG_SENSORS_CORETEMP`, `CONFIG_X86_MSR` and
`CONFIG_TEST_POWER` are `not set`; `CONFIG_DRM_I915=m`, `CONFIG_E1000E=m`, `CONFIG_IWLWIFI=m`,
`CONFIG_SND_HDA_INTEL=y`, `CONFIG_USB_XHCI_HCD=y`, `CONFIG_KVM_INTEL=y`, `CONFIG_PM_SLEEP=y`. So on this
chassis the userspace HAL restart is the mechanism that runs, and `LIDLESS_AUDIO=auto` is the branch it takes.

**The write and the install.** 29 minutes at ~3.7 MiB/s over a USB 2.0 hub link (480 Mb/s, a
write-cache-disabled stick doing per-block fsync) — that rate is the link, not the NAND. The first
6,712,983,552 bytes read back byte-identical, and a 1 MiB random pattern written and re-read at 8, 12, 16,
20, 24 and 28 GiB matched six times, so the stick is neither short nor wrapping. Installed as **Update**
(mode 1) over the install already on the box: 1172 s, every staged file `ok`, no `verify failed`,
`Update done.`

**The checks that ran on the build host, with nothing at the box.** Android-side commands were stubbed and
the sysfs paths redirected into fixtures, so these grade the scripts' logic and their writes, not the HAL:

| Check | Method | Result |
| --- | --- | --- |
| Image and stick agree | sha256 of the image against its `.sha256`, then a raw read-back of the first 6,712,983,552 bytes off the device | identical, `a6f41746…4768d44e5` |
| The FAT is complete | `fsck.fat -n` on partition 2 | 7299 files, 1,138,520/1,569,788 clusters, no chain-length errors |
| Capacity is real | 1 MiB random write and read-back at 8, 12, 16, 20, 24, 28 GiB | six of six identical |
| The build carries the local fixes | sha256 of `audio/lidless_audio.sh`, `wake_on_suspend.sh`, `fake_battery.sh`, `hook.sh`, `gbos.cfg`, `install.sh` in the tree, in the image and on the stick | all six equal in all three places |
| Every staged script parses | `sh -n` over the 30 `*.sh` files in `GBOS/` | 30 of 30 |
| `hook.sh` wires the services | the three `gbos_configure_*` functions extracted verbatim and run against a fake `$G`, each key set and unset — 8 cases | 8 of 8: stanza emitted with the boot-`N` path and the cfg values passed through; nothing emitted for `0`/`off` or a missing script |
| Lid detection picks the right branch | the shipped `lidless_audio.sh` run unmodified in a private mount namespace against two input-device fixtures | 3 of 3: no `SW_LID` → "restarting audioserver"; `SW=1` → "a lid switch is present"; `LIDLESS_AUDIO=0` → disabled |
| The fake pack is readable | the shipped `fake_battery.sh` with a tmpfs `/dev`, seeded 55 % / Discharging / AC 0 | `capacity=55`, `status=Discharging`, `charge_now=2750000`, `AC/online=0`; `auto` leaves a machine that already has a battery alone |
| USB wake arms what it should | the shipped `wake_on_suspend.sh` against a fixture USB and PCI tree | device and interface `wakeup=enabled`, device `control=on`, xHCI matched by class `0x0c0330` and armed |

**What none of that proves.** Nine checks on a build host cannot say that a word is audible, that the
service is `running` on the box, or that a suspend really resumes from the keyboard. Those need the box:
`getprop init.svc.gbos_lidless_audio` and `logs/boot-N/lidless-audio.txt` for the audio path,
`/sys/bus/usb/devices/*/power/wakeup` plus `suspend_stats/success` for the wake path, and `dumpsys battery`
for the pack. The rows in section 2 stay as they are until one of those is read.

### C.1 Screensaver and screen lock, measured on the box

Run over wireless adb on 8th December 2026, build `286.R2` / `16833189`, uptime 35,842 s, nothing rebooted
before or after.

**Configuration.** `screensaver_enabled=1`, `screensaver_activate_on_sleep=1`, `screensaver_activate_on_dock=0`,
`screensaver_components=null`. Unset does not mean absent: `dumpsys dreams` reports
`getDefaultDreamComponent=ComponentInfo{com.google.assistant.hubui/com.google.assistant.hubui.dream.CuratedPhotoDreamService}`,
the "Art gallery" curated photo frame, with `mDreamsEnabledSetting=true`,
`mDreamsActivateOnSleepSetting=true`, `mDreamsEnabledOnBatteryConfig=false`, `mIsCharging=true`, battery 90 %,
`mHasSystemDreamComponent=false`. The dream service is `dreams`, not `dream` — `dumpsys dream` answers
"Can't find service: dream", which is a naming error, not a missing manager.

**The run.** `input keyevent KEYCODE_SLEEP` was sent at 13:53 — onto a box that was already dreaming.
`wm_set_keyguard_occluded [1,…]` at 13:35:00 is the dream covering the keyguard, and `dreaming_minutes` logged
49 at the end, which is 13:35 to 14:24:57: the box had idled into its own dream on `screen_off_timeout` and the
keyevent was a no-op. That also means the harness's "before" reading (`mAwake=true`, `mShowingDream=false`) was
wrong — those greps matched unrelated lines in `dumpsys window`. The dream itself is unambiguous in the event
log: `com.google.assistant.hubui/android.service.dreams.DreamActivity` in a task of `type=dream`, ending at
14:24:57.7 on a physical keypress (`input_interaction` against `DreamActivity`, then `wm_finish_activity`), not
on its own. Panel lit for the whole ~50 minutes; that is the documented failure, confirmed on this build. What
it actually puts on the panel is curated artwork — Google Arts & Culture, with a large clock in the lower left
and an artist credit ("Greg Rosenke · View artist profile") in the lower right — not a blank or a stub.

**The network: Wi-Fi dozes, Ethernet does not.** While the dream runs, `dumpsys power` reports
`mWakefulness=Dreaming` with both `mHoldingDisplaySuspendBlocker=true` and `mHoldingWakeLockSuspendBlocker=true`
— the dream holds the machine up, which is exactly why nothing suspends and nothing is saved. The keyguard is
*occluded*, not dismissed: `isKeyguardShowing=true` beside `mKeyguardOccluded=true`, the photo frame sitting on
top of a lock screen that is still underneath — which is what it looks like when the screensaver "kicks in"
while a PIN is on screen; one keypress puts the lock screen back. Over Wi-Fi the link suspended, `adb shell`
went from answering to hanging and then dead, and `adb devices` still listed the transport as `device` (the
phantom-transport symptom of section 2, now with a cause). Over **Ethernet the box stayed reachable
throughout** — a shell answered at `mWakefulness=Dreaming`, with `eth0` and `wlan0` both holding leases. So a
box behind glass that must stay reachable is a box you wire.

**Wake reason.** `mLastWakeReason=13` on this build, with `mWakefulness=Awake`,
`mHoldingDisplaySuspendBlocker=true`, `mScreenOffTimeoutSetting=1200000`. The numeric enum is not the
`WAKE_REASON_DREAM_FINISHED` the earlier run recorded — here the dream did not finish by itself, the input
finished it. The mapping of 13 on this framework build is not established, so it is recorded raw.

**Screen lock.** `deviceHasKeyguard=true`, `lockscreen.disabled=0`, `locksettings get-disabled: false`,
`screen_off_timeout=1200000`, `stay_on_while_plugged_in=0`, and **a credential is set**:
`locksettings verify --old ""` returns "User has a lock credential, but old credential was not provided", and
`dumpsys lock_settings` gives the detail — user 10, `CredentialType: PIN`, `LSKF last changed: 2026-12-08
11:27:44` (user 0 is still `CredentialType: NONE`). Downstream of the keypress the keyguard went away at
14:25:28 — `wm_set_keyguard_shown [0,1,0,1,0,keyguardGoingAway]` at 14:25:27.5 then
`[0,0,0,1,0,setKeyguardShown]` at 14:25:28.1 — 30.4 s after the wake, with the PIN typed at the box in
between. That pair of events is the unlock animation, not a self-dismissal. The earlier draft of this section
concluded the opposite from the fact that no `keyguard_bouncer_*` event appears anywhere in the buffer; that
absence is not evidence of anything, and the credential probe is what answers it.

**Wrong PINs are rejected and throttled, and the throttle escalates.** Measured on the screen and photographed.
The bouncer's words, verbatim: **"Try again in 53 seconds"**, above **"Too many attempts with incorrect
PIN"** and **"Learn more at g.co/android/unlock"**, with the keypad greyed out — the display counts seconds
*remaining*, so 53 is a 60-second window already seven seconds in rather than a shorter one; the next window reads **"Try
again in 5 minutes"** under the same two lines. A third reading showed **"Try again in 2 minutes"** — recorded
raw rather than fitted, because it is more likely the tail of the 5-minute window (wall-clock time keeps running
through suspend, and that shot was taken after a resume) than a third escalation; the sequence is 60 s then
5 min, which is not AOSP's flat 30 s `FAILED_ATTEMPT_TIMEOUT_MS`. Google strips EXIF from the shared copies, so
ordering comes from the album and from the wall clock visible in the shots: dreams at 16:05 and 16:06, the
keyguard at 16:07. Nothing in `main` or `system` logs the deadline — a 3,000-line grep for `lockout`,
`attemptdeadline`, `PasswordTextView` and `keyguardsecurity` returned only adbd's own shell echoes — so the
screen is the primary evidence and a photograph beats a grep. Still unmeasured: the failure count that trips
each window, whether the third step is longer again, and whether any of it survives a reboot.

**The right PIN clears it.** The successful entry ended the sequence cleanly: `deviceLocked=0`,
`strongAuthRequired=0x0`, `isKeyguardShowing=false` — no residual throttle, no delay on the next wake. So the
counter is failure-scoped and self-clearing, which is why the box looks untouched minutes later.

**Real suspend, and a keypress resumes it.** With `screensaver_enabled=0` set mid-test, the idle path reached
the state the dream had been blocking: the panel blanked, both `eth0` and `wlan0` went from the LAN (no ping,
no ARP reply, adb `offline`), and a keypress on the wired keyboard brought the box back —
`mWakefulness=Awake`, `mLastWakeReason=6`, `/sys/power/suspend_stats/success` = **9** (the first time this
counter has been readable in a run, since `/sys/power/state` is denied to shell), uptime continuous across it
(46,514 s, no reboot), `isKeyguardShowing=true` with the PIN barcode up. So `gbos_usb_wake` arms what it
claims, from a genuine `s2idle` entry rather than a dream, which is what the ✅† wake row was always claiming
on weaker evidence.

**And it repeats.** By the end of the session the same counter read **13** — nine at the first resume, then
four more idle cycles of blank-and-suspend — with uptime unbroken at 46,653 s. A clean 20-minute idle timeout
now costs no more than the panel and the CPU, which is the whole point of the setting.

**The lockout deadline survives suspend.** On resuming, the keyguard was still refusing entry and displaying
"try again in 2 mins" — the throttle set before the box slept was still in force after it woke, so the
deadline is persisted, not held in RAM by the bouncer process. Note the reading is ambiguous: the third number
seen (2 min) is more likely the tail of the 5-minute window, since wall-clock time keeps running through
suspend, than a third escalation. Recorded raw rather than fitted to a curve.

**The ambient timeout is not a dream duration.** `ambient_plugged_timeout_min` looks like the knob nobody could
find: a minutes-based timeout for ambient while on mains, stock `-1` (never). Tested on 8th December 2026 with
`screensaver_enabled=1` and `mDreamsEnabledSetting=true`: set it to `1`, sent `KEYCODE_SLEEP`, and **no
`DreamActivity` was created at all** — the event log's last dream ends at 16:06:55, and the screen-off entries
afterwards (16:22:25, 16:25:11, both `power_screen_state [0,2,…]`) have no dream beside them. The panel blanked
and the box suspended (`suspend_stats/success` 13 → 18) within a hundred seconds. So the setting suppresses the
dream rather than bounding a running one at a minute, and it cannot be used to get "art for a while, then
sleep". Reverted to `-1`.

**The configuration this box now runs.** `screensaver_enabled=0`, `screen_off_timeout=600000` (10 min),
`stay_on_while_plugged_in=0`, `ambient_enabled=1`, `ambient_plugged_timeout_min=-1`; read back and confirmed,
with `mDreamsEnabledSetting=false` and `mCurrentDream=null`. There is no `lock_screen_lock_after_timeout` on this
build — `settings get secure` returns `null` — so the interval before the keyguard engages is not adjustable
either way.

### C.2 Wall power, measured at the socket

An in-line plug meter at the socket, the box alone on it (no monitor), **fan included** — every wall figure below
is CPU, display, storage, fan and PSU losses together, which is why the fan's state matters as much as the load's.
Values were read by eye from video frames, one frame = one sample; a single frame is a reading, not a state. OCR
was tried and rejected: tesseract returned `16.32` for a true `15.12`.

Two clips, both 8th December 2026, all times on the **box clock** (UTC):

- **Clip 1**, 21 min 17 s. Its 00:00 is the box's power-on, 19:56:43, the only logged instant near the start, and
  it is good to about **±15 s**: the load steps appear roughly 12 s *earlier* than the matching log lines, and a
  meter that averages can only lag, so the recording most likely began just after the button was pressed. With that
  tolerance, the panel-off landing on the logged `KEYCODE_SLEEP` at 20:08:36 is consistent rather than proof. Every
  delay measured *inside* the clip is unaffected.
- **Clip 2**, 7 min 33 s, 22:41:17 to 22:48:50. Its `creation_time` of 22:48:50 is the **stop**: subtracting the
  duration puts the start at 22:41:17, and at that anchor its three loaded stretches match the three runs — 90 s,
  150 s and 25 s, separated by 41 s and 27 s. At an anchor of 22:48:00 all three miss by 50–65 s.

**Steady states** — ranges where more than one clip has a sample, because idle and six-core both vary more between
clips than any difference the earlier drafts were built on:

| state | wall (W) | samples | where |
|---|---|---|---|
| suspended (`s2idle`) | **2.59** | 1 | clip 1 |
| idle, panel on | **13.5 – 15.4** | 4 | clip 1: 15.12; clip 2: 14.98, 15.39, 13.53 |
| idle, panel off, before suspend | 13.3 – 14.6 | 2 | clip 1: 14.55, 13.32 |
| one core busy | 18.83 | 1 | clip 1 — weak, a single frame |
| three cores busy | 56.41 | 1 | clip 1 |
| six cores busy | 88.5 – 94.5 | 3 | clip 1: 88.48; clip 2: 93.50, 94.48 (taken straight after the eight-core runs, fan still high) |
| eight cores busy, plateau | 87.5 – 90.5 | 8 | clip 2, both runs |
| six cores + 1 GiB sequential write | 95.98 | 1 | clip 1 |

**Transients** — real readings, but not states, and kept out of the headline figures:

| moment | wall (W) | note |
|---|---|---|
| settling after boot, panel on | 30.01 | clip 1, first minute |
| last seconds of the second eight-core run | 100.79 | clip 2, one frame; cause not identified — a power-limit burst would appear at the start of a run, not the end |
| 6 s after the wake keypress (20:16:33, clip 1 offset 19:50) | 2.71 | still at suspend level; the box is back about 10 s after the keypress |

**Package power**, from RAPL rather than the meter: `constraint_0_power_limit_uw` is 65,000,000 with a 7.995 s
window (PL1), and `constraint_1` is 100,000,000 `short_term` (PL2). Integrating `energy_uj` over 20 s gives
**61.5 W at six cores and 65.7 W at eight**. The last two cores therefore add about 4 W at the package — smaller
than the spread between wall samples taken in different fan states, so nothing is claimed about them at the wall.

**What the numbers support.**

- **Suspend is the whole lever.** 15.12 W awake and idle against 2.59 W suspended, an 81–83 % cut across the idle range. At an assumed
  24.5p/kWh over 24 h that is 0.36 kWh (about 8.9p) awake against 0.06 kWh (about 1.5p) asleep.
- **Panel-off saving: no claim.** The two panel-off readings are 14.55 and 13.32 W; the second is within 0.2 W of
  the lowest panel-on idle frame (13.53 W), so the difference cannot be separated from the meter's own noise, and
  earlier drafts that gave 1.2–1.8 W, then 0.6–1.8 W, were reading single frames as if they were states.
- **Suspend delay: 21 to 25 s after the panel blanks**, on the 19:56:43 anchor — and that is a ±15 s figure for the
  reason above, so read it as "somewhere in the first half-minute". The transition itself is tight: the meter read
  13.32 W in one frame and 3.89 W four seconds later (20:08:57 and 20:09:01 by the anchor), reaching 2.73 W by
  20:09:05. The SoC stops within a few seconds; where that falls relative to the keypress carries the anchor's
  tolerance.
- **Disk write: 7.5 W.** 95.98 W against 88.48 W in the same clip. A same-clip delta is the only kind this setup
  supports, because the six-core wall figure itself moves by more than that between clips.
- **Load plateau: about 90 W for six or eight cores**, because PL1 caps the package at 65 W either way. The wall
  cannot separate the last two cores; the package can.

One check on clip 2's anchor, since it is otherwise matched by shape alone: the box's cumulative `energy_uj`
advanced 12.16 kJ between 22:46:05 and 23:16:40, an average **package** power of 6.6 W. That window opens while the
runs are still going — 100.79 W at 22:46:37, then the six-core samples at 22:47:17 and 22:47:37, idle only from
22:47:57 — so roughly half the total is the tail of the runs themselves. What the figure rules out is a *second*,
later loaded session: the remaining ~5 kJ spread over the ~1,700 s to 23:16 would need only about 3 W average, which
is idle. It is package power, not wall.
The run began with a reboot, so `suspend_stats/success` reset before it: it read **4** at the end of this session,
not the 18 that C.1's earlier sequence had reached. Compare within a session, not across the reboot.

### C.3 Controllers, over USB and Bluetooth

Both captures were taken on 8th December 2026 on the running box, with the owner pressing every control while
`getevent -lt` recorded the node. Nothing was inferred from a driver being present.

**USB — a wired Xbox 360 pad.** `045e:028e` ("XBOX 360 For Windows"), claimed by `xpad` at
`usb-0000:00:14.0-6/input0` as `/dev/input/event17`, with `KEY=7cdb000000000000` and `ABS=3003f`. Over two
captures every one of its 11 buttons reported DOWN/UP — `BTN_GAMEPAD` 9 presses, `BTN_NORTH` 10, `BTN_WEST` 5,
`BTN_EAST` 4, `BTN_TL` 14, `BTN_TR` 15, `BTN_START` 1, `BTN_MODE` 1, `BTN_THUMBL` 1, `BTN_THUMBR` 1 and
`BTN_SELECT` 9 — with the sticks sweeping the full ±32767, the triggers the full 0–255 and the d-pad both
directions.

**Bluetooth — a Switch Pro Controller.** Bonded BR/EDR with the ACL up and `EncryptionStatus{keySize=16,
algorithm=1}`. It produced its own `Pro Controller` node plus a `Pro Controller (IMU)` node, and 140 key events
in 50 s from 12 buttons: `BTN_TL2` 8, `BTN_TR2` 8, `BTN_TL` 13, `BTN_TR` 15, `BTN_GAMEPAD` 2, `BTN_MODE` 5,
`BTN_Z` 8, `BTN_START` 4, `BTN_SELECT` 4 and one each of `BTN_WEST`/`BTN_EAST`/`BTN_NORTH`. Its triggers are
**digital** (`BTN_TL2`/`BTN_TR2`), not the analogue axes the 360 pad reports — that is the Switch HID mapping,
not a fault. Android gave it `KEYBOARD|GAMEPAD|JOYSTICK|BATTERY|LIGHT|EXTERNAL` with `Sources` including
`SENSOR`, so motion reaches apps as well.

One thing that looks like a fault and is not: when the Bluetooth controller connected, the wired pad vanished
from `/proc/bus/input/devices` and the Pro Controller took `event17`. Node numbers are allocated per connection,
so reuse is expected — the wired pad was simply unplugged for the Bluetooth test.

Still untested here: whether the Bluetooth link survives a suspend, and whether any application consumes the
input (`A game responding to a controller` stays ☐).

## Changelog

Full reasoning for every version, including the claims withdrawn along the way, is in this
repository's history (`git log -p docs/gbos86-7070-micro-test-record.md`); below is what changed.

- **7.50 — 8th December 2026.** PL1 averaging explained; audio boots tied to `276.R5`; suspend cut given as 81–83 %.
- **7.49 — 8th December 2026.** History put in version order; two date ranges corrected against git.
- **7.48 — 8th December 2026.** History abridged to sixteen lines; the reasoning stays in git.
- **7.47 — 8th December 2026.** §2 matches C.2 on panel-off; 2.71 W in box time.
- **7.45–7.46 — 8th December 2026.** Power consolidated in C.2; clip anchor and energy window corrected; guide 5.4 cut to four figures.
- **7.43–7.44 — 8th December 2026.** Eight-core run read from video: 87.5–90.5 W plateau; the wall cannot compare core counts.
- **7.42 — 8th December 2026.** Game controller ticked over USB and Bluetooth; app-level use left open as its own row.
- **7.40–7.41 — 8th December 2026.** Package power measured from RAPL: 61.5 W at six cores, 65.7 W at eight.
- **7.35–7.39 — 8th December 2026.** Review passes on counts, units, anchors and version drift; no verdict changes.
- **7.34 — 8th December 2026.** CPU corrected to i7-9700, eight cores, PL1 65 W.
- **7.33 — 8th December 2026.** First wall-power readings: 2.59 W suspended against 15.12 W idle.
- **7.32 — 8th December 2026.** Printing ticked: colour A4 job to the LAN printer over IPP.
- **7.31 — 8th December 2026.** Desktop settings applied: screensaver off, ten-minute timeout.
- **7.21–7.30 — 8th December 2026.** Screensaver, lock and lockout measured; throttle 60 s then 5 min; "nothing locks" withdrawn.
- **7.19–7.20 — 8th December 2026.** The 8 December update identified as 286.R2, November's release.
- **7.16–7.18 — 8th December 2026.** Build identity and recovery cadence recorded from the image and Google's own headers.
- **7.10–7.15 — 6th–8th December 2026.** Wake path, boot timing and the 7 December image installed and verified.
- **7.0–7.9 — 5th–6th December 2026.** Split into guide and record; USB sticks, background alerts and Wi-Fi checks.
- **6.x and earlier — to 5th December 2026.** Earlier single-page editions: audio, battery, display and certification work.

Everything earlier, 6.42 back to 1.0, is in the repository's history:
[github.com/barmynon/gbos86-notes/commits/main](https://github.com/barmynon/gbos86-notes/commits/main).

Published at <https://barmynon.github.io/gbos86-notes/gbos86-7070-micro-test-record.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and the build gates live in that repository.
