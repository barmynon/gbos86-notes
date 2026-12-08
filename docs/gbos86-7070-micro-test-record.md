# gbOS86 on a Dell OptiPlex 7070 Micro: the test record

75 checks, one line each, with the measurements behind the awkward ones. The install guide — BIOS, the
desktop quirks and their fixes, `gbos.cfg`, certification, security, recovery — is
[the guide](gbos86-7070-micro-guide.html).

**Document version: 7.47** · 8th December 2026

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
  83 %. RAPL caps the package at 65 W, so six cores cost no less at the wall than eight — the last two are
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

- **Suspend is the whole lever.** 15.12 W awake and idle against 2.59 W suspended, an 83 % cut. At an assumed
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

- **7.47 — 8th December 2026.** §2 now matches C.2 on panel-off; the 2.71 W transient carries box time.


- **7.46 — 8th December 2026.** Three corrections to 7.45, two of them to text I took from review. **The panel-off
  range was wrong**: 13.32 W is below the 13.5 W floor of the idle range, so it cannot be "inside" it — it is within
  0.2 W of the lowest panel-on frame (13.53 W), which supports the same conclusion for a different reason. **The
  energy window includes load**: 22:46:05–23:16:40 opens while the runs are still going (100.79 W at 22:46:37, the
  six-core samples at 22:47:17 and 22:47:37), so roughly half the 12.16 kJ is the tail of the runs and the old
  "nothing drew load after 22:46" was wrong by the page's own times; it now rules out a later session instead.
  **And clip 1's anchor cannot be exact**: its load steps appear ~12 s *before* their log lines, and averaging can
  only lag, so the recording began just after power-on and the anchor is ±15 s — which makes the panel-off match
  consistent rather than proof, and puts the same tolerance on the 21–25 s suspend delay. Guide 5.4 now says 21 to
  25 s (it said 20 to 25), explains the 65 W package against the ~90 W socket as PSU, chipset, RAM, SSD and fan, and
  says six cores are no cheaper than eight rather than the same. The 2.71 W transient carries its frame time.


- **7.45 — 8th December 2026.** Power consolidated, no new measurements. **C.2 is now the only place power
  figures live**: steady states as ranges across both clips, transients in their own table, package power kept
  separate from wall. Guide 5.4 keeps four rounded figures and a link. **Panel-off saving withdrawn** — 14.55 and
  13.32 W sit inside the 13.5–15.4 W idle spread, so the 1.2–1.8 W claim in 7.33 and the 0.6–1.8 W claim in 7.39
  were single frames read as states. **Clip 1 anchored to the box log (19:56:43)** instead of by shape: its load
  steps appear about 12 s early, which is the meter's averaging window, and the panel-off lands exactly on the
  logged `KEYCODE_SLEEP` at 20:08:36. **Suspend delay restated as 21–25 s**, from the 13.32 W frame at 20:08:57 and
  the 3.89 W frame at 20:09:01. Three labels corrected: 2.71 W is 6 s after the keypress and still at suspend
  level; 100.79 W is one frame in the last seconds of run B, recorded as unexplained rather than as a ramp; and the
  6.6 W average is **package** power over 22:46:05–23:16:40, not wall. Supersedes the power figures in 7.33, 7.39,
  7.40, 7.41 and 7.43, which are marked rather than rewritten.


- **7.44 — 8th December 2026.** Wording, and one false statement removed. 7.43 credited the 100.79 W as something
  "I was told about", which reads as though the meter call-out were the uncertainty — it was not. The reading was
  true when it was made; the error was mine in publishing a live peak as a steady-state figure, and the frames
  confirm the plateau it was called against. 7.41 is likewise corrected in place: it said no recording of that run
  existed, when the run was filmed start to finish and 7.43 reads that clip. No numbers change; the record still
  says 87.5–90.5 W at eight cores and 45 of 75.


- **7.43 — 8th December 2026.** The power-meter video, read and correlated. Two corrections to 7.40, both mine. *(power figures superseded by 7.45)*
  **The eight-core wall figure is 87.5–90.5 W, not "about 100 W"** — the plateau is the same as six cores, and the
  100.79 W read off the meter during the run is a true reading of the second run's last seconds — a ramp, not a
  plateau. The owner's first call-out, "peaking at 88", was the plateau exactly. **And the wall cannot compare core counts at all**: the six-core sample read 93.5–94.5 W, *higher* than
  eight cores, because it ran with the fan still at high duty from five minutes of preceding load and the fan is on
  the same meter. So the "last two cores cost 4 W of silicon and 12 W at the wall" sentence is wrong twice over; the
  wall shows nothing for the last two cores, and what does move it is the fan. The package numbers stand unchanged
  (61.5 W at six, 65.7 W at eight, PL1 65 W) and are now the only comparison of core counts this record makes.
  Method: the clip carries `creation_time 22:48:50`, which is its stop — 22:48:50 − 7:33 is 22:41:17 — and at that
  anchor its three loaded stretches land on my three runs (90 s, 150 s, 25 s; gaps 41 s and 27 s), where an anchor of
  22:48:00 puts all three 50–65 s out. The box's cumulative `energy_uj` confirms it independently: 12.16 kJ over the
  1,835 s to 23:16 is 6.6 W average, so nothing drew load after 22:46.


