# Getting gbOS86 working on a Dell OptiPlex 7070 Micro (1L)

Install, the fixes that needed code, and the full test record

**Document version: 6.58** · 8th December 2026

![OptiPlex 7070 Micro, front three-quarter and rear views on a light background: the front carries the power button, audio jacks, one USB-C and one USB-A port; the rear shows the optional port bay above the Ethernet port, four USB-A ports, and two DisplayPort outputs.](assets/7070-front-rear.jpg "I had 64 GB DDR4 running in this machine previously (as 2 × 32 GB) and it worked perfectly with CachyOS and Windows 11.")

## The machine, as the firmware and the OS report it

| Item | Value |
|---|---|
| System | Dell OptiPlex 7070 Micro (MFF, 1 litre) — `sys_vendor=Dell Inc.`, `product_name=OptiPlex 7070`, `product_family=OptiPlex`, chassis type 3 (desktop) |
| Board | Dell `0Y3R3K`, the 7070 MFF board |
| BIOS | Dell **1.35.0**, built 4 September 2025 (`bios_date` reads `09/04/2025`, month first; Dell published it on 15 October 2025) |
| CPU | Intel Core i7-9700, 8 cores and 8 threads, 3.0 GHz |
| Memory | **16 GB** fitted as 2 × 8 GB in two DDR4 SODIMM slots (`MemTotal` 16,071,076 KiB). Dell's table rates this chassis at 32 GB (2 × 16, 16 GB per slot), but **64 GB (2 × 32) works**: this unit ran 2 × 32 GB, stable under both CachyOS and Windows 11, and it has since been removed; a 7070 Micro field report on BIOS 1.35.0 reads 65,536 MB with 32,768 MB per slot, dual channel, at 2666 MHz |
| Storage | SanDisk SD9TB8W 256 GB SATA SSD — `sda`, 500,118,192 sectors |
| M.2 slot | One full-size **2280** slot — PCIe 3.0 ×4 NVMe or SATA AHCI, up to 2 TB. From Dell's storage table, not a read-out: the kernel sees one SATA disk on `ata1` at 6.0 Gbps (`SanDisk SD9TB8W-256G-1006`) and cannot tell whether it sits in this slot or the 2.5-inch bay |
| Graphics | Intel UHD Graphics 630, `8086:3e98`, driver `i915` |
| Ethernet | Intel I219-LM, `8086:15bb`, driver `e1000e` |
| Audio | Intel HDA `8086:a348` with the Realtek ALC3234 codec, driver `snd_hda_intel` |
| Display | BenQ EW3270U, 3840×2160 at 60 Hz on DP-2; there is no built-in panel |
| Power | PL1 65 W / PL2 100 W, read from RAPL (Running Average Power Limit) — `constraint_0_power_limit_uw` and `constraint_1_power_limit_uw`. The power brick's own rating is not read from anything and is not stated here |
| Sleep | `s2idle`, and only with Block Sleep enabled — [section 2.3](#s2-3) |

Every row is read from this machine (`/sys/class/dmi/id/*`, `/proc/cpuinfo`, `/proc/meminfo`, `/sys/block/*`,
`/sys/bus/pci/devices/*`) except where the row says otherwise.

- Identification: the kernel loads `dell_wmi_aio` and registers a `Dell AIO WMI hotkeys` device on this
  machine even though it has no built-in panel, and SMBIOS type 3 says desktop — none of those identify the
  chassis; the board part number does. The image's own `ro.product.model` and `ro.product.device` read
  `ASUS Googlebook 14` and `lapis` — the board this build was assembled for, not the machine it runs on
- Image: gbOS86 — a third-party, patched, hardware-detecting build of Google's Googlebook OS — Android 17,
  build CL3B.260622.276.R5
- Three tokens look alike: **gbOS86** is the product, **GBOSSYS** is the partition label the boot path
  waits for (`LABEL=GBOSSYS`), and the `gbos.`/`gbos/` names — `gbos.cfg`, `gbos-stage0`, `gbos/modules`,
  `gbos/audio/` — are the support tree on the stick
- Kernel: 6.18.21-gbos-whl #64, Realtek ALC3234 on HDA Intel PCH
- Disk: virtual A/B (`boot_a`/`boot_b`, `super`, `vbmeta_a`/`vbmeta_b`), currently booted on slot `_a`,
  verified boot state orange
- Memory above Dell's rating: the row above carries the evidence — a field report and this unit's own
  history — so it is not repeated here, and the 64 GB ☐ check is what would prove it on gbOS86. What the
  OS cannot do is confirm the inventory: `/sys/firmware/dmi/tables/DMI` is `0400 root`, the image ships no
  `su`, and there is no `/sys/firmware/dmi/entries`, so the SMBIOS memory array is unreadable from the
  shell and `MemTotal` is the only memory figure it yields
- Storage, both bays: the M.2 2280 slot and the 2.5-inch bay can be populated together — Dell's
  storage-combinations table lists `M.2 + 2.5-inch HDD/SSD` — and the 512 GB drive this unit shipped with is
  not currently fitted, so one disk is present. Nothing in the boot path depends on which disk answers:
  `gbos-stage0` waits for `LABEL=GBOSSYS`, not for a device name, and the kernel carries `nvme` built in
  (`/sys/module/nvme` present with no module entry in `/proc/modules`) beside four AHCI ports of which one
  is in use (`ata1`, `ata2`–`ata4` dummy). Whether Android surfaces a **second** physical disk as storage is
  the open question — its volumes today are `private`, `emulated;0` and `emulated;10` — and that second disk
  is where a Linux install would sit, which is the reason to care
- Evidence: the installed system, boots 1–10 captured, plus three boots of the 29th November stick; the
  audio counters below come from boot 8, the only boot with before/after captures
- Scope: one machine, one image; not a survey of gbOS86 or of Dell hardware
- Image credit: gbOS86 — [https://gbos86.com/](https://gbos86.com/) — the project's build of Google's
  Googlebook OS. This page is one machine's record of it, not the project's own documentation

## Before you read the checklist

What works, what is broken, and what nobody has looked at:

- **Works**: the desktop at 4K/60 with snapping windows and drag-and-drop between them, Play Store installs
  and Google account sync, on-device AI, the Bluetooth keyboard, Wi-Fi at 5 GHz and wired Ethernet, waking
  from sleep with a keypress with Wi-Fi, Bluetooth and the display back within ~10 s of it, clean shutdown,
  reboot and power-on after a power cut, the Linux terminal's Debian VM with network access and file sharing,
  remote desktop over VNC from another machine on the LAN, video out over USB-C on the rear bay (DP Alt
  Mode), and a USB stick that mounts as exFAT and reads a 6.25 GiB file back byte-identical.
- **Broken** (15): Meta+arrow window shortcuts are not bound; there is no CPU die temperature to read;
  Widevine is a software CDM at L3, so HD streaming is capped at SD; Play Integrity returns `UNEVALUATED`
  on all four of its fields; the Store still reads "Device is not certified", and the GSF ID that alone could
  change it cannot be read on this image; NTFS
  sticks cannot mount; the SD reader has no host controller; SELinux is permissive; `adb root` is refused
  and there is no `su`; ADB over a USB cable is impossible on this hardware; Chrome Remote Desktop cannot
  host from this box, because Android has no CRD host at all; phone pairing never completes; media does not
  switch itself between speaker, headphones and Bluetooth; the box drives one display at a time, so there is
  no mirror or extend; there is no AV1 hardware decoder; and `LOAD_WIFI=0` in `gbos.cfg` has no effect.
- **Partial** (5), four subjects. The analog codec path — the one the image's lid-mute can silence — carries
  two rows: the 2nd December boot was silent, and a cold boot on 4th December, with a plug in the front
  jack, came up with the converters awake and played over `WIRED_HEADPHONES` with no manual restart, because
  `audioserver` had died and init restarted it during start-up (section 2). HDMI/DP audio to the monitor
  never needed that, and Bluetooth audio never did. Background-user alerts are measured in the framework's
  own counters, not heard. The screensaver starts and keeps the panel lit, but nothing darkens it after a
  dream — the only darkening measured came from a timer on the Linux host, and that timer is disabled. And a
  second monitor, which the box takes over within 27 ms of plug-in — except that two of the four
  attach/detach attempts on 3rd December hung the machine with no reset entry, and the way back was the power
  button.
- **Not tested** (11): a webcam, whether a game responds to a controller, the headset mic, Bluetooth audio on 2.4 GHz Wi-Fi,
  banking apps, 32 GB and 64 GB of memory (both need a physical swap), a second internal disk and dual boot,
  Quick Share, whether the module additions survive an update, and a valid certification test. Section 1 is
  the list.
- **Verdict**: fine as a browser and office-desktop machine. Keep banking and work accounts off it until
  SELinux is enforcing **and** Play Integrity returns a verdict — the certification check alone flips the
  Store's banner and no more, and banking apps read the verdict, not the banner ([section 5](#s5)). Plan for
  one display: a second monitor can be driven, but attaching or detaching one hung this box, and the way back
  is a power cycle.

## 0. Install and first boot

### 0.1 Write the stick

Download the image from the gbOS86 project's Downloads & Builds page — this page does not redistribute
it; the image is assembled from Google's public recovery image. Build and flash with the project's own
scripts, which do more than `dd`:

```
sh scripts/build-gbos86-image.sh          # ~35 GB free, docker running, 30–60 min
scripts/flash-stick.sh /dev/sdX           # identity check, sha256, oflag=direct, cmp read-back, fsck.fat -n
```

Write with `oflag=direct`: without it `dd` reports page-cache speed and its own MB/s line is not the
stick. Afterwards `fsck.fat -n /dev/sdX2` must be clean — "File size is N bytes, cluster chain length is
4096 bytes" for many files means the write was truncated, not that the medium is bad.

### 0.2 BIOS, in one list

- UEFI boot, not legacy. **Secure Boot off** — the image is unsigned, and the booted system reports
  `verifiedbootstate=orange`.
- **SATA operation AHCI**, not RAID/Intel RST. RST hides the internal disk from the installer.
- **Block Sleep enabled** — [section 2.3](#s2-3) explains why.
- **VT-x on** (VT-d not needed). Without it `kvm_intel` never loads and the Linux VM has no hypervisor.
- **USB Wake Support on**, **Deep Sleep Control disabled**, so a keypress can bring the box back.
- **AC recovery = Power On.** Set explicitly, this is what makes the box return by itself after a power
  cut; it is verified on this machine.
- **Audio: leave the integrated controller enabled.** The BIOS page carries `Audio` (`Enable Audio`) plus
  `Enable Microphone` and `Enable Internal Speaker`, both on by default. Turning `Enable Audio` off removes
  the whole PCH (Platform Controller Hub) HDA controller. DisplayPort audio rides that same controller —
  `card0` is `HDA Intel PCH`, carrying the ALC3234 codec *and* the three `HDMI 0/1/2` PCMs, with the DP
  port's ELD (EDID-like data) at `/proc/asound/card0/eld#2.3` — so the switch takes working DP audio with
  it. Turning off only `Enable Internal Speaker` does not help either: Android still enumerates
  `BUILTIN_SPEAKER` and still routes media to it, so the outcome is the same silence with fewer options.
  The silent-at-boot fault is the HAL's lid-mute inside the image, not a firmware state — route around it
  instead, [section 2.1](#s2-1).

### 0.3 Install and update

Boot the stick; `MODE=ask` in `gbos.cfg` gives a menu: 1 live (writes nothing), 2 install or update.
The installer then asks Update/Reinstall, then Dual-Boot/Clean, then wants the target disk's serial
number typed. On this machine:

- First install: about 8 minutes on this machine. `install.log` on the stick runs from the disk prompt at
  47 s to `Rebooting into gbOS86` at 495 s, with the component copy starting at 151 s and the integrity check
  at 477 s. An update that has to re-verify everything is the slow path: the copy takes 70→267 s for the
  component directories, then the verify takes about 790 s for 5224 files at roughly 0.15 s each, because it runs
  one `cmp` process per file — budget about 18 minutes for that, not half an hour.
- The console prints nothing for the whole of the verify, so a blank screen is the normal state there and
  not evidence of a hang: `install.log` on the stick is where the `ok <file>` lines appear. Nor is a blank
  screen sleep — `consoleblank=0` is on the kernel command line, and the verify runs one `cmp` per file in
  the foreground. For those ~13 minutes the stick's log is the only witness to progress.
- The success path ends in `poweroff`, so a blank screen at the end is the finished install.
- Update is not a download. The update path re-copies only what differs, and skips `super.img` entirely
  when both sides report the same Google build and the stamps are trusted — the log then says
  `stamp_same super.img` and the whole run only replaced the wrapper and component directories. If you
  expected the system image to move, check for that line before believing it did.

**Upgrading an existing box, in short.** There is no OTA path — no `update_engine` config directory, no Omaha
URL — so the stick is the only way to a newer build.

![The gbOS86 installer partway through an update: choice 1 taken, the installed build (16693588) and the stick's (16833189) printed side by side, every component copied in turn and the verify next.](assets/7070-update-installer.jpg)

Boot the stick, pick the install-or-update entry, and choose
**1) Update**: it copies the installed system's previous boot logs onto the stick, then the kernel, both boot
slots and the components the screen lists (`super.img`, `super.layout`, `firmware/`, `patched/`, `audio/`,
`installer/`, `kmod/`, `modules/`, `surface/`, `ksu/`, `thermal/`, `display/`), verifying each file, and
leaves `/data`, accounts
and apps alone. Measured on 8th December 2026 with the 7th-December build: **1172 s**, every file `ok`, no
`verify failed`, ending `Update done.` — the per-file `cmp` verify is what the time goes on, not the stick.
Three strings that look like refusals are not: `The stick has an OLDER Google build … Type DOWNGRADE` (the
installed build is newer and `/data` already upgraded — only a full clean goes back down),
`choose Update … never a second dual-boot` (you picked Dual-Boot on a disk that already holds gbOS86), and
`Cancelled. Nothing was written to <disk>.` (the serial prompt was answered wrongly; nothing happened).
Then check the payload rather than the closing message: `ls /postinstall/gbos/audio` should show the new
scripts, `getprop init.svc.gbos_lidless_audio` should read `running` on the 7th-December build onward, and
`/postinstall/gbos/logs/` should hold a fresh `boot-N`. Keep the old stick until the new build has booted
cleanly once — it is the only rollback image there is.

**The ceiling on all of this.** The image is Google build `CL3B.260622.286.R2` (incremental 16833189, security
patch `2026-11-01`, built 4th November 2026) — read straight out of `/system/build.prop` in `super.img`.
Google's December release `17.CL3B.260622.301.R2` does not arrive here: the port has no OTA client (no
`update_engine` config, no Omaha URL), and no public `lapis` recovery image above 286.R2 exists to rebuild
from. Moving to 301.R2 is therefore a rebuild against a newer `recovery.zip` once Google publishes one, then
the same Update as above — not something a stick can do by itself. The three images published so far came on
5th October, 6th November and 3rd December 2026: monthly, each about a cycle behind its own update, so 301.R2
is a January prospect.

### 0.4 adb over the network

Developer options → Wireless debugging → Pair device with pairing code, then:

```
adb mdns services                     # pairing port, connect port, every address the box is up on
adb pair  <ip>:<pairing port>   <6-digit code>
adb connect <ip>:<connect port>
```

- The pairing port is random per dialog and the box is DHCP and dual-homed, so an address recorded
  yesterday is worthless.
- A boot can drop the TLS pairing. `adb devices` empty while `adb mdns services` advertises
  `_adb-tls-pairing._tcp` means the box is sitting in the pairing dialog waiting for the code.
- `adb root` is refused on this production build and there is no `su`; see [the `adb root` row](#adb-root)
  in the checklist.
- The TLS listener binds every interface, not only Wi-Fi: `adb connect` to the box's **Ethernet** address
  with the port Wireless debugging shows (36805 in this record) answers and gives a normal shell, so the
  transport can be wired. Its lifetime is still tied to Wi-Fi — `svc wifi disable` closed port 36805 on
  **both** addresses about 5 s later, because the listener belongs to the Wireless-debugging service rather
  than to `adbd` on its own.
- The plain, non-TLS listener is loopback-only on this image: `service.adb.listen_addrs` reads
  `tcp:localhost:5555`, so `adbd` answers on `127.0.0.1:5555` inside the box and refuses a LAN connect on
  the same port. Setting `service.adb.tcp.port` would not change that binding.
- There is no USB cable route to `adbd`, and a cable is not what is missing. The box has no USB device
  controller: `/sys/class/udc` is empty and no gadget module is loaded, so its ports are host-only and it
  can never enumerate as a USB device to another PC — an A-to-A cable produces no kernel event on either
  end. `adb tcpip 5555` needs a KernelSU grant (the kernel's own root manager is installed but `gbos_ksu` is
  stopped and no `su` is on `PATH`), not a cable.

## 1. The test list

**45 of 75 checks pass — 60%** · ✅ proved on this box · ⚠ partial, or works only with a caveat · ❌ known failure · ☐ not tested · † a result that needed hands, eyes or the installer, not adb alone

**Sound** — one line each; symptom, cause and workaround are in [section 2.1](#s2-1)

- ⚠† Wired analog audio at boot: audible on three of the four boots measured — 4th December (converters
  awake 49 s in, `WIRED_HEADPHONES` selected, playing by 2 min, no manual restart), the 9.7-hour boot on
  5th December and a fresh reboot the same day — and mute on 2nd December with every converter parked.
  The three that played are the three where init restarted `audioserver` 40–43 s in; the mute boot is the
  one that was still running its first instance at 26 minutes, so the restart tracks audibility here
  without proving the cause ([section 2.1](#s2-1))
- ⚠ Speaker output: the same codec path, so the restart that clears it still needs root when it has to
  be done by hand ([section 2.1](#s2-1))
- ✅† Bluetooth audio: A2DP, SBC 44.1 kHz 16-bit, A2DP offload disabled
- ✅† HDMI/DP audio to the monitor: 2-channel LPCM over DisplayPort works on a cold boot, with no HAL
  restart ([section 2.1](#s2-1))
- ☐ Headset mic on the front jack: record, then a video call
- ⚠ Auto-switching between headphones and the built-in speaker works, in both directions, without
  interrupting playback: a plug in the front jack moved media to `WIRED_HEADPHONES` and pulling it moved
  media back, with the codec's two converters at `stream=1` throughout ([section 2.1](#s2-1)). Bluetooth
  is the half that still fails: media stayed on the built-in speaker with the soundbar connected and
  playing, both sinks sitting in the policy's connected list, so that choice has to be made by hand
- ☐ Bluetooth audio while on 2.4 GHz Wi-Fi (coexistence stutter)

**Google services** — the Store and sync work uncertified; certification is section 5

- ❌ Play Protect shows certified: still "Device is not certified" after registering user 10's 16-hex
  value ([section 5](#s5))
- ✅† Play Store installs and updates, and Google account sync works (contacts, Photos, Drive)
- ❌ Play Integrity level, checked with an app: there is no level at all. Play Integrity API Checker 2.2,
  installed from Play on user 10, draws a red cross against all four fields it reports and its raw response is `UNEVALUATED`
  in every field — `appRecognitionVerdict`, `recentDeviceActivity.deviceActivityLevel`,
  `appLicensingVerdict`, `playProtectVerdict` — with `deviceAttributes` empty. The device side of that,
  read the same session: `ro.boot.verifiedbootstate=orange`, `ro.boot.flash.locked=0`, `ro.build.type=user`,
  `ro.debuggable=0`, SELinux `Permissive`. Read 2nd December 2026
- ❌ Widevine HD: the HAL answers with a software CDM — `dumpsys android.hardware.drm.IDrmFactory/widevine`
  reports `default_security_level: L3`, `soc_model: Software`, `tee_os: none`, `form_factor: L3`,
  `fused: false`. L3 is the whole of it, so Netflix and the other HD-gated services cap at SD; the secure
  VP9 decoder beside it does not lift that, because L1 needs keys held in a TEE. Read 1st December 2026
- ☐ Banking or work apps that refuse to run on uncertified devices
- ❌ Phone pairing: the QR code opens the phone's own pairing toggles and the 7070 never answers. It was
  retried with logcat running after the certification attempt and still stalled ([section 5](#s5))
- ✅† On-device AI: AICore binds and Gemini and the on-device features run

**Multi-user** — the box runs users 0, 10 and 11; user 11 is an empty "New User" created during testing,
and 10 is the primary user — the account the desktop hub and the daily-use UI run in

- ✅† Switching users, and which user the hub/dream UI ends up in after a reboot — the switch is
  owner-confirmed; the landing is measured on the 19:57 reboot: `uptime -s` reads 19:57:04, `am_switch_user:
  10` lands at 19:57:30 (26 s into the boot), and `am get-current-user` reads 10. User 11 is still the empty
  "New User" left by testing and was the second subject for the line below on 2nd December 2026
- ✅ Wi-Fi, Bluetooth pairings and audio routing behave the same in every user: all three are device-level
  singletons, and a switch to user 11 and back on 2nd December 2026 left every one of them unchanged — one
  client-mode Wi-Fi manager with the same association, one pairing database with `Bonded devices: 2`, one
  `AudioService` with the same `STREAM_MUSIC` block routed to `hdmi(400)`. The one per-user difference is
  which saved Wi-Fi entry a user holds, not the association underneath. The K780's ACL dropped at the
  switch and had not returned; that is not attributable either way, since the keyboard drops its own link
  when idle ([Appendix B](#appendix-b-measurements-behind-the-checklist))
- ✅† Alerts from the background user stay in their own user and make no sound. A notification posted into user 0
  (`cmd notification post -u 0`) is held in user 0's records — `cmd notification list` prints the user id
  as each key's first field, 2 keys for user 0 against 13 for user 10 — and the launcher's listener and
  the AI assistant are bound as user 10 only, so none of it reaches the foreground shade. Its alarms
  still run while it is in the background: `dumpsys alarm` reads `u0a208:com.google.android.gms +611ms
  running, 21 wakeups` at 19:19 on 1st December 2026, one delivery more than the 20 at 19:18 with user 10
  current, and that same sample drops user 0's pending count 8 → 7 as the delivered alarm leaves the queue,
  so its own schedule sits in the per-uid list beside the others'. The sound was measured at the box on
  5th December 2026: two posts into user 0 eight seconds apart produced nothing audible, while posts from
  user 10 on the same `shell_cmd` channel, at volume index 15 with Do Not Disturb off, chirped immediately
  before and after. A clock app in user 0 would be the sharper test — an alarm has its own stream — and
  none is installed (`cmd package query-activities -a android.intent.action.SET_ALARM --user 0` finds none)
- ✅ Time zone and display scaling are device-wide, not per user: one `persist.sys.timezone` and one
  `wm density` (320) for the whole box. The input method is stored per user and is the same LatinIME in
  users 0, 10 and 11 — read on 1st December 2026

**Window management** — all of it is in the table in section 3

- ✅† Free-form windows: snap, maximise and restore, minimise, task switcher — the table in section 3 is the
  whole of what was measured ([section 3](#s3))
- ✅† Pointer and edge resize with a real mouse; the earlier ☐ was a tooling limit, since `input tap` and
  `input swipe` inject the touchscreen source, which the resize path ignores ([section 3](#s3))
- ✅ Multiple instances of one app, from the desk: a second `am start` reuses the top-most instance
  ([section 3](#s3))
- ✅† Drag and drop of text and files between windows — owner-confirmed, and the one affordance `input`
  cannot reproduce ([section 3](#s3))
- ✅† Desktop Chrome: sync, extensions and downloads, read in Chrome's own UI because the profile is outside
  adb's reach
- ✅† Keyboard Shortcuts Helper, right-click menus, hover states — owner-confirmed; `input` cannot produce
  any of the three ([section 3](#s3))
- ✅† Double-click to maximise; two injected taps on the same caption do nothing
- ❌ Meta+arrow snap: not bound. An injected `META_LEFT`+`DPAD_LEFT` against the focused, maximised Chrome
  window left its frame unchanged at `[0,72][3840,2159]`
- ✅† Printing to a network printer: the desktop IPP service discovered the LAN's Canon TR4600 over Bonjour,
  bound to it and completed a one-page **colour** A4 job at 600 × 600 — `dumpsys print` went `state=3`
  (started) to `state=5` (completed), `test_page.pdf`, 47,544 bytes, `color_mode=2`, and the owner confirms the
  sheet came out in colour

**Display and graphics**

- ✅ 4K at 60 Hz: 3840×2160 on DP-2, density 320
- ⚠† Second monitor: hotplug works — the panel takes the desktop over — but two of the four attach or detach
  attempts hung the box, which is what keeps this line partial. Measured on a 3840×2400
  USB-C touch panel on 3rd December 2026: with the panel attached at cold boot the built-in display is the
  one that comes up and the hand-over happens later, once the session is running; plugged in afterwards the
  panel takes the desktop over — DisplayManager flips the built-in display to OFF 27 ms after the panel
  reports ON, and the one logical display is re-homed onto it, touch digitizer included, with the two
  panels mirroring briefly during that boot before the built-in went dark. The panel's app space comes up as
  4117×2400, a synthesised anisotropy-corrected mode that stretches the image about 7% wide over its
  3840×2400. Against that, two of the four display transitions that afternoon ended in a hang — attaching
  with `force_desktop_mode_on_external_displays=1` set, and detaching with it at 0 — each leaving no
  display, no network on either address and a dead keyboard, with nothing in
  `persist.sys.boot.reason.history` until the power button, so a hang and not a reset. Recovery is the
  panel out, ~10 s on power, then boot. What it is not is a second screen: the next line
- ❌† Two displays at once — mirror or extend, and with them mixed scaling and moving windows between
  screens: the box drives one output at a time. With both cables in, `card1-DP-2` and `card1-DP-3` both
  read `connected`, but only the active one is `enabled` with `dpms=On`; the other reads
  `enabled=disabled`, `dpms=Off`. So a dark monitor is an output the box stopped driving, not a monitor
  saving power, and exactly one logical display exists throughout. Nothing exposes a choice: Settings →
  Display offers no mirror or extend option with the panel attached (owner-checked), `wm` and `cmd` carry
  no multi-display switch, and the one documented setting,
  `force_desktop_mode_on_external_displays=1`, hung the box at the next hotplug (no display, no network,
  caps lock dead, and no reset in `persist.sys.boot.reason.history`)
- ✅† Booting with the monitor on a different port works: the box comes up on the other connector too,
  owner-confirmed at the box on 1st December 2026. One DRM device — `ls /sys/class/drm` lists `card1` and
  `renderD128` only — with six connectors, `card1-DP-1/-2/-3` and `card1-HDMI-A-1/-2/-3`, of which only the
  port in use reads `connected`: DP-2 at 3840×2160, 60 Hz, density 320, `enabled=enabled`, `dpms=On`. The
  `card0-DP-*` paths in earlier versions of this page were a stale prefix — the `card0` that some boot
  captures carry holds only `card0-Unknown-1`, the firmware framebuffer before `i915` binds
- ✅ Video over USB-C (DP Alt Mode) on the optional rear port: proved on 3rd December 2026 with a native
  USB-C panel, against the criterion this line already carried. `card1-DP-3` flipped from `disconnected`
  to `connected` with modes the moment the cable went in — `3840x2400` and `3840x2160` on offer, EDID
  `HG560T34` — while `DP-2` stayed `connected` on the built-in. Dell's table lists that bay as
  `VGA/DP1.2/HDMI2.0/Type-C Alt Mode/DP-Alt mode`, and this unit carries the Type-C version (the front
  USB-C is USB only, 3.1 Gen 2 with PowerShare). As expected, alt-mode negotiation stays below Android's
  view: `/sys/class/typec/` is empty and `dmesg` carries no `tcpm` or typec driver, only the firmware's
  `TbtTypeC` SSDT (an ACPI table), so the verdict rests on the connector and the EDID, not on anything the
  OS says about the port itself
- ✅ VP9 hardware decode is registered: the Codec2 store offers cros-codecs VA-API decoders for vp9, avc
  and hevc, with secure variants for all three
- ✅† 4K playback on YouTube holds up, with the CPU load checked while it ran as this line requires —
  owner-confirmed at the box on 1st December 2026. This is the second half of the line above: the decoder
  carrying it is the cros-codecs VA-API VP9 one, whose secure variant is in the store, not the software
  `c2.android.vp9` path
- ❌ AV1 in hardware: there is no AV1 hardware decoder on this image; `c2.android.av1` is software

**Memory** — 16 GB in two slots today; 2 × 32 GB is known to work on this hardware

- ☐ 32 GB (2 × 16 GB): the kernel is x86_64 and takes `MemTotal` straight from the modules, so the count should
  follow the sticks — untested, because this box has 2 × 8 GB fitted. What to watch is not the total but zram:
  `mmd.zram.enabled` is true with `mmd.zram.size` at 150%, though no device is configured today
  (`/sys/block/zram0/disksize` reads 0)
- ☐ 64 GB (2 × 32 GB): above Dell's 32 GB rating for this chassis, and reported on this hardware by the
  owner — 2 × 32 GB ran in
  this unit, working under CachyOS and Windows 11, before removal, and a 7070 Micro field report on BIOS
  1.35.0 reads 65,536 MB with 32,768 MB per slot. Untested on gbOS86, and the image cannot even report the slot
  inventory (`/sys/firmware/dmi/tables/DMI` is root-only and there is no `su`), so the check is a boot with
  the sticks fitted, then `MemTotal` read against `dumpsys meminfo`

**Peripherals**

- ✅ USB keyboard and the Logitech receiver's keyboard and mouse
- ☐ USB webcam in Meet and Camera: `uvcvideo` and `snd-usb-audio` are both registered USB drivers, so
  the image is not the blocker; no camera has been plugged in
- ❌ SD card reader: no MMC host controller ever registers — `/sys/class/mmc_host` is empty although
  `rtsx_pci_sdmmc` is loaded — so there is no reader on this box to test
- ✅† USB sticks: exFAT reads a file past the FAT32 ceiling — a 28.9 GiB Toshiba stick written as one exFAT
  partition took the 6.25 GiB gbOS86 image on 6th December, vold mounted it (`fsck.exfat` `Check OK`), and
  Files copied the whole file to internal storage at ~27 MB/s where its sha256 read back identical to the
  source's, so a >4 GiB file was read end to end rather than merely listed. The 14.3 GiB Ventoy stick also
  mounted, appeared in Files, took a folder, unmounted cleanly, kept it across a remount and survived an
  unannounced pull (`usb 1-6: USB disconnect`, nothing left in `/proc/mounts`, `Check OK` again on
  re-insertion). The second stick's HFS+ partition
  was refused (`unsupported filesystem hfsplus`), which is correct: Android mounts no HFS+. No FAT32 stick
  has been available, so FAT32 is outside this verdict rather than passed by it.
- ❌ USB sticks formatted NTFS: no driver at all — `/proc/filesystems` lists no `ntfs` or `ntfs3`, and
  the image carries no `ntfs-3g`, so the stick cannot mount
- ✅† Game controller detected and delivering input over USB (`xpad`, 11 buttons, 8 axes) and Bluetooth
  (a Pro Controller, bonded and encrypted, 140 key events from 12 buttons in 50 s)
- ☐ A game responding to a controller
- ☐ Second internal disk, and dual boot: both bays work together, so with the M.2 2280 slot and the 2.5-inch
  bay populated, does gbOS86 enumerate the second drive and expose it as storage? The boot does not care
  which disk answers — `gbos-stage0` finds `LABEL=GBOSSYS` — and `nvme` is built into this kernel beside four
  AHCI ports, so the enumeration is plausible but untested: the 512 GB drive shipped with this unit is not
  fitted. A Linux install on that disk is the intended use (the spec table at the top of this page)
- ✅ K780 in Bluetooth mode: types, and coexists with the receiver's keyboard and mouse
- ✅ Media keys: the K780's own input node reports the printed set — `KEY_MUTE`, `KEY_VOLUMEUP`/`DOWN`,
  `KEY_PLAYPAUSE`, `KEY_NEXTSONG`/`PREVIOUSSONG`, `KEY_HOMEPAGE`, `KEY_SEARCH`, `KEY_BACK`, `KEY_MENU` — and
  the framework acts on it: an injected `KEY_VOLUME_DOWN` moved `STREAM_MUSIC` 5 → 4 and `KEY_VOLUME_UP` put
  it back. `KEY_CALC`, `KEY_STOP`/`PLAY`/`PAUSE` and brightness are descriptor extras with no legend on this
  keyboard; a physical press, and the keyboard's fn+Esc smart-key mode, were not exercised

**Networking**

- ✅ Wi-Fi: Intel 9560 on iwlwifi, firmware loaded, associates. 5 GHz throughout at 1733 Mb/s (VHT-MCS 9,
  160 MHz, two streams, −23 dBm); the channel is the AP's choice rather than a fact about the box — 5260 MHz
  on 1st December 2026, 5520 MHz on 5th
- ✅ Ethernet: e1000e (Intel I219-LM, `8086:15bb`) with DHCP on the installed system. The link negotiates
  1000 Mb/s full duplex against this LAN's switch, and it is not merely nominally gigabit: three consecutive
  300 MB fetches from this LAN host measured 117,579,374 / 117,556,130 / 117,583,462 bytes per second —
  117.6 MB/s, about 940 Mb/s or 94% of line rate — with `rx_errors`, `tx_errors` and `rx_crc_errors` all 0
  and 4 TCP retransmits across 314 MB. Both ends cap at 1 GbE: `ethtool eth0` on the box lists `Supported
  link modes` and `Advertised link modes` ending at `1000baseT/Full` with nothing above it — the I219-LM PHY
  has no 10 GbE mode — and the far end advertises `1000baseT/Full` too, so 1000 is the ceiling on both sides
  and the 94% above is 94% of the NIC's own line rate. Re-read on 5th December 2026: `Speed: 1000Mb/s`,
  `Duplex: Full`, `Link partner advertised link modes: … 1000baseT/Full`
- ✅† Ethernet to Wi-Fi failover, measured in both directions on 1st December 2026: one lost request and
  about 5 s without a working path when the cable came out, DHCP and the default route back 4–6 s after
  the re-seat, and 64 of 64 requests still served over `eth0` with Wi-Fi off — the wired path is
  independent of Wi-Fi. `adb` failed over with the data path. Timeline, counters and cadence in
  [Appendix B](#appendix-b-measurements-behind-the-checklist)
- ❌ ADB over a USB cable: not possible on this hardware, not merely untested. `/sys/class/udc` is empty, no
  `dwc3` device is instantiated though the driver is built in, `/sys/class/typec` is empty, and the image has no
  `android.hardware.usb.gadget.IUsbGadget` in its VINTF manifest — three separate reasons the box cannot present
  itself as a USB device. Every port (both root hubs, `usb1` at 480 Mb/s with 16 ports and `usb2` at 10 Gb/s with
  10 ports) hangs off the one host-only xHCI (USB 3 host controller) at `0000:00:14.0`. Tested rather than argued: a USB-C to USB-C cable
  between this box and a PC produced a config-error loop at both ends — the xHCI on each side raising host role,
  the PC logging `usb usb10-port1: config error` and this box `usb usb2-port2: Cannot enable. Maybe the USB cable
  is bad?` — and no UDC ever appeared
- ✅ WPA3: the box associates with SAE, proved while the AP was in SAE-only mode — a single BSSID
  advertising `[RSN-SAE-CCMP-128][ESS][MFPR][MFPC]`, `Security type: 4` (SAE), `RequirePmf: true`, a
  `networkType=TYPE_WPA3` connection event, and a page fetched over the link. The AP is back in WPA2/WPA3
  transition mode and the box sits on WPA2-PSK again, so this is a completed test rather than the steady
  state — expect a retry or two right after a mode flip
  ([Appendix B](#appendix-b-measurements-behind-the-checklist))
- ☐ Quick Share with the Pixel
- ✅ Private DNS: a DoT resolver is set and validated — `UsePrivateDns: true`,
  `ValidatedPrivateDnsAddresses: 8.8.4.4` on the Ethernet network, 1st December 2026. The setting carries an
  IP literal, not a hostname; an earlier check validated 1.1.1.1 and 1.0.0.1 on both Ethernet and Wi-Fi,
  with name resolution intact
- ✅ Always-on VPN: a `VpnService` tunnel carries traffic and the setting is enforced. Proved end to end on
  1st December 2026 and again on 3rd December 2026, when the rig was rebuilt on this box as a split tunnel
  (server 10.9.9.1/24, box 10.9.9.2/32, peer `AllowedIPs = 10.9.9.0/24`) and
  `always_on_vpn_app=com.wireguard.android` brought it up by itself: `Bringing tunnel dell7070-wg UP` then
  `Established by com.wireguard.android on tun0`, 37 s after one boot and 11 s after the switch to the user
  on another, with no input to the app, and the tunnel then held. The enforcement point is user unlock, not
  the boot: with the box parked at the user-selection screen there is no tunnel and no network until a user
  is chosen. The rig was torn down after those runs: as the box serves on 3rd December 2026,
  `always_on_vpn_app` reads `null`, no `tun0` is up, and the WireGuard app is only installed — this is
  enforcement the box has demonstrated, not a setting it currently carries. What the image carries for
  IPsec and for SSL/TLS VPNs is in [section 1.1](#s1-1)

**Remote access** — from another machine on this LAN; the Chrome Remote Desktop limit is a missing
Android host, not a setting

- ❌ Chrome Remote Desktop as a host: not possible on this image — the obstacle is a missing Android host,
  not a setting or a permission. The
  Play listing is a Trusted Web Activity (TWA; `versionName=TWA 1.5.2`, no native libraries, only
  Chromium's delegation services), and CRD ships a host for Windows, macOS, Linux and ChromeOS but never for
  Android. The support page on the box offers only the desktop host download, and the one inbound path
  CRD has needs `getDisplayMedia`: read over DevTools on 2nd December 2026, that call on this build
  (Chrome 159) opens a tab picker, so a page can capture one browser tab and never the desktop.
  Whole-screen capture belongs to the system MediaProjection sheet, which only a native app can ask for
- ✅† Remote desktop over VNC, no root, from any browser on the LAN: droidVNC-NG 2.22.3 (Play, x86_64)
  serves RFB on 5900 behind a password plus its own noVNC page on 5800, so a Chromebook needs a tab and
  nothing else. Measured on 2nd December 2026: after `adb reboot` the boot receiver started the server
  with no consent tap, a VNC client pulled a 1920×1080 frame of the desktop, and an injected `Home`
  travelled the other way and moved the box to its desk. Sessions that start at boot run software
  fallback capture until the "upgrade to fast mode" prompt is accepted on the box — that tap is the only
  hand work in the chain, and it is why this line carries a dagger

**Power and system** — one line each; the wake and screensaver mechanisms are in [section 2.3](#s2-3),
the fake pack in [2.2](#s2-2)

- ✅† Wake from sleep with a keypress on the wired keyboard ([section 2.3](#s2-3))
- ✅† The rest of the wake: after an 81 s suspend (`power_screen_state` `[0,2,0,0,241]` at 17:06:23,
  `[1,0,0,0,226]` at 17:07:44, woken by a keypress on the wired keyboard) Wi-Fi re-associated on its own
  within ~7 s — twice, first to `…8a:28` and then to `…8a:2c` — with one DNS probe failing in between, and
  was reachable afterwards (ping 1.1.1.1 4.5 ms, 866 Mb/s, RSSI -44 against -20 before the sleep). The
  display came back at 3840 × 2160 mode 43 (59.9966 Hz), state ON, and Bluetooth came back with the radio ON
  and both bonds intact, though nothing was connected to it at either end — the K780 runs on its USB
  receiver — so this proves the stack resumes, not that a live BT link survives. Ethernet stayed at
  1000 Mb/s and the box did not reboot, but adbd did not survive the resume: the wireless-debugging port
  moved 41631 → 34105 and the old transport still listed as `device` while every command hung
  ([section 2.3](#s2-3))
- ✅ The phantom battery never triggers battery saver or a low-battery warning ([section 2.2](#s2-2))
- ⚠ Screensaver starts and keeps running, but nothing darkens the panel afterwards: the dream returns the
  box to `AWAKE` (`WAKE_REASON_DREAM_FINISHED`) and holds the display lit for as long as it runs. The only
  darkening path measured was a timer outside the box, and it is disabled
  ([section 2.3](#s2-3))
- ✅† Clean shutdown and reboot, and power-on after a power loss
- ❌ CPU die temperature: nothing in this kernel can read it — `CONFIG_SENSORS_CORETEMP` and `CONFIG_X86_MSR`
  are unset — so only the PCH and the Wi-Fi chip report
- ✅† Wall power, at the socket with an in-line meter: 2.59 W suspended, 15.12 W idle awake, 56.41 W at three cores,
  88.48 W at six of the eight, 95.98 W with a 1 GiB write on top. Suspend cuts 83 %; the 4K output alone is worth about 1.5 W

**Linux Terminal VM**

- ✅ `kvm_intel` is loaded, and `com.android.virtualization.terminal` is installed and enabled for user 10
- ✅† The Linux development environment toggle appears in Settings
- ✅† The Debian VM installs, gets network access and shares files with Android — the toggle and the guest
  live in Settings and the VM's own window, which is why neither half can be read over adb

**gbOS86 port**

- ✅† `/data` and settings survive a reboot when running from the stick. The stick's own install keeps
  `/data` on the medium, which is why the check is per medium: the internal SSD install is a separate line
  below
- ✅† Install to the internal SSD and boot from it in UEFI
- ❌ Every `gbos.cfg` key takes effect: `LOAD_WIFI=0` does not — Wi-Fi still loads
  ([section 4](#s4))
- ☐ The module additions (coretemp, kvm_intel) and the `hook.sh` changes survive an update
- ✅† Updating works, and only by stick: it is a re-install, not a download. Virtual A/B is on disk and an
  `update_engine` service runs, but no OTA source is configured — no `update_engine` config directory, no
  Omaha URL — so an installed system is updated by booting the stick ([section 0](#s0))
- ✅† Where the boot time goes — there is no ~30 s stall in the image: a boot reaches the desktop at 19.9 s
  (`boot_progress_enable_screen` 19,859 ms). Stage0 holds 5.0 s on purpose waiting for a GBOS volume
  (`USB settled (17 devices, no GBOS stick) after 5 s`); hwdetect then spends 4.8 s binding a 425-module tree
  with three coldplug passes (15 → 59 → 69 → 71 modules loaded); `hook.sh` takes 4.2 s; Android itself takes
  3.5 s (`boot_progress_start` 16,365 → `enable_screen` 19,859), leaving 2.4 s between the stages' 17.5 s and
  the 19.9 s total — most of it between `hook.sh` and `boot_progress_start`, where `servicemanager` at 14.7 s
  accounts for about 0.7 s. A cold power-on and an `adb reboot` agreed
  within 0.2 s at every checkpoint, so boot conditions barely move it, and the remainder of a ~30 s power-on is
  firmware POST, which the image cannot see or shorten
- ❌ Root from adb: `adb root` is refused, there is no `su`, and KernelSU needs a manual grant in its
  own app

**Before daily use**

- ❌ SELinux enforcing. It is permissive now, so keep banking and work accounts off the box until this
  passes.

### 1.1 VPN — what this image offers

- **WireGuard, first, because it is the only VPN this box has carried end to end.** The image has no
  WireGuard profile type — all three entries in the VPN editor are IKEv2 — so this is the Play app riding
  `VpnService`, and both halves are now on the record: the tunnel carries traffic (a live handshake, byte
  counters moving, and a page fetched from a listener bound to the tunnel address) and
  `always_on_vpn_app` is enforced at user unlock. The rig was removed after the 1st December test, rebuilt
  on 3rd December as a split tunnel, and torn down again after that run — the box carries no
  `always_on_vpn_app` now. Being a split tunnel is also why the debug transport is safe: the framework
  registers `10.9.9.0/24 -> tun0` and nothing else, and `ip rule` sends only `uidrange 1000000-1099999`
  into it, so an app cannot drag `adb` — a native daemon on uid 2000 — into the tunnel.
- IKEv2/IPSec is native: the IPsec mainline module is mounted (`/system/apex/com.android.ipsec`, carrying
  `android.net.ipsec.ike.jar`), `android.net.IIpSecService` is registered, and the build declares
  `android.software.ipsec_tunnels` and `ipsec_tunnel_migration`.
- The kernel does ESP: `CONFIG_XFRM_USER=y`, `CONFIG_INET_ESP=y`, `/proc/net/xfrm_stat` present. AH is not
  set — nothing uses it — and ESP offload is not set either.
- The VPN editor offers exactly three types: `IKEv2/IPSec MSCHAPv2`, `IKEv2/IPSec PSK`, `IKEv2/IPSec RSA`.
  L2TP/IPSec and PPTP are gone from this Android, so a legacy router profile will not import.
- No `charon`, `racoon` or `mtpd` binary ships. Android 12 and later run IKEv2 in userspace Java over
  kernel ESP, so their absence is not a missing feature.
- SSL/TLS VPNs are app territory: there is no OpenVPN- or AnyConnect-style profile type, so it is a
  third-party app riding `VpnService` — the path WireGuard took above. `/dev/net/tun` and
  `/dev/tun` exist, Conscrypt ships as an apex for TLS 1.3, and Play offers OpenVPN Connect to this device.
- Attestation-gated clients — FortiClient, AnyConnect with posture, Zscaler and their kin — will install and
  then refuse to connect: on this build Play Integrity answers `UNEVALUATED` in every field rather than
  returning a verdict, because `verifiedbootstate=orange` with SELinux permissive is a device it cannot
  attest, and those clients read the absence of a verdict as untrusted.
- One VPN at a time: a second profile displaces the first, whichever type it is.
- **The re-test on 3rd December 2026 reproduced the tunnel, but only after a reboot.** Run against the
  1st December rig exactly — server 10.9.9.1/24, tunnel `dell7070-wg` at 10.9.9.2/32, peer AllowedIPs
  10.9.9.0/24, no DNS, no persistent keepalive, endpoint the box address (withheld), split tunnel — the app first
  looped for twenty-five minutes without forming a session: it re-keyed 2 ms after every response, and the
  response's receiver index matched the initiation's sender index (`0xae72c306` → `0xae72c306`), so the
  server was answering the live handshake and the app was discarding the answer. A kernel client on the same
  host, holding the app's own private key, handshook against that server in under a second throughout.
  Rebooting the box cleared it: on the next boot the tunnel came up on its own, `ping` through it returned
  1.2 ms and `wg show` read a handshake two seconds old. Same settings, same image, same kernel, same
  server — so the rig and the tunnel are sound, and the app can wedge into a state that only a reboot
  clears. Its cause is not identified.

  Three corrections from that re-test. First, a `ping` or `curl` run from `adb shell` is not a tunnel
  measurement at all: the shell uid sits outside the VPN's per-uid rule, and the server answers its tunnel
  address over the plain LAN too, so a shell-side 200 is a false positive — the proof has to be app traffic
  (a page opened in Chrome moved the server's handshake and byte counters in the same second) or a fetch
  pinned with `--interface tun0`. Second, the setting's enforcement point is user unlock, not the boot.
  Third, the resets seen while this was being measured were `adb reboot` from the host, not the box:
  `persist.sys.boot.reason.history` reads `reboot,shell` for every entry, `/proc/uptime` never restarted,
  and `/sys/fs/pstore` stayed empty.

```{details} Evidence — the counters behind these ticks
Everything on this list was measured on this machine on 1st and 2nd December 2026 unless its own line says
otherwise. Ticks without † came over wireless adb, not from earlier notes. † marks one of the 25
results a shell alone could not produce, of three kinds: seven that need a pointer or a Settings screen —
five window rows, because `input tap` and `input swipe` carry the touchscreen source, so a pointer
affordance reads as a dead UI (the caption drag that snaps, the edge or corner drag that resizes, the
double-click that maximises, the drag that carries text between windows, and the row covering the
Shortcuts Helper, right-click menus and hover states), plus the development-environment toggle and the
Debian guest, both of which live in Settings or the VM's own window; twelve the owner reported from using the box — Bluetooth audio, HDMI/DP audio to the monitor, Play
Store installs and sync, on-device AI, `/data` persistence on the stick, a boot with the monitor on the
other video port, 4K YouTube playback, switching users, Chrome's sync, extensions and downloads, wired
analog audio at boot, the second monitor, and two displays at once, where the Settings screen was read by
eye; and six
that needed hands or the installer rather than a shell — the keypress wake, the clean shutdown and power-on
after a power cut, the internal-SSD install and the update path (their numbers come from `install.log` on
the stick), the Ethernet cable pulls, where the box-side sampler recorded the result but a person unplugged
the cable, and the VNC fast-mode tap. The counters: `dumpsys display` for the panel mode and density, `cmd
wifi status`, `cmd wifi list-scan-results` and `iw dev wlan0 link` for the association and the AP's
SAE-only capabilities,
`dumpsys connectivity` for `ValidatedPrivateDnsAddresses`, `dumpsys
android.hardware.media.c2.IComponentStore/default` for the cros-codecs decoder list (it prints no AV1
entry, while `c2.android.av1` appears in the software store), `settings --user N get secure android_id`
for the per-user IDs, and `wm size` / `wm density` for the device-wide scaling.

Two measurements came from the kernel itself: `intel-rapl:0/constraint_0_power_limit_uw` = 65 W
(long_term) and `constraint_1_power_limit_uw` = 100 W (short_term); the thermal zones are only
`pch_cannonlake` (42 °C at idle) and `iwlwifi_1`, with no coretemp platform device, because
`CONFIG_SENSORS_CORETEMP` is not set and `CONFIG_X86_MSR` is not set either, so nothing can read the
package DTS.
```


## 2. Desktop quirks: no lid, no battery

Googlebook OS targets the laptop class — Google builds the OS experience, the OEMs build the machines —
so it expects a lid switch, an ACPI battery, and a sleep model driven by closing that lid. This box is an OptiPlex 7070 Micro — a desktop with none of the three.
Every fault in this chapter is that one mismatch seen from a different subsystem: the audio HAL is told
the lid is closed and stays suspended, the health HAL reads a flat unplugged battery, and sleep has no lid
to close. The same three will meet anyone running this image on another mini PC, which is why this
chapter, not the checklist, is the part that carries over to other machines.

### 2.1 No lid, so the audio HAL can stay suspended

**Symptom.** Media reports `PLAYING`, the volume is 15 of 15 and master mute is off, yet nothing is
audible on speaker, line-out or headphones. The tell is in the codec: while music plays, every
`Converter: stream=` tag on both codecs reads 0 — samples pushed into a codec that was never told to
listen.

**Cause.** There is no lid switch. Enumerating the input devices finds a sleep button, power buttons, the
Dell hotkeys and the HDA jacks, but no `SW_LID`, and `/sys/class/switch/` is empty. Android therefore
reports `LID_ABSENT`, `DesktopPowerService` treats that as a closed lid and sends `notifySuspend(true)` to
the audio HAL, which stays suspended and muted. The upstream account and fix are at
[gbos86.com/forum/t/71](https://gbos86.com/forum/t/71) (22nd November 2026); the same defect was first
found on an OptiPlex 7040 with the same ALC3234 codec. **The link from cause to symptom is inferred, not
proven**, and the test that would settle it is a cold boot whose first `audioserver` survives intact — silent
means the lid-mute account holds, audible means something else is at work. What this page now has is four
boots measured: three played, and those three are the ones where init restarted `audioserver` 40 to 43 s in,
while the one mute boot (2nd December) was still running its first instance 26 minutes in. Restart and
audibility have not varied independently here, which is a correlation across four boots and not a cause
(Not proven, at the end of this section).

**The DisplayPort path is exempt, and that is the answer to "no sound" on this box.** The fault is the
codec's own converters being left asleep; HDMI/DP audio does not pass through them. Measured on the cold
boot of 2nd December 2026, 26 minutes in, with `audioserver` still the boot instance (`ps` elapsed equal
to `uptime`, so nothing had been restarted):

- the kernel parsed an ELD for the port in use — `cat /proc/asound/card0/eld#2.3` reads
  `monitor_present 1`, `eld_valid 1`, `monitor_name BenQ EW3270U`, `connection_type DisplayPort`,
  `speakers [0x1] FL/FR`, `sad_count 1`, `sad0_coding_type [0x1] LPCM`, `sad0_channels 2`,
  `sad0_rates 0xe0` (32, 44.1 and 48 kHz), `sad0_bits 0xe` (16, 20 and 24-bit)
- the framework was already routed there — `dumpsys audio` prints `Connected devices: strategy: 1001
  role:1 devices:[AudioDeviceAttributes: … type:hdmi …]`, and `dumpsys media.audio_policy` lists
  `Port ID: 17; "HDMI Out"; {AUDIO_DEVICE_OUT_HDMI}` beside the speaker, while `cat
  /proc/asound/pcm` shows `HDMI 0/1/2` playback nodes
- the owner heard it at the box on that same boot, with no `su` and no HAL restart

So a monitor with speakers, or the monitor's headphone jack, gives working audio from power-on; only the
analog codec path needs the restart below.

**Re-tested 4th December 2026, and the analog path came up by itself.** Cold boot at 14:06:48 with a plug
in the front jack, no `su` and no manual restart: 49 s in, `codec#0` already read two
`Converter: stream=1` converters, `cmd audio get-current-output-device` answered `WIRED_HEADPHONES`, and by
14:09 the mixer thread `AudioOut_1D` was out of standby with `Suspend count: 0` while the owner heard it
playing. One thing differed from the 2nd December capture: `audioserver` was not the boot instance. It
started, died inside its own start-up with no tombstone and no log line of its own, and init started the
next one at 14:07:31, 43 s into the boot, with `AudioService.onAudioServerDied` logged three times at that
moment. So on this boot the restart this section calls a workaround happened without root. The codec was
never caught at `stream=0` on this boot, so what is not established is whether the first instance had the
path silent before init replaced it; what is established is that the box played out of the front jack two
minutes after a cold boot with nothing done to it.

**Routing is a separate switch, and it can leave media on the muted speaker.** With the monitor on
DisplayPort *and* a soundbar connected over A2DP, `dumpsys audio` showed media preferred to the built-in
speaker — the one output this fault silences — so both sinks looked broken at once when neither was.
Measured on 2nd December 2026: media was on `type:hdmi` at 17:29:26, the soundbar's A2DP link went
`CONNECTED → DISCONNECTING → DISCONNECTED → CONNECTING → CONNECTED` between 17:29:41 and 17:30:31 (the
drop carries `Active Device Changed: null for profile: A2DP` and ACL reason 22, terminated by the box),
and by 17:31 the strategy read `type:speaker`. The switch needs no root and no UI:

```
cmd audio get-connected-output-devices            # [BUILTIN_SPEAKER, BLUETOOTH_A2DP, HDMI]
cmd audio get-current-output-device               # BUILTIN_SPEAKER — what you actually hear
cmd audio set-preferred-output-device HDMI        # or BLUETOOTH_A2DP; AUTO hands it back to the policy
```

It applies to the running stream: the change landed mid-playback, `mIsPlaying` stayed true and the audio
was audible at once. The pinning is runtime-only, so it does not survive a reboot. Two UI paths look like
they do this and do not — the Quick Settings tile that names the connected device opens the Bluetooth
card, and the Sound sheet's "Play … on" row is not clickable.

```
adb shell 'grep -E "Converter: stream" /proc/asound/card0/codec#0 | sort | uniq -c'
# 3   Converter: stream=0, channel=0        <- every converter parked: silent
# 2   Converter: stream=1, channel=0        <- after a HAL restart
```

**Workaround, and it needs root.** `adb shell` cannot restart the HAL: `audioserver` runs as uid
`audioserver`, so `killall audioserver` from `shell` answers `Operation not permitted`, and `adb root` is
refused on this production build.

```
adb shell 'pidof audioserver'      # 5277
adb shell 'kill -0 5277'           # /system/bin/sh: kill: 5277: Operation not permitted
adb root                           # adbd cannot run as root in production builds
```

With a KernelSU grant (the kernel reports KernelSU, and `me.weishu.kernelsu` is installed when
`KSU_MANAGER=1`) the repair for the session is one command, after which the converters move to `stream=1`
on the next playback. Without a grant the workaround is a reboot, which clears the symptom for that boot
and not the cause — or nothing at all, if init restarts `audioserver` by itself as it did on 4th December.

```
adb shell 'su -c killall audioserver'
```

**The 29th-November image did not automate it; the 7th-December build does.** `gbos.cfg` carries
`LIDLESS_AUDIO=auto` and `hook.sh` builds a `gbos_lidless_audio` service, and this build also ships the
script that service runs: `gbos/audio/lidless_audio.sh` is in the image, the installer copies it to
`/postinstall/gbos/audio/` with a per-file `ok`, and the service runs it once per boot — waiting for
`sys.boot_completed`, settling 20 s, and restarting `audioserver` only if no converter is streaming, which
is what `auto` means on a machine with no lid switch. The kernel half is still missing (the extracted config
has no `CONFIG_INPUT_GBOS_VIRTUAL_LID`), so the restart is the mechanism that runs. Earlier versions of this
edition said the automation existed as plumbing only; that described the previous build.

**On a fixed image** — kernel with `CONFIG_INPUT_GBOS_VIRTUAL_LID`, `audio/lidless_audio.sh`,
`LIDLESS_AUDIO=auto` — nothing needs doing. To check a stick: `/sys/class/switch/` should list a lid,
`/postinstall/gbos/audio/lidless_audio.sh` should exist, and a `Lid closed` line in the boot log means the
fix is not active.

**Not proven.** The causality is inferred. Every boot captured during the diagnosis was silent with all
converters at `stream=0` and sound followed the restart each time, but no controlled boot was run without
the restart, and the first HAL instance's own log was lost to logcat's ring buffer. Boot 8 is the only
boot with before/during/after captures — its `codec0.txt` holds five `Converter: stream=0` tags and no
`stream=1`, taken while playback was reported as running; boots 9 and 10 carry the same card and codec
inventory (`ALC3234 Analog`, three HDMI PCMs) but no counter captures. The mechanism was first seen on
an OptiPlex 7040, so this Micro is a different data point rather than a replication, and
`LIDLESS_AUDIO=auto` has never actually run here. The 4th December boot is the case that needs no manual
restart at all, and it is also the case where `audioserver` did not survive its own start-up: three
`onAudioServerDied` at 14:07:31, no tombstone under `/data/tombstones`, and none of that first instance's
own log lines in the ring buffer. Why it died is unknown, and whether its death is what left the codec
awake is an inference of the same kind as the rest of this section, not a measurement.

### 2.2 No battery, so Android reads 0% and unplugged

**Symptom.** `dumpsys battery` reports `present: false`, `level: 0`, with AC, USB and wireless all false,
while the box is on mains. The HAL logs the same pair every 30 seconds:

```
Failed to read smart battery info from ec-executor: '-2: Failed to initialize EC device:'
Battery Debug: Level=0% Status=1 CurrentUA=0 AC=0 USB=0 PluggedIn=0
```

Settings shows 0%, Play services complain that `RequiredBatteryLevel is missing`, and the health HAL's
`CriticalBattery` path sits one step from a shutdown.

**Cause.** A desktop has no ACPI battery, so `/sys/class/power_supply` holds nothing the health HAL
recognises, and Android treats the result as a flat, unplugged pack.

**Never probe it with a `dumpsys battery set` call.** It returns `DEAD_OBJECT` from the battery
service within seconds, takes system_server with it and powers the box off; a pack made to read empty took
this machine down with `ro.boot.bootreason=shutdown,battery`. Read battery state with plain
`dumpsys battery` only.

**Workaround.** Give Android a pack to read: an init service on `post-fs`, before the HAL class starts,
builds a tmpfs holding a `battery/` supply and an `AC/` supply and bind-mounts it over
`/sys/class/power_supply`. It is seeded high and on mains, because the first read is the one the HAL acts
on. This is not a kernel module and not `test_power`: it is `gbos/fake_battery.sh` plus the
`FAKE_BATTERY*` keys in `gbos.cfg` ([section 4](#s4)).

```
AC powered: true   present: true   level: 90   status: 2 (charging)   technology: Li-ion
```

Two consequences worth knowing. The mount hides every other supply, so the Logitech receiver's mouse
battery disappears from Android — cosmetic, but it looks like a regression. And the values are file
contents, so the pack can be driven at runtime (`echo 55 >/sys/class/power_supply/battery/capacity`)
without touching the framework.

**Not proven.** The fake battery is cosmetic. It gives Android a plausible pack; it does not add power
management, battery-life reporting or a real charge curve.

### 2.3 Sleep and wake assume a laptop

**What it does here.** The idle path is ordinary Android: after `screen_off_timeout` the box enters
`Dreaming` and runs the photo screensaver. Suspend itself is s2idle only with Block Sleep enabled — with it
switched off the firmware advertises S3 and the kernel picks `deep`, which the Block Sleep paragraph below
covers.

**Workaround, and USB wake is what makes sleep usable.** On a stock image the display-off suspend powers
the xHCI ports down a moment after it settles, so a keypress never reaches the kernel and only the chassis
button wakes it. `usb/wake_on_suspend.sh` (service `gbos_usb_wake`, `USB_WAKE=auto`) writes `enabled` to
`power/wakeup` and `on` to `power/control` on every USB device **and interface**, plus the xHCI
controllers, after which a keypress on the wired keyboard resumes the box: `PM: suspend entry (s2idle)` →
`exit`, and `suspend_stats/success` moves 0 → 1.

**Keep Block Sleep enabled in the BIOS.** With it off the firmware advertises S3, the kernel selects
`deep`, and with every GPE (ACPI general-purpose event) disabled the next sleep is a one-way trip — the box leaves the network about
five seconds after the keypress and needs a 5–10 second hold of the power button. [Section 6](#s6) has
the recovery steps for a box that has already taken that trip.

**Bluetooth cannot wake this box yet.** On screen-off Android enters `SuspendedState` with
`bluetooth.power.suspend.disconnect_acl.enabled=true`, so the ACL link is dropped and a Bluetooth mouse
or keyboard has no link left to wake from. The `persist.bluetooth.power.suspend.*` overrides only seed
values at the next boot, and the stack reads them when Bluetooth starts — so a `getprop` reading `false`
beside a state machine still saying `Disconnect ACL on suspend=true` means Bluetooth has not been
restarted, not that the setting failed. Until that path is reworked, treat Bluetooth as a wake source
that does not exist.

**The screensaver starts; the panel going dark is a separate thing, and nothing here does it.** Two
mechanisms get called "the screensaver" and only the first is in the image. With `screensaver_enabled=1`
the idle timeout enters `Dreaming` and runs the photo dream — that works: the dream starts on its own,
PowerManagerService holds the display for as long as the dream runs, and when the photo dream finishes
itself the box returns `AWAKE` with `WAKE_REASON_DREAM_FINISHED`, so the sequence is photos, desktop,
photos, panel lit all night, with no wake lock to find. Darkening is the second mechanism, and no
framework path does it after a dream: the panel stays lit until `screen_off_timeout` or a key. The only
darkening that was measured here came from outside the box — a systemd timer on the Linux host firing
`keyevent 223` over adb after a dwell — and that timer is `disabled; preset: enabled`, `inactive (dead)`,
so the box does not darken itself today.

**Stopgap for an image without the USB arming service** — keep the box out of sleep while on mains, and
undo both once the service is installed, or the box never sleeps at all:

```
adb shell settings put global stay_on_while_plugged_in 7
adb shell settings put system screen_off_timeout 2147483647
```

**Not proven.** The wake test covers the wired keyboard only; Bluetooth is a separate path and, as above,
not working.

```{details} Evidence — suspend entries, in numbers
On the 29th November stick the boot log holds seven s2idle entries that each exited within 20–40 ms, plus
one `freezing user space processes aborted ... 805 tasks refusing to freeze`. Those are normal `EBUSY`
(device or resource busy) aborts on a desktop with services holding wake locks, not a broken suspend path — collected here so the
numbers stop being mistaken for faults in this chapter.
```

## 3. Window management

This is a desktop build: `ro.build.characteristics=desktop`, the root task is `Desk` in freeform mode,
the desk is 3840×2160 at density 320 on the external monitor. Every app opens as a freeform window with
a caption — title, then minimise, maximise/restore and close. The checklist items above link here; this
table is the whole of what was measured.

| Action | Works | How it behaves |
|---|---|---|
| Snap left or right half | yes | drag the caption to a screen edge; exact halves with a 16 px gutter |
| Maximise / restore | yes | the caption button; full width, taskbar auto-hides |
| Maximise by double-click | yes | with a real mouse; two injected taps on the same caption do nothing |
| Restore a snapped window | yes | returns the window to the size and position it held before it was maximised — after a snap, that is the full-width snapped frame |
| Minimise | yes | the task moves to the minimised desk and focus drops to the window underneath |
| Task switcher | yes | `input keyevent 187` gives one desk card with per-window close buttons, not phone recents |
| Meta+arrow snap | no | an injected `META_LEFT`+`DPAD_LEFT` on the focused maximised window changed nothing |
| Resize by dragging a corner | yes | with a real mouse; injected touch does nothing, `am task resize` works |
| Drag text or files between windows | yes | owner-confirmed at the box on 2nd December 2026; no adb path, since the drag carries a pointer source |
| Right-click menus, hover states, Shortcuts Helper | yes | owner-confirmed at the box on 2nd December 2026: the context menu opens, hover repaints, and the helper lists the bindings — all pointer affordances, so nothing here is an adb read-out |
| Second instance via `am start` | no | a second launch reuses the top-most instance — the desk's own multi-instance control is the only way to get one |

Five of these rows are the owner's rather than adb's — the caption drag that snaps, the edge or corner drag
that resizes, the double-click that maximises, the drag that carries text between windows, and the
right-click menus, hover states and shortcuts helper — because `input` injects the touchscreen source and
cannot produce a pointer. Everything else here was read over adb, and section 1's rows carry the same
daggers as these rows.

One trap worth knowing: a drag that lands on the wrong window scrolls that window instead of snapping the
one you meant. Confirm `mCurrentFocus` names the target package before dragging.

## 4. gbos.cfg reference

The keys the image actually reads, with the default in the shipped file and whether this machine has
proved it. The Effect column says what each **value** does, not only what the default does. Everything
here is edited on the stick and takes effect at the next boot from it.

| Key | Default | Effect | Verified here |
|---|---|---|---|
| `MODE` | `ask` | `ask` shows the boot menu (live, install or update, boot the installed system) and waits; `live`, `install` or `boot` picks that entry without asking | yes — menu appears, install and boot both used |
| `SHELL_AT` | `none` | `early` or `pre_android` drops to a root shell during boot; `none` is normal | no |
| `LOAD_I915` | `auto` | `auto` coldplugs the graphics driver by hardware match, `1` forces it, `0` disables it | no |
| `LOAD_WIFI` | `0` | `1` loads the Intel Wi-Fi driver from the stick; `0` is written to do nothing, and on this image it does nothing — `HWDETECT` loads the driver either way | **no — Wi-Fi loads with `0` set** |
| `EXTRA_SLEEP` | `0` | seconds to pause before handing over to Android init; `0` is no pause | no |
| `DENSITY` | `auto` | dpi; `auto` scales from the resolution, unset is Google's stock 260 | yes — 320 here |
| `RESOLUTION` | empty | render smaller than the panel and scale up; empty is native | no |
| `REQUIRE_AVX` | `1` | stop with a message if the CPU lacks AVX2 rather than panicking in init | yes — the 9700 has AVX2 |
| `GPU_SOFTWARE` | `auto` | SwiftShader when no Intel GPU is present | n/a — i915 bound |
| `GPU_VULKAN` | `auto` | pick RADV or SwiftShader on an AMD GPU | n/a |
| `HWDETECT` | `1` | detect the machine at boot and load matching drivers from `gbos/modules` | yes — `hwdetect.txt` every boot |
| `DEBUG_LOGS` | `0` | rotating logcat, KMS debug and delayed audio/display/AI diagnostics | yes — 1 on the diagnostic boots, which is why boot 8 is the one with counters |
| `LIDLESS_AUDIO` | `auto` | restart the audio HAL once the boot settles; the 7th-December build ships the script, and `auto` runs it only where no lid switch exists | partly — wiring and the lid decision checked, audibility not yet measured ([section 2.1](#s2-1)) |
| `USB_WAKE` | `auto` | wake-enable every USB device and interface plus the xHCI controllers | yes — keypress wakes the box |
| `USB_WAKE_ALARM` | `0` | also arm an RTC wakealarm so a suspend test cannot strand the machine | no |
| `FAKE_BATTERY` | `auto` | bind-mount a tmpfs battery and AC supply over `/sys/class/power_supply` | yes — [section 2.2](#s2-2) |
| `FAKE_BATTERY_LEVEL` | `90` | seeded capacity; keep it high, or the health HAL's `CriticalBattery` path moves toward a shutdown | yes |
| `FAKE_BATTERY_STATUS` | `Charging` | seeded status | yes |
| `FAKE_BATTERY_AC` | `1` | AC supply online | yes |
| `KSU_MANAGER` | `1` | install the KernelSU manager app on first boot | yes — `me.weishu.kernelsu` present |
| `SENSOR_HAL` | `1` | Latitude 7320 accelerometer/light-sensor trial, DMI-gated | n/a |
| `INSTALL_DISK` | commented out | name the disk to install to when there is more than one internal disk | no |
| `GBOS_INSTALL_MODE` | commented out | pre-answer dual-boot vs clean | no |

## 5. Play certification and phone pairing

The Store and Google account sync work without certification; what certification gates is the Play
Protect banner, Play Integrity verdicts, and DRM-dependent apps.

- **The box is uncertified, and the retest is blocked at its first step.** Play Store's About screen reads
  "Device is not certified" (re-read on 6th December 2026), and the registration cannot be attempted,
  because the GSF ID it asks for is unreadable here: GMS 26.48.31 refuses third-party access and logs
  `GservicesPersistence: Package … is not approved to access the device ID` for two independent Device ID
  apps (one printed `GSF ID: Unknown`), Store About prints no ID, `gservices.db` is root-only and there is
  no `su`. A KernelSU root grant is the only route left.
- **`android_id` is neither per-user nor the GSF ID, and it is app-scoped.** `settings --user N get secure
  android_id` gives a per-user value, and since Android 8 the ID is also scoped to the app's signing key —
  three reads on 6th December returned `74b2a9c2ff3004f3` (`shell`), `8b9924a4aaaaa20b` and
  `19a3f6d8808c30107` (two Device ID apps). Registering one of those, as the first attempt did, was
  meaningless: the GSF ID is a different number entirely.
- **`content query --user N` is not authoritative here.** On this build the flag is ignored, so the same
  key can print user 0's row whichever user you pass. Use `settings --user N get ...` for values.
- **Do not use the Store's in-app "Fix device issue".** On Store 54.x it only offers a user factory
  reset and no longer prints the GSF ID.
- **Phone pairing does not complete.** The QR code opens the phone's own pairing toggles and the 7070
  never answers; pairing was retried after the certification attempt with logcat running and still
  stalled. Treat it as unfinished rather than as a bug with a known cause.

Scope, so certification does not read as more than it is: registration would flip the banner. It would not
change what the Store installs today, since installs and updates already work uncertified. It would not make
the build CTS-passing or Google-signed, so Play Integrity
verdicts — banking apps, some DRM playback — would still fail. Measured on 2nd December 2026 with the
box uncertified, the API returns `UNEVALUATED` in every field, `appRecognitionVerdict` included, so the
certification path would have to clear that as well as the banner.

## 6. Recovery

- **Sleep that does not come back.** Hold the power button 5–10 seconds, then check the BIOS setting from
  section 0: S3 with no armed wake source is the usual cause, and `Block Sleep` must be enabled —
  [section 2.3](#s2-3) has the reason.
- **A failed or interrupted update.** The installer writes `super.img` into the GBOSSYS partition and
  verifies it file by file; an interrupted run leaves a half-written system image. The way back is a
  stick, not a key command: boot the stick (the live entry always works, writes nothing) and re-run the
  installer, either updating to the same build again or installing clean. There is no user-visible
  "boot the other slot" — the disk carries the virtual A/B layout, but the installer writes both boot slots
  and manages the system image on GBOSSYS instead of ever switching between them, so a rollback means the
  previous stick.
- **Keep the previous stick.** It is the only rollback image this machine has.
- **Nothing that needs root is recoverable from adb.** If a change needs `su`, it needs a stick boot or
  a KernelSU grant first; see [the `adb root` row](#adb-root) in the checklist.

## Appendix A. Device and desktop detail

The measurements that do not change a decision, kept out of the prose above.

- **CPU**: i7-9700, 8 cores / 8 threads, 3.0 GHz base. PL1 65 W, PL2 100 W (RAPL `long_term` /
  `short_term`), with a 7.99 s PL1 time window. Dell's own Micro spec lists both the 35 W T-series parts and
  the 65 W ones, so the i7-9700 at 65 W is an official option rather than a swapped chip, and the PL1/PL2
  read-out is what confirms this unit is the 65 W build. Retail units most often ship with the T-series, so
  copy these numbers to another Micro only after reading its own RAPL limits; the board evidence (part
  `0Y3R3K`) says 7070 MFF, and the CPU is what the firmware and `/proc/cpuinfo` report.
- **Thermal**: two zones only, `pch_cannonlake` (42 °C at idle) and `iwlwifi_1` (33 °C). No coretemp,
  no acpitz (`CONFIG_ACPI_THERMAL` is not set), no DPTF tables in the firmware, no IPMI device.
- **Caption geometry**: the three caption buttons sit about 88 px apart, which is close enough that
  aiming at restore and hitting close is easy. Zoom the corner before tapping it.
- **Taskbar**: a 194 px navigation-bar window; it auto-hides when a window is maximised.
- **Minimised tasks** land in a separate minimised desk (`MinimizedDesk_6`), `visible=false`; relaunching
  the app or picking it in Overview brings it back.
- **Task ids change on relaunch**, so match windows by package name, not by id.
- **Virtual A/B**: `boot_a`/`boot_b`, `init_boot_a`/`init_boot_b`, `vendor_boot_a`/`vendor_boot_b`,
  `super`, `vbmeta_a`/`vbmeta_b`; `ro.build.ab_update=true`, `ro.virtual_ab.enabled=true`, booted slot
  `_a`, `verifiedbootstate=orange`.
- **Codecs**: hardware store — `c2.cros-codecs.vaapi.{avc,hevc,vp8,vp9}.decoder` (secure for avc, hevc
  and vp9), encoders for avc and hevc; software store — `c2.android.av1`, `vp9`, `vp8`, `hevc`, `avc`.
  No AV1 hardware path.
- **Bug-report hygiene**: the `.sha256` beside the image describes the image only until something boots
  it. Booting the build artifact in a VM writes `gbos/logs/boot-N/` into its volume and silently changes
  its hash, so boot a copy and re-hash before flashing.


## Appendix B. Measurements behind the checklist

The three checklist rows whose evidence did not fit on one line. Each checklist row carries the verdict
and links here; every figure below was measured on this machine.

### B.1 Ethernet to Wi-Fi failover, 1st December 2026

A device-side logger fetched this host over HTTP and recorded which local address each connection
sourced, so every sample names the transport in use. Its loop is `curl -m 3` then `sleep 2`, which is why
a probe that hangs stretches the gap between samples to about 5 s.

| When | What happened |
|---|---|
| 14:54:22 | last wired sample: HTTP 200, sourced `eth0` |
| 14:54:24 | the probe that started here died on its own 3 s timeout; the loop slept 2 s |
| 14:54:29 | first sample to source `wlan0`; from here it never failed again — 12 consecutive 200s, 4.0–9.9 ms |
| 14:55:39 | cable back: carrier up, one bounce as it renegotiated |
| 14:55:43 | DHCP back |
| 14:55:45 | default route returned to `eth0`; no request failed across those samples |

One lost request, about 5 s without a working path, counted from the lost probe's start. The counter pair
afterwards reads `carrier_up_count` 3 and `carrier_down_count` 2 — the boot edge, the pull, the re-seat
and one renegotiation bounce; an earlier printing of both as 3 was a transcription slip. Wired latency is
~2.2 ms against 4–10 ms over Wi-Fi.

`adb` fails over with the data path: its transport on the `eth0` address died with the link and a fresh
one on the `wlan0` address took over — the same mechanism, seen from the debug channel. That run's sampler
log was not kept, so the seconds above are the session record; the cadence is the part that can be
re-derived.

The Wi-Fi-off half: 64 of 64 HTTP 200s at a 2.59 ms mean over 2 min 10 s with `eth0` holding its lease,
exactly as before. Nothing moved because Ethernet was already the default, which is the point — the wired
path is independent of Wi-Fi. The reverse is not symmetric for `adb`: switching Wi-Fi off takes the TLS
`adb` listener with it, so that direction can only be observed from a device-side logger, never driven over
`adb`.

### B.2 Multi-user: Wi-Fi, Bluetooth and audio, 2nd December 2026

Wi-Fi is one client-mode manager for the whole box. Under user 11 `cmd wifi status` read the same SSID
(withheld, as the addresses are) on the same BSSID, the same LAN address (withheld) and `Supplicant state:
COMPLETED`, and `cmd wifi
list-networks` listed the same saved network in both users. The status line differs in one field only: user
10 reported `Security type: 2` (wpa2-psk) and user 11 `Security type: 4` (wpa3-sae), the two entries of
this transition-mode AP, so which saved entry a user holds is per-user while the association underneath is
shared.

Bluetooth pairing is device-wide: `State: ON` and `Bonded devices: 2` under both users, the pairing
database sitting outside the per-user store.

Audio is one `AudioService` (pid 2516) over one `audioserver`, and its `STREAM_MUSIC` block read
identically under both — `Current: 2 (speaker): 8, 80 (bt_a2dp): 11, 400 (hdmi): 15, 40000000 (default):
5` with `Devices: hdmi(400)`.

An app in user 11 was not part of that: the account holds no configuration of its own, so what the tick
rests on is that there is no per-user variant of the path at all, under an app or above it. The K780's ACL
dropped at the switch and had not returned when the box was left unattended, which is not attributable
either way: the keyboard drops its own link when idle, and its log earlier the same day shows a
`reason:22` disconnect followed by a reconnection four seconds later.

### B.3 WPA3, 1st December 2026

At 19:51 a scan found a single BSSID on 5500 MHz advertising `[RSN-SAE-CCMP-128][ESS][MFPR][MFPC]` — no
PSK left to fall back to at that moment — and the box came up on it: `cmd wifi status` read `Security
type: 4` (SAE) with `Supplicant state: COMPLETED`, `dumpsys wifi` gave `mCandidateSecurityParams … KeyMgmt:
SAE, RequirePmf: true`, and the connection event was `networkType=TYPE_WPA3` with `connectionResult=1` in
321 ms. It carried traffic: `iw dev wlan0 link` read 5500 MHz, 866.7 Mbit/s, VHT-MCS 9, 80 MHz, and a
`curl --interface wlan0` of this page returned 200. The AP has since been returned to WPA2/WPA3 transition
mode (`[WPA2-PSK][RSN-PSK+SAE][ESS][MFPC]`) and the box sits on WPA2-PSK again at 1733 Mbit/s, so this is
a completed test rather than the steady state. The two attempts during the changeover failed
(`AUTHENTICATION_FAILURE` on the first, `ROAM_TIMEOUT` after 15 s on the second), so expect a retry or two
right after a mode flip.

## Changelog

- **6.57 — 8th December 2026.** Mirrors the record's 7.37: the boot gap is stated as 2.4 s (the stages leave that
  much of the 19.9 s total) rather than 1.7 s, and the Toshiba stick is 28.9 GiB to match the table. Tally
  unchanged: 44 of 74, 59 %.


- **6.56 — 8th December 2026.** Mirror of the record's 7.36 review pass, on this page's own copy of the same
  claims: the boot breakdown said Android took 5.5 s where 19,859 − 16,365 is 3.5 s and left the remaining
  ~1.7 s unaccounted for; the USB row carried a ✅ over an untested FAT32, which now sits outside the verdict;
  and the Not-tested list still offered printing and wall power, both measured today, while missing the
  certification test — 12 becomes 11 and matches the record's ☐ count. Tally unchanged: 44 of 74, 59 %.


- **6.55 — 8th December 2026.** Carries the record's 7.34 correction: the CPU is an **i7-9700**, 8 cores, PL1 65 W —
  not the i5-9500T briefly written into the power measurement — and the 88.48 W figure is six of the eight cores,
  with the flattening under load being the RAPL limit rather than a thermal one. ✅ 44 proved · ⚠ 5 partial ·
  ❌ 10 known failures · ☐ 11 not tested — 44 of 74 pass, 59 %.
- **6.54 — 8th December 2026.** Two ticks in one evening. Printing to the LAN's Canon TR4600 over IPP — discovered
  by the desktop print service, one colour A4 page, `state=3` to `state=5`, confirmed on paper. And wall power
  measured with an in-line meter: 2.59 W suspended, 15.12 W idle awake, 56.41 W at three cores, 88.48 W at six of
  the eight, 95.98 W with a 1 GiB write on top. 43 of 74 becomes 44 of 74, 58 % → 59 %.
- **6.52 — 8th December 2026.** Adds the cadence to the upgrade ceiling: the three `lapis` recovery images so far
  appeared 5th October, 6th November and 3rd December 2026 — monthly, each about a cycle behind the update it
  belongs to — so `301.R2` is a January prospect rather than something to wait on this week. The guide carries
  the same dates as a table. No verdict changes: ✅ 42 proved · ⚠ 5 partial · ❌ 15 known failures · ☐ 12 not
  tested — 42 of 74 pass, 57%.
- **6.51 — 8th December 2026.** Two build numbers in the 6.50 engraving were misread off the photograph and are
  corrected: the box was on 16693588 (not …580) and the stick carries 16833189 (not …189 with a 6), so that
  update was an ordinary move upward. The upgrade block also gains the ceiling it was missing — this image is
  `CL3B.260622.286.R2`, incremental 16833189, security patch `2026-11-01` (read from `/system/build.prop`
  inside `super.img`), Google's December release `17.CL3B.260622.301.R2` cannot reach the box (no OTA client)
  and cannot be rebuilt yet (no public `lapis` recovery above 286.R2). No verdict changes: ✅ 42 proved ·
  ⚠ 5 partial · ❌ 15 known failures · ☐ 12 not tested — 42 of 74 pass, 57%.
- **6.50 — 8th December 2026.** The upgrade block gains the photograph of the installer mid-update — choice 1
  taken, `Installed: 16693580` against `stick: 16633189`, and the component list — and the copy sentence now
  matches that screen: the previous boot logs come across first, then `super.img`, `super.layout` and the ten
  component directories including `thermal/` and `display/`. No verdict changes: ✅ 42 proved · ⚠ 5 partial ·
  ❌ 15 known failures · ☐ 12 not tested — 42 of 74 pass, 57%.
- **6.49 — 8th December 2026.** Adds the upgrade path as its own block in 0.3: the stick-only route, what mode
  1 copies (`kernel`, both boot slots, all nine `gbos/` directories) and what it leaves alone (`/data`,
  accounts, apps), the 1172 s measured on 8th December with the 7th-December build, the three strings that
  look like refusals, and the three reads (`ls /postinstall/gbos/audio`, `getprop init.svc.gbos_lidless_audio`,
  a fresh `boot-N`) that show the new tree landed. The guide grows the same material as section 4.1. No
  verdict changes: ✅ 42 proved · ⚠ 5 partial · ❌ 15 known failures · ☐ 12 not tested — 42 of 74 pass, 57%.
- **6.48 — 8th December 2026.** Brings this edition level with the 7.12 record and 7.10 guide, and corrects a
  sentence that had gone false. The lid-less audio automation stops being "plumbing only": the 7th-December
  build ships `gbos/audio/lidless_audio.sh` (3638 bytes), the installer copies it to
  `/postinstall/gbos/audio/` with a per-file `ok`, and `hook.sh`'s `gbos_lidless_audio` service runs it once
  per boot — waits for `sys.boot_completed`, settles 20 s, restarts `audioserver` only when no converter is
  streaming — so on a machine with no lid switch the HAL restart now happens unattended. The kernel still has
  no `CONFIG_INPUT_GBOS_VIRTUAL_LID` (zero occurrences in the config extracted from `BOOTX64.EFI`), so
  `auto` is the branch that fires. That build also carries `wake_on_suspend.sh` and `fake_battery.sh`, both
  already described here. No verdict changes, so the tally stands: ✅ 42 proved · ⚠ 5 partial · ❌ 15 known
  failures · ☐ 12 not tested — 42 of 74 pass, 57%. The host-side checks that back the wiring (image hash,
  FAT, source-versus-image parity, `sh -n` over 30 scripts, the three `hook.sh` gates, lid detection, the
  fake pack, USB wake arming) are tabulated in Appendix C of [the test record](gbos86-7070-micro-test-record.html).
- **6.47 — 6th December 2026.** `Where the ~30 s boot stall comes from` ☐ → ✅: there is no stall in the image.
  Two boots — a cold power-on and an `adb reboot` — were traced through stage0, hwdetect, `hook.sh` and
  Android, both reaching `boot_progress_enable_screen` at 19.9 s with every checkpoint within 0.2 s. The 5.0 s
  at the front is stage0's deliberate wait for a GBOS volume, 4.8 s is hwdetect binding a 425-module tree with
  three coldplug passes, 4.2 s is `hook.sh`, 5.5 s is Android; the rest of a ~30 s power-on is firmware POST,
  which the image cannot measure or shorten. Not tested 13 → 12, and the headline moves. Tally: ✅ 42 proved ·
  ⚠ 5 partial · ❌ 15 known failures · ☐ 12 not tested — 42 of 74 pass, 57%.
- **6.46 — 6th December 2026.** Brings this edition level with the 7.10 record and 7.8 guide. Two verdicts
  move: `USB sticks` ⚠ → ✅ (a 28.9 GB Toshiba stick written as one exFAT partition took the 6.25 GiB gbOS86
  image, vold mounted it with `fsck.exfat` `Check OK`, and Files copied the whole file to internal storage
  where its sha256 read back identical to the source — a >4 GiB file read end to end; FAT32 is still untested
  and HFS+ still refused) and `The rest of the wake` ☐ → ✅ (an 81 s suspend woken by a keypress came back with
  Wi-Fi re-associated on its own in ~7 s, the display at mode 43, Bluetooth on with both bonds intact, Ethernet
  at 1000 Mb/s and no reboot, while the wireless-debugging port moved 41631 → 34105 and the stale transport
  hung). Section 5's certification bullets are corrected to what the box now shows: GMS 26.48.31 refuses apps
  the GSF ID, `gservices.db` is root-only and there is no `su`, and `android_id` is app-scoped — so the earlier
  registration could not have worked whatever value it used. The summary's Broken count reads (15), which is
  what the markers give. Tally: ✅ 41 proved · ⚠ 5 partial · ❌ 15 known failures · ☐ 13 not tested — 41 of 74
  pass, 55%.
- **6.45 — 5th December 2026.** Brings this edition level with the guide and record pair rather than leaving it
  frozen at 6.44. Four verdicts move: `Alerts from the background user` ⚠ → ✅ (two posts into user 0 eight
  seconds apart silent, while posts from user 10 on the same channel chirped either side), `Auto-switching
  between headphones, speaker and Bluetooth` ❌ → ⚠ (the jack works both ways mid-stream; Bluetooth still does
  not), `USB sticks FAT32 and exFAT` ☐ → ⚠ (exFAT mounts, reads, writes, ejects and survives a pull; FAT32
  untested), and the Wi-Fi row stops presenting one channel as the state. Tally: ✅ 39 proved · ⚠ 6 partial ·
  ❌ 15 known failures · ☐ 14 not tested — 39 of 74 pass, 53%.
- **6.44 — 5th December 2026.** Review pass. The tally moves, for the first time since 6.37:
  `Second monitor` goes ✅ → ⚠, because the row grades a feature whose attach and detach path hung this box
  twice on 3rd December, which is what ⚠ means by this page's own legend; 6.41's ✅ was the owner's call
  against it. `38 of 74` — ✅ 39 → 38, ⚠ 4 → 5, ❌ 16, ☐ 15, and the summary's Partial paragraph now names
  four subjects instead of three, the screensaver having been missing from it since 6.30. Three rows gain a
  dagger they always needed — wired analog audio at boot (heard), the second monitor (seen, and its Settings
  screen owner-checked) and two displays at once (owner-checked) — so the count is 25 and the evidence note
  reads 7 + 12 + 6. Two corrections, both re-read on the box on 5th December 2026: `ethtool eth0` lists
  `Supported link modes` and `Advertised link modes` ending at `1000baseT/Full`, and the far end advertises
  it too, so the earlier "controller advertises up to 10 GbE, the switch is the ceiling" was wrong at both
  ends — the I219-LM has no 10 GbE mode, and 117.6 MB/s is 94% of the NIC's own line rate. And
  `ls /sys/class/drm` lists one device, `card1`, with six connectors, so the `card0-DP-*` prefix in the
  display rows was stale: the `card0` some boot captures carry holds only `card0-Unknown-1`, the firmware
  framebuffer before `i915` binds. Contradictions: a blank tty during the installer's verify is the normal
  state there, not evidence of power loss; the `LOAD_WIFI` row's Effect column stops claiming a behaviour its
  Verified column denies; the update row grades the stick path that works instead of an absence as a pass;
  the Power row loses an uncited brick rating; and Appendix A stops implying a 65 W part is off-spec for this
  chassis, which Dell's own Micro table contradicts. Clarity: section 2.1 puts the falsification test beside
  the cause rather than 300 words after it. Structure: the nine window rows are one line each with the table
  as the record, and this changelog keeps the last four versions in prose and folds 6.40 back to 6.13 into a
  table. Mechanical: B.1–B.3 gain anchors and contents entries, inline code wraps on a phone, every page
  carries a description and a canonical URL, a bullet's anchor marker no longer reaches the committed
  copy, the SSID is
  withheld as the addresses are, the leak gate drops a port pattern the page no longer contains, and a new
  gate fails the build when the headline count and the graded rows disagree.
- **6.43 — 4th December 2026.** `Analog speaker at boot` ❌ → ⚠, and the intro's Broken bullet loses the
  audio clause. The owner reported wired audio working; the re-test agrees. Cold boot at 14:06:48 with a
  plug in the front jack, no `su`, no manual restart: two converters at `stream=1` and `WIRED_HEADPHONES`
  selected at 49 s, `AudioOut_1D` playing with `Suspend count: 0` by 14:09, heard at the box. The 2nd
  December boot was silent with every converter at `stream=0`, so what changed is not the fault but the
  boot: on the 4th, `audioserver` died in start-up and init restarted it 43 s in
  (`AudioService.onAudioServerDied` ×3 at 14:07:31, no tombstone). Tally stays `39 of 74` — ✅ 39, ⚠ 4,
  ❌ 16, ☐ 15 — because a ⚠ is not a pass. Section 2.1 gains the re-test paragraph and the not-proven
  block says what the two boots no longer share.
- **6.42 — 3rd December 2026.** No verdict changes and no change in the tally: `39 of 74`. One fact added
  to `Always-on VPN`, in the row and in section 1.1 — the rig was torn down after the 3rd December runs,
  so `always_on_vpn_app` reads `null` and no `tun0` is up on the box as it serves. The ✅ is left as it
  stands, because it grades what was measured: the setting was enforced and the tunnel came up by itself
  twice. What changes is the tense a reader would otherwise take for granted.
- **6.41 — 3rd December 2026.** `Second monitor` goes ⚠ → ✅, the owner's call: the row grades the feature
  and carries the attach/detach hang as its caveat instead of counting it as a partial. No measurement
  changes — one logical display, the 27 ms hand-over, the brief mirror, the 4117×2400 anisotropy mode and
  both hangs stay in the row in the same words, recovery included. The summary's Partial paragraph goes
  back from three subjects to two. Tally `38 of 74` → `39 of 74`, ✅ 38 → 39 and ⚠ 4 → 3.
| Version | Date | What changed |
|---|---|---|
| 6.40 | 3rd December 2026 | `Second monitor` ✅ → ⚠ on the attach/detach hang; `38 of 74` |
| 6.39 | 3rd December 2026 | Second display: built-in comes up first, the hand-over follows the session, one output driven at a time |
| 6.38 | 3rd December 2026 | USB-C DP Alt Mode ✅ on a real panel; `Two displays at once` ❌ added; `39 of 74` |
| 6.37 | 3rd December 2026 | Always-on VPN ⚠ → ✅, enforced at user unlock and measured twice; the shell-side tunnel proof corrected as a LAN false positive; resets attributed to `adb reboot` |
| 6.36 | 3rd December 2026 | Review pass: three long measurement reports moved to Appendix B, the spec table listed, terms expanded, daggers reconciled at 22 |
| 6.35 | 2nd December 2026 | Multi-user Wi-Fi, Bluetooth and audio ✅ on the owner's call; `36 of 73` |
| 6.34 | 2nd December 2026 | The multi-user row carries its measurement and stays ☐ for the app-level half |
| 6.33 | 2nd December 2026 | Shortcuts Helper, right-click and hover ✅; the window table gains the row; 22 daggers |
| 6.32 | 2nd December 2026 | Drag and drop between windows ✅; 21 daggers |
| 6.31 | 2nd December 2026 | Desktop Chrome and VNC carry daggers; the dagger rule and the thousands-separator rule stated |
| 6.30 | 2nd December 2026 | Review pass: the screensaver split into two facts, the dagger count reconciled at 18, terms and units normalised, the `adb root` row anchored |
| 6.29 | 2nd December 2026 | Units: `64 GB (2 × 32 GB)` in the caption, fitted capacity as **16 GB** with `MemTotal` beside it |
| 6.28 | 2nd December 2026 | The photo caption is the owner's account of the 64 GB, and the spec row and the check cite it |
| 6.27 | 2nd December 2026 | Memory group added: two slots, Dell's 32 GB rating, 64 GB working in fact; two ☐ checks |
| 6.26 | 2nd December 2026 | Both storage bays recorded, and a ☐ check for whether Android surfaces a second disk |
| 6.25 | 2nd December 2026 | The M.2 2280 slot recorded from Dell's table, with what the kernel cannot see about it |
| 6.24 | 2nd December 2026 | Video over USB-C added as ☐; alt-mode sits below the kernel's view |
| 6.23 | 2nd December 2026 | The photo replaced with the owner's render, and the alternative text made to describe it |
| 6.22 | 2nd December 2026 | The figure capped at 600 px, the closest to pixel parity the source allows |
| 6.21 | 2nd December 2026 | Image captions: `![alt](path "caption")`, so the alt text describes the picture |
| 6.20 | 2nd December 2026 | One spec table at the top replaces four prose bullets |
| 6.19 | 2nd December 2026 | The page opens with a picture of the machine; one figure rule in the renderer |
| 6.18 | 2nd December 2026 | The BIOS audio page answered: neither switch fixes boot silence, and `Enable Audio` off takes DisplayPort audio with it |
| 6.17 | 2nd December 2026 | DisplayPort audio followed through to routing; `set-preferred-output-device`; auto-switch drops to ❌ |
| 6.16 | 2nd December 2026 | HDMI/DP audio ✅ on the owner's own test; boot-time silence narrowed to the analog speaker |
| 6.15 | 2nd December 2026 | The screensaver back to ⚠ on the owner's instruction: the host guard is a caveat |
| 6.14 | 2nd December 2026 | Review pass, nineteen findings: phone pairing ❌, the VPN and background alerts ⚠, five rows daggered |
| 6.13 | 2nd December 2026 | Remote access: Chrome Remote Desktop ❌ for want of an Android host, droidVNC-NG ✅; `34 of 69` |

Earlier versions — 6.12 back to 1.0, from the SAE test and the restructure through the window-management
corrections to the first silent-audio diagnosis — are in the repository's history:
[github.com/barmynon/gbos86-notes](https://github.com/barmynon/gbos86-notes/commits/main).

Published at <https://barmynon.github.io/gbos86-notes/gbos86-dell7070-micro-guide.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and build gates live in that repository.
