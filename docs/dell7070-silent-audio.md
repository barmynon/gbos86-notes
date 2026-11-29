# Silent audio on a Dell OptiPlex 7070 All-in-One running gbOS86

Symptom, mechanism, the restart that restores sound, and the upstream fix this image does not carry

**Document version: 1.0** · published 29th November 2026 · First edition

    Machine        Dell OptiPlex 7070 All-in-One, BIOS 1.35.0, Core i7-9700
    Image          gbOS86, Android 17, build CL3B.260622.276.R5, gbos files dated 25th November 2026
    Kernel         6.18.21-gbos-whl #64, built 23rd November 2026 08:12 UTC
    Codec          Realtek ALC3234 on HDA Intel PCH (card0), HDMI on codec#2
    Evidence       boot 8 of the USB image, 29th November 2026, 16:06-16:17 UTC, over wireless adb
    Document       version 1.0, published 29th November 2026

About this document: it is an incident record for one machine, not a survey. It says what was
heard, what the audio stack reported while it was silent, which explanations were tested and
discarded, and what currently restores sound. Section 9 lists what the evidence cannot support;
read it before quoting any conclusion here as a general rule for gbOS86.

## 0. Summary

The box is silent at every cold boot, and the cause is a lid that does not exist. gbOS86 presents
itself as a Googlebook, an Android laptop build; on a machine with no lid switch Android reports the
lid as `LID_ABSENT`, Google's `DesktopPowerService` interprets that as "lid closed", and it suspends
the audio HAL and asserts master mute at start-up. The codec is detected, the volume slider moves,
media apps report PLAYING, and nothing is audible on speaker, line-out or headphones.

This stick carries an image from before the published fix. The kernel registers no lid switch of any
kind, the `gbos` folder has no `audio/lidless_audio.sh` and no `LIDLESS_AUDIO` switch in `gbos.cfg`,
and its mixer paths enable neither Line Out nor the headphone jack — the three parts of the fix
published on 22nd November 2026 under gbos86.com/forum/t/71 are all absent here.

What restores sound on this image is one restart of `audioserver` after boot. On boot 8 the staged
boot probe did exactly that at 16:11:08-16:11:10 (device clock). The internal speaker was audible
afterwards, and a Bluetooth soundbar connected at 16:12:56 played SBC 44.1 kHz 16-bit stereo from
16:13:00 onwards, still streaming at 16:16:59 with the A2DP output thread never in standby.

The cause is untouched by that workaround: every cold boot starts silent again until something
restarts the HAL. Section 8 gives the two ways to stop depending on that.

## 1. The machine and the image

Everything in this section was read from the running box over adb on 29th November 2026, except the
forum reference, which is cited by URL.

**Table 1 — Hardware, image and access, as read from the machine.**

| Component | Value | Why it is stated |
|---|---|---|
| Chassis | Dell OptiPlex 7070 AIO, DMI board 0Y3R3K, BIOS 1.35.0 | The defect class is desktops and all-in-ones with no lid switch |
| Input devices | "Dell AIO WMI hotkeys" and "Dell WMI hotkeys" among input0..input16 | Confirms the AIO chassis from inside Android, not from a label |
| CPU | Intel Core i7-9700, 8 threads | Placed so anyone can reproduce it on comparable silicon |
| Kernel | 6.18.21-gbos-whl #64, 23rd November 2026 08:12 UTC | A kernel built after the fix was published that does not contain it |
| OS | gbOS86, Android 17, CL3B.260622.276.R5, build type user, ro.secure=1 | ro.debuggable=0 is why adb root is refused and the boot logs stayed unreadable |
| Audio hardware | HDA Intel PCH (card0); codec#0 Realtek ALC3234, vendor 0x10ec0255, subsystem 0x1028092e; codec#2 Intel HDMI | Same codec as the upstream report, different chassis |
| Analogue pins | 0x14 Speaker (fixed internal), 0x1b Line Out, 0x21 Headphone | All three were silent; the upstream fix addresses the latter two by name |
| Boot media | /dev/sda, labelled GBOS; gbos folder files dated 25th November 2026 13:27 | Dates the image and shows the fix predates it |
| Config | DEBUG_LOGS=1 and RUN_SH_BACKCHANNEL=1 in /postinstall/gbos/gbos.cfg | The diagnostic gates that made the boot-8 probe possible |
| Access | Wireless adb (address withheld), uid 2000 shell | Read-only view; no root on the box |