- **7.42 — 8th December 2026.** **Third tick of the day and one new row: 44 of 74 becomes 45 of 75 (60 %).** The
  game controller row was one ☐ doing two jobs, so it is split. Detection and event delivery are now proved both
  ways and ticked with a dagger: a wired Xbox 360 pad through `xpad` (11 buttons, 8 axes, all exercised) and a
  Switch Pro Controller over BR/EDR (bonded, encrypted, 140 key events from 12 buttons in 50 s, sticks, d-pad and
  an IMU node). The new ☐ is the part neither proves — *a game responding to a controller*. New section C.3 holds
  the captures, including the two things that look like faults and are not: the Pro Controller's triggers arrive
  as digital buttons rather than analogue axes, and the event node number was reused when the wired pad was
  unplugged. The checklist is now 75 rows — the guide, the edition and the index all say 75, and the dagger count
  moves to thirty-two. Corrects an earlier guess too: I had suggested Bluetooth input was the doubtful half,
  reasoning from A2DP misbehaving and Bluetooth not waking the box. It is not — BT HID input bonds and delivers,
  and the untested parts are surviving suspend and app-level use.


- **7.41 — 8th December 2026.** Provenance fix, no number changed. 7.40 published the eight-core wall figure *(power figures superseded by 7.45)*
  (~100 W) as though it sat beside the frame-read 88.48 W, when it was a meter reading called out live while the run
  was being filmed. It is now labelled that way in the row, in C.2 and in guide 5.4. The package measurements are
  unaffected: 61.5 W and 65.7 W come from `energy_uj` sampled over time, not from the meter.
  *Corrected in 7.43: this entry originally said no recording of that run existed. That was wrong — the run was
  filmed throughout, and 7.43 reads that clip, which is what corrected the ~100 W figure to 87.5–90.5 W.*

- **7.40 — 8th December 2026.** The all-core figure, and the reason there is no all-core cliff. Eight spinners on *(power figures superseded by 7.45)*
  this i7-9700 run for 150 s: `/proc/stat` shows every one of the eight CPUs at 75.6 % over a window that was 30 s
  idle and 90 s loaded, i.e. 100 % each while loaded — the load average's 6.31 was the one-minute average catching
  up, not a count of busy threads. At the wall the owner read **about 100 W**, against 88.48 W at six. The package
  tells the real story: `/sys/class/powercap/intel-rapl:0/energy_uj` is world-readable here and
  `constraint_0_power_limit_uw` is exactly 65,000,000, so sampling energy over 20 s gives **61.5 W at six cores and
  65.7 W at eight** — PL1 reached at six, the last two cores worth 4.2 W of silicon and the rest of the 12 W wall
  delta being fan and VRM. Two consequences for the page: the "eight cores never tested" caveat is gone from C.2
  and guide 5.4, and package power can now be measured without a plug meter, which makes the next run cheaper.
  Guide 5.4 also drops the stale "forty seconds" for the `s2idle` drop in favour of the ~25 s measured. Tally
  unchanged: 44 of 74.


- **7.39 — 8th December 2026.** Three text corrections and a build gate that makes the fourth unnecessary. C.2 *(power figures superseded by 7.45)*
  gave the panel-off saving as 1.2–1.8 W where its own readings run 15.12 → 14.55 → 13.32 W, so it is **0.6–1.8 W**;
  and it placed the `s2idle` drop "some 40 s" after the keypress when the stamps it cites (panel off 11:53, drop
  ~12:16) make it about **25 s**. C.1 now quotes the keypress to the sub-second, **14:24:57.7**, because the 30.4 s
  interval is measured from there and 14:24:57 alone reads as 31 s. The background-user alerts row claimed two
  posts from user 0 when the table behind it has **three** — one alone, then a pair eight seconds apart — against
  two from user 10. And the tally is no longer a number anyone has to count by eye: `tools/tally-gate.py` counts
  the graded rows and fails the build when the headline's pass count, per-status counts, total, percentage or
  dagger count disagree with them, with a second check comparing the guide's Broken / Partial / N/A / Not-tested
  counts against the record's rows. It was tested against four deliberate breakages — a wrong pass count, a
  flipped row, a wrong dagger sentence, a guide count that disagrees — and fired on all four, because a gate that
  has never fired is decoration. The tally it now enforces is **44 of 74**: a summarising fetch tool reported 43,
  and the rows say 44.


