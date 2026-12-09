# gbOS86 on a Lenovo ThinkPad X1 Carbon Gen 9 — test record

**Document version: 0.3** — 9th December 2026. New project: a clean gbOS86 image for a laptop that is
not a desktop, built without the workarounds the OptiPlex 7070 needed, to get at one thing the port has
never had on this hardware — the fingerprint reader.

## 1. What this project is, and what it is not

This is a **new** image rather than a rebuild of the 7070's. The X1 Carbon is a laptop: it reports a lid
switch, it has a battery that the health HAL can read, and it suspends from the lid. The 7070 workarounds
exist to fake exactly those three things on a machine that has none of them, so carrying them here would
be carrying three wrong answers.

- Not a rebuild of the 7070 image: no `LIDLESS_AUDIO`, no `USB_WAKE`, no `FAKE_BATTERY`, and no
  virtual-lid kernel driver.
- Not a re-port: the public tree already points at the newest Google build, so the image is upstream
  plus nothing.
- The objective is the fingerprint reader. Everything else in this document exists so that there is a
  trustworthy platform underneath it.

## 2. The machine

Model-family values are what the hardware is documented to be; the "this unit" column is filled from the
box itself once it has booted once, because a 20XX SKU can differ in panel, radio and storage.

| Item | Expected (X1 Carbon Gen 9) | This unit |
|---|---|---|
| Platform | Tiger Lake-U, i7-1165G7 / i7-1185G7 class, AVX2 | to be read at first boot |
| Graphics | Intel Iris Xe (i915) | to be read at first boot |
| Wi-Fi | Intel AX201, `8086:a0f0` | to be read at first boot |
| Audio | Intel Tiger Lake HDA, `8086:a0c8` | to be read at first boot |
| Fingerprint | Synaptics Prometheus, `06cb:00fc` | to be confirmed with `lsusb` |
| Lid | real `SW_LID` switch | to be confirmed at first boot |
| Firmware | UEFI, no legacy CSM path needed | to be read via `dmidecode`/`/sys` |

The `06cb:00fc` identification comes from the ArchWiki page for this model and from the linux-hardware
probe database; it is a model-family claim until `lsusb` on this unit confirms it, and the whole
fingerprint plan in section 4 depends on that ID.

## 3. Image provenance: newest Google build, upstream tree, nothing else

Google publishes a recovery image per build, and the port can only move to a build once its recovery
exists. As of today the newest is:

| Field | Value |
|---|---|
| Version | `17.CL3B.260622.286.R2` |
| Build | `16833189` |
| Recovery published | 3rd December 2026, 17:47:48 GMT |
| Recovery size | 7,800,124,986 bytes |
| Listed as current Stable by | cros.tech/googlebook/lapis; dated by Google's own `Last-Modified` |

The port tree already pins that build — `lapis/BUILD` in upstream `linuxkid473/gbos-x86` reads
`BUILD_ID=16833189`, `VERSION=CL3B.260622.286.R2` — so "latest Googlebook, no local version bump" and
"upstream tree" are the same image.

What was deliberately left out, and the check that proves each:

- No `usb/audio/lidless_audio.sh`, no `usb/wake_on_suspend.sh`, no `usb/fake_battery.sh` — absent from the
  tree, not disabled by a setting.
- No `LIDLESS_AUDIO`, `USB_WAKE` or `FAKE_BATTERY` keys in `usb/gbos.cfg` — zero matches.
- No virtual-lid kernel driver: the boot image is the committed prebuilt, and its embedded config has no
  `GBOS_VIRTUAL_LID` symbol.
- No camera bridge: the IPU6 bridge is DMI-gated to a Latitude 7320 and the build was run with it off,
  which is also the only way it completes without that machine's calibration files.

## 4. The fingerprint reader is a HAL project, not a setting

This is the finding to start from, because it reorders the work: **the port's fingerprint HAL cannot
drive this laptop's sensor.**

- The image ships `usb/gbos_fp`, an AIDL v4 biometric HAL written by the port for one device. Its own
  source header says so: *"Latitude 7320 Detachable's Goodix 27c6:6384 match-on-chip USB sensor"*, and the
  HAL identifies itself as `Goodix fingerprint sensor (27c6:6384)`.
- The X1 Carbon Gen 9 carries a **Synaptics Prometheus, `06cb:00fc`**. Different vendor, different
  protocol, different pairing model.

So an image built today will boot with no fingerprint support at all on this machine. Getting it needs,
in order:

1. **Confirm the sensor ID and its state** — `lsusb -d 06cb:` on the box, and check the reader's USB
   interface is not held by another driver. If the unit turns out to carry a Goodix `27c6:xxxx` instead,
   the existing HAL is the starting point rather than a dead end, and this section changes.
2. **An open driver for the sensor.** The only open implementation of the Prometheus family is
   libfprint's `synaptics` driver. It is Linux userspace C using OpenSSL for the sensor's TLS session,
   which is the useful part: the cryptographic framing and the image transfer sequence are already
   written and tested.
3. **A biometric HAL to sit above it.** Android's fingerprint stack expects
   `android.hardware.biometrics.fingerprint` (AIDL v4 on this build) — enrol, authenticate, delete,
   enumerate — with the vendor-specific protocol behind it. The port's `fingerprint/` directory is the
   model for that interface: `gbos_fp.c` implements it for Goodix, including the binder plumbing.