## 2. The symptom, in numbers

The complaint is simple — no sound — but the interesting part is that every counter a user would
check looked healthy while the box was mute.

**Table 2 — What the audio stack reported on boot 7 while music was playing and nothing was audible.**

| Observation | Value | Read with |
|---|---|---|
| Media state | PLAYING (Chrome), position advancing | dumpsys media_session |
| Output thread standby | no | dumpsys media.audio_flinger |
| Master volume, master mute | 1.000000, off | dumpsys media.audio_flinger |
| STREAM_MUSIC index | 15 of 15 | cmd media_session volume |
| HDA controller interrupts | rising about 250 per second | /proc/interrupts |
| Converter stream count, codec#0 | 0 on the analogue outputs | /proc/asound/card0/codec#0 |
| Converter stream count, codec#2 | 0 | /proc/asound/card0/codec#2 |
| Audible output, any jack | none | listening |

The last two rows are the contradiction that made the diagnosis possible: the controller was running
DMA and raising interrupts while no converter on either codec carried a stream tag. Samples were being
pushed into a codec that had never been told to listen, and every volume control agreed that audio was
playing.

## 3. What has been eliminated

Five explanations were tested against the live box and four were discarded. Each is cheap, and each is
what a hardware fault would look like first.

**Table 3 — Candidate causes, the test applied, and the verdict.**

| Candidate | Test | Verdict |
|---|---|---|
| Codec not detected | /proc/asound/cards shows card0 PCH; codec#0 reads the ALC3234 id | rejected |
| Volume or mute at zero | STREAM_MUSIC 15 of 15, master volume 1.0, master mute off | rejected |
| Wrong output selected | audio_policy reports Speaker, and BT A2DP after pairing, as the routed device | rejected |
| UCM or mixer files missing | /postinstall/gbos/audio is populated with profiles, mixer paths and gen_config.sh | rejected |
| Converters never bound | stream=1 count 0 on both codecs while playing | retained, as the symptom to explain |

That last row is where the investigation landed: the failure sits above the codec and below the
application, in the HAL's start-up state rather than in the hardware or the volume path.

## 4. The mechanism: a laptop build on a machine with no lid

gbOS86 is Google's Googlebook OS — the `lapis` Android desktop build — placed on non-Google hardware.
It is a laptop operating system, and its power logic expects a lid. The published account of this
defect (gbos86.com/forum/t/71, "No sound on desktops and mini PCs: fixed", 22nd November 2026) states
the mechanism directly:

> On a machine without a lid switch, Android reports the lid state as LID_ABSENT. Google's
> DesktopPowerService treats that as "Lid closed" and does what it would do on a closed laptop: it
> sends notifySuspend(true) to the audio HAL (dras). It sets the master mute. The audio HAL stays
> suspended, never opens the sound card, and everything is muted.

The same thread reports the defect first found on a Dell OptiPlex 7040 with a Realtek ALC3234 — the
same codec this box reports — and states that laptops are not affected.

The precondition holds on this machine: enumerating `/sys/class/input/input0..input16` returns sleep
button, power buttons, speakup, four Logitech input devices, video bus, the two Dell WMI hotkey devices
and the HDA jacks, and no lid switch. `/sys/class/switch/` holds nothing at all. Nothing on this box
can ever report "lid open", so the power service's reading is permanent rather than momentary.

## 5. How this image differs from the fixed build