- **7.38 — 8th December 2026.** The last two clarity items from review, plus one artefact. The guide's untested list
  now says the 64 GB question is about gbOS86 rather than the chassis — 2 × 32 GB has already run on this box under
  CachyOS and Windows 11 — and §4.1 counts the mirror correctly: 271.R1 is **two** releases behind, with 276.R5 in
  between, not one. In C.1 the unlock interval is given as **30.4 s** (`14:24:57.7` → `14:25:28.1`) instead of
  "thirty seconds", which read as 31 s against the printed seconds; and the photographed "53 seconds" is explained
  as a 60-second window caught mid-countdown, since the display counts time remaining. A stray dagger that had
  been left at the head of that paragraph is gone.


- **7.37 — 8th December 2026.** Second review pass, all small. The Not-tested line said 11 and listed 10, because
  32 GB and 64 GB are two rows in the checklist and one phrase in the prose — it now says so. The boot gap was
  quoted as 1.7 s where the stages (5.0 + 4.8 + 4.2 + 3.5 = 17.5 s) leave **2.4 s** to the 19.9 s total; the
  sentence now says where that time sits rather than approximating it. The stick is 28.9 **GiB** in the prose to
  match the table. The gbos-x86 link no longer implies it points at the BUILD file. Section 1 gains a line saying
  that C.1 and C.2 were C.4 and C.5 before 7.36 — the only surviving mentions of the old numbers are in changelog
  entries, which are left as written. Guide 7.37 adds which way each remote-access listener defaults: wireless
  debugging off until you pair, droidVNC-NG up from first boot without asking.


- **7.36 — 8th December 2026.** Review pass on the published pages, no new measurements and no verdict changes —
  still 44 of 74. **Arithmetic**: the boot breakdown claimed Android took 5.5 s where `19,859 − 16,365` is 3.5 s,
  and the stage times were said to add up to the 19.9 s total when they add to about 14.0 s with ~1.7 s
  unattributed between `servicemanager` and `boot_progress_start`; the stick write is 3.7 MiB/s (6.7 GB in
  29 minutes), not ~3. **Structure**: Appendix C had started at C.4 with no C.1–C.3 before it, so the two
  sections are now C.1 and C.2 — entries older than this one refer to the same sections as C.4 and C.5.
  **Counts**: thirty-one rows carry a dagger, not twenty-nine. **Rows**: the USB row claimed one ✅ over an
  untested FAT32; that part now sits outside the verdict instead of inside it. **Units**: 14.3 GiB, not 14.3 GB,
  for the same stick. **Kernel**: `BOOTX64.EFI` is dated 25th November and the kernel inside it reports build #64
  of 23rd November, so the two dates describe different artefacts rather than contradicting each other.
  **Suspend counter**: noted that the reboot before the power run reset `suspend_stats`, so its 4 and C.1's 18
  are not comparable. Guide 7.36 carries the matching half: the 7th-December build is named with its ID where
  it is used rather than by date alone, the edition it points at is 6.55 not 6.44, §5.3's stale "20 min" is
  10 min, the wake path says wired keyboard, printing and wall power leave Not tested (13 → 11), the Appendix C
  anchor is unbroken, and the safety list gains how to revoke the KernelSU grant, why to back up `/data` before
  a clean install or downgrade, and how to put Secure Boot back on.
- **7.35 — 8th December 2026.** Ordering fix, no measurement or tally touched. The 7.34 entry was appended to the end
  of the 7.33 text instead of the top of the list, so the changelog read 7.33, 7.34, 7.32; the re-slice meant to
  correct that duplicated the 7.33 block, which is why this version exists. Newest-first order is restored and the
  7.33 entry appears once. Still 44 of 74.
- **7.34 — 8th December 2026.** Correction to 7.33, caught by the owner: the CPU is an **i7-9700** — 8 cores,
  PL1 65 W — not the i5-9500T written into C.5 from nowhere; Appendix A has had it right since the first edition.
  Two consequences, both fixed: the 88.48 W figure is **six of the eight cores**, not all of them, and the
  flattening under load is the RAPL limit (PL1 65 W) doing its job, which is a better explanation than the one it
  replaced. An eight-spinner run would settle the all-core number and is still untested.
