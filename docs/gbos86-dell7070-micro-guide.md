# Getting gbOS86 working on a Dell OptiPlex 7070 Micro (1L)

Install, the fixes that needed code, and the full test record

**Document version: 6.4** · 1st December 2026

- Machine: Dell OptiPlex 7070 Micro (MFF, 1 litre), BIOS 1.35.0, Core i7-9700 (8 cores, 8 threads), 16 GB
- CPU power: PL1 (long_term) 65 W, PL2 (short_term) 100 W, as the firmware reports them through RAPL.
  The adapter's own rating has not been recorded here; a 65 W Micro is usually shipped with a 90 W brick
- Identification: DMI `product_name=OptiPlex 7070`, board part `0Y3R3K` (the 7070 MFF board). The kernel
  loads `dell_wmi_aio` and registers a `Dell AIO WMI hotkeys` device on this machine even though it has
  no built-in panel, and SMBIOS type 3 says desktop — none of those identify the chassis; the board part
  number does
- Display: 3840×2160 at 60 Hz on DP-2 (BenQ EW3270U); there is no built-in panel
- Image: gbOS86 — a third-party, patched, hardware-detecting build of Google's Googlebook OS — Android 17,
  build CL3B.260622.276.R5
- Kernel: 6.18.21-gbos-whl #64, Realtek ALC3234 on HDA Intel PCH
- Disk: virtual A/B (`boot_a`/`boot_b`, `super`, `vbmeta_a`/`vbmeta_b`), currently booted on slot `_a`,
  verified boot state orange
- Evidence: the installed system, boots 1–10 captured, plus three boots of the 29th November stick; the
  audio counters below come from boot 8, the only boot with before/after captures
