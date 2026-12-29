# Updater (v0.48), approved by Maro 2026-12-29
**Why:** players should not have to look for new versions. The site already says what is newest: `https://sikoramarek.com/games/final-invoice/latest.json` (version, and url, size, sha256 per system).

**Approaches:** (1) the game replaces its own file where the system allows it, else a reminder: chosen. (2) A reminder everywhere: simple, but every version is fetched by hand. (3) Downloading only the changes: much more to build and test.

**What it does**
- Linux AppImage and Windows exe replace themselves. Mac (not signed), a folder that cannot be written, or a plain `build.sh`/Deck copy: a button to the download page.
- Title screen only, never in a flight. It asks once per version; NOT NOW silences the question, a small button stays. The download goes on during play; then the button says RESTART TO UPDATE.
- No internet or a withdrawn release: nothing shows. It checks only after the player agreed; the agreement names the check (TERMS 3).
- The file keeps its name, so shortcuts keep working. Saves are not touched.

**Safety:** only files below the site's own address; size and SHA-256 must match; old file -> `.old`, new one -> its name, and back again if any step fails. `.old` goes once the new version has run for some seconds. On Linux the file is replaced only if the game really runs out of it: `APPIMAGE` can be inherited from another program.

**Not included:** updating without asking, going back to an older version, 0.47 and older (they have no updater).

**Parts:** `core/updater.gd` (check, download, swap; no drawing), `ui/title.gd` (question and button), `tools/updater.gd` + `.sh` + `fake_server.py` (test).