- **7.33 — 8th December 2026.** **Wall power measured: second tick of the day, 43 of 74 becomes 44 of 74 (59%).** *(power figures superseded by 7.45)*
  A borrowed in-line meter and 21 minutes of video, correlated against the box's own load ladder and suspend
  log: 2.59 W suspended, 15.12 W idle awake, 56.41 W at three cores, 88.48 W at six, 95.98 W adding a 1 GiB
  write. Two things fell out of it that were not known — losing the 4K output saves only 1.2–1.8 W and the real
  drop waits ~40 s for `s2idle` to engage, so "screen off" and "asleep" are separate steps; and the core clock
  *falls* under load (4159 → 3532 MHz), so the i7-9700 is sitting on its RAPL limit (PL1 65 W) rather than a
  thermal one. The one-core figure (18.83 W, only 3.7 W over idle) is recorded as weak rather than explained.
  Guide 7.33 gains section 5.4 with the practical numbers; C.5 carries the method, including that tesseract
  misread the LCD and every figure came from reading frames by eye.
- **7.32 — 8th December 2026.** **First new tick since the checklist was fixed: printing moves ☐ → ✅†, 42 of 74
  becomes 43 of 74 (58%).** The LAN's Canon TR4600 was already advertising IPP over Bonjour at
  `_ipp._tcp`/`_ipps._tcp` — the earlier note that "this LAN advertises no printer" was simply wrong, or was
  written before the printer was on. `com.android.desktop.printservice` bound to it, and a one-page colour A4
  test job (`test_page.pdf`, 47,544 bytes, 600 × 600, `color_mode=2`, `duplex_mode=1`) went `state=3` started →
  `state=5` completed with the owner confirming the sheet came out in colour. `com.android.bips` sits beside it
  and was not the service used. Untested count drops ☐ 13 → 12; guide 7.32 adds printing to the short version's
  Works list and the 6.53 edition carries the same row.
- **7.31 — 8th December 2026.** Desktop settings applied to the box and documented: `screensaver_enabled=0`,
  `screen_off_timeout=600000`, `stay_on_while_plugged_in=0`, `ambient_enabled=1`,
  `ambient_plugged_timeout_min=-1`, all read back. The hunt for a dream duration found one candidate and killed
  it: `ambient_plugged_timeout_min=1` with the screensaver enabled produces **no `DreamActivity` at all** — no
  dream task anywhere in the event log, just screen-off and `suspend_stats` 13 → 18 — so it suppresses the
  screensaver instead of bounding it, and cannot deliver "art for a while, then sleep". Also established that
  `lock_screen_lock_after_timeout` does not exist here (`null`), so the keyguard delay is not configurable.
  Guide 7.31 carries the settings table and the reasoning. Tally unchanged at 42 of 74: the ⚠ screensaver row
  still stands, because the only way to make the panel dark is still to give up the screensaver.
- **7.30 — 8th December 2026.** Version alignment, no measurements changed and no tally movement. The guide and
  this record now carry the same version number — they had drifted to 7.27 and 7.28 because each was bumped per
  edit, and 7.29 is skipped rather than used. From here a change to either document bumps both to the same
  number; the single-page 6.x edition keeps its own scheme.
- **7.28 — 8th December 2026.** The owner's six photographs read and transcribed. The bouncer's exact words are
  now in C.4 — "Try again in 53 seconds", then "Try again in 5 minutes", both above "Too many attempts with
  incorrect PIN" and "Learn more at g.co/android/unlock", keypad greyed out — and the shots also pin down what
  the screensaver is: curated Google Arts & Culture artwork with a clock and an artist credit, at 16:05 and
  16:06, with the keyguard at 16:07. Google strips EXIF from shared copies, so the ordering comes from the album
  and the wall clock in frame; the "2 minutes" reading stays ambiguous rather than being fitted to a curve.
  Guide 7.27 gains the artwork description and the negative search for any dream-duration knob (no Settings
  activity, no settings key, no DeviceConfig flag, settings activity refuses to start).
- **7.27 — 8th December 2026.** The loop closes. The correct PIN cleared everything — `deviceLocked=0`,
  `strongAuthRequired=0x0`, `isKeyguardShowing=false`, no residual throttle — so the counter is
  failure-scoped and self-clearing. And the suspend cycle repeats rather than firing once:
  `suspend_stats/success` went 9 → **13** across four further idle cycles with uptime unbroken at 46,653 s.
  C.4 now documents the whole chain end to end, measured: idle → blank → `s2idle` → keypress → keyguard → bad
  PINs throttled 60 s then 5 min → right PIN clears it. Tally unchanged; the ⚠ screensaver row keeps its
  partial status with the cause named.
