# Raspberry Pi kit

**English** | [Português (Brasil)](README.pt-BR.md)

Everything needed to turn a Raspberry Pi 5 into the reference machine: Project OutFox, this theme with all of its art, the screen and autostart setup, the preferences and the pad mapping. Songs are not part of it.

## Steps

1. Write **Raspberry Pi OS (64-bit) with desktop** to the card with [Raspberry Pi Imager](https://www.raspberrypi.com/software/) (tested with the release based on Debian 13 "trixie"); in the Imager's settings set a user name, a password and the Wi-Fi. Boot the Pi. Any user name works, and `git` comes with the system.
2. In the Pi's Terminal (or over SSH), clone the theme to the folder OutFox reads and run the setup, in one command:

   ```bash
   git clone https://github.com/kalinathalie/hexagono.git ~/.project-outfox/Themes/Infinitesimal && bash ~/.project-outfox/Themes/Infinitesimal/pi/setup.sh
   ```

   About 20 minutes, most of it downloads and the title video. It asks for your password. Midway, the installer of Microsoft's fonts shows their license: accepting it (`<Ok>`, then `<Yes>`) gives the generated channel cards their original font, Verdana, as on the reference Pi; declining it is fine too, the cards then use DejaVu Sans.
3. If it lists warnings before *Done*, a download failed: run the setup again later, and it fetches only what is missing:

   ```bash
   bash ~/.project-outfox/Themes/Infinitesimal/pi/setup.sh
   ```

4. Copy the song folders to `~/.project-outfox/Songs`, one folder per version, named like `17 - PHOENIX 2` (see [Songs](#songs)), then build the wheel thumbnails:

   ```bash
   cd ~/.project-outfox/Themes/Infinitesimal && python3 tools/make_thumbs.py && python3 tools/make_clips.py
   ```

5. Optional, more noteskins: the XSanity download brings 11 Pump noteskins and OutFox has 6 of its own. The reference Pi has 61, from a personal collection kept in `noteskins-xsanity.zip` that is not published (the skins are Andamiro's art). Any set of Pump noteskins installs the same way, from a folder or zip with a `pump` folder inside, and gets the same fixes as XSanity's:

   ```bash
   bash ~/.project-outfox/Themes/Infinitesimal/pi/assets.sh --noteskins ~/noteskins.zip
   ```

6. Restart with `sudo reboot`. The Pi logs in to the desktop and the game opens on its own, at 60 Hz on whatever screen is connected. After quitting the game, the **Pump It Up (OutFox)** icon on the desktop opens it again.
7. If your pad is not like the reference one (a USB adapter that shows both pads as one joystick, player 1 on buttons 1 to 5 and player 2 on 6 to 10; `config/outfox/Keymaps.ini` has each panel's button), map it under INPUT OPTIONS in OutFox's options. To open them from the title screen, press red left, red right, blue left, blue right, twice. Until the pad works you can use the keyboard: player 1 is Q, E, S, Z, C (up-left, up-right, center, down-left, down-right).

Both scripts can be run again at any time: they skip what is already in place, and keep any file they replace as `*.bak-hexagono`.

## What `setup.sh` does

| Step | Result |
|---|---|
| System (`sudo`) | desktop autologin, no screen blanking; packages: git, curl, ffmpeg, Python with Pillow and numpy, nodejs, grim, wlr-randr, kanshi, Microsoft fonts (optional) |
| Project OutFox | 0.5.0-pre043 for Raspberry Pi, in `~/ProjectOutFox` |
| Screen | `~/.local/bin/display-60hz` picks the best 60 Hz mode up to about 1080p on every screen (TVs often prefer 4K at 30 Hz, which caps the game at 30 FPS); run at login and by kanshi whenever a screen is connected. `~/.local/bin/display-watch` checks the screens every 2 s for what kanshi misses, like a TV that was off at boot being turned on (it jumps to its preferred 4K at 30 Hz): it puts it back at 60 Hz and restarts the game if it was opened on another screen or if the screen went away meanwhile (turning a TV on can drop the HDMI output for a moment) |
| Autostart | `~/.config/labwc/autostart` starts display-watch and opens the game through `~/.local/bin/outfox-run`, which waits for a real screen (with the TV off the HDMI port reports a generic 1024x768 screen) and opens the game again 10 s after a crash; stop it with `~/.local/bin/outfox-stop`. The desktop gets a Pump It Up (OutFox) icon that runs outfox-run too |
| Smooth scrolling | `~/.local/bin/outfox-warm`, started with the game, reads covers, thumbnails and the start of each preview video into free memory (about 1 GB for 1,500 songs, never more than half of what is free), behind the game's own reads. The game reads them while it draws, and an SD card is too slow for that: without it the song wheel freezes on songs not seen since the boot. Log: `~/.cache/outfox-warm.log` |
| Mouse pointer | hidden while the game window is open (`~/.config/labwc/rc.xml`) |
| OutFox preferences | pump mode, this theme, 1280x720 full screen with vsync, image cache and texture settings that keep the menus at 60 FPS (`config/outfox/Preferences.ini` lists each key). `merge_prefs.py` sets only those keys, where OutFox keeps them, including the `[Game-pump]` section: OutFox takes the theme of the current game from there at start, so without it a new install opens OutFox's default theme |
| Theme options | `config/outfox/OutFoxPrefs.ini`: UCS, quest and hidden charts hidden, big difficulty ball, a difficulty list that wraps around at both ends, etc. |
| Pad mapping | `config/outfox/Keymaps.ini`: player 1 on joystick buttons 1 to 5 and the keys Q E S Z C, player 2 on buttons 6 to 10 and the numeric keypad. Another pad may need mapping again in OutFox's options |
| Profile slots | 6 reserved local profiles that CREATE PROFILE on the profile screen renames (OutFox's Lua cannot create profiles) |
| Theme art | runs `assets.sh` (skip with `--no-assets`) |

Options: `--no-assets` skips the art, `--no-system` skips the steps that need `sudo`.

## The theme's art: `assets.sh`

The art belongs to Andamiro and to the authors of phyrebird, XSanity and the LBPIU scoreboard, so the repository keeps the recipe instead of the files. `assets.sh` downloads it from its sources and builds the rest, into the git-ignored folders the theme reads:

| Folder | Source |
|---|---|
| `Graphics/Phoenix/Channels` | channel cards from [phyrebird](https://github.com/rayden-61/phyrebird), scaled to 320 px; Double 1-4 and 26-28, Single 24-26, Half-Double and category cards made by `tools/make_phoenix_cards.py` |
| `Graphics/Phoenix/CommandWindow` | phyrebird's command window; the sharp category labels made by `tools/make_phoenix_labels.py` |
| `Graphics/Phoenix` | difficulty balls, MY BEST, READY, cursors and arrows from phyrebird; `RecordGrades` too |
| `Graphics/Phoenix/Evaluation` | the result screen's grades, plates, table labels (their band recolored green), voices and music from phyrebird; `info.ini` marks it complete |
| `Graphics/Phoenix/Scoreboard` | the result screen's plates, chart balls (Single and Double 1-29, Co-op x2-x5) and score digits from the [LBPIU scoreboard](https://scoreboard.lbpiu.com.br), and the judgment labels drawn with its font by `assets/lbpiu.py`; without them the screen uses phyrebird's |
| `Graphics/Phoenix/Evaluation/Grades` | the 32 Phoenix 2 grades (normal and broken) cut out of a result video from YouTube by `assets/grades.py`; without them the screen uses phyrebird's Phoenix 1 style grades |
| `Graphics/Phoenix/Logo` | the Phoenix 2 logo, cut out by `tools/make_phoenix_logo.py` |
| `Graphics/Phoenix/Title` | the Phoenix 2 title video from YouTube, cut where its attract loop repeats and converted to full-range color, by `assets/title.py` |
| `Graphics/Phoenix/StageBreak` | the Phoenix 2 "HEY! WHY DON'T YOU JUST GET UP AND DANCE MAN?" animation shown when a player breaks the stage, from YouTube, by `assets/stagebreak.py` |
| `Graphics/XSanity`, `Graphics/XSCommandWindow` | from XSanity 0.96.0, downloaded from [xsanity.net](https://xsanity.net/downloads.php) (`--xsanity PATH` uses an install or zip you already have; later versions changed the art and ship fewer noteskins) |
| `~/.project-outfox/NoteSkins/pump/default`, `rhythm`, `co-op` | lighter copies of OutFox's own noteskins, made by `assets/light_noteskins.py`: same look with images at twice their drawn size instead of eight times, so guests play at 60 FPS too. Your own noteskins with those names are left alone |
| `~/.project-outfox/NoteSkins/pump/<noteskin>-coop`, `-coop1`..`-coop5` | the co-op version of every Pump noteskin, yours and OutFox's own, made by `assets/coop_noteskins.py`: five copies recolored per player (1P red to 5P pink) and the noteskin the theme switches to on co-op charts, with the script in `pi/config/noteskins/coop`; only noteskins that changed are rebuilt, about 5 times the noteskins' size |
| `~/.project-outfox/NoteSkins/pump` | XSanity's Pump noteskins: the download has 11; the reference Pi has 61, from a personal collection kept in `noteskins-xsanity.zip` that is not published (back it up with the songs; `--noteskins PATH` installs it or any other set); XSanity's `default` skin becomes `xs_default`; explosions that only played during a combo also play on the first note and after a miss |
| `Graphics/Phoenix/Avatars` | the 165 Phoenix player icons from piugame.com (`PIU 001.png` ..), offered under EDIT PHOTO in profile select, by `assets/avatars.py` |
| `Thumbs` | made from the songs' banners and backgrounds by `tools/make_thumbs.py`, when songs are installed: the wheel's covers, the preview strip of songs without a preview video (`_strips`) and screen-size copies of larger backgrounds (`_art`); and light copies of the preview videos by `tools/make_clips.py` (`_clips`, about 1 MB each), which open at once; and the version names said by the announcer, for the song packs that bring one (`info/sound.*`), trimmed and equally loud, by `tools/make_voices.py` (`_voices`, needs numpy; without it the theme plays the packs' own files). Run them again after adding songs |

Options: `--no-video`, `--no-xsanity`, `--xsanity PATH`, `--noteskins PATH`, `--font TTF`. When a download fails the script carries on and lists what is missing; the theme falls back to its own graphics or text for anything absent.

## Songs

Not included. The theme groups songs by the folder of each version, so name them `NN - NAME` in release order: `01 - 1ST~3RD`, `02 - S.E.~EXTRA`, ... `16 - PHOENIX`, `17 - PHOENIX 2`. A new game opens song select on a random song of the last one. Song backgrounds (BGAs) go inside each song's folder, as usual for OutFox.

## Compared with the reference Pi

A Pi set up with these steps opens the same game: the theme with its art, title video, stage break animation and player icons, the screen and autostart setup, the preferences and the profile slots. What it does not bring:

- **Songs and their BGAs**: your own, laid out as in [Songs](#songs).
- **Noteskins**: 11 from XSanity plus OutFox's 6, instead of the reference Pi's 61, unless you install a set of your own (step 5).
- **Profiles, scores and each player's options**: personal data in `~/.project-outfox/Save`. To take them to another Pi, copy `Save/LocalProfiles` and `Save/MachineProfile` with the game closed.
- **Category cards and labels**: in Verdana only when Microsoft's font license is accepted; otherwise in DejaVu Sans.
- **Audio sync**: measured on the reference Pi (see [Calibration](#calibration)).

The art comes from GitHub (phyrebird), YouTube, xsanity.net, piugame.com and scoreboard.lbpiu.com.br: when one of them is down, `assets.sh` lists what is missing and can be run again later.

## Checks

- `python3 pi/tests/test_<name>.py`, one per part: `display60` (60 Hz mode picker), `display_watch` (screen watcher), `merge_prefs` (preferences), `title` (title video timings), `noteskins` (explosion fix), `avatars` (player icons), `phyrebird` (the result screen's file list, music length and green label band), `lbpiu` (plate and ball names, score digit font, judgment labels), `coop_noteskins` (co-op versions of the noteskins).
- FPS: OutFox writes one line per second with `:Video, , <fps> FPS` to `~/.project-outfox/Logs/ProjectOutfox.MainLog.*.log` while `ShowStats=1` is set in `Preferences.ini`.
- `~/.cache/display-60hz.log` and `~/.cache/outfox-run.log` show what the screen and autostart scripts did.

## Calibration

`GlobalOffsetSeconds` in `config/outfox/Preferences.ini` was measured on the reference Pi. With other audio hardware, calibrate again in OutFox's options.