The upstream fix has three parts. All three were checked for on the stick, and all three are missing,
which is why the symptom survives on a kernel built the day after the fix was published.

**Table 4 — The parts of the published fix and their state on this image.**

| Upstream element | State here | Check performed |
|---|---|---|
| 1. Virtual lid in the kernel (CONFIG_INPUT_GBOS_VIRTUAL_LID, disabled with gbos_virtual_lid.enable=0) | absent | no lid input device among input0..input16; nothing in /sys/class/switch; grep -ci -e virtual_lid -e gbos_vlid /proc/kallsyms returns 0; /proc/config.gz unreadable as shell |
| 2. Fallback service gbos_lidless_audio (usb/audio/lidless_audio.sh) | absent | /postinstall/gbos/audio has no lidless_audio.sh; no lid module or lid reference in kmod/, modules/, hook.sh or hwdetect.sh |
| 3. LIDLESS_AUDIO knob in gbos.cfg | absent | no LIDLESS_AUDIO key in the file |
| 4. Line Out and headphone enabled in the mixer paths | absent | no line-out or 0x1b reference in audio/gbos-hda-pch/mixer_paths.xml |

Numbers 1 to 3 are what turn a suspended HAL back on; number 4 is why a desktop with speakers in the
green jack stayed silent even after the mute was lifted. On this box the internal speaker is the
relevant output, so number 1 or 2 would be enough for the symptom reported here.

## 6. The workaround that works: one audioserver restart

Restarting `audioserver` clears the suspended, muted state, and the HAL then configures its UCM paths
normally. This was established on boot 5 of an earlier session, and boot 8 reproduced it with the
restart performed by the boot probe rather than by hand.

Figure 1 — Boot 8, device clock (UTC), assembled from logcat and the live audio stack.

```
  16:06:47  boot; DesktopPowerService caches the DRAS Suspend Control Service
  16:10:06  Chrome playback active; audio stack reports PLAYING, nothing audible
  16:11:08  AudioService.onAudioServerDied
  16:11:10  audioserver_main starting; "Audioserver started.";
            initStreamVolume succeeded -> internal speaker audible
  16:12:56  soundbar pairs; 16:13:00 A2DP connected, SBC 44100/16/stereo
  16:13:30  AudioOut_35: not standby, device 0x80 BT_A2DP, master volume 1.0,
            2712 HAL writes, last write 38 ms before the dump
  16:16:59  still streaming to the soundbar, no underruns
```

The restart on this boot was not a manual step. The stick had `RUN_SH_BACKCHANNEL=1` and
`DEBUG_LOGS=1` set in `gbos.cfg`, with a probe staged as `gbos/run.sh`; `hook.sh` moves that file into
the boot's log directory and `gbos_sync` runs it as root. The probe captures the audio state, starts
playback, waits for a live stream, restarts `audioserver`, re-captures, and prints a before/after
tally. The 16:11:08 death and 16:11:10 start are that restart.

## 7. What the restart proves, and what it does not

It proves the hardware path is intact end to end: the same codec, the same UCM configuration and the
same mixer paths that produce silence at boot produce sound once the HAL has been replaced, and an
A2DP route added 90 seconds later works too. Nothing is broken that a restart of the audio service
cannot fix, so the fault is state, not silicon.

It does not prove that the first HAL instance logs an error before going quiet — that log is missing
(see section 9) — and it does not fix anything. The next cold boot begins suspended and muted again,
because the condition that put it there, nothing ever reporting "lid open", is still true.

## 8. The fix, in order of preference

There are two routes, and the first is the one the project supports.

1. Update the stick to a build carrying the fix: replace both `BOOTX64.EFI` (kernel with
   `CONFIG_INPUT_GBOS_VIRTUAL_LID`) and the `gbos` folder (lidless-audio fallback, `LIDLESS_AUDIO`
   knob, line-out and headphone mixer paths). The forum thread states that no other settings are
   needed, and gives the check: after boot, play something, then look for a line containing
   `Lid closed` in the boot log; a match means the fix is inactive.