- **7.26 — 8th December 2026.** The suspend path, finally measured rather than blocked. With the screensaver
  off, the panel blanked, both interfaces left the LAN, and a keypress resumed the box from a real `s2idle`:
  `mLastWakeReason=6`, `suspend_stats/success` = 9, uptime continuous, keyguard up. That retires the ✅† wake
  row's weaker evidence (a dream wake, not a suspend) and rewrites the ⚠ screensaver row: refusing to blank is
  what the photo dream does — it holds both suspend blockers — not a missing capability, since the same box
  blanks and suspends fine with `screensaver_enabled=0`. Also recorded: the lockout deadline survives suspend
  (the keyguard still said "try again in 2 mins" after the resume), and that reading is ambiguous — probably
  the tail of the 5-minute window rather than a third escalation, so it is logged raw. Tally unchanged at 42 of
  74: the ⚠ stays partial, it just now says why.
- **7.25 — 8th December 2026.** Two corrections, both from the box mid-test. The throttle **escalates**: 60 s
  for the first window, then **5 minutes** — not a flat penalty, and not AOSP's 30 s. And the network claim in
  7.21 was wrong as stated: while dreaming the box is `mWakefulness=Dreaming` holding *both* suspend blockers,
  the keyguard is merely occluded (`isKeyguardShowing=true` with `mKeyguardOccluded=true`, the photo frame on
  top of a live lock screen), Wi-Fi dozes — but **Ethernet stays reachable throughout**, a shell answered while
  dreaming and both interfaces held leases. So "the box leaves the network" was a Wi-Fi-only observation
  generalised too far. Guide 7.23 / C.4 corrected.
- **7.24 — 8th December 2026.** The first lockout window is **60 s**, measured on the screen by the owner —
  not the 30 s AOSP's `FAILED_ATTEMPT_TIMEOUT_MS` implies, which is what this document was quoting as an
  expectation. C.4 corrected to the observation, with the negative evidence recorded too: `main` and `system`
  log nothing for `lockout`, `attemptdeadline`, `PasswordTextView` or `keyguardsecurity`, so on this build the
  lock screen is the only source and a photo beats a grep. Also notes the adb wrinkle that cost a few minutes
  mid-test: the mDNS instance name mutates to `… (30)`, `… (45)` with duplicate advertisements once several
  transports pile up, so address the box by its `IP:port` from avahi rather than the instance name.
- **7.23 — 8th December 2026.** The lock's enforcement half, from the owner at the box: repeated wrong PINs
  were each rejected and enough of them produced a **one-minute** throttle before the next attempt was taken.
  Recorded in C.4 as a † observation, with what it does *not* establish — the failure count, whether the delay
  grows past a minute, and whether it survives a reboot. Also nails the credential down from the service
  itself: `dumpsys lock_settings` shows user 10 at `CredentialType: PIN`, `LSKF last changed 2026-12-08
  11:27:44`, which is what proves the PIN predates the 13:53 test. No tally movement — the lock never had a
  row to tick.
- **7.22 — 8th December 2026.** Withdraws the screen-lock conclusion in 7.21. A PIN *is* set:
  `locksettings verify --old ""` answers "User has a lock credential, but old credential was not provided",
  and the unlock at 14:25:28 was the owner typing it thirty seconds after the keypress — not a keyguard
  dismissing itself. The earlier reading rested on the absence of any `keyguard_bouncer_*` event in the log,
  which proves nothing. C.4 corrected, and one further mistake in it fixed: the box was already dreaming when
  `KEYCODE_SLEEP` was sent at 13:53 — `wm_set_keyguard_occluded` at 13:35:00 and `dreaming_minutes=49` put the
  dream start at 13:35 on its own idle timeout, so the keyevent was a no-op and the harness's "before" greps
  were reading the wrong lines. The duration is ~50 minutes, not 31. No tally movement.
- **7.21 — 8th December 2026.** First hands-off test of the screensaver and the lock screen on the box, after
  wireless adb was paired: new **C.4**, and the ⚠ row in section 2 re-measured. Findings: the dream is
  `com.google.assistant.hubui/…CuratedPhotoDreamService` ("Art gallery"), `screensaver_components=null`
  resolves to that default rather than to nothing; it ran 31 minutes with the panel lit and exited on a
  keypress, not by itself; throughout that window the box answered nothing on the network while
  `adb devices` still listed it as `device`; it woke on Ethernet instead of the Wi-Fi it slept on; and the
  keyguard appears and dismisses in the same second with no credential bouncer. `dumpsys dream` is the wrong
  service name — it is `dreams`. No tally movement: the ⚠ stays a ⚠, now with a measured cause.