- Scope: one machine, one image; not a survey of gbOS86 or of Dell hardware
- Image credit: gbOS86 — [https://gbos86.com/](https://gbos86.com/) — the project's build of Google's
  Googlebook OS. This page is one machine's record of it, not the project's own documentation

## Before you read the checklist

What works, what is broken, and what nobody has looked at:

- **Works**: the desktop at 4K/60 with snapping windows, Play Store installs and Google account sync,
  on-device AI, the Bluetooth keyboard and mouse, Wi-Fi at 5 GHz and wired Ethernet, waking from sleep
  with a keypress, clean shutdown, reboot and power-on after a power cut, and the Linux terminal's
  Debian VM with network access and file sharing.
- **Broken**: sound is silent on every cold boot and this image carries no automatic fix; Meta+arrow
  window shortcuts are not bound; there is no CPU die temperature to read; Widevine is a software CDM at
  L3, so HD streaming is capped at SD; NTFS sticks cannot mount and the SD reader has no host controller; SELinux is permissive; `adb root` is refused
  and there is no `su`.
- **Partial**: speaker, HDMI and Bluetooth audio work, but only after the audio HAL has been restarted,
  and that restart needs root. The screensaver only darkens the panel through a guard running on another
  machine. Both are laptop assumptions this desktop breaks — section 2.
- **Not tested**: WPA3, a second monitor, a webcam, printing, USB sticks (FAT32 and exFAT), a game
  controller, Play Integrity, phone pairing, and wall power.
- **Verdict**: fine as a browser and office-desktop machine. Keep banking and work accounts off it
  until SELinux is enforcing and Google's certification check passes.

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
- **Block Sleep enabled.** With it off the firmware advertises S3, the kernel picks `deep`, and with no
  wake source armed the next sleep is a one-way trip. Section 2.3 has the detail.
- **VT-x on** (VT-d not needed). Without it `kvm_intel` never loads and the Linux VM has no hypervisor.
- **USB Wake Support on**, **Deep Sleep Control disabled**, so a keypress can bring the box back.
- **AC recovery = Power On.** Set explicitly, this is what makes the box return by itself after a power
  cut; it is verified on this machine.
- Nothing to set for audio: the ALC3234 is detected, and the silent-at-boot fault below happens before
  any codec setting matters.

### 0.3 Install and update

Boot the stick; `MODE=ask` in `gbos.cfg` gives a menu: 1 live (writes nothing), 2 install or update.
The installer then asks Update/Reinstall, then Dual-Boot/Clean, then wants the target disk's serial
number typed. On this machine:

- First install: about 25–30 minutes. The copy is quick (70→267 s for the component directories);
  the verify is the slow half — 5,224 files at roughly 0.15 s each, about 790 s, because it runs one
  `cmp` process per file.
- The console prints nothing during the verify. It has not hung; `install.log` on the stick is where
  `ok <file>` lines appear. A blank tty during install means power loss, not sleep — `consoleblank=0`
  is on the kernel command line.
- The success path ends in `poweroff`, so a blank screen at the end is the finished install.
- Update is not a download. The update path re-copies only what differs, and skips `super.img` entirely
  when both sides report the same Google build and the stamps are trusted — the log then says
  `stamp_same super.img` and the whole run only replaced the wrapper and component directories. If you
  expected the system image to move, check for that line before believing it did.

### 0.4 ADB over the network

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
- `adb root` is refused on this production build and there is no `su`; see the root item in the list.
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
  end. `adb tcpip 5555` needs a RootShell grant (KernelSU is installed but `gbos_ksu` is stopped and no
  `su` is on `PATH`), not a cable.

## 1. The test list

**28 of 67 checks pass — 42%** · ✅ proved on this box · ⚠ partial, or works only with a caveat · ❌ known failure · ☐ not tested

**Sound** — one line each; symptom, cause and workaround are in section 2

- ❌ Sound at boot: silent on every cold boot until the audio HAL is restarted, and this image has no
  automatic restart ([section 2](#s2))
- ⚠ Speaker output: works after that restart, which needs root ([section 2](#s2))
- ✅ Bluetooth audio: A2DP, SBC 44.1 kHz 16-bit, A2DP offload disabled — owner-confirmed
- ⚠ HDMI/DP audio to the monitor: works after the same restart ([section 2](#s2))
- ☐ Headset mic on the front jack: record, then a video call
- ☐ Auto-switching between headphones, speaker and Bluetooth
- ☐ Bluetooth audio while on 2.4 GHz Wi-Fi (coexistence stutter)

**Google services** — the Store and sync work uncertified; certification is section 5

- ❌ Play Protect shows certified: still "Device is not certified" after registering user 10's 16-hex
  value ([section 5](#s5))
- ✅ Play Store installs and updates, and Google account sync works (contacts, Photos, Drive) —
  confirmed by the owner on 1st December 2026
- ☐ Play Integrity level, checked with an app: basic / device / strong
- ❌ Widevine HD: the HAL answers with a software CDM — `dumpsys android.hardware.drm.IDrmFactory/widevine`
  reports `default_security_level: L3`, `soc_model: Software`, `tee_os: none`, `form_factor: L3`,
  `fused: false`. L3 is the whole of it, so Netflix and the other HD-gated services cap at SD; the secure
  VP9 decoder beside it does not lift that, because L1 needs keys held in a TEE. Read 1st December 2026
- ☐ Banking or work apps that refuse to run on uncertified devices
- ☐ Phone pairing: the QR code opens the phone's toggles and the 7070 never responds ([section 5](#s5))
- ✅ On-device AI: AICore binds and Gemini and the on-device features run — confirmed on the box on
  1st December 2026

**Multi-user** — the box runs users 0, 10 and 11; user 11 is an empty "New User" created during testing,
and 10 is the hub

- ☐ Switching users, and which user the hub/dream UI ends up in after a reboot
- ☐ Wi-Fi, Bluetooth pairings and audio routing behave the same in every user
- ✅ Alerts from the background user stay in their own user. A notification posted into user 0
  (`cmd notification post -u 0`) is held in user 0's records — `cmd notification list` prints the user id
  as each key's first field, 2 keys for user 0 against 13 for user 10 — and the launcher's listener and
  the AI assistant are bound as user 10 only, so none of it reaches the foreground shade. Its alarms
  still run while it is in the background: `dumpsys alarm` reads `u0a208:com.google.android.gms +611ms
  running, 21 wakeups` at 19:19 on 1st December 2026, one delivery more than the 20 at 19:18 with user 10
  current, and that same sample drops user 0's pending count 8 → 7 as the delivered alarm leaves the queue,
  so its own schedule sits in the per-uid list beside the others'. The ringing itself was not
  heard: no clock app is installed in user 0 (`cmd package query-activities -a
  android.intent.action.SET_ALARM --user 0` finds none), so the alert path is measured at the platform,
  not by ear
- ✅ Time zone and display scaling are device-wide, not per user: one `persist.sys.timezone` and one
  `wm density` (320) for the whole box. The input method is stored per user and is the same LatinIME in
  users 0, 10 and 11 — read on 1st December 2026

**Window management** — all of it is in the table in section 3

- ✅ Free-form windows: snap, maximise/restore, minimise, task switcher ([section 3](#s3))
- ✅ Pointer and edge resize with a real mouse: dragging a window edge or corner resizes it — owner-confirmed with a real mouse on 1st December 2026. The earlier ☐ was a tooling limit, not an unknown: `input tap` and `input swipe` inject touchscreen-source events, which the freeform resize path ignores, and the box enumerates three relative pointers in `/proc/bus/input/devices` — Logitech `M510`, `M185/M225` and `M185` — against one K780 keyboard
- ✅ Multiple instances of one app, launched from the desk. This is the desk's multi-instance control,
  not `am start`: a second `am start` reuses the top-most instance ([section 3](#s3))
- ☐ Drag and drop of text and files between windows
- ✅ Desktop Chrome: sync, extensions, downloads
- ☐ Keyboard Shortcuts Helper, right-click menus, hover states
- ✅ Double-click to maximise: double-clicking a caption maximises the window — owner-confirmed with a
  real mouse on 1st December 2026; two injected taps on the same caption do nothing
- ❌ Meta+arrow snap: not bound. An injected `META_LEFT`+`DPAD_LEFT` against the focused, maximised Chrome
  window left its frame unchanged at `[0,72][3840,2159]`
- ☐ Printing to a network printer: both services are bound in `dumpsys print` for user 10
  (`com.android.desktop.printservice.IppPrintService` and `com.android.bips.BuiltInPrintService`), and
  discovery works — but this LAN advertises no printer. An mDNS browse from the Linux host returns 40-plus
  services (`_googlecast`, Sonos, Spotify Connect, the router itself) and not one `_ipp._tcp` or
  `_printer._tcp` entry, so the item is waiting on a printer, not on the box

**Display and graphics**

- ✅ 4K at 60 Hz: 3840×2160 on DP-2, density 320
- ☐ Second monitor: hotplug, mixed scaling, moving windows between screens
- ☐ Booting with the monitor on a different port (DP vs HDMI)
- ✅ VP9 hardware decode is registered: the Codec2 store offers cros-codecs VA-API decoders for vp9, avc
  and hevc, with secure variants for all three
- ☐ 4K playback on YouTube with CPU usage checked — the missing half of the line above
- ❌ AV1 in hardware: there is no AV1 hardware decoder on this image; `c2.android.av1` is software

**Peripherals**

- ✅ USB keyboard and the Logitech receiver's keyboard and mouse
- ☐ USB webcam in Meet and Camera: `uvcvideo` and `snd-usb-audio` are both registered USB drivers, so
  the image is not the blocker; no camera has been plugged in
- ❌ SD card reader: no MMC host controller ever registers — `/sys/class/mmc_host` is empty although
  `rtsx_pci_sdmmc` is loaded — so there is no reader on this box to test
- ☐ USB sticks formatted FAT32 and exFAT: the kernel carries the drivers (`vfat`, `msdos`, `exfat` in
  `/proc/filesystems`); mount and eject not yet exercised
- ❌ USB sticks formatted NTFS: no driver at all — `/proc/filesystems` lists no `ntfs` or `ntfs3`, and
  the image carries no `ntfs-3g`, so the stick cannot mount
- ☐ Game controller: `xpad` is registered for USB pads; USB and Bluetooth both untested
- ✅ K780 in Bluetooth mode: types, and coexists with the receiver's keyboard and mouse
- ☐ Media keys: the keyboard does report the whole set — `getevent -pl` lists `KEY_MUTE`, `KEY_VOLUMEUP`,
  `KEY_VOLUMEDOWN`, `KEY_PLAYPAUSE`, `KEY_PLAY`/`PAUSE`/`STOP`, `KEY_NEXTSONG`/`PREVIOUSSONG`, `KEY_MEDIA`,
  `KEY_CALC`, `KEY_HOMEPAGE`, `KEY_SEARCH` and `KEY_BRIGHTNESSUP`/`DOWN` — and the OS acts on them: an injected
  `KEY_VOLUME_DOWN` moved `STREAM_MUSIC` from 5 to 4, and `KEY_VOLUME_UP` put it back. What is untested is a
  physical press doing what the key promises in an app (transport control in a player, brightness), which is
  why this stays ☐

**Networking**

- ✅ Wi-Fi: Intel 9560 on iwlwifi, firmware loaded, associates. A 5 GHz association was measured on
  1st December 2026: 5260 MHz, 11ac, 1733 Mbps
- ✅ Ethernet: e1000e (Intel I219-LM, `8086:15bb`) with DHCP on the installed system. The link negotiates
  1000 Mb/s full duplex against this LAN's switch, and it is not merely nominally gigabit: three consecutive
  300 MiB fetches from this LAN host measured 117,579,374 / 117,556,130 / 117,583,462 bytes per second —
  117.6 MB/s, about 940 Mb/s or 94% of line rate — with `rx_errors`, `tx_errors` and `rx_crc_errors` all 0
  and 4 TCP retransmits across 314 MB. `ethtool` shows the controller advertises up to 10 GbE but the switch
  port advertises only 10/100/1000, so the gigabit ceiling is the far end, not the NIC
- ✅ Ethernet to Wi-Fi failover, measured in both directions on 1st December 2026. A device-side logger fetched
  from this LAN host over HTTP every 2 s and recorded which local address each connection sourced, so every
  sample names the transport in use:
  **Cable out** — last wired sample 14:54:22 (HTTP 200, sourced `eth0`); the 14:54:24 probe failed on its 3 s
  timeout while the default moved; from 14:54:29 traffic sourced `wlan0` and never failed again (12 consecutive
  200s, 4.0–9.9 ms). One lost request, about 5 s end to end.
  **Cable back** — carrier at 14:55:39, one bounce as it renegotiated, DHCP back at 14:55:43, default returned to
  `eth0` at 14:55:45. Not a single request failed on the return leg; `carrier_up_count` and `carrier_down_count`
  both 3 afterwards (boot plus the test's two edges). Wired latency is ~2.2 ms against 4–10 ms over Wi-Fi.
  adb fails over with the data path: its transport on the `eth0` address died with the link and a fresh one on
  the `wlan0` address took over — the same mechanism, seen from the debug channel.
  **Wi-Fi-off half** — 64 of 64 HTTP 200s at 2.59 ms mean over 2 min 10 s with `eth0` holding its lease, exactly
  as before: nothing moved because Ethernet was already the default, which is the point — the wired path is
  independent of Wi-Fi. The reverse is not symmetric for adb: switching Wi-Fi off takes the TLS adb listener
  with it, so that direction can only be observed from a device-side logger, not driven over adb
- ❌ ADB over a USB cable: not possible on this hardware, not merely untested. `/sys/class/udc` is empty, no
  `dwc3` device is instantiated though the driver is built in, `/sys/class/typec` is empty, and the image has no
  `android.hardware.usb.gadget.IUsbGadget` in its VINTF manifest — three separate reasons the box cannot present
  itself as a USB device. Every port (both root hubs, `usb1` at 480 Mb/s with 16 ports and `usb2` at 10 Gb/s with
  10 ports) hangs off the one host-only xHCI at `0000:00:14.0`. Tested rather than argued: a USB-C to USB-C cable
  between this box and a PC produced a config-error loop at both ends — the xHCI on each side raising host role,
  the PC logging `usb usb10-port1: config error` and this box `usb usb2-port2: Cannot enable. Maybe the USB cable
  is bad?` — and no UDC ever appeared
- ☐ WPA3: the stack is capable — `cmd wifi status` lists `WIFI_FEATURE_WPA3_SAE`, `WIFI_FEATURE_SAE_PK`,
  `WIFI_FEATURE_OWE`, MBO and FILS among its features, and `cmd wifi` will take `wpa3` as a network
  security type. What is missing is a network to prove it on: the saved profile for this AP is
  `wpa2-psk` with `PMF: false`, while the AP advertises `[WPA2-PSK][RSN-PSK+SAE][MFPC]` — transition
  mode, so the box connects with PSK and SAE is never exercised. The one SSID here that is SAE-only
  (`jB56A`, `RSN-SAE` with `MFPR`) is not a network this box holds a key for
- ☐ Quick Share with the Pixel
- ✅ Private DNS: a DoT hostname is set and validated — `UsePrivateDns: true`,
  `ValidatedPrivateDnsAddresses: 8.8.4.4` on the Ethernet network, 1st December 2026; an earlier check
  validated 1.1.1.1 and 1.0.0.1 on both Ethernet and Wi-Fi, with name resolution intact
- ✅ Always-on VPN: proved end to end on 1st December 2026 with a real WireGuard tunnel — a live
  handshake, byte counts and a Chrome page fetched through it. The test rig was removed afterwards at the
  owner's request (server unit disabled, `/etc/wireguard` and its keys deleted, the LAN firewall rules
  removed, app uninstalled, `always_on_vpn_app` cleared), so the box ships with no tunnel configured;
  boot-time enforcement of the setting is the one part still unobserved. What the image carries for IPsec
  and for SSL/TLS is in the VPN notes under this list

**Power and system** — one line each; the mechanisms are in section 2

- ✅ Wake from sleep with a keypress on the wired keyboard ([section 2](#s2))
- ☐ The rest of the wake: Wi-Fi, Bluetooth and the display all come back ([section 2](#s2))
- ✅ The phantom battery never triggers battery saver or a low-battery warning ([section 2](#s2))
- ⚠ Screensaver reaches a dark screen only through a guard running on another machine ([section 2](#s2))
- ✅ Clean shutdown and reboot, and power-on after a power loss
- ❌ CPU die temperature: no driver for it exists in this kernel; only the PCH and the Wi-Fi chip report
- ☐ Wall power at idle, during sleep and under load, using the smart plug

**Linux Terminal VM**

- ✅ `kvm_intel` is loaded, and `com.android.virtualization.terminal` is installed and enabled for user 10
- ✅ The Linux development environment toggle appears in Settings — owner-confirmed at the box on 1st
  December 2026
- ✅ The Debian VM installs, gets network access and shares files with Android — owner-confirmed at the
  box on 1st December 2026; the toggle and the guest live in Settings and the VM's own window, which is
  why neither half could be read over adb

**gbos86 port**

- ✅ `/data` and settings survive a reboot when running from the stick — owner-confirmed at the box on
  1st December 2026. The stick's own install keeps `/data` on the medium, which is why the check is per
  medium: the internal SSD install is a separate line below
- ✅ Install to the internal SSD and boot from it in UEFI
- ❌ Every `gbos.cfg` key takes effect: `LOAD_WIFI=0` does not — Wi-Fi still loads
  ([section 4](#s4))
- ☐ The module additions (coretemp, kvm_intel) and the `hook.sh` changes survive an update
- ✅ Updates are a re-install from a stick, not a download: virtual A/B on disk and an `update_engine`
  service run, but no OTA source is configured — no `update_engine` config directory, no Omaha URL
  ([section 0](#s0))
- ☐ Where the ~30 s boot stall comes from, under different boot conditions
- ❌ Root from adb: `adb root` is refused, there is no `su`, and KernelSU needs a manual grant in its
  own app

**Before daily use**

- ❌ SELinux enforcing. It is permissive now, so keep banking and work accounts off the box until this
  passes.

**VPN — what this image offers**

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
  third-party app riding `VpnService` — the path WireGuard already proved here. `/dev/net/tun` and
  `/dev/tun` exist, Conscrypt ships as an apex for TLS 1.3, and Play offers OpenVPN Connect to this device.
- Attestation-gated clients — FortiClient, AnyConnect with posture, Zscaler and their kin — will install and
  then refuse to connect: `verifiedbootstate=orange` with SELinux permissive fails Play Integrity's device
  verdict by construction.
- One VPN at a time: a second profile displaces the first, whichever type it is.

```{details} Evidence — the counters behind these ticks
Every tick was read on the box on 1st December 2026 over wireless adb, not inferred from earlier notes —
except the three pointer results (drag an edge or corner to resize, double-click a caption to maximise),
which are the owner's own tests with a real mouse. Those cannot be read from adb: `input tap` and
`input swipe` carry the touchscreen source, so a mouse is never synthesised, which is why those lines sat
at ☐ and ❌ while the hardware below them was fine. The counters: `dumpsys display` for the panel mode and density, `cmd wifi status` and
`wifi list-scan-results` for the 5260 MHz association and the AP's `RSN-PSK+SAE` capabilities,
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

Googlebook OS is built for Google's own laptop: it expects a lid switch, an ACPI battery, and a sleep
model driven by closing that lid. This box is an OptiPlex 7070 Micro — a desktop with none of the three.
Every fault in this chapter is that one mismatch seen from a different subsystem: the audio HAL is told
the lid is closed and stays suspended, the health HAL reads a flat unplugged battery, and sleep has no lid
to close. The same three will meet anyone running this image on another mini PC, which is why this
chapter, not the checklist, is the part that carries over to other machines.

### 2.1 No lid, so every cold boot is silent

**Symptom.** Media reports `PLAYING`, the volume is 15 of 15 and master mute is off, yet nothing is
audible on speaker, line-out or headphones. The tell is in the codec: while music plays, every
`Converter: stream=` tag on both codecs reads 0 — samples pushed into a codec that was never told to
listen.

**Cause.** There is no lid switch. Enumerating the input devices finds a sleep button, power buttons, the
Dell hotkeys and the HDA jacks, but no `SW_LID`, and `/sys/class/switch/` is empty. Android therefore
reports `LID_ABSENT`, `DesktopPowerService` treats that as a closed lid and sends `notifySuspend(true)` to
the audio HAL, which stays suspended and muted. The upstream account and fix are at
[gbos86.com/forum/t/71](https://gbos86.com/forum/t/71) (22nd November 2026); the same defect was first
found on an OptiPlex 7040 with the same ALC3234 codec.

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
on the next playback. Without a grant the only repair is a reboot, and the next cold boot is silent again.

```
adb shell 'su -c killall audioserver'
```

**The image does not automate it, despite the config.** `gbos.cfg` carries `LIDLESS_AUDIO=auto` and
`hook.sh` builds a `gbos_lidless_audio` service that would run `gbos/audio/lidless_audio.sh`, but that
script is not in this image's `audio/` directory and `init.svc.gbos_lidless_audio` reads `stopped`. The
automation exists as plumbing only.

**On a fixed image** — kernel with `CONFIG_INPUT_GBOS_VIRTUAL_LID`, `audio/lidless_audio.sh`,
`LIDLESS_AUDIO=auto` — nothing needs doing. To check a stick: `/sys/class/switch/` should list a lid,
`/postinstall/gbos/audio/lidless_audio.sh` should exist, and a `Lid closed` line in the boot log means the
fix is not active.

**Not proven.** The causality is inferred. Every boot captured during the diagnosis was silent with all
converters at `stream=0` and sound followed the restart each time, but no controlled boot was run without
the restart, and the first HAL instance's own log was lost to logcat's ring buffer. Boot 8 is the only
boot with before/during/after captures — its `codec0.txt` holds five `Converter: stream=0` tags and no
`stream=1`, taken while playback was reported as running; boots 9 and 10 carry the same card and codec
inventory (`ALC3234 Analog`, three HDMI PCMs) but no counter captures. The mechanism is also cited from
an OptiPlex 7040, so this Micro is a different data point rather than a replication, and
`LIDLESS_AUDIO=auto` has never actually run here.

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

**Never probe it with `dumpsys battery set ...`.** That call returns `DEAD_OBJECT` from the battery
service within seconds, takes system_server with it and powers the box off; a pack made to read empty took
this machine down with `ro.boot.bootreason=shutdown,battery`. Read battery state with plain
`dumpsys battery` only.

**Workaround.** Give Android a pack to read: an init service on `post-fs`, before the HAL class starts,
builds a tmpfs holding a `battery/` supply and an `AC/` supply and bind-mounts it over
`/sys/class/power_supply`. It is seeded high and on mains, because the first read is the one the HAL acts
on. This is not a kernel module and not `test_power`: it is `gbos/fake_battery.sh` plus the
`FAKE_BATTERY*` keys in `gbos.cfg` (section 4).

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
`Dreaming` and runs the photo screensaver. Suspend itself is s2idle only.

**Workaround, and USB wake is what makes sleep usable.** On a stock image the display-off suspend powers
the xHCI ports down a moment after it settles, so a keypress never reaches the kernel and only the chassis
button wakes it. `usb/wake_on_suspend.sh` (service `gbos_usb_wake`, `USB_WAKE=auto`) writes `enabled` to
`power/wakeup` and `on` to `power/control` on every USB device **and interface**, plus the xHCI
controllers, after which a keypress on the wired keyboard resumes the box: `PM: suspend entry (s2idle)` →
`exit`, and `suspend_stats/success` moves 0 → 1.

**Keep Block Sleep enabled in the BIOS.** With it off the firmware advertises S3, the kernel selects
`deep`, and with every GPE disabled the next sleep is a one-way trip — the box leaves the network about
five seconds after the keypress and needs a 5–10 second hold of the power button. Section 6 has the
recovery steps for a box that has already taken that trip.

**Bluetooth cannot wake this box yet.** On screen-off Android enters `SuspendedState` with
`bluetooth.power.suspend.disconnect_acl.enabled=true`, so the ACL link is dropped and a Bluetooth mouse
or keyboard has no link left to wake from. The `persist.bluetooth.power.suspend.*` overrides only seed
values at the next boot, and the stack reads them when Bluetooth starts — so a `getprop` reading `false`
beside a state machine still saying `Disconnect ACL on suspend=true` means Bluetooth has not been
restarted, not that the setting failed. Until that path is reworked, treat Bluetooth as a wake source
that does not exist.

**The screensaver is a separate problem, and its fix is not on this machine.** With `screensaver_enabled=1`
the idle timeout enters `Dreaming`, PowerManagerService holds the display for as long as the dream runs,
and when the photo dream finishes itself the box returns AWAKE (`WAKE_REASON_DREAM_FINISHED`) — photos,
desktop, photos, panel lit all night, with no wake lock to find. Nothing in the framework darkens the
panel after a dream. What was used here is a systemd timer on the Linux host that fires `keyevent 223`
over adb after a dwell; that timer is currently disabled, so the box does not darken itself today.

**Stopgap for an image without the USB arming service** — keep the box out of sleep while on mains, and
undo both once the service is installed, or the box never sleeps at all:

```
adb shell settings put global stay_on_while_plugged_in 7
adb shell settings put system screen_off_timeout 2147483647
```

**Not proven.** The wake test covers the wired keyboard only; Bluetooth is a separate path and, as above,
not working.

```{details} Evidence — suspend and the boot stalls, in numbers
On the 29th November stick the boot log holds seven s2idle entries that each exited within 20–40 ms, plus
one `freezing user space processes aborted ... 805 tasks refusing to freeze`. Those are normal `EBUSY`
aborts on a desktop with services holding wake locks, not a broken suspend path — collected here so the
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
| Restore a snapped window | yes | returns the pre-maximise geometry, which after a snap is full width |
| Minimise | yes | the task moves to the minimised desk and focus drops to the window underneath |
| Task switcher | yes | `input keyevent 187` gives one desk card with per-window close buttons, not phone recents |
| Meta+arrow snap | no | an injected `META_LEFT`+`DPAD_LEFT` on the focused maximised window changed nothing |
| Resize by dragging a corner | yes | with a real mouse; injected touch does nothing, `am task resize` works |
| Second instance via `am start` | no | a second launch reuses the top-most instance — the desk's own multi-instance control is the only way to get one |

The one trap worth repeating: a drag that lands on the wrong window scrolls that window instead of
snapping the one you meant. Confirm `mCurrentFocus` names the target package before dragging.

## 4. gbos.cfg reference

The keys the image actually reads, with the default in the shipped file and whether this machine has
proved it. Everything here is edited on the stick and takes effect at the next boot from it.

| Key | Default | Effect | Verified here |
|---|---|---|---|
| `MODE` | `ask` | `ask` shows the menu (live / install-update / boot installed), `live`, `install`, `boot` | yes — menu appears, install and boot both used |
| `SHELL_AT` | `none` | `early` or `pre_android` drops to a root shell during boot; `none` is normal | no |
| `LOAD_I915` | `auto` | `auto` coldplugs the graphics driver by hardware match, `1` forces it, `0` disables it | no |
| `LOAD_WIFI` | `0` | load the Intel Wi-Fi driver from the stick | **no — Wi-Fi loads anyway, so `0` has no effect** |
| `EXTRA_SLEEP` | `0` | seconds to pause before handing over to Android init | no |
| `DENSITY` | `auto` | dpi; `auto` scales from the resolution, unset is Google's stock 260 | yes — 320 here |
| `RESOLUTION` | empty | render smaller than the panel and scale up; empty is native | no |
| `REQUIRE_AVX` | `1` | stop with a message if the CPU lacks AVX2 rather than panicking in init | yes — the 9700 has AVX2 |
| `GPU_SOFTWARE` | `auto` | SwiftShader when no Intel GPU is present | n/a — i915 bound |
| `GPU_VULKAN` | `auto` | pick RADV or SwiftShader on an AMD GPU | n/a |
| `HWDETECT` | `1` | detect the machine at boot and load matching drivers from `gbos/modules` | yes — `hwdetect.txt` every boot |
| `DEBUG_LOGS` | `0` | rotating logcat, KMS debug and delayed audio/display/AI diagnostics | yes — 1 on the diagnostic boots, which is why boot 8 is the one with counters |
| `LIDLESS_AUDIO` | `auto` | restart the audio HAL once the boot settles; the script is absent from this image, so nothing runs | **no — plumbing only, section 2.1** |
| `USB_WAKE` | `auto` | wake-enable every USB device and interface plus the xHCI controllers | yes — keypress wakes the box |
| `USB_WAKE_ALARM` | `0` | also arm an RTC wakealarm so a suspend test cannot strand the machine | no |
| `FAKE_BATTERY` | `auto` | bind-mount a tmpfs battery and AC supply over `/sys/class/power_supply` | yes — section 2.2 |
| `FAKE_BATTERY_LEVEL` | `90` | seeded capacity; keep it high or the health HAL shuts down | yes |
| `FAKE_BATTERY_STATUS` | `Charging` | seeded status | yes |
| `FAKE_BATTERY_AC` | `1` | AC supply online | yes |
| `KSU_MANAGER` | `1` | install the KernelSU manager app on first boot | yes — `me.weishu.kernelsu` present |
| `SENSOR_HAL` | `1` | Latitude 7320 accelerometer/light-sensor trial, DMI-gated | n/a |
| `INSTALL_DISK` | commented | name the disk to install to when there is more than one internal disk | no |
| `GBOS_INSTALL_MODE` | commented | pre-answer dual-boot vs clean | no |

## 5. Play certification and phone pairing

The Store and Google account sync work without certification; what certification gates is the Play
Protect banner, Play Integrity verdicts, and DRM-dependent apps.

- **The box is uncertified.** Play Store's About screen reads "Device is not certified", and registering
  user 10's 16-hex value at Google's uncertified-device page did not change it within twenty minutes,
  including after force-stopping the Store, GSF and GMS.
- **`android_id` is per user, and only one of them is the right one.** `settings --user N get secure
  android_id` returns a different value for users 0, 10 and 11. Registering the wrong user's ID does
  nothing, and `settings get secure android_id` without `--user` silently answers the current user.
- **`content query --user N` is not authoritative here.** On this build the flag is ignored, so the same
  key can print user 0's row whichever user you pass. Use `settings --user N get ...` for values.
- **`android_id` is not the GSF ID.** The registration page wants the row inside `gservices.db`, which is
  root-only and unreadable from `shell`; on GApps builds GSF stores the SSAID there too, which is why
  submitting the SSAID was tried — as a hedge, not because it is proven to be the same number.
- **Do not use the Store's in-app "Fix device issue".** On Store 54.x it only offers a user factory
  reset and no longer prints the GSF ID.
- **Phone pairing does not complete.** The QR code opens the phone's own pairing toggles and the 7070
  never answers; pairing was retried after the certification attempt with logcat running and still
  stalled. Treat it as unfinished rather than as a bug with a known cause.

Scope, so certification does not read as more than it is: registration would flip the banner and unblock
ordinary Play installs. It does not make the build CTS-passing or Google-signed, so Play Integrity
verdicts — banking apps, some DRM playback — would still fail.

## 6. Recovery

- **Sleep that does not come back.** Hold the power button 5–10 seconds. Then check the BIOS setting
  from section 0: S3 with no armed wake source is the usual cause, and `Block Sleep` must be enabled —
  section 2.3 explains why, in one place.
- **A failed or interrupted update.** The installer writes `super.img` into the GBOSSYS partition and
  verifies it file by file; an interrupted run leaves a half-written system image. The way back is a
  stick, not a key command: boot the stick (the live entry always works, writes nothing) and re-run the
  installer, either updating to the same build again or installing clean. There is no user-visible
  "boot the other slot" — the disk is virtual A/B, but the installer manages the image on GBOSSYS rather
  than switching slots, so a rollback means the previous stick.
- **Keep the previous stick.** It is the only rollback image this machine has.
- **Nothing that needs root is recoverable from adb.** If a change needs `su`, it needs a stick boot or
  a KernelSU grant first; see the root item in section 1.

## Appendix A. Device and desktop detail

The measurements that do not change a decision, kept out of the prose above.

- **CPU**: i7-9700, 8 cores / 8 threads, 3.0 GHz base. PL1 65 W, PL2 100 W (RAPL `long_term` /
  `short_term`), with a 7.99 s PL1 time window. Dell's Micro chassis normally carries a 35 W T-series
  part, so a 65 W chip in a 1-litre box is worth knowing before copying any of this to another Micro —
  the board evidence (part `0Y3R3K`) says 7070 MFF, and the CPU is what the firmware and `/proc/cpuinfo`
  report.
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

## Changelog

- **6.4 — 1st December 2026.** Restructured; no verdict changed. Sections 2–4 were three chapters making
  one argument — Googlebook OS expects a laptop, this is a desktop — and each of them repeated itself in
  the section 1 subgroups, in the closing "what is not proven" list and in recovery. They are now one
  chapter, "Desktop quirks: no lid, no battery", with a subsection per fault carrying symptom, cause,
  workaround and caveat, and the matching caveats from the old section 9 moved into the subsection they
  qualify. Section 1's Sound and Power groups are one line per check with a link into that chapter; window
  management, the `gbos.cfg` reference, certification and recovery renumbered 3–6, with every reference
  updated. The old section 9 is gone: each claim now carries its own "not proven" note. `28 of 67`
  unchanged.
- **6.3 — 1st December 2026.** `/data` and settings surviving a reboot is ✅ on the owner's word: he
  rebooted a stick install and its state came back, so the line moves off ☐ and is attributed to his
  hands rather than to a probe. `28 of 67`.
- **6.2 — 1st December 2026.** Three items ticked by the owner at the box, and one measured. The Linux
  development-environment toggle, the Debian VM installing with network access and file sharing with
  Android, and always-on VPN are all ✅ now; the VPN line goes back from ⚠ because the owner counts the
  proven tunnel as the result, and the rig's removal (server unit disabled, keys and firewall rules gone,
  app uninstalled, `always_on_vpn_app` cleared) is a provisioning fact rather than a capability gap —
  boot-time enforcement stays named as the one unobserved part. Background-user alerts were read over adb
  instead of guessed: user 0's notification records are kept separately from user 10's and nothing crosses
  the user boundary, while user 0's own alarms keep firing with user 10 in front, measured as one extra
  `u0a208` delivery between 19:18 and 19:19. `27 of 67`.
- **6.1 — 1st December 2026.** The VPN block is now bullets rather than one paragraph buried in a
  checklist line, and the WireGuard test rig is gone from both ends — server unit disabled, `wg0` and
  `/etc/wireguard` removed, LAN firewall rules deleted, app uninstalled and `always_on_vpn_app` cleared —
  so the always-on line drops from ✅ to ⚠: it was proved, it is not provisioned now, and boot
  enforcement was never seen. The IPsec and SSL/TLS inventory moved into the new list unchanged.
  `23 of 67`.
- **6.0 — 1st December 2026.** SSL/TLS VPN answered in the same line: no platform profile type for it (the
  editor's three IKEv2 types are the whole list), so it is a `VpnService` app — which this box has already
  proved with WireGuard — over a `/dev/net/tun` that exists and a Conscrypt apex that is present. The
  attestation-gated enterprise clients are called out as unable to pass, by mechanism rather than by
  guess. `24 of 67` unchanged: nothing here is a new check.
- **5.9 — 1st December 2026.** Added the IPsec inventory to the VPN line, after the owner asked whether
  the box supports it: the IPsec mainline module, `IIpSecService`, the two `ipsec_tunnel*` features and
  kernel `XFRM_USER`+`INET_ESP` are all present, and the VPN editor offers IKEv2 in MSCHAPv2, PSK and
  RSA flavours — no L2TP/IPSec or PPTP. The tunnel itself is left unbuilt and named as such, because
  bringing one up means taking the WireGuard profile down.
- **5.8 — 1st December 2026.** (Superseded by 6.1, which removed the rig.) Always-on VPN was no longer an
  empty setting. WireGuard was installed on
  the box from the Play Store, a tunnel typed into it against a new WireGuard server on the Linux host,
  and `always_on_vpn_app` set to `com.wireguard.android`. Proven end to end rather than by the toggle:
  `wg show` on the server has a live handshake and byte counts, and Chrome pulled a page over the tunnel
  (`ESTABLISHED` from `10.9.9.2` to a listener on `10.9.9.1`). Split tunnel, so the adb transport never
  rode on it. The boot-enforcement half is named as still unproven. `24 of 67`.
- **5.7 — 1st December 2026.** Four ☐ lines turned into measured answers without touching the box's
  desktop. Widevine is a software CDM: the HAL dump gives `default_security_level: L3`, `soc_model:
  Software`, `tee_os: none`, so HD streaming is impossible on this box and the old "L1 is at least
  possible" guess is withdrawn — the line becomes ❌. WPA3 gets its real blocker named: the stack carries
  `WIFI_FEATURE_WPA3_SAE`, `SAE_PK`, `OWE` and FILS, the saved profile is `wpa2-psk` with `PMF: false`,
  and the only SAE-only SSID in range is one this box has no key for. Always-on VPN is `null` in both
  global settings, so there is nothing to switch on; printing has both services bound and no printer on
  the LAN — an mDNS browse returns no `_ipp._tcp` or `_printer._tcp` at all. `23 of 67`.
- **5.6 — 1st December 2026.** Three window-management lines corrected by the owner at the box, with a real
  mouse: dragging an edge or corner resizes a freeform window (the ☐ becomes ✅), and double-clicking a
  caption maximises (the ❌ was a touchscreen-injection artefact, now split off as its own ✅). What
  remains broken is keyboard-only snapping: `META_LEFT`+`DPAD_LEFT` injected against the focused, maximised
  Chrome window left its frame at `[0,72][3840,2159]`, so that line keeps its ❌ and now carries its own
  evidence. The pointer hardware behind the two new ticks is in `/proc/bus/input/devices`: three relative
  pointers (Logitech M510, M185/M225, M185) beside the K780 keyboard. `23 of 67`.
- **5.5 — 1st December 2026.** The keyboard line split, because "media keys" was asserting more than was
  tested. The K780 itself stays ✅; media keys become their own ☐ with the evidence that does exist — the
  keyboard reports every media usage in `getevent -pl`, and the OS handles them (injected KEY_VOLUME_DOWN
  moved STREAM_MUSIC 5 → 4 and back) — and the gap named: a physical press driving an app.
- **5.4 — 1st December 2026.** The previous edition is retired. Everything it held lives here now, so
  `dell7070-micro.html` is no longer built or listed in the index; the URL is a redirect stub to this page,
  the same way the original slug is handled. The build drops that report and fails if the index lists it.
- **5.3 — 1st December 2026.** Failover closed in both directions, by hand on the RJ45, with a device-side
  logger recording which local address sources every fetch. Cable out: last wired 200 at 14:54:22, one probe
  lost to its 3 s timeout, traffic on `wlan0` from 14:54:29 — about 5 s, one request lost. Cable back: carrier
  14:55:39, one renegotiation bounce, DHCP 14:55:43, default back on `eth0` 14:55:45, nothing failed. The ❌
  for ADB over USB now carries the C-to-C experiment — a config-error loop on both hosts, no UDC — instead of
  arguing from an empty `/sys/class/udc`. Ethernet line gains the measured figure: 117.6 MB/s, 940 Mb/s, 94% of
  line rate over three 300 MiB fetches, zero errors, 4 retransmits per 314 MB, with the 1 Gb ceiling traced to
  the switch's advertised modes.
- **5.2 — 1st December 2026.** Adb transport archaeology, prompted by an attempt to hold a control channel
  with Wi-Fi off. Three transport facts promoted into section 0.4: the wireless-debugging TLS listener binds
  every address but dies with Wi-Fi (`svc wifi disable` closed 36805 on both addresses in ~5 s), the plain
  listener is loopback-only (`service.adb.listen_addrs = tcp:localhost:5555`, so a LAN connect to 5555 is
  refused), and there is no USB route at all because the box has no UDC (`/sys/class/udc` empty, no gadget
  module) — which is why a host-to-host cable produces no enumeration (a C-to-C attempt in 5.3 showed the
  stronger form: a config-error loop at both ends). New ❌ line for
  ADB over USB. The failover item now carries the measured Wi-Fi-off half: 2 min 10 s, 64/64 probes at
  2.59 ms mean, `eth0` unaffected; the reverse direction still waits on hands. `20 of 65`.
- **5.1 — 1st December 2026.** Driver probe of the running system, read-only over adb. NTFS sticks are
  a known failure, not an untested item: there is no `ntfs`/`ntfs3` in `/proc/filesystems` and no
  `ntfs-3g` in the image, so the storage line split into three — SD, FAT32/exFAT, NTFS. The SD reader
  has no host controller at all (`/sys/class/mmc_host` empty with `rtsx_pci_sdmmc` loaded). The webcam
  and controller items now record that `uvcvideo`, `snd-usb-audio` and `xpad` are present, so those
  tests are waiting on hardware, not on the image. The failover item says which interface is actually
  the default (Ethernet, not Wi-Fi) and why the switch cannot be flipped from this side. Private DNS
  addresses refreshed to the ones live today. `20 of 64`.
- **5.0 — 1st December 2026.** Reviewed edition. Commands moved into real code blocks (two of them were
  rendering as one line, and the `killall audioserver` recipe is now described accurately as needing
  root). Three-state checklist: ✅ / ⚠ / ❌ / ☐, with the half-passed items split. Install guide and
  `gbos.cfg` reference added. Certification and phone-pairing findings, and recovery, are new sections.
  The hardware-identification notes moved to the machine summary; the duplicates around the audio
  caveat and window management are gone; the version is stated once.
- **4.x — 1st December 2026.** Earlier editions of the same record: ticks added as tests passed, the
  pass counter introduced, the gbOS86 credit added.
- **1.0 — 29th November 2026.** First edition: the silent-audio diagnosis and the boot evidence.

Published at <https://barmynon.github.io/gbos86-notes/gbos86-dell7070-micro-guide.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and build gates live in that repository.