4. **Then the login surface**: the OS's own lock screen and any enrolled-print policy, which is a
   settings question only once 3 works.

Two shortcuts worth naming and rejecting: a PC/SC or fprintd bridge needs DBus and a Linux userland the
image does not have; and any cloud or vendor SDK for the sensor would take the biometric off the device,
which is the opposite of the point.

**How much of the existing HAL is reusable:** the Android half, nearly all of it. `gbos_fp.c` is a
freestanding C program — its own syscall and libc stubs, no libc++ runtime — linking only
`libbinder_ndk`, `liblog` and `libcrypto`, and it implements `android.hardware.biometrics.fingerprint`
V4 itself: the service registration, the session and callback objects, enrolment storage, lockout policy
and the AIDL transaction codes. None of that is Goodix-specific. What is vendor-specific is the transport
and the command protocol behind it, and the fact that `libcrypto` is already linked means the Synaptics
side's TLS session has a crypto library to build on rather than needing one added to the image.

## 5. Build record

| Field | Value |
|---|---|
| Port tree | `linuxkid473/gbos-x86` at `6e23594`, 6th December 2026 |
| Working tree edits | none — the build ran from an unmodified checkout |
| Build type | `--standard` (live USB installer, 10 s boot menu) |
| Command | `GBOS_IPU6_CAMERA_BRIDGE=0 ./build.sh --standard -y` |
| Fingerprint HAL | skipped: it needs the kernel build setup (private toolchain image) and would not match this sensor anyway; the committed prebuilt is what ships |
| Artefact | `dist/gbOS86-20261209.img`, 6,712,983,552 bytes, sha256 `d06a54e4…8295b62` |
| Build result | one pass, stages 1–4, `EXIT=0`; recovery downloaded at ~50 MB/s; image written 10:42:36 |
| Image gates | `mdir` at the FAT offset lists real installer sizes (sfdisk 84,016 B, mke2fs 108,864 B, partx 51,272 B), not the 4096-byte truncation a failed write shows |

The build is the same three steps the port documents for any machine: Google's recovery image is
downloaded and six partitions are streamed out of it, then modules/firmware/driver payloads are fetched
from the project's release, then `tools/make_gbos86_image.sh` assembles the GPT image.

## 6. The stick, and installing

The stick enumerated on this host at **480 Mb/s** behind a USB 2.0 hub, not the USB 3 link the port
label implies — worth stating before any write-rate complaint, because a 480 Mb/s link caps a flash
write at tens of MB/s whatever the NAND can do. Measured: **12.3 MB/s**, 6,712,983,552 bytes in 545 s,
written with `oflag=direct` so the rate is the device's and not the page cache's.

The write was verified rather than assumed: the read-back is byte-identical to the image, `fsck.fat` on
the FAT partition lists 7,436 files with no repair needed, and reading the installer payload back off the
stick through mtools shows the real binary sizes. A spot probe alone would not prove 6.7 GB landed, which
is why the filesystem check and the payload read are part of the gate.

On the X1 Carbon:

- UEFI boot only, **Secure Boot off**, and the NVMe left as NVMe (no RAID/RST mode to change).
- Boot menu: **F12** on Lenovo, then the USB entry.
- Menu item **1** boots live and writes nothing; menu item **2** installs. Live first, always — it leaves
  `gbos/logs/boot-N/` on the stick, which is the only pre-install evidence there is.
- Installing wipes the internal disk and asks for its serial number; dual-boot needs unallocated space.

## 7. Test checklist

The graded rows for this project. ✅ is measured, ☐ is not yet tested, ❌ is a known failure.

**5 of 10 checks pass — 50%**

✅ 5 · ❌ 1 · ☐ 4

- ✅ Latest Google recovery is `16833189` / `17.CL3B.260622.286.R2`, published 3rd December 2026 — cros.tech current-Stable listing, confirmed by Google's own `Last-Modified` on the zip.
- ✅ The port tree already pins that build, so the image needs no version bump.
- ✅ The tree carries none of the 7070 workarounds: no lidless-audio, USB-wake or fake-battery scripts, no `gbos.cfg` keys for them, and no `GBOS_VIRTUAL_LID` in the committed kernel config.
- ❌ The shipped fingerprint HAL is Goodix `27c6:6384` only; this machine's sensor is Synaptics `06cb:00fc`, so a stock image has no fingerprint support here.
- ✅ The image builds from the clean tree and the artefact is a bootable GPT of 6,712,983,552 bytes.
- ✅ The stick is written and verified: read-back byte-identical, FAT clean (7,436 files), installer payload sizes real.
- ☐ The image boots live on the X1 Carbon and writes `hwdetect.txt`.
- ☐ Lid switch, battery reporting and lid-suspend behave as a laptop on this machine (they are the reason the 7070 fixes are absent).
- ☐ Wi-Fi, audio, keyboard backlight, trackpad and panel brightness work on this machine.
- ☐ The sensor is confirmed as `06cb:00fc` with `lsusb`, and a driver path for it is chosen.

## Changelog

- **0.3** — 9th December 2026: build and flash measured (image sha256, 12.3 MB/s, verified read-back); the reusable half of the HAL scoped.
- **0.2** — 9th December 2026: checklist headline added; hero picture removed until a photo of the unit exists.
- **0.1** — 9th December 2026: project opened. Build provenance, the Goodix/Synaptics finding, and the checklist skeleton.

[gbOS86 notes index](index.html)