- **7.20 — 8th December 2026.** Corrects 7.19, which took its fix list from press summaries of Google's
  November thread instead of the thread itself. Read directly (the page is JS-rendered, so it takes a browser,
  not curl), Google tags most items to specific models `[1]`–`[5]`: the Bluetooth lip-sync fix, the DRM-video
  black screen, the USB-C/MST display-driver crash and the HDR dimming are HP and Dell XPS only, so they were
  never this box's. The memory line is also narrower than the coverage said — "improved memory usage for
  on-device AI, improving multitasking stability on 16GB devices" for Acer/ASUS/Lenovo — and the "3–6 GB
  freed" figure is Android Authority / Android Central's, not Google's. The "~60 CVEs" count is likewise
  gbookhub's. Guide 7.18 now separates untagged from tagged items, drops the CVE count, and adds the two
  entries that do concern this port: stability fixes on Google's 6.18 kernel (not this port's own build) and
  the Linux Terminal (BETA) batch. No tally movement.
- **7.19 — 8th December 2026.** Names what the 8th December update actually installed. The box was on `276.R5`
  (the ~35 MB October patch) and the Update took it to `286.R2`, Google's **November 2026** release — the
  December one is `301.R2` and is still unbuilt. Guide 7.17 lists the November items from Google's own thread
  (lock-screen keystrokes after wake, the Files copy pop-up, `Wallpaper & Style`, Tips → Help Center, keyboard
  naming, Zoom with background blur, Bluetooth audio lip-sync, external-monitor black screen, reboot loop) and
  says which of them cannot travel to this chassis: the model-specific lines, and the 3–6 GB AICore/NPU memory
  claim, since an OptiPlex 7070 has neither. No tally movement.
- **7.18 — 8th December 2026.** The recovery dates in 7.17 are now taken from Google rather than from a mirror:
  the `Last-Modified` header on each zip gives 5th Oct 2026 14:37:45, 6th Nov 16:50:33 and 3rd Dec 17:47:48
  GMT (7.73, 7.73, 7.80 GB) — 32 days apart, then 27, which confirms the monthly cadence the mirrors showed and
  dates it to the minute. Guide 7.16 carries the table with times and sizes. No tally movement.
- **7.17 — 8th December 2026.** Records the cadence the release question needed: the three `lapis` recovery
  images published so far appeared 5th October, 6th November and 3rd December 2026 (dates read from cros.tech
  listings, the two older ones through archive.org snapshots, since that site is unreachable from this host).
  Monthly, each trailing its own update by about a cycle — on 3rd December the December OTA began rolling out
  and the recovery published that day was the November build. So `301.R2` is expected to become buildable
  around the January slot, which guide 7.15 now says in a table rather than leaving open. No tally movement.
- **7.16 — 8th December 2026.** Adds the build's actual identity, read out of the image rather than inferred:
  `/system/build.prop` inside `super.img`, dumped with `dump.erofs`, gives `ro.build.id=CL3B.260622.286.R2`,
  incremental `16833189`, `ro.build.version.security_patch=2026-11-01`, built 4th November 2026, with the
  vendor half on `ASUS/lapis/lapis:17/CL3B.260622.286.R2/16833189`. That makes the box one Google release
  behind: the December update `17.CL3B.260622.301.R2` has been rolling out since 3rd December 2026. It cannot
  reach this box — no OTA client — and cannot be rebuilt into gbOS86 either, because the public `lapis`
  recovery image is still 286.R2 (the ASUS Googlebook 14 listing was re-checked; the second mirror is a
  release behind at 271.R1). So the ceiling is the recovery image, not the installer, and moving up is a
  rebuild once Google publishes 301.R2. Appendix C carries the identity and the lag. No tally movement.
- **7.15 — 8th December 2026.** Withdraws a sentence added an hour earlier and corrects two numbers. The
  photograph in 7.14 was misread: the box was on **16693588**, not 16693580, and the stick carries
  **16833189**, not 16633189 — re-read from a crop of the same file, and consistent with `lapis/BUILD`. With
  the ids read correctly that update was an ordinary move upward, so the claim that the downgrade gate "reads
  the sequence, not the build id" rested on a misreading and is gone; the guide now says only what the screen
  shows, that both sides print `seq=0` on this port.
- **7.14 — 8th December 2026.** No tally movement. Guide 7.12 gains the photograph of the installer mid-update
  in 4.1 — the only place the two build numbers are shown side by side (`Installed: 16693580`, `stick:
  16633189`) — and its copy list is corrected to what that screen prints: the previous boot logs first, then
  `super.img`, `super.layout` and ten component directories, `thermal/` and `display/` among them. Edition
  6.50 carries the same picture.
- **7.13 — 8th December 2026.** No tally movement. Guide 7.11 gains the section it was missing: **4.1,
  upgrading a box that already runs gbOS86** — the stick-only route (no `update_engine` config, no Omaha
  URL), what mode 1 copies and what it leaves alone, the 1172 s this box took on 8th December, the three
  strings that read as refusals but are not, and the three reads that show the new `gbos/` tree landed. The
  `Updating works` row now links it. Nothing on this page changed except that link and the guide version it
  points at.
