# Optional Lyria 3.5 BGM Regenerator for Stellaria
# Usage: $env:GEMINI_API_KEY="your-key"; .\tools\generate_lyria_bgm.ps1
# Requires `gemini-api` CLI (https://github.com/google-gemini/gemini-api-cli)

$ErrorActionPreference = "Stop"
$outDir = Join-Path (Split-Path $PSScriptRoot -Parent) "assets\audio"

if (-not $env:GEMINI_API_KEY) {
    Write-Error "GEMINI_API_KEY environment variable is not set. Set it first or use tools/synth_bgm_tracks.py for offline synth."
}

$tracks = @(
    @{ Name = "music-lobby.wav"; Prompt = "Lush cosmic synthwave video game lobby theme, 100 BPM, warm analog pads, shimmering arpeggios, calm deep space horizon mood, seamless instrumental loop, no vocals" },
    @{ Name = "music-christmas.wav"; Prompt = "Magical cosmic winter Christmas video game lobby music, 108 BPM, sparkling celesta and glockenspiel bells, warm dreamy synth strings, gentle snowfall ambience, seamless instrumental loop, no vocals" },
    @{ Name = "music-versus.wav"; Prompt = "High-energy competitive arcade space shooter duel theme, 142 BPM, driving synth bassline, punchy electronic drums, neon cyber lead melody, seamless instrumental loop, no vocals" },
    @{ Name = "music-boss_impossible.wav"; Prompt = "Apocalyptic final boss theme for a cosmic bullet-hell shoot-em-up, 154 BPM, dark Phrygian synth brass, relentless fast arpeggios, heavy cinematic percussion, seamless instrumental loop, no vocals" }
)

foreach ($t in $tracks) {
    $dest = Join-Path $outDir $t.Name
    Write-Host "Generating $($t.Name) via Lyria 3.5..."
    gemini-api music $t.Prompt -m lyria-3.5 --out $dest
}
Write-Host "Done! Re-open Godot so .import files refresh."