2. If the image stays as it is, restart `audioserver` once per boot from `hook.sh`, gated on the
   analogue path still being unbound a few minutes after `boot_completed` — start a stream, count
   `stream=1` on `codec#0`, restart when the count is 0 — with the boot-8 probe as the prototype.
   The cost is one audio blip per boot. This is a workaround for a known upstream bug rather than a
   fix, and it should be deleted the moment the image is updated.

## 9. What the evidence cannot support

- The first HAL instance's own log was lost. logcat's ring buffer is 256 KiB per buffer; the oldest
  surviving entry on boot 8 is 16:09:53, and the first `audioserver` died at 16:11:08. Counting
  `dras` lines before 16:11:10 in the surviving buffer returns 0. The probe's own output
  (`logs/boot-8/run.log`, `logcat.txt`, `audio.txt`) holds the before/after tally, but that directory
  is `chmod 700 root` and adb here is uid 2000 shell on a production build (`adb root` is refused and
  `ksud` has no `su` subcommand), so it was not read.
- Causality is inferred, not A/B tested on this boot. The restart preceded every audible output on
  boot 8, and boots 5 to 7 on the same image were silent with the same counters, but there was no
  controlled run of boot 8 without the restart.
- `stream=1` is not a reliable health indicator on its own. While the soundbar was playing, codec#0
  still read 2 bound converters with A2DP as the routed device, so the counter separates states for
  the analogue path only, with music playing to the speaker.
- Line-out and headphone are untested on this box. They were silent at boot, and the boot-8
  verification covers the internal speaker and Bluetooth only.
- One machine, one codec. The mechanism is cited from an OptiPlex 7040 with the same ALC3234; the AIO
  chassis and the 9th-generation platform here are a different data point, not a replication.
- "Bluetooth works" here means SBC 44.1 kHz 16-bit stereo. The build reports
  `a2dp optional codec supported is 0` and codec priorities of -1 for AAC, aptX, aptX HD, LDAC and
  Opus, so the soundbar runs on the mandatory codec rather than its best one.
- The 1940 `Stream start() for session="A2DP", state=STARTED` lines in the log are dras logging a
  start per write, not evidence of a restart loop; the stream was fed continuously with 2712 HAL
  writes and no underruns.

## 10. Reproducing the check

The whole diagnosis can be repeated from any machine on the same LAN once the box is paired for
wireless debugging.

```
  adb connect <ip>:<port>
  adb shell 'cat /proc/asound/cards; sed -n 1,6p /proc/asound/card0/codec#0'
  adb shell 'dumpsys media.audio_flinger | grep -E "Standby|Output devices|Master volume"'
  adb shell 'cmd media_session volume --stream 3 --get'
  adb shell 'for c in /proc/asound/card0/codec#*; do echo -n "$c "; grep -c "stream=1" $c; done'
  adb shell 'awk "/snd_hda_intel/{print}" /proc/interrupts; sleep 5; \
             awk "/snd_hda_intel/{print}" /proc/interrupts'
```

A silent box that is playing media shows a non-standby output thread, volume at a normal index, and
zero bound converters on codec#0. A box whose HAL has been restarted since boot shows bound converters
and audible output. The lid check is `ls /sys/class/switch/`, empty on this machine, and the image
check is whether `/postinstall/gbos/audio/lidless_audio.sh` exists.

## 11. Document history

**Table 5 — Versions of this document.**

| Version | Date | Change |
|---|---|---|
| 1.0 | 29th November 2026 | First edition. Built from live reads on boot 8 and from the boot-5 and boot-7 evidence of the two preceding sessions. |

Published at <https://barmynon.github.io/gbos86-notes/dell7070-silent-audio.html> as part of the
gbOS86 notes site ([index](index.html)); the sanitised source and the build gates live in that
repository.
