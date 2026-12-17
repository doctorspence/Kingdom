# Cuts the footage recorded by make_short.ps1 into a finished YouTube Short / Reel / TikTok
# (1080x1920, 30 fps, about 29 s): cuts on the beat of a CC0 track, a light grade so the dark
# footage reads on a phone, big captions in the top third (clear of the phone app's buttons),
# two narrator lines from the opening cinematic, and the KINGDOM title over the last shot.
# The edit itself is the two tables below (shots and captions): change them and run again.
# Nothing is posted: the video lands in Videos\Kingdom content for the owner to check.
#
#   powershell -ExecutionPolicy Bypass -File tools/content/edit_short.ps1
#
# Footage it expects in -WorkDir (from make_short.ps1, copied to "keep_" names so a new take
# doesn't overwrite a good one): keep_t3_close, keep_t2_crane, keep_t2_knight_hero,
# keep_t3_player (brawl takes) and keep_intro (the cinematic in portrait).
param(
    [string]$WorkDir = $(if (Test-Path "F:\") { "F:\KingdomCapture\short_work" } else { Join-Path $env:TEMP "kingdom_short_work" }),
    [string]$OutDir = (Join-Path ([Environment]::GetFolderPath("MyVideos")) "Kingdom content"),
    [string]$Name = "KINGDOM_Rivals"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ffmpeg = Get-ChildItem (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages") -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $ffmpeg) { throw "ffmpeg not found (winget install Gyan.FFmpeg)" }
$inv = [Globalization.CultureInfo]::InvariantCulture
function N([double]$x) { $x.ToString("0.0###", $inv) }

# The music: "Epic Boss Battle" by Juhani Junkala, CC0 (assets/CREDITS.md). 175 beats a minute,
# the first beat 0.279 s in, so starting it there puts a beat on every cut.
$music = Join-Path $root "assets\audio\music\Juhani_Junkala_-_Epic_Boss_Battle_Seamlessly_Looping.wav"
$musicStart = 0.279
$beat = 60.0 / 174.95
# The narrator (the cinematic's own voice-over file, canon-checked lines): [from, length] in that file.
$voice = Join-Path $root "assets\audio\cinematic\intro_voiceover.ogg"

# ---- shots: file, where to start in it, how long (beats or seconds), loudness of its own sound
# (0 for the cinematic: its sound carries the whole voice-over, which would talk over ours).
$shots = @(
    @{ File = "keep_t3_close.mp4";       In = 0.40; Beats = 8;  Game = 0.8 },  # hook: a Knight leaps at a bandit
    @{ File = "keep_t2_crane.mp4";       In = 1.80; Beats = 8;  Game = 0.8 },  # crane over the brawl, shields with the red cross
    @{ File = "keep_t2_knight_hero.mp4"; In = 0.40; Beats = 6;  Game = 0.8 },  # low push-in on a Knight
    @{ File = "keep_t3_player.mp4";      In = 0.20; Beats = 18; Game = 0.8 },  # the player runs in and fights
    @{ File = "keep_intro.mp4";          In = 12.2; Beats = 6;  Game = 0 },    # the Great Hall
    @{ File = "keep_intro.mp4";          In = 24.6; Beats = 6;  Game = 0 },    # Highcrown's gate in the rain
    @{ File = "keep_intro.mp4";          In = 29.8; Beats = 4;  Game = 0 },    # the outpost gate
    @{ File = "keep_intro.mp4";          In = 36.9; Beats = 4;  Game = 0 },    # Knights on the road in the rain
    @{ File = "keep_intro.mp4";          In = 8.5;  Beats = 4;  Game = 0 },    # the flooded drain
    @{ File = "keep_intro.mp4";          In = 0.8;  Beats = 6;  Game = 0 },    # the Hollow Templar in the crypt
    @{ File = "keep_intro.mp4";          In = 45.5; Secs = 4.4; Game = 0 }     # down the road onto the player's shoulder
)
$cut = @(0.0)
foreach ($s in $shots) {
    $s.Dur = if ($s.ContainsKey("Secs")) { [double]$s.Secs } else { $s.Beats * $beat }
    $cut += $cut[-1] + $s.Dur
}
$total = $cut[-1]

# ---- narrator lines: from (s in the voice file), length, where it starts in the Short.
$lines = @(
    @{ From = 7.85;  Len = 3.6;  At = $cut[8] - 0.2;  Text = "Not all that lies below is dead." },
    @{ From = 45.05; Len = 3.35; At = $cut[10] + 0.35; Text = "The road north is waiting." }
)

# ---- captions: from, to, text, style (big / voice / title / small). Keep a big line to about
# 16 capitals so it fits the 1080 px width.
$caps = @(
    @{ A = $cut[0]; B = $cut[1]; Style = "big"; Text = "BOTH SIDES`nWANT ME DEAD." },
    @{ A = $cut[1]; B = $cut[2]; Style = "big"; Text = "KNIGHTS VS`nBANDITS." },
    @{ A = $cut[2]; B = $cut[3]; Style = "big"; Text = "I COULD JUST`nWATCH" + [char]0x2026 },
    @{ A = $cut[3]; B = $cut[3] + 9 * $beat; Style = "big"; Text = [string][char]0x2026 + "OR I COULD`nJUMP IN." },
    @{ A = $cut[3] + 9 * $beat; B = $cut[4]; Style = "big"; Text = "SHOULD HAVE`nKEPT WATCHING." },
    @{ A = $cut[4]; B = $cut[6]; Style = "big"; Text = "A DARK FANTASY`nCO-OP ACTION RPG" },
    @{ A = $cut[6]; B = $cut[8] - 0.2; Style = "big"; Text = "SOLO OR CO-OP`nUP TO 10 PLAYERS" },
    @{ A = $cut[10] + 0.25; B = $total; Style = "title"; Text = "KINGDOM" },
    @{ A = $cut[10] + 0.7; B = $total; Style = "small"; Text = "WOULD YOU JUMP IN?" }
)
foreach ($l in $lines) { $caps += @{ A = $l.At + 0.1; B = $l.At + $l.Len; Style = "voice"; Text = $l.Text } }

$font = @{
    big   = "fontfile='C\:/Windows/Fonts/georgiab.ttf':fontsize=69:fontcolor=white:borderw=8:bordercolor=black@0.92:shadowy=5:shadowcolor=black@0.5:line_spacing=10:y=h*0.15"
    title = "fontfile='C\:/Windows/Fonts/palab.ttf':fontsize=146:fontcolor=0xEBE0C7:borderw=9:bordercolor=black@0.95:shadowy=7:shadowcolor=black@0.6:y=h*0.33"
    small = "fontfile='C\:/Windows/Fonts/georgiab.ttf':fontsize=46:fontcolor=0xEBE0C7:borderw=5:bordercolor=black@0.92:y=h*0.33+186"
    voice = "fontfile='C\:/Windows/Fonts/georgiai.ttf':fontsize=58:fontcolor=0xEBE0C7:borderw=5:bordercolor=black@0.92:y=h*0.62"
}

New-Item -ItemType Directory -Force $OutDir | Out-Null
Push-Location $WorkDir  # caption text files are given to ffmpeg by plain name (Windows paths break filter syntax)
try {
    $args2 = @()
    $graph = New-Object System.Text.StringBuilder
    for ($k = 0; $k -lt $shots.Count; $k++) {
        $s = $shots[$k]
        if (-not (Test-Path $s.File)) { throw "Missing footage: $(Join-Path $WorkDir $s.File) (record it with make_short.ps1)" }
        $args2 += @("-ss", (N $s.In), "-t", (N ($s.Dur + 0.2)), "-i", $s.File)
        [void]$graph.Append("[${k}:v]trim=duration=$(N $s.Dur),setpts=PTS-STARTPTS,fps=30,format=yuv420p[v$k];")
        [void]$graph.Append("[${k}:a]aresample=48000,aformat=channel_layouts=stereo,volume=$(N $s.Game),apad,atrim=duration=$(N $s.Dur),asetpts=PTS-STARTPTS[a$k];")
    }
    $n = $shots.Count
    $pairs = ""
    for ($k = 0; $k -lt $n; $k++) { $pairs += "[v$k][a$k]" }
    [void]$graph.Append("${pairs}concat=n=${n}:v=1:a=1[vc][gc];")

    # Picture: a light grade (the game is dark and foggy; phones are viewed in daylight), then captions.
    $draw = "eq=gamma=1.44:contrast=1.01:saturation=1.2,unsharp=5:5:0.35"
    for ($c = 0; $c -lt $caps.Count; $c++) {
        $cp = $caps[$c]
        $file = "cap_$c.txt"
        [IO.File]::WriteAllText((Join-Path $WorkDir $file), $cp.Text, (New-Object Text.UTF8Encoding $false))
        $a = N $cp.A; $b = N $cp.B
        $fade = if ($cp.Style -eq "title") { 0.45 } else { 0.12 }
        $draw += ",drawtext=textfile=${file}:expansion=none:text_align=C:x=(w-text_w)/2:$($font[$cp.Style]):enable='between(t,$a,$b)':alpha='min(1,(t-$a)/$(N $fade))'"
    }
    [void]$graph.Append("[vc]$draw[vout];")

    # Sound: the fights' own clashes, the music (lower under the narrator, faded out at the end), the narrator.
    $m = $n
    $args2 += @("-ss", (N $musicStart), "-t", (N ($total + 0.5)), "-i", $music)
    $duck = ($lines | ForEach-Object { "between(t,$(N $_.At),$(N ($_.At + $_.Len)))" }) -join "+"
    [void]$graph.Append("[${m}:a]aresample=48000,aformat=channel_layouts=stereo,volume='if($duck,0.3,0.6)':eval=frame,afade=t=in:d=0.05,afade=t=out:st=$(N ($total - 1.6)):d=1.6[mus];")
    $mix = "[gc][mus]"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        $v = $n + 1 + $i
        $args2 += @("-ss", (N $l.From), "-t", (N $l.Len), "-i", $voice)
        $ms = [int]($l.At * 1000)
        [void]$graph.Append("[${v}:a]aresample=48000,aformat=channel_layouts=stereo,afade=t=out:st=$(N ($l.Len - 0.25)):d=0.25,adelay=delays=${ms}:all=1,volume=1.8[vo$i];")
        $mix += "[vo$i]"
    }
    [void]$graph.Append("${mix}amix=inputs=$(2 + $lines.Count):normalize=0:duration=first,alimiter=limit=0.9,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[aout]")
    $graphFile = Join-Path $WorkDir "short_graph.txt"
    [IO.File]::WriteAllText($graphFile, $graph.ToString(), (New-Object Text.UTF8Encoding $false))

    $out = Join-Path $OutDir "${Name}_9x16.mp4"
    $cover = Join-Path $OutDir "${Name}_cover.jpg"
    Write-Host ("Cutting {0} shots, {1:N1} s ..." -f $n, $total)
    $old = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    & $ffmpeg -y -hide_banner -loglevel error @args2 -/filter_complex $graphFile -map "[vout]" -map "[aout]" `
        -t (N $total) -c:v libx264 -preset veryfast -crf 18 -profile:v high -pix_fmt yuv420p -r 30 `
        -c:a aac -b:a 192k -ar 48000 -movflags +faststart $out
    # Cover frame: the hook's first strong moment, for the upload's thumbnail picker.
    & $ffmpeg -y -hide_banner -loglevel error -ss 0.9 -i $out -frames:v 1 -q:v 2 $cover
    $ErrorActionPreference = $old
} finally {
    Pop-Location
}
foreach ($f in @($out, $cover)) {
    if (Test-Path $f) { Write-Host ("  {0}  ({1:N1} MB)" -f $f, ((Get-Item $f).Length / 1MB)) } else { Write-Host "  MISSING: $f" }
}
