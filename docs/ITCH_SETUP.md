# itch.io setup (one time)

1. **Account:** make a free account at itch.io. Pick your username carefully; it's in the URL.
2. **Game page:** Dashboard -> Create new project.
   - Title: Kingdom. Kind of project: **Downloadable**. Pricing: **No payments** (free).
   - Visibility: **Restricted** (only people with the link/password) or **Draft** while you test.
     Under Access you can set a password to hand out in the Discord.
   - Don't upload files by hand; the script does it.
   - Save. The page address is `username.itch.io/game-name`; the part to remember is `username/game-name`.
3. **butler** (itch's upload tool): download `butler-windows-amd64.zip` from
   https://itch.io/docs/butler/installing.html, unzip into `tools\butler\` so `tools\butler\butler.exe` exists.
   (`tools/butler/` is git-ignored.)
4. **Log in once:** `tools\butler\butler.exe login` (opens your browser; approve it).
5. **Tell the script where to push:** put `username/game-name` on one line in `tools\itch_target.txt`.
6. **First publish:** `powershell -ExecutionPolicy Bypass -File tools\publish.ps1`
   Then on the page's Edit screen, mark the `windows` upload as Windows and save.

## Every update
```
powershell -ExecutionPolicy Bypass -File tools\publish.ps1            # players get this (channel "windows")
powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Channel dev   # experimental (channel "windows-dev")
```
Add `-SkipChecks` to skip the automated checks. The version number lives in `VERSION` and goes up by one each run.
Only the first upload is big; later ones send just the changes.
