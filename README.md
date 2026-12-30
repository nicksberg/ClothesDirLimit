# ClothesDirLimit

![ClothesDirLimit](images/cover.png)

An ASI plugin for GTA San Andreas. It raises the limit on CJ's clothing and haircut files in `player.img` from **550 to 1024**.

[Русская версия](README.ru.md)

## Why you need it

The game keeps the list of `player.img` files (`.dff` models and `.txd` textures) in a table with 550 entries. Files that a mod adds through a `player.img` folder in Mod Loader go into the same table. When it is full, the extra files are not loaded, and there is no message about it.

What this looks like in the game:

- a new item or haircut is in the shop but never appears on CJ;
- some of the new items work and others don't;
- the game crashes when you try an item on.

If you only replace stock files under the same names, you don't need the plugin: no new entries are added.

## Requirements

- GTA San Andreas **1.0 US**. Tested with a `GTA_SA.exe` of 14,383,616 bytes (HOODLUM).
- Any ASI Loader.
- Mod Loader, if you add files with a `player.img` folder.

CLEO is not required.

## Installation

Put `ClothesDirLimit.asi` in your mod's folder inside `modloader`:

```
modloader\
  My Clothes Mod\
    ClothesDirLimit.asi
    player.img\        <- a folder, not a file
      myhair.dff
      myhair.txd
    data\
      shopping.dat
      clothes.dat
```

This is the setup it was tested with. One copy is enough for the whole game. To uninstall, delete the file: the plugin changes nothing on disk.

**Important:** `player.img` in your mod's folder must be a folder. If you put a `player.img` archive file there, Mod Loader replaces the game's whole archive with it, and an incomplete archive crashes the game.

## Antivirus warning

Microsoft Defender may flag `ClothesDirLimit.asi` as `Trojan:Win32/Wacatac.B!ml`. This is a false positive. `!ml` in the name means a machine learning guess, not a virus that was found: the plugin changes the game's memory, and the file has no paid digital signature.

- As of 2026-12-30, 1 antivirus out of 69 flags it: [VirusTotal report](https://www.virustotal.com/gui/file/e426441c0a76f0f18a5717c3a975c969947e7a5a1e34b1a5155db1ff46ac6c27).
- The plugin does not use the network, write files or touch the registry. All of its code is in `src\ClothesDirLimit.cpp`, so you can read it and build it yourself.
- SHA-256 of the file: `e426441c0a76f0f18a5717c3a975c969947e7a5a1e34b1a5155db1ff46ac6c27`

If Defender has removed the file, you can restore it in Protection history. Only do that if you downloaded the mod from GitHub or LibertyCity and the checksum matches.

## How to check that it works

The number of loaded entries is in memory at `0xBC12C8` (4 bytes). You can read it from CLEO:

```
0A8D: 0@ = read_memory 0xBC12C8 size 4 virtual_protect 0
```

- More than 550: the plugin works.
- Exactly 550: the table is full, and the plugin most likely did not apply.
- Less than 550: there are few files so far, and the limit is not a problem.

The plugin does not write a log.

## What it changes

At startup the plugin changes four numbers in the game's memory, in the two places where the table is created:

| Instruction address | Before | After |
|---|---|---|
| `0x5A4190` | `push 0xBBCDC8` (old table) | `push <new table>` |
| `0x5A4195` | `push 550` | `push 1024` |
| `0x5A69E3` | `push 0xBBCDC8` (old table) | `push <new table>` |
| `0x5A69E8` | `push 550` | `push 1024` |

The new table takes 1024 × 32 bytes and is inside the plugin itself.

Before changing anything, the plugin compares all four instructions with the originals. If any of them differs (another game version, or another mod has already changed it), the plugin silently does nothing.

## Compatibility

- Don't use it together with another plugin that extends the same table: only one of them will apply.
- A plugin that reads the old table directly at `0xBBCDC8` will not see the new entries.

## What it does not do

- It does not raise other limits: `shopping.dat`, `clothes.dat` rules, streaming memory.
- It does not add clothes or haircuts. Your mod has to supply the files, prices and rules.

## Building from source

The source is `src\ClothesDirLimit.cpp`. You need Visual Studio or Build Tools with the C++ desktop component.

Open **x86 Native Tools Command Prompt for VS** and run:

```
src\build.cmd
```

The finished `ClothesDirLimit.asi` appears in the `src` folder.

### Setting a different limit

Change the number in `kEntries = 1024` and rebuild. Values other than 1024 have not been tested.

## Changes

- **1.1**: rewritten in C++ and built with a regular compiler. Version 1.0 was assembled byte by byte by a script, and some antiviruses took it for a packed file. The limit and the way it works are the same.
- **1.0**: first version.

## Files

| File | What it is |
|---|---|
| `ClothesDirLimit.asi` | the ready-to-use plugin |
| `src` | the source and the build script |
| `README.ru.md`, `README.md` | documentation |
| `LICENSE` | full text of the GPL 3.0 |

## Authors and license

Authors: **nicksberg** and **Claude**. © 2026

License: [GNU GPL 3.0](https://www.gnu.org/licenses/gpl-3.0.html) (GPL-3.0-only).

- You may freely use, modify and redistribute the plugin, including in your own modpacks.
- The names of the original authors (nicksberg and Claude) must be kept in the source and documentation. This is an additional term under section 7(b) of the license.
- A modified version must be distributed under the same GPL 3.0, be marked as modified, and come with its source or access to it.
- The plugin is provided as is, without any warranty.

This is a short summary; the license text is what legally applies.