- **7.12 — 8th December 2026.** No verdict moves; this entry records a build and the checks that need no
  hands. The 7th-December image went onto the 28.9 GB stick — 29 minutes at ~3 MiB/s on a USB 2.0 hub link —
  read back byte-identical, and installed as an **Update** on this box in 1172 s with every file `ok` and no
  `verify failed`. What is new in it: `audio/lidless_audio.sh` and its `gbos_lidless_audio` service,
  `wake_on_suspend.sh` and `gbos_usb_wake`, `fake_battery.sh` and `gbos_fake_battery`, plus the
  `LIDLESS_AUDIO`, `USB_WAKE*` and `FAKE_BATTERY*` keys that gate them. Appendix C lists nine host-side
  checks — image hash, FAT, capacity, source-versus-image parity, `sh -n` over 30 scripts, the three
  `hook.sh` gates, lid detection, the fake pack, the wake arming — and all nine pass. The kernel still has no
  `CONFIG_INPUT_GBOS_VIRTUAL_LID` (zero occurrences in the extracted config), so the userspace restart is
  what runs here. The `Updating works` row gains the second instance; the module-survival row stays ☐ with
  its file-level half now proved. Tally unchanged: ✅ 42 · ⚠ 5 · ❌ 10 · N/A 4 · ☐ 13 — 42 of 74 pass.
  Guide 7.10 carries the same build facts.
- **7.11 — 6th December 2026.** `Where the ~30 s boot stall comes from` ☐ → ✅, with a dagger: there is no stall
  in the image. Two boots (a cold power-on and an `adb reboot`) were traced through stage0, hwdetect, `hook.sh`
  and Android, and reached `boot_progress_enable_screen` at 19.9 s with every checkpoint within 0.2 s of the
  other. The 5.0 s at the front is stage0's deliberate wait for a GBOS volume, 4.8 s is hwdetect binding a
  425-module tree with three coldplug passes, 4.2 s is `hook.sh`, 5.5 s is Android; the rest of a ~30 s power-on
  is firmware POST, which nothing in the image can measure or shorten. The dagger count moves 28 → 29. Tally:
  ✅ 42 · ⚠ 5 · ❌ 10 · N/A 4 · ☐ 13 — 42 of 74 pass. Guide 7.9 drops the item from Not tested.
- **7.10 — 6th December 2026.** `The rest of the wake` ☐ → ✅, with a dagger: an 81 s suspend woken by a
  keypress came back with Wi-Fi re-associated on its own in ~7 s — twice, settling on the 5 GHz BSSID at
  5500 MHz after one failed DNS probe — the display at 3840 × 2160 mode 43, Bluetooth on with both bonds
  intact (nothing connected at either end, so the stack rather than a live link), Ethernet at 1000 Mb/s and
  no reboot, while adbd did not survive: the wireless-debugging port moved 41631 → 34105 and the stale
  transport still listed as `device` while hanging. The dagger count moves 27 → 28. Tally: ✅ 41 · ⚠ 5 ·
  ❌ 10 · N/A 4 · ☐ 14 — 41 of 74 pass. Guide 7.8 drops the wake path from its Not tested list.
- **7.9 — 6th December 2026.** `Play Protect shows certified` keeps its ☐ but now records the retest's outcome:
  the GSF ID cannot be read on this image. GMS 26.48.31 refuses third-party access
  (`GservicesPersistence: Package … is not approved to access the device ID`, measured on two independent
  apps), Store About prints only "Device is not certified", `gservices.db` is root-only with no `su`, and
  `android_id` is scoped per app signing key — three reads returned three values — so the earlier
  registration was meaningless and a KernelSU grant is the only route left. Guide 7.7 replaces the
  now-broken "get the GSF ID without root" procedure with that finding. No tally movement.
- **7.8 — 6th December 2026.** `USB sticks` ⚠ → ✅, keeping its dagger and every earlier measurement. A 28.9 GB
  Toshiba stick written as a single exFAT partition took the 6.25 GiB gbOS86 image; vold mounted it
  (`fsck.exfat` `Check OK`) and Files copied the file to internal storage at ~27 MB/s, where its sha256 read
  back identical to the source's — a >4 GiB file read end to end, which FAT32 cannot even hold. FAT32 itself
  is still untested for want of a FAT32 stick and HFS+ still does not mount, both stated in the row. Tally:
  ✅ 40 · ⚠ 5 · ❌ 10 · N/A 4 · ☐ 15 — 40 of 74 pass. Guide 7.6 moves the same item out of its Partial list.
