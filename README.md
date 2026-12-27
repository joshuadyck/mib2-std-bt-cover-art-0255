# Bluetooth cover art for MIB2 STD, train MST2_EU_VW_PQ_P0255T

Shows the cover of the current song on the Bluetooth music screen of a VW MIB2 Standard unit (TechniSat/Preh, PQ) with
software 0255.

This is a port of [Adamantyn/mib2-std-bt-cover-art](https://github.com/Adamantyn/mib2-std-bt-cover-art) (MIT, commit `042037a`).
The idea, the screen patch, the module patch and the tools on the card are that project's work. New here: the receiver
patch for the 0255 wireless adapter program, step-by-step card scripts, a read-only module check, and a check for the case
that no cover shows.

## Status

**Works on one real 0255 unit**, as reported by its owner:

| | |
|---|---|
| Unit software | MST2_EU_VW_PQ_P0255T, with navigation |
| Bluetooth module | hardware 101A, firmware D408 |
| Phone | iPhone with Spotify, **after pairing it again** |
| Module write | 3 min 12 s, checksum and full read-back matched |

A module with firmware C300 is supported by the patch files too, but has not been tried on a 0255 unit.

> **Own risk.** This changes the software of the head unit and of its Bluetooth module. If the module write fails for good,
> Bluetooth stays dead until someone writes the saved program to the module's flash chip with a clip. It may void the warranty.

## How it works

```plaintext
phone --cover art--> Bluetooth module (patched) --> wireless adapter program (receiver added)
                                                        --> /tmp/btcover.jpg --> music screen (patched copy)
```

The cover shows with a small margin. The original project's third change ("full square") is left out: it has no version for
the 0255 skins.

## What you need

- [MIB STD2 Toolbox](https://github.com/olli991/mib-std2-pq-zr-toolbox) on the unit (entry `Tools -> Run toolbox.sh`)
- FAT32 SD card with at least 100 MB free
- A charger on the car battery, or the engine running outdoors. Car parked.
- A phone that offers covers over Bluetooth. The original project also saw it work with Android.

Copy the **contents** of `card/` to the root of the SD card. Each step below is a file: copy it over and rename it to `toolbox.sh` on the card (deleting/renaming the previous toolbox.sh),
then run `Tools -> Run toolbox.sh`. Do not edit the scripts with Windows Notepad, and DO NOT format the card later: the undo
files are on it.

Check that `btcover_module` on the card holds `btmodtool` (no file extension, 32,264 bytes), `c300.covp` and `d408.covp`.
`btmodtool` is a program for the head unit, so a virus scanner on the PC may remove it.

## Install

### 1. Look at the module: `toolbox_1_info.sh` (already in place as `toolbox.sh`)

Switch off Bluetooth and WLAN on the unit, wait a minute after the start, run it, then restart (hold the power knob about
10 s). Go on only if it says `stock D408` or `stock C300`. If the module does not answer, try once more with Bluetooth on.

### 2. Screen and receiver: `toolbox_2_files.sh`

1. Run it. If it says `ATTENTION: the receiver is NOT installed`, stop.
2. Restart and check that the unit works as before.
3. Run it **again** to confirm. Without that, the old files come back by themselves at the 4th start.

### 3. The module: `toolbox_1b_backup.sh`, then `toolbox_3_module.sh`

This is the risky step.

1. Bluetooth and WLAN off as in step 1. Run `toolbox_1b_backup.sh`. It only reads. Part 1 copies the module's program and is
   needed; part 2 copies the whole chip and is an extra.
2. Restart. Go on only if it said `RESULT: ready for step 3`. Copy the `.bin` files to your PC, and leave them on the card.
3. Run `toolbox_3_module.sh` and do not touch the unit, power or card. It refuses any module that is not exactly stock, saves
   the program once more, and never writes outside the program area.
4. If it says `NOT finished`: **leave the unit on** and run it again. It carries on from the saved file.
5. Restart and switch Bluetooth on.

Why Bluetooth off: the unit's own Bluetooth program can reset the module when one of its requests gets no answer. That comes
from reading the 0255 program.

### 4. Pair the phone again

On the phone, forget the car. On the unit, delete the phone. Then pair them again and play music over Bluetooth.
On the first unit no cover showed until this was done. The likely reason: the patched module announces cover support, and
the phone keeps what it learned at the old pairing.

## No cover on the screen

1. Play music over Bluetooth (no USB cable), run `toolbox_4_check.sh`, and skip to the next song **on the phone** about every
   5 seconds until it ends (90 s). It changes nothing.
2. `RESULT: pictures reach the unit`: the fault is on the screen side. `RESULT: no picture came`: run `toolbox_5_log.sh`,
   restart, and run the check again. The receiver then also notes what the module reports.
3. The records are `btcover_files/coverN.txt` on the card. They hold numbers and status lines only.

| Report | Meaning |
|---|---|
| `stage 1 A B C` | the unit asked for song details; A: 1 = cover link is up, 4 = no new try this time; B = tries |
| `stage 2 A B C` | cover service on the phone; A: 0 = found, 1 = no music record, 2 = phone offers no covers, 3 to 5 = search failed |
| `stage 3 A B C` | connect to it; A: 0 = connected, 1 or 2 = failed, B = error code |
| `stage 4 A B C` | cover number for this song; A: 1 = the phone gave one, 0 = none; C = cover link up |
| `stage 5 A B C` | fetch finished; A = the phone's answer code, C = bytes |
| `start`, `end`, `written` | the picture on its way into the unit |

## Undo

- `toolbox_undo_module.sh`: writes the saved module program back. Needs the same card.
- `toolbox_undo_files.sh`: old screen, receiver and start script. Also removes the log version from `toolbox_5_log.sh`.
- On a D408 module, step 3 will probably be refused after an undo, because 1,780 unused bytes stay behind the program.
  Bluetooth itself is not affected.

## Private files

Do not post these: every `.bin` file from the card, and the folder `btcover_files/undo/`. `PRIVATE_full_backup.bin` holds the
module's address, keys and paired phones. `.gitignore` leaves them out.

## What was checked

| Part | On a computer | On a real 0255 unit |
|---|---|---|
| Receiver | pictures up to 256 KB arrive whole, broken ones are dropped, 1,596 other messages pass unchanged (emulator) | works |
| Screen patch and start script | install, confirm, fall back, undo, full disk, 28 random interruptions (copies of the unit's files) | works |
| Module program | install, repeat, power cut, undo (simulated module) | install works |
| `toolbox_4_check.sh`, `toolbox_5_log.sh` | install, refusals, undo | not confirmed |
| Undo scripts, fall back at the 4th start | see above | not confirmed |

The rehearsal scripts are not included, because they need files from a unit.

## Building the receiver

`source_0255/` holds the receiver source, the addresses for 0255 and the build scripts. You need clang, ld.lld, Python 3
and the stock adapter program of your own unit; see `source_0255/NOTE.txt`. The sources of `hmipatch` and `btmodtool` and of the
module patch are in the original project.

## Credits and licence

MIT, see [LICENSE](LICENSE). Original project: Copyright (c) 2026 Serge. These files are unchanged copies from it:
`btcover_files_screen.sh`, `btcover_files_screen_undo.sh`, `btcover_module_run.sh`, `toolbox_btcover_files.sh`, `hmipatch`,
`btmodtool`, `c300.covp`, `d408.covp`. `hmipatch` contains parts of zlib 1.3.1 (zlib licence, Copyright (C) 1995-2024 Jean-loup
Gailly and Mark Adler). No factory software is included.

Not affiliated with, endorsed by or connected to Volkswagen AG, the Volkswagen Group, TechniSat or Alps. All names are used
only to say what the tools are for.
