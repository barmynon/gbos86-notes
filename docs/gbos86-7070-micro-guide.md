# gbOS86 on a Dell OptiPlex 7070 Micro: the install guide

Getting the image onto the box, the three desktop quirks and their fixes, and the settings that matter.
The measurements behind every claim here are in the [test record](gbos86-7070-micro-test-record.html).

**Document version: 7.44** · 8th December 2026

![OptiPlex 7070 Micro, front three-quarter and rear views: the front carries the power button, audio jacks, one USB-C and one USB-A port; the rear shows the optional port bay above the Ethernet port, four USB-A ports, and two DisplayPort outputs.](assets/7070-front-rear.jpg "The box this page is about. The DisplayPort on the right is the one the BenQ sits on, and the reason its speakers are the audio path that works from power-on — section 5.1.")

This is the guide half of a document that used to be one page. The single-page 6.57 edition at
[gbos86-dell7070-micro-guide.html](gbos86-dell7070-micro-guide.html) stays online unchanged; the checklist,
the appendices and the changelog are in the [test record](gbos86-7070-micro-test-record.html). Image credit:
gbOS86 is the project's build of Google's Googlebook OS — [gbos86.com](https://gbos86.com/) — and this page
is one machine's record of it, not the project's own documentation.

## The short version

- **Works**: the desktop at 4K/60 with snapping windows and drag-and-drop between them, Play Store installs
  and Google account sync, on-device AI, the Bluetooth keyboard, Wi-Fi at 5 GHz and wired Ethernet, waking
  from sleep with a keypress **on the wired keyboard** — Bluetooth comes back with the rest, but it cannot
  wake the box — with Wi-Fi, Bluetooth and the display back within ~10 s of it, clean shutdown,
  reboot and power-on after a power cut, the Linux terminal's Debian VM, remote desktop over VNC, printing a
  colour A4 page to the LAN printer over IPP, a wired Xbox 360 pad and a Bluetooth Pro Controller both
  delivering input, video out
  over USB-C on the rear bay, and a USB stick that mounts as exFAT and reads a 6.25 GiB file back
  byte-identical.
- **Broken** (10): Meta+arrow window shortcuts are not bound; there is no CPU die temperature to read;
  Widevine is a software CDM at L3, so HD streaming caps at SD; Play Integrity answers `UNEVALUATED` in every
  field; NTFS sticks cannot mount; the box drives one display at a time, so there is no mirror or extend;
  `LOAD_WIFI=0` in `gbos.cfg` has no effect; `adb root` is refused; SELinux is permissive; phone pairing never
  completes.
- **Partial** (5): wired analog audio came up audible on three of the four boots measured here and was mute
  on the fourth, with nothing yet distinguishing them ([5.1](#s5-1)); the built-in speaker follows the same
  path; media switches to headphones when they are plugged in and back when they are pulled, but not to a
  Bluetooth sink; the screensaver runs but nothing darkens the panel afterwards ([5.3](#s5-3)); and a second
  monitor works, though attaching or detaching one hung this box twice (the measurements are in the record).
- **N/A** (4): AV1 hardware decode, ADB over a USB cable, a Chrome Remote Desktop host and an SD card
  reader are not things this hardware or the platform can do at all, so they are not gbOS86 failures and
  are not counted against it.
- **Not tested** (11): a webcam, whether a game responds to a controller, the headset mic, Bluetooth audio on
  2.4 GHz Wi-Fi, banking apps, 32 GB and 64 GB of memory on gbOS86 — both need a physical swap, and the 64 GB
  question is about the image rather than the chassis, since 2 × 32 GB already ran here under CachyOS and
  Windows 11 — a second internal disk and dual
  boot, Quick Share, whether module additions survive an update, and a valid certification test.
- **Verdict**: fine as a browser and office-desktop machine, on a trusted network, with the caveats in
  [section 8](#s8). Keep banking and work accounts off it until SELinux is enforcing **and** Play Integrity
  returns a verdict — certification alone flips the Store's banner and no more.

## 1. The machine

| Item | Value |
|---|---|
| System | Dell OptiPlex 7070 Micro (MFF, 1 litre) — `sys_vendor=Dell Inc.`, `product_name=OptiPlex 7070`, chassis type 3 (desktop) |
| Board | Dell `0Y3R3K`, the 7070 MFF board |
| BIOS | Dell **1.35.0**, built 4 September 2025 (`bios_date` reads `09/04/2025`, month first; Dell published it on 15 October 2025) |
| CPU | Intel Core i7-9700, 8 cores and 8 threads, 3.0 GHz |
| Memory | **16 GB** fitted as 2 × 8 GB in two DDR4 SODIMM slots (`MemTotal` 16,071,076 KiB). [Dell's Setup and Specifications](https://dl.dell.com/content/manual51595716-dell-optiplex-7070-micro-setup-and-specifications.pdf) (Rev. A00, Table 4) gives 32 GB maximum, 16 GB per slot; third-party upgrade pages quote 64 GB, and this unit has run 2 × 32 GB under CachyOS and Windows 11 before those modules were removed. The record's 64 GB check is what would settle it on gbOS86 |
| Storage | SanDisk SD9TB8W 256 GB SATA SSD — `sda`, 500,118,192 sectors; one full-size M.2 2280 slot (PCIe 3.0 ×4 or SATA, to 2 TB) and a 2.5-inch bay |
| Graphics | Intel UHD Graphics 630, `8086:3e98`, driver `i915` |
| Ethernet | Intel I219-LM, `8086:15bb`, driver `e1000e` — a 10/100/1000 PHY |
| Audio | Intel HDA `8086:a348` with the Realtek ALC3234 codec, driver `snd_hda_intel` |
| Display | BenQ EW3270U, 3840×2160 at 60 Hz on DP-2; there is no built-in panel |
| Power | PL1 65 W / PL2 100 W as RAPL (Running Average Power Limit) reports them. Dell lists both 35 W T-series and 65 W parts for this chassis, so this is a supported build, not a swapped chip |
| Sleep | `s2idle`, and only with Block Sleep enabled — [section 5.3](#s5-3) |

Every row is read from this machine (`/sys/class/dmi/id/*`, `/proc/cpuinfo`, `/proc/meminfo`, `/sys/block/*`,
`/sys/bus/pci/devices/*`) except where the row cites Dell's table. Three identifiers disagree with the
hardware and are worth knowing before you trust one: the kernel loads `dell_wmi_aio` and registers a
`Dell AIO WMI hotkeys` device on a machine with no built-in panel, SMBIOS type 3 says "desktop" for a
1-litre desktop, and the image's own `ro.product.model` reads `ASUS Googlebook 14` with device `lapis` —
the board this build was assembled for. The board part number is what identifies the chassis.

Three tokens look alike: **gbOS86** is the product, **GBOSSYS** is the partition label the boot path waits
for (`LABEL=GBOSSYS`), and the `gbos.`/`gbos/` names — `gbos.cfg`, `gbos-stage0`, `gbos/audio/` — are the
support tree on the stick.

## 2. Two ways to get the image

**Download it.** [The project's site](https://gbos86.com/) carries prebuilt images on its Downloads & Builds
page; take the one for your
machine class and skip to section 3. Nothing on this page redistributes an image.

**Or build it.** The project's own source tree assembles the image from Google's public recovery image:

```
sh scripts/build-gbos86-image.sh          # ~35 GB free, Docker running, 30-60 min
scripts/flash-stick.sh /dev/sdX           # identity check, sha256, oflag=direct, cmp read-back, fsck.fat -n
```

Those two scripts are **the project's**, in its repository. This notes repository also has a `scripts/`
directory and it does something else entirely — `scripts/build.sh` renders the pages you are reading.

**If you write the stick by hand**, use `oflag=direct`: without it `dd` reports page-cache speed and its own
MB/s line is not the stick. Afterwards `fsck.fat -n /dev/sdX2` must be clean. "File size is N bytes, cluster
chain length is 4096 bytes" for many files means the write was truncated, not that the medium is bad.

One hygiene note: the `.sha256` beside an image describes it only until something boots it. Booting the
build artifact in a VM writes `gbos/logs/boot-N/` into its volume and silently changes its hash, so boot a
copy and re-hash before flashing.

## 3. BIOS, in one list

- UEFI boot, not legacy. **Secure Boot off** — the image is unsigned, and the booted system reports
  `verifiedbootstate=orange`.
- **SATA operation AHCI**, not RAID/Intel RST. RST hides the internal disk from the installer.
- **Block Sleep enabled** — [section 5.3](#s5-3) explains why.
- **VT-x on** (VT-d not needed). Without it `kvm_intel` never loads and the Linux VM has no hypervisor.
- **USB Wake Support on**, **Deep Sleep Control disabled**, so a keypress can bring the box back.
- **AC recovery = Power On.** Set explicitly, this is what makes the box return by itself after a power cut.
- **Audio: leave the integrated controller enabled.** The page carries `Audio` (`Enable Audio`) plus
  `Enable Microphone` and `Enable Internal Speaker`, both on by default. `Enable Audio` off removes the whole
  PCH (Platform Controller Hub) HDA controller — and DisplayPort audio rides it, because `card0` is
  `HDA Intel PCH`, carrying the ALC3234 codec *and* the three `HDMI 0/1/2` PCMs. Turning off only
  `Enable Internal Speaker` does not help either: Android still enumerates `BUILTIN_SPEAKER` and still
  routes media to it. The silent-at-boot fault is in the image, not in firmware — [section 5.1](#s5-1).

## 4. Install and first boot

`MODE=ask` gives a menu with three entries: **live** (writes nothing), **install or update**, and **boot the
installed system**. The installer then asks Update or Reinstall, then Dual-Boot or Clean, then wants the
target disk's serial number typed. With more than one internal disk it refuses until `INSTALL_DISK` names
one.

- First install: about 8 minutes here. `install.log` on the stick runs from the disk prompt at 47 s to
  `Rebooting into gbOS86` at 495 s, with the component copy starting at 151 s and the integrity check at
  477 s.
- An update that has to re-verify everything is the slow path: the copy takes 70→267 s, then the verify
  about 790 s for 5224 files at roughly 0.15 s each, because it runs one `cmp` per file. Budget about
  18 minutes.
- **How it ends depends on the path.** A fresh install reboots into gbOS86 unless you answer `2` at its last
  prompt, which powers off instead; an update always powers off. So a screen that stays dark at the end is
  finishing, not failing — and if it reboots you will see gbOS86 start.
- The console prints nothing for the whole of the verify, so a blank screen is the normal state there and
  not evidence of a hang: `install.log` on the stick is where the `ok <file>` lines appear. Nor is it sleep —
  `consoleblank=0` is on the kernel command line. For those ~13 minutes the stick's log is the only witness.
- Update is not a download. It re-copies only what differs and skips `super.img` entirely when both sides
  report the same Google build and the stamps are trusted — the log then says `stamp_same super.img`. If you
  expected the system image to move, check for that line before believing it did.

**adb over the network.** Developer options → Wireless debugging → Pair device with pairing code, then:

```
adb mdns services                     # pairing port, connect port, every address the box is up on
adb pair  <ip>:<pairing port>   <6-digit code>
adb connect <ip>:<connect port>
```

- The pairing port is random per dialog and the box is DHCP and dual-homed, so an address recorded
  yesterday is worthless.
- A boot can drop the TLS pairing. `adb devices` empty while `adb mdns services` advertises
  `_adb-tls-pairing._tcp` means the box is sitting in the pairing dialog waiting for the code.
- The TLS listener binds every interface, not only Wi-Fi: `adb connect` to the box's **Ethernet** address
  with the port Wireless debugging shows answers and gives a normal shell. Its lifetime is still tied to
  Wi-Fi — `svc wifi disable` closes that port on both addresses about 5 s later, because the listener belongs
  to the Wireless-debugging service rather than to `adbd`.
- There is no USB cable route and a cable is not what is missing: the box has no USB device controller
  (`/sys/class/udc` is empty, no gadget module, no `IUsbGadget` in the VINTF manifest), so its ports are
  host-only. An A-to-A cable produces no kernel event on either end.
- `adb root` is refused on this production build and there is no `su` on `PATH`. The kernel carries
  KernelSU and the manager app is installed (`KSU_MANAGER=1`), but `gbos_ksu` is stopped and no grant has
  been made here — see [section 5.1](#s5-1) for what that costs and what it would take.

### 4.1 Upgrading a box that already runs gbOS86

There is no over-the-air path: the image carries no `update_engine` config directory and no Omaha URL, so a
stick is the only way to move a box to a newer build. Everything below is the same installer as a first
install, taking its second branch.

![The gbOS86 installer partway through an update: choice 1 taken, the installed build (16693588) and the stick's (16833189) printed side by side, every component copied in turn and the verify next.](assets/7070-update-installer.jpg)

```
1. Write the new image to a stick and prove the write before booting it
   (the five gates are in Appendix C of the test record).
2. Boot the box from the stick and pick the install-or-update entry.
3. The installer finds the existing install by its GBOSSYS and GBOS_DATA labels and offers
   1) Update — keep apps, accounts and settings — or 2) Reinstall, which ERASES the disk.
4. Choose 1. It copies the installed system's previous boot logs onto the stick first
   (gbos/logs/boot-1/nvme-logs/), then the kernel, both boot slots and the components the
   screen lists — super.img, super.layout, firmware/, patched/, audio/, installer/, kmod/,
   modules/, surface/, ksu/, thermal/, display/ — verifying each file as it goes.
5. It ends by powering off: "Update done. Remove the USB stick and turn the box back on."
```

The screen prints both build numbers before it starts, so that pair is what to record when a build question
comes up later — it is the only place the two are shown side by side, and it says which way the update is
going: this one moved the box from 16693588 up to 16833189. `data is not touched` on the line below is the
promise Reinstall does not make.

**This build is not the newest Google release, and a stick cannot make it so.** Read out of the image itself
(`/system/build.prop` inside `super.img`): `ro.build.id=CL3B.260622.286.R2`,
`ro.build.version.incremental=16833189`, `ro.build.version.security_patch=2026-11-01`, built
`Wed Nov 4 20:56:25 UTC 2026`, with the vendor half carrying `ASUS/lapis/lapis:17/CL3B.260622.286.R2/16833189`.
Google's December release is `17.CL3B.260622.301.R2`, rolling out since 3rd December 2026 with virtual-desk
dragging, AAC for Bluetooth audio, gamepad support for Game Controls and remappable G / Quick Insert keys. It
does not arrive here, for two reasons that are worth keeping apart:

- **No OTA client.** The image has no `update_engine` config directory and no Omaha URL, so nothing on the box
  asks Google for an update. This is the reason the box cannot self-update, and it is unrelated to the
  fingerprint.
- **Nothing public to rebuild from.** [The gbos-x86 repository](https://github.com/linuxkid473/gbos-x86) pins
  the recovery image in its `lapis/BUILD` file: build 16833189, which is `286.R2`. As of 8th December 2026 the only public
  `lapis` recovery is still 286.R2 (the ASUS Googlebook 14 listing shows that build published 3rd December;
  the other mirror is two releases behind at 271.R1, with 276.R5 in between). With no 301.R2 `recovery.zip` there is no source tree to
  port, so the December release cannot be built, let alone flashed.

When Google publishes the 301.R2 recovery image the move is a rebuild, not an update: point `lapis/BUILD` at
the new build id and URL, re-derive the port patches, rebuild the image, re-apply the local fixes, then flash
that stick and take **Update** on the box. The kernel is the one piece that may not need rebuilding — the
shipped `BOOTX64.EFI` was built on 25th November 2026 from `android17-6.18`, so kernel-side fixes in 301.R2
would have to be worth a separate pass.

**How long that has taken, so far.** Every `lapis` recovery image published to date, taken from the
`Last-Modified` header Google serves on the zip itself rather than from a mirror's listing:

| Version | Build | `recovery.zip` published | Size |
| --- | --- | --- | --- |
| `CL3B.260622.271.R1` | 16452207 | Mon 5th October 2026, 14:37 GMT | 7.73 GB |
| `CL3B.260622.276.R5` | 16693588 | Fri 6th November 2026, 16:50 GMT | 7.73 GB |
| `CL3B.260622.286.R2` | 16833189 | Thu 3rd December 2026, 17:47 GMT | 7.80 GB |

32 days apart, then 27: one a month, and each one trails the update it belongs to by about a cycle — on
3rd December Google started rolling out `301.R2` and the recovery it published that day was `286.R2`, the
*previous* build. So the honest expectation for `301.R2` is the January slot, not the next few days, and a
build only becomes buildable here once its own `recovery.zip` appears. Three data points on a platform that
shipped in October is a cadence, not a promise.

**What that upgrade actually delivered.** The box was on `276.R5` — a ~35 MB October patch — and the Update
above put it on `286.R2`, Google's **November 2026** release: security patch 1st October → **1st November
2026**. Google's own thread is the authority, and it tags most items to specific models with `[1]` Acer
Googlebook 14, `[2]` ASUS Googlebook 14, `[3]` Lenovo Googlebook 15, `[4]` HP Googlebook 14, `[5]` Dell XPS
Googlebook 13 — none of which is this machine. What it lists *without* a tag, and so applies everywhere:

- lock-screen keystrokes registering immediately after wake or opening the lid
- no extra pop-up when copying files in Files
- the `Wallpaper & Style` hang/crash fixed
- Settings → Tips & support opening the Help Center, and the keyboard named "Built in Keyboard"
- Zoom stable with Background Blur, Virtual Backgrounds, filters and 3D Avatars
- external desktop wallpaper no longer covering the panel or hiding the taskbar when dual monitors unplug
- BLE mice reconnecting after a restart; USB mics and interfaces (Focusrite Scarlett, Elgato Wave) recording
- browser memory stability under heavy tab loads, background Wi-Fi stability
- the boot-slot priority fix, which is what produced a repeated reboot loop after an interrupted update

Tagged to other machines, so not claimed here: the Bluetooth audio lip-sync fix, the DRM-video black screen
on an external monitor, the display-driver crash on USB-C hub or DisplayPort MST unplug, the 60 FPS HDR
dimming and flicker, ASHA hearing aids and the firmware-fallback restarts are all `[4][5]` (HP and Dell XPS);
tablet/tent-mode keyboard work is `[1]` Acer, touch responsiveness `[5]` Dell XPS. The memory line is
narrower than the coverage around it suggested: Google's words are "improved memory usage for on-device AI,
improving multitasking stability on 16GB devices", tagged `[1][2][3]` — the "3–6 GB freed" figure is press
reporting (Android Authority, Android Central), not something the release notes state, and a 7070 has no NPU
or AICore to free anything from.

Two entries matter to this port more than the rest, because the image carries both: "stability fixes were
made on the Linux 6.18 kernel" — Google's kernel, not this port's own `6.18.21-gbos-whl` build, which would
only inherit them by being rebuilt from newer sources — and a batch of **Linux Terminal (BETA)** fixes: the
shell session surviving sleep/resume and tab switches, forwarded TCP ports (including SSH on 2222) holding
through rapid churn, inactive tabs no longer closing and blocking VM shutdown, and system updates refreshing
VM config without wiping the guest's storage.

**What moves and what does not.** An update re-copies only what differs, and skips `super.img` entirely when
both sides report the same Google build — `stamp_same super.img` in `install.log` is the line that says the
system image did not move. `/data`, accounts, installed apps and settings all survive, which is the whole
reason to prefer it over Reinstall when only `gbos/` has changed.

**How long, measured.** On 8th December 2026 the 7th-December build — `gbOS86-20261207.img`, which is Google's
November `286.R2` rebuilt here, not a new Google release — went on over the existing install in
**1172 s** (about 20 minutes): every staged file `ok`, no `verify failed`, ending `Update done.` The time is
dominated by the per-file `cmp` verify rather than by the stick, so it tracks how many files changed, not how
fast the medium is.

**Three strings that look like a refusal and are not.**

- `The stick has an OLDER Google build … Type DOWNGRADE` — the installed build is newer than the stick's and
  `/data` has already been upgraded. Update cannot go back; a full clean, which wipes `/data`, is the way down.
  Both sides print `seq=0` on this port, which is why the two build ids on the screen, not the sequence, are
  the evidence worth keeping when a downgrade is in question.
- `a gbOS86 install already exists on this machine: choose Update … never a second dual-boot` — you picked
  Dual-Boot on a disk that already holds gbOS86. Re-run and pick Update or Full clean.
- `Cancelled. Nothing was written to <disk>.` — the serial or `yes` confirmation was answered wrongly.
  Nothing happened to the disk; run it again with the serial typed exactly as the prompt prints it.

**Three reads that say the new tree landed.** An update that "finished" over the wrong stick is a real
failure mode, so check the payload rather than the closing message:

```
ls /postinstall/gbos/audio                # the new scripts, e.g. lidless_audio.sh
getprop init.svc.gbos_lidless_audio       # running, not stopped (7th-December build onward)
ls /postinstall/gbos/logs/ | tail -2      # a fresh boot-N written by the new boot
```

Keep the previous stick until the new build has booted cleanly at least once — it is the only rollback image
the box has ([section 9](#s9)). Remove the stick before powering the box back on: the firmware may put it
first again, and entry 3 of its own menu (`boot the installed system`) is the way round that.

## 5. Desktop quirks: no lid, no battery

Googlebook OS targets the laptop class: Google builds the OS experience, the OEMs build the machines. It
expects a lid switch, an ACPI battery, and a sleep model driven by closing that lid. This box is a desktop
with none of the three. Every fault in this chapter is that one mismatch seen from a different subsystem —
the audio HAL is told the lid is closed, the health HAL reads a flat unplugged battery, and sleep has no lid
to close. The same three will meet anyone running this image on another mini PC, which is why this chapter,
not the checklist, is the part that carries over to other machines.

### 5.1 No lid, so the audio HAL can stay suspended

**Symptom.** Media reports `PLAYING`, the volume is up and master mute is off, yet nothing is audible on
speaker, line-out or headphones. The tell is in the codec: while music plays, every `Converter: stream=` tag
reads 0 — samples pushed into a codec that was never told to listen.

**Cause.** There is no lid switch. Enumerating the input devices finds a sleep button, power buttons, the
Dell hotkeys and the HDA jacks, but no `SW_LID`, and `/sys/class/switch/` is empty. Android reports
`LID_ABSENT`; `DesktopPowerService` treats that as a closed lid and sends `notifySuspend(true)` to the audio
HAL, which stays suspended and muted. The upstream account and fix are at
[gbos86.com/forum/t/71](https://gbos86.com/forum/t/71) (22nd November 2026); the same defect was first found
on an OptiPlex 7040 with the same ALC3234 codec.

**What the fix is, and what this image carries.** The project's fix is a kernel option,
`CONFIG_INPUT_GBOS_VIRTUAL_LID`, whose module registers a lid that is always open, plus a script that
restarts `audioserver` once the boot has settled on machines that lack the option. Two checks, not one:
`/sys/module/gbos_virtual_lid` existing means the kernel has the virtual lid; otherwise look for an input
device with `SW_LID` set (`B: SW=` in `/proc/bus/input/devices`, bit 0, or `getevent -S`). `/sys/class/switch/`
is *not* the place to look — the virtual lid presents as an input device, not a switch-class node.

The script is one file in three places, which is why the path looks inconsistent: in the project's tree it is
`usb/audio/lidless_audio.sh`, on the stick it ships as `gbos/audio/lidless_audio.sh`, and at runtime it is
reachable as `/postinstall/gbos/audio/lidless_audio.sh`. The 7th-December build (`16833189`) carries the userspace half
and starts it: `gbos/audio/lidless_audio.sh` is in the image, `hook.sh` builds the `gbos_lidless_audio` service, and the installer copies the script to
`/postinstall/gbos/audio/` with a per-file `ok`, where that service runs it once per boot and logs to
`logs/boot-N/lidless-audio.txt`. It waits for `sys.boot_completed`, settles 20 s, samples the codec's
converters and restarts `audioserver` only if none is streaming; when an input device reports `SW_LID` it
does nothing at all, which is what `auto` means. The kernel half is still absent — the config extracted from
this image's `BOOTX64.EFI` has no `CONFIG_INPUT_GBOS_VIRTUAL_LID` anywhere in its 9665 symbols — so on a
machine with no lid switch the userspace restart is the mechanism that runs. Earlier versions of this page
said the automation was plumbing only; that described the 29th-November image and is not true of this one.

**What has been measured here — four boots and no discriminator.** On 2nd December the analog path was silent
with every converter parked. On 4th December a cold boot came up audible with no manual restart: 49 s in,
`codec#0` already read two `Converter: stream=1` converters with `WIRED_HEADPHONES` selected, and `audioserver`
had died inside its own start-up and been restarted at 43 s (`AudioService.onAudioServerDied` ×3, no tombstone).
On 5th December a box 9.7 hours into a boot was audible from the jack; its log holds one `onAudioServerDied`
and its surviving `audioserver` started 40 s in — so that boot restarted too. And a fresh reboot the same day
played through the internal speaker with three `onAudioServerDied` at 09:10:58–59 and the surviving instance up
40 s in.

**What that leaves.** Three of the four boots came up audible, and all three are the boots where init had
restarted `audioserver` 40 to 43 s in. The mute boot is the other case: on 2nd December the first
`audioserver` was still the running instance 26 minutes in (`ps` elapsed equal to `uptime`), so it was never
replaced. In this sample, then, the restart and audibility did not vary independently — four boots, no
exception — which is a correlation and not a cause: the start-up death may be what wakes the HAL, or both may
follow from how start-up was timed that day. An earlier version of this page said the restart happened on
mute boots too; that generalised from two boots and contradicted the 2nd December capture, and it is
corrected here. What version 7.1 got wrong is a different matter: it claimed the 5th December boot had
survived its first `audioserver`, and that boot's log shows one death and an instance up at 40 s. The row
stays ⚠ on what is not in doubt: one boot in four was mute with media reporting `PLAYING`, and nothing
readable before boot says which it will be.

Two things that do work on a live box, measured the same day: plugging headphones into the front jack moves
media from `BUILTIN_SPEAKER` to `WIRED_HEADPHONES` (`cmd audio get-current-output-device`, and
`dumpsys media.audio_policy` re-selects `AUDIO_DEVICE_OUT_WIRED_HEADPHONE` on every output), and pulling them
out returns it to the speaker — playback uninterrupted in both directions. A Bluetooth sink is the case that
does not switch by itself ([record, Sound](gbos86-7070-micro-test-record.html)).

**DisplayPort is the way around it.** Measured on the silent 2nd December boot, with `audioserver` still the
boot instance: the kernel parsed an ELD for the port in use (`monitor_name BenQ EW3270U`,
`connection_type DisplayPort`, 2-channel LPCM at 32/44.1/48 kHz), the framework was already routed to
`type:hdmi`, and the owner heard it at the box with no `su` and no HAL restart. So a monitor with speakers,
or its headphone jack, gives working audio from power-on. The project's own script comment says every output
dies with the HAL suspended; on this box the DP path escaped it, and that is measured rather than assumed.

**Routing is a separate switch, and it can leave media on the muted speaker.** With the monitor on
DisplayPort *and* a soundbar on A2DP, media stayed preferred to the built-in speaker — the one output this
fault silences — so both sinks looked broken when neither was. It moves without root:

```
cmd audio get-connected-output-devices            # [BUILTIN_SPEAKER, BLUETOOTH_A2DP, HDMI]
cmd audio get-current-output-device               # BUILTIN_SPEAKER — what you actually hear
cmd audio set-preferred-output-device HDMI        # or BLUETOOTH_A2DP; AUTO hands it back to the policy
```

The change lands mid-playback and the audio moves at once. It is runtime-only, so it does not survive a
reboot. Two UI paths look like they do this and do not: the Quick Settings tile that names the connected
device opens the Bluetooth card, and the Sound sheet's "Play … on" row is not clickable.

**The manual repair needs root, and the grant is where this stops.** `adb shell` cannot restart the HAL:
`audioserver` runs as uid `audioserver`, so `killall audioserver` from `shell` answers `Operation not
permitted`, and `adb root` is refused.

```
adb shell 'pidof audioserver'      # 5277
adb shell 'kill -0 5277'           # kill: 5277: Operation not permitted
adb root                           # adbd cannot run as root in production builds
```

The one-command repair is `adb shell 'su -c killall audioserver'`, and it depends on a KernelSU grant this
page has **not** obtained: the manager app (`me.weishu.kernelsu`) is installed, the kernel reports
KernelSU, and `gbos_ksu` is stopped with no `su` on `PATH`. The grant itself is made at the box — open the
manager, approve the uid that is asking (for an adb shell that is `shell`, uid 2000), and the same session
gets `su`. Until that is done, treat `su -c` as untested here, and the honest workaround is a reboot, which
clears the symptom for that boot and not the cause — or nothing at all, if init restarts `audioserver` by
itself as it did on 4th December.

### 5.2 No battery, so Android reads 0% and unplugged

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

**Never probe it with `dumpsys battery set`.** That call returns `DEAD_OBJECT` from the battery service
within seconds, takes system_server with it and powers the box off; a pack made to read empty took this
machine down with `ro.boot.bootreason=shutdown,battery`. Read battery state with plain `dumpsys battery`.

**Workaround.** Give Android a pack to read: an init service on `post-fs`, before the HAL class starts,
builds a tmpfs holding a `battery/` supply and an `AC/` supply and bind-mounts it over
`/sys/class/power_supply`. It is seeded at **90%, Charging, AC online** rather than 100%/Full because the
first read is the one the HAL acts on: a pack that reads full invites the framework to treat charging as
done, and a pack that reads low walks toward `CriticalBattery`, which is the path that shuts the box down.
90% and charging is high enough to be ignored and never "complete". The values are file contents, so the
pack can be driven at runtime (`echo 55 >/sys/class/power_supply/battery/capacity`) without touching the
framework. The cost is that the mount hides every other supply, so the Logitech receiver's mouse battery
disappears from Android — cosmetic, but it looks like a regression.

This is not a kernel module and not `test_power`: it is `gbos/fake_battery.sh` plus the `FAKE_BATTERY*` keys
in `gbos.cfg` ([section 6](#s6)). It gives Android a plausible pack; it adds no power management, no battery-life
reporting and no charge curve.

### 5.3 Sleep and wake assume a laptop

**What it does here.** The idle path is ordinary Android: after `screen_off_timeout` the box enters
`Dreaming` and runs the photo screensaver. Suspend is `s2idle`, and only with Block Sleep enabled; with it
off the firmware advertises S3 and the kernel picks `deep`.

**USB wake is what makes sleep usable.** On a stock image the display-off suspend powers the xHCI ports down
a moment after it settles, so a keypress never reaches the kernel. `usb/wake_on_suspend.sh` (service
`gbos_usb_wake`, `USB_WAKE=auto`) writes `enabled` to `power/wakeup` and `on` to `power/control` on every
USB device **and interface**, plus the xHCI controllers, after which a keypress on the wired keyboard resumes
the box: `PM: suspend entry (s2idle)` → `exit`, and `suspend_stats/success` moves 0 → 1.

**Keep Block Sleep enabled in the BIOS.** With it off the firmware advertises S3, the kernel selects
`deep`, and with every GPE (ACPI general-purpose event) disabled the next sleep is a one-way trip — the box
leaves the network about five seconds after it goes to sleep and needs a 5–10 second hold of the power
button. [Section 9](#s9) has the recovery.

**Bluetooth cannot wake this box yet.** On screen-off Android enters `SuspendedState` with
`bluetooth.power.suspend.disconnect_acl.enabled=true`, so the ACL link is dropped and a Bluetooth mouse or
keyboard has no link left to wake from. The `persist.bluetooth.power.suspend.*` overrides only seed values at
the next boot, and the stack reads them when Bluetooth starts — so a `getprop` reading `false` beside a state
machine still saying `Disconnect ACL on suspend=true` means Bluetooth has not been restarted, not that the
setting failed. Treat Bluetooth as a wake source that does not exist.

**The screensaver is what stops the panel going dark; turn it off and power management works.** With
`screensaver_enabled=1` and `screensaver_activate_on_sleep=1` the idle timeout enters `Dreaming` and runs the
photo dream — on this build the default resolves to
`com.google.assistant.hubui/com.google.assistant.hubui.dream.CuratedPhotoDreamService`, the "Art gallery"
frame, which puts curated Google Arts & Culture artwork on the panel with a clock in the lower left and an
artist credit in the lower right. Measured: it ran about fifty minutes holding *both*
`mHoldingDisplaySuspendBlocker` and `mHoldingWakeLockSuspendBlocker`, so nothing suspended, nothing was saved
and the panel stayed lit; its exit was a keypress, not the dream (`mLastWakeReason=13`). There is no duration
setting anywhere to bound it: `android.settings.SCREEN_SAVER_SETTINGS` does not resolve on this build, no
`screensaver_*` timeout key exists in secure/system/global, `device_config list dreams` is empty, and the
package's own settings activity refuses to start. A dream ends on input or by calling `finish()`, and this one
never does.

Set `screensaver_enabled=0` — which is what this box now runs — and the idle path finishes the job:
`screen_off_timeout` → screen off → **real `s2idle` suspend**, both network interfaces gone from the LAN, and a
keypress on the wired keyboard brings it back: `mWakefulness=Awake`, `mLastWakeReason=6`,
`/sys/power/suspend_stats/success` at **9**, uptime continuous, keyguard up and asking for the PIN. That is
`gbos_usb_wake` doing the thing it exists for, and it is the first time this page has been able to say so from
a real suspend rather than from a dream wake.

**Settings that suit a desktop.** What this box runs as of 8th December 2026, and what it is for:

```
screensaver_enabled         0          no photo dream: it holds both suspend blockers, so nothing sleeps
screen_off_timeout          600000     10 minutes; the stock 20 is long for a machine showing nothing
stay_on_while_plugged_in    0          mains is not a reason to stay awake
ambient_enabled             1          inert with the screensaver off; no effect on sleep either way
ambient_plugged_timeout_min -1         stock; see below, it is not the duration knob it looks like
```

`ambient_plugged_timeout_min` reads like the missing duration setting and is not one. Set to `1` with
`screensaver_enabled=1`, the dream does not run at all — no `DreamActivity` is ever created, the panel blanks
and the box suspends, which is the right outcome by the wrong route and says nothing about bounding a running
dream. There is also no `lock_screen_lock_after_timeout` on this build (`settings get secure` returns `null`),
so the delay before the keyguard engages is not adjustable: the PIN comes up on wake, full stop. On hardware
with no lid, no accelerometer and no battery, the rest of the `ambient_*` family (`ambient_offwrist_timeout_min`,
`ambient_tilt_to_wake`, `ambient_force_when_docked`) is Wear OS leftovers that does nothing here.

**While the dream runs, the box is `Dreaming`: display held, Wi-Fi dozed, Ethernet fine.** `dumpsys power`
reports `mWakefulness=Dreaming` with `mHoldingDisplaySuspendBlocker=true` and
`mHoldingWakeLockSuspendBlocker=true` — it holds itself up, so nothing suspends and nothing is saved. The
keyguard is *occluded* rather than dismissed (`isKeyguardShowing=true` beside `mKeyguardOccluded=true`): the
photo frame sits on top of a lock screen that is still there, which is what happens when the screensaver
"kicks in" while a PIN is on screen — one keypress brings it back. On Wi-Fi the link suspends and `adb shell`
goes from answering to hanging and then dead, while `adb devices` still lists the transport as `device`. On
**Ethernet it stays reachable** the whole time: a shell answered at `mWakefulness=Dreaming`, with `eth0` and
`wlan0` both holding leases. A box behind glass that must stay reachable is a box you wire.

**It locks, with a PIN, and it enforces.** `deviceHasKeyguard=true`, `lockscreen.disabled=0`, and a
credential is set: `locksettings verify --old ""` answers "User has a lock credential, but old credential was
not provided", which is the read-only way to ask; `dumpsys lock_settings` names it — user 10,
`CredentialType: PIN`, last changed 11:27 on 8th December. After a wake the keyguard is presented and stays up
until the PIN is typed — in the measured run the keypress that ended the dream came at 14:24:57 and the
keyguard went away at 14:25:28. Wrong entries are rejected, and enough of them earn a throttle that escalates:
the screen reads "Try again in 53 seconds", then "Try again in 5 minutes", both over "Too many attempts with
incorrect PIN" — 60 s and 5 min, where AOSP's own default is a flat 30 s. The right PIN clears the counter
immediately.

**Do not read a credential's absence out of the log.** This page got that wrong once: no `keyguard_bouncer_*`
event appeared anywhere in the buffer, and that absence was taken as "no credential", when the box had a PIN
all along. One `locksettings verify --old ""` answers the question that grep cannot.

**Screen saver off is what this box now runs.** `screensaver_enabled=0` set on 8th December, after the dream
twice occluded the lock screen during the PIN test: with dreams off, `mDreamsEnabledSetting=false` and
`mCurrentDream=null`, the idle path is the plain one — `screen_off_timeout` (10 min) → screen off → suspend —
and nothing sits on top of the keyguard. `settings put secure screensaver_enabled 1` puts the photo frame back.

**Stopgap, for older images only.** An image without the USB arming service needs to stay out of sleep on
mains; this image has the service, so these two are for an image that does not, and both must be undone once
the service is present or the box never sleeps at all:

```
adb shell settings put global stay_on_while_plugged_in 7
adb shell settings put system screen_off_timeout 2147483647
```

### 5.4 What it draws from the wall

Measured at the socket on 8th December 2026 with an in-line meter, the box alone — no monitor on the meter.
The method, the frames and the caveats are in [the record](gbos86-7070-micro-test-record.html#appendix-c-the-7th-december-build-and-what-was-checked-without-hands) C.2.

    suspended, s2idle                       2.59 W
    idle, panel on                         15.12 W
    one core busy                          18.83 W   (weak reading, see the record)
    three cores busy                       56.41 W
    six cores busy                         88.48 W
    six cores + a 1 GiB sequential write   95.98 W

Three things follow, and they change how you set the machine up:

- **Sleep is the only big lever.** 15.12 W awake and idle against 2.59 W suspended is an 83 % cut. Everything in
  section 5.3 about making sure it actually suspends matters far more than any display setting.
- **The screen going off barely matters on its own.** Dropping the 4K output saves about 1.5 W; the fall to 2.6 W
  waits for `s2idle` to engage about 25 s later. If the meter still shows 14 W after the panel blanks,
  nothing is wrong — it has not slept yet.
- **It flattens as load rises.** The core clock falls from 4159 MHz idle to about 3.5 GHz with six or eight cores
  busy, because RAPL caps the package at **PL1 65 W** — measurable here, `constraint_0_power_limit_uw` reads
  65,000,000 and `energy_uj` is world-readable. Six cores sit at 61.5 W of package, eight at 65.7 W: the last two
  cores cost 4 W of silicon and nothing measurable at the wall, where the eight-core plateaus read 87.5–90.5 W —
  the same as six. Wall figures here include the fan, so they cannot be used to compare core counts; the package
  can. Adding a disk write on top costs another 7.5 W, which is the storage controller rather than the CPU.

At 24.5p/kWh — a tariff assumption, not a measurement — idle-awake is 0.36 kWh/day (about 8.9p) and suspended is
0.06 kWh/day (about 1.5p).

## 6. gbos.cfg reference

The keys the image actually reads, with the default in the shipped file and whether this machine has proved
it. The Effect column says what each **value** does. Everything here is edited on the stick and takes effect
at the next boot from it.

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
| `DEBUG_LOGS` | `0` | rotating logcat, KMS debug and delayed audio/display/AI diagnostics | yes — 1 on the diagnostic boots |
| `LIDLESS_AUDIO` | `auto` | restart the audio HAL once the boot settles; the 7th-December build (`16833189`) ships the script and starts the service, and `auto` runs it only where no lid switch exists | partly — the service wiring and the lid decision are checked, audibility on this build is not yet measured ([section 5.1](#s5-1)) |
| `USB_WAKE` | `auto` | wake-enable every USB device and interface plus the xHCI controllers | yes — keypress wakes the box |
| `USB_WAKE_ALARM` | `0` | also arm an RTC wakealarm so a suspend test cannot strand the machine | no |
| `FAKE_BATTERY` | `auto` | bind-mount a tmpfs battery and AC supply over `/sys/class/power_supply` | yes — section 5.2 |
| `FAKE_BATTERY_LEVEL` | `90` | seeded capacity; keep it high, or the health HAL's `CriticalBattery` path moves toward a shutdown | yes |
| `FAKE_BATTERY_STATUS` | `Charging` | seeded status | yes |
| `FAKE_BATTERY_AC` | `1` | AC supply online | yes |
| `KSU_MANAGER` | `1` | install the KernelSU manager app on first boot; `0` leaves it off | yes — `me.weishu.kernelsu` present |
| `SENSOR_HAL` | `1` | Latitude 7320 accelerometer/light-sensor trial, DMI-gated | n/a |
| `INSTALL_DISK` | commented out | name the disk to install to when there is more than one internal disk | no |
| `GBOS_INSTALL_MODE` | commented out | pre-answer dual-boot vs clean | no |

## 7. Certification, the GSF ID, and what it buys

The Store and Google account sync work without certification. What certification gates is the Play Protect
banner, Play Integrity verdicts and DRM-dependent apps — nothing else.

- **The box is uncertified, and the retest is blocked at its first step.** Play Store's About screen reads
  "Device is not certified" (re-read on the box, 6th December 2026). Certification is gated on registering
  the device's GSF ID, and on this image that number cannot be read at all (next two bullets), so the row
  stays open rather than failed.
- **The GSF ID is not the `android_id`, and `android_id` is not even one value.** `settings --user N get
  secure android_id` gives a per-user value, and since Android 8 the ID is scoped to the app's signing key,
  so it differs between `shell` and each app: three reads on 6th December returned `74b2a9c2ff3004f3`
  (shell), `8b9924a4aaaaa20b` and `19a3f6d8808c30107` (two Device ID apps). The first attempt registered one
  of these, which is why it changed nothing — whoever's value it was, it was not the GSF ID.
- **The GSF ID cannot be read without root on this build.** The route this page used to prescribe — install
  a Device ID app in user 10 and read the decimal GSF ID — now fails at the read: with GMS 26.48.31 the
  framework refuses third-party access and logs `GservicesPersistence: Package <pkg> is not approved to
  access the device ID`, measured for two independent apps (one printed `GSF ID: Unknown`, the other does not
  report the field at all). The Store's About shows only the certification state and a "Fix device issue"
  link that offers a user factory reset and no ID. `gservices.db` is root-only and there is no `su`, so the
  one remaining route is a KernelSU root grant (section 5.1) — until that is made, certification cannot be
  tested on this image.
- **`content query --user N` is not authoritative here.** On this build the flag is ignored, so the same key
  can print user 0's row whichever user you pass. Use `settings --user N get …` for values.
- **Do not use the Store's in-app "Fix device issue".** On Store 54.x it only offers a user factory reset and
  no longer prints the GSF ID.
- **Phone pairing does not complete.** The QR code opens the phone's own pairing toggles and the 7070 never
  answers; it was retried with logcat running and still stalled. Treat it as unfinished, not as a known bug.

Scope, so certification does not read as more than it is: registration would flip the banner. It would not
change what the Store installs today, since installs and updates already work uncertified. It would not make
the build CTS-passing or Google-signed, so Play Integrity verdicts — banking apps, some DRM playback — would
still fail: the API returns `UNEVALUATED` in every field on this build, with `verifiedbootstate=orange` and
SELinux permissive.

## 8. Security and exposure

The verdict above says the box is fine as a browser and office-desktop machine. That sentence only holds on
a network you trust, because of what is switched on by default:

- **SELinux is permissive.** Nothing confines a compromised app.
- **Wireless debugging stays on** once you pair, and its TLS listener binds every interface — including the
  Ethernet address — for as long as Wi-Fi is up.
- **The KernelSU manager is installed** (`KSU_MANAGER=1`) and the kernel carries KernelSU. It grants no root
  until someone approves a request at the box, but the ask is one tap away for whoever is sitting there.
- **droidVNC-NG serves the whole desktop on the LAN.** RFB on 5900 is plain text apart from the password
  exchange, and its noVNC page on 5800 is plain HTTP, so a password crosses the wire unprotected and every
  frame of the session — including anything you type into it — is readable on the path.

Six things worth doing:

- Turn wireless debugging off when you are not testing; `svc wifi disable` already takes the listener with it.
  Neither listener starts by itself: **wireless debugging is off until you enable it in Developer options and
  pair**, then it survives reboots until switched off. **droidVNC-NG is the opposite** — it starts at boot with
  no consent tap, so RFB and its noVNC page are up from the first boot whether anyone uses them or not.
- Keep VNC on a trusted VLAN, or tunnel it through the WireGuard split tunnel this machine has proved it can
  run (the rig is in the record). Never expose 5900 or 5800 beyond the LAN.
- Set `KSU_MANAGER=0` on the stick unless you actually use it, and treat the box as an untrusted device for
  anything you would not put on a shared network.
- **Revoke a KernelSU grant if one was ever made.** The grant goes to uid 2000, the `shell` user, which means
  every `adb shell` on the box becomes root — from any machine that can reach the debugging port, not just
  yours. To take it back: open the KernelSU manager at the box, go to Superuser, delete the `shell` entry, then
  confirm `adb shell id` reports `uid=2000(shell)` again rather than `uid=0(root)`.
- **Copy `/data` off before a clean install or a downgrade.** *Update* leaves `/data`, accounts and apps alone;
  *Reinstall* does not, and moving to an older build is a rebuild rather than an update. `adb pull /sdcard/<dir>`
  or a stick through Files covers your own files, but app-internal data cannot be extracted without root, so
  anything that exists only inside an app is lost.
- **Secure Boot being back on locks this image out.** The EFI binary is unsigned, so with Secure Boot enabled
  the box refuses to boot it. Re-enable it (Security → Secure Boot → Enabled, then Restore Factory Keys) only
  once the disk carries a signed system again.

## 9. Recovery

- **Sleep that does not come back.** Hold the power button 5–10 seconds, then check the BIOS: S3 with no
  armed wake source is the usual cause, and `Block Sleep` must be enabled ([section 5.3](#s5-3)).
- **A display hang.** Attaching or detaching a second monitor hung this box twice on 3rd December: no
  display, no network on either address, dead keyboard. Pull the panel, hold power ~10 s, boot. There is no
  reset entry in `persist.sys.boot.reason.history` for these, so they are hangs, not reboots.
- **A failed or interrupted update.** The installer writes `super.img` into the GBOSSYS partition and verifies
  it file by file, so an interrupted run leaves a half-written system image. The way back is a stick, not a
  key command: boot the stick (the live entry always works and writes nothing) and re-run the installer,
  either updating to the same build again or installing clean. There is no user-visible "boot the other
  slot" — the disk carries the virtual A/B layout, but the installer writes both boot slots and manages the
  system image on GBOSSYS instead of ever switching between them.
- **Keep the previous stick.** It is the only rollback image this machine has.
- **Nothing that needs root is recoverable from adb.** If a change needs `su`, it needs a stick boot or a
  KernelSU grant first.

## 10. Where else to look

The project's own site is the authority on the image, its Downloads & Builds page is where the image comes
from, and [its forum thread 71](https://gbos86.com/forum/t/71) carries the lid-less audio account and fix.
Those are the first places to look when your hardware differs from this one; the [test record](gbos86-7070-micro-test-record.html)
is where every claim on this page is measured, and the [notes index](index.html) lists both.