- **7.7 — 5th December 2026.** Corrects the inference in 7.2. 7.2 generalised from the two 5th December boots
  that "the restart happens on audible and mute boots alike"; the 2nd December capture says otherwise — 26
  minutes in, that boot still ran its first `audioserver`, and it is also the one mute boot. So restart and
  audibility did not vary independently across the four boots measured, and "no discriminator" overstated the
  evidence. The ⚠ row stands, now stating the correlation and refusing the cause; guide 5.1 carries the same
  correction. No tally movement.
- **7.6 — 5th December 2026.** The Wi-Fi row stops presenting one channel as the state: 5260 MHz on 1st
  December, 5520 MHz on 5th, 1733 Mb/s both times. No tally movement.
- **7.5 — 5th December 2026.** Adds the pull half to the USB evidence: the SanDisk went out while mounted,
  the framework removed the volume with nothing stale in `/proc/mounts`, and on re-insertion `fsck.exfat` read
  `Check OK` with the test folder intact. No tally movement.
- **7.4 — 5th December 2026.** `USB sticks` ☐ → ⚠, and it gains a dagger: exFAT is proved end to end (mount,
  read, write, clean unmount, folder intact after remount) while FAT32 is untested for want of a FAT32 stick,
  and the second stick here is HFS+, which Android does not mount at all. Tally: ✅ 39 · ⚠ 6 · ❌ 10 · N/A 4 ·
  ☐ 15.
- **7.3 — 5th December 2026.** `Alerts from the background user` ⚠ → ✅, and it gains a dagger: two
  notifications posted into user 0 eight seconds apart produced no sound, while posts from user 10 on the
  same channel, volume and ringer state chirped immediately before and after. The row now rests on ears as
  well as counters. Tally: ✅ 39 · ⚠ 5 · ❌ 10 · N/A 4 · ☐ 16 — 39 of 74 pass.
- **7.2 — 5th December 2026.** Withdraws one claim made in 7.1, which is why it carries its own entry. 7.1 said
  a 9.7-hour boot on 5th December had kept its first `audioserver` and played, and therefore retired the
  crash-and-restart reading. The log shows that boot logged one `onAudioServerDied` and started its surviving
  instance 40 s in, and a fresh reboot the same day logged three deaths and played audibly on the internal
  speaker. So the restart happens on audible and mute boots alike; four boots now, three audible, one mute, no
  discriminator. The ⚠ stands on the 2nd December silence alone. No tally movement.
- **7.1 — 5th December 2026.** Two verdicts move, from tests run at the box: `Output switching` ❌ → ⚠ (a
  3.5 mm plug moves media between `WIRED_HEADPHONES` and `BUILTIN_SPEAKER` both ways with the stream never
  stopping; only the Bluetooth sink fails to take it), and `Wired analog audio at boot` keeps ⚠ but loses its
  causal claim — a boot 9.7 h old, whose first `audioserver` never restarted, played analog audio, so the
  crash-and-restart story from 6.43 was a coincidence in one boot. Tally: ✅ 38 · ⚠ 6 · ❌ 10 · N/A 4 · ☐ 16.
- **7.0 — 5th December 2026.** Split into two pages: this record and [the guide](gbos86-7070-micro-guide.html).
  The single-page 6.44 edition stays online unchanged. Rows are one line each with the long evidence moved into
  details blocks and Appendix B; the WireGuard history moved to B.4; the `†` accounting shrank to one sentence.
  Four rows stopped blaming the image for the hardware — AV1, ADB over USB, Chrome Remote Desktop and the SD
  reader are now N/A — so the tally reads ✅ 38 · ⚠ 5 · ❌ 11 · N/A 4 · ☐ 16, still 74 rows. The certification
  row drops from ❌ to ☐ because the registered value was the SSAID, not the GSF ID, so it proved nothing; the
  `coretemp` half of the module-survival row went with it. Display rows say BenQ rather than "built-in".
- **6.44 — 5th December 2026.** `Second monitor` ✅ → ⚠ on the attach/detach hang; three rows gained the dagger
  they needed (25); `ethtool` re-read shows both ends at 1000baseT/Full; the DRM prefix corrected to `card1`;
  the summary made exhaustive; the changelog folded into a table; a tally gate added to the build.
- **6.43 — 4th December 2026.** Analog audio ⚠: a 4th December cold boot came up audible because init restarted
  a crashed `audioserver`, which is the difference between the two boots.

Everything earlier, 6.42 back to 1.0, is in the repository's history:
[github.com/barmynon/gbos86-notes/commits/main](https://github.com/barmynon/gbos86-notes/commits/main).

Published at <https://barmynon.github.io/gbos86-notes/gbos86-7070-micro-test-record.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and the build gates live in that repository.
