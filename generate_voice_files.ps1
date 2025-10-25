# Generate EdgeTX Voice Files using Windows TTS
# This script creates WAV files for Boxer radio voice announcements

param(
    [string]$OutputFolder = ".\SOUNDS\en",
    [int]$SampleRate = 32000,
    [int]$BitDepth = 16,
    [string]$Voice = "Microsoft David Desktop"  # Change to your preferred voice
)

# Create output folder if it doesn't exist
if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
    Write-Host "Created folder: $OutputFolder" -ForegroundColor Green
}

# Voice announcements to generate
$announcements = @{
    "armed"    = "Armed"
    "disarm"   = "Disarmed"
    "rescue"   = "Rescue Active"
    "tune_on"  = "Tune Mode On"
    "tune_off" = "Tune Mode Off"
    "mode1"    = "Mode One, Indoor Angle"
    "mode2"    = "Mode Two, Indoor Horizon"
    "mode3"    = "Mode Three, Indoor Acro"
    "mode4"    = "Mode Four, Outdoor Angle"
    "mode5"    = "Mode Five, Outdoor Horizon"
    "mode6"    = "Mode Six, Outdoor Acro"
    "turtle"   = "Turtle Mode"
    "lowbat"   = "Low Battery"
    "rssi"     = "Low Signal"
    "gpsfix"   = "GPS Fixed"
    "nofix"    = "No GPS Fix"
    "profile1" = "Indoor Profile"
    "profile2" = "Outdoor Profile"
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "EdgeTX Voice File Generator" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Output folder: $OutputFolder" -ForegroundColor Yellow
Write-Host "Voice: $Voice" -ForegroundColor Yellow
Write-Host "Sample rate: $SampleRate Hz" -ForegroundColor Yellow
Write-Host ""

# Add .NET assembly for speech synthesis
Add-Type -AssemblyName System.Speech

# List available voices
Write-Host "Available voices on this system:" -ForegroundColor Cyan
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
$synth.GetInstalledVoices() | ForEach-Object {
    $voiceInfo = $_.VoiceInfo
    Write-Host "  - $($voiceInfo.Name) [$($voiceInfo.Culture.Name)]" -ForegroundColor Gray
}
Write-Host ""

# Set the voice
try {
    $synth.SelectVoice($Voice)
    Write-Host "Selected voice: $Voice" -ForegroundColor Green
}
catch {
    Write-Host "Warning: Could not select '$Voice', using default voice" -ForegroundColor Yellow
    $Voice = $synth.Voice.Name
}

# Set speech rate (slower = clearer for radio)
$synth.Rate = 0  # -10 (slow) to 10 (fast), 0 is normal

# Generate each announcement
$count = 0
$total = $announcements.Count

foreach ($key in $announcements.Keys) {
    $count++
    $text = $announcements[$key]
    $tempFile = Join-Path $env:TEMP "$key.wav"
    $finalFile = Join-Path $OutputFolder "$key.wav"
    
    Write-Host "[$count/$total] Generating: $key.wav - '$text'" -ForegroundColor White
    
    # Generate initial WAV file
    try {
        $synth.SetOutputToWaveFile($tempFile)
        $synth.Speak($text)
        $synth.SetOutputToDefaultAudioDevice()
        
        # Convert to EdgeTX-compatible format using ffmpeg if available
        $ffmpegPath = Get-Command ffmpeg -ErrorAction SilentlyContinue
        
        if ($ffmpegPath) {
            # Use ffmpeg to convert to proper format
            $ffmpegArgs = @(
                "-i", $tempFile,
                "-ar", $SampleRate,
                "-ac", "1",  # Mono
                "-sample_fmt", "s16",  # 16-bit PCM
                "-acodec", "pcm_s16le",
                "-y",
                $finalFile
            )
            
            $process = Start-Process -FilePath "ffmpeg" -ArgumentList $ffmpegArgs -NoNewWindow -Wait -PassThru
            
            if ($process.ExitCode -eq 0) {
                Write-Host "  ✓ Converted to EdgeTX format" -ForegroundColor Green
            }
            else {
                Write-Host "  ⚠ FFmpeg conversion failed, using raw file" -ForegroundColor Yellow
                Copy-Item $tempFile $finalFile -Force
            }
            
            Remove-Item $tempFile -Force
        }
        else {
            # No ffmpeg, just copy the file
            Copy-Item $tempFile $finalFile -Force
            Write-Host "  ⚠ FFmpeg not found, using Windows TTS format (may need conversion)" -ForegroundColor Yellow
        }
        
    }
    catch {
        Write-Host "  ✗ Error: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Generation Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Generated $count voice files in: $OutputFolder" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Copy the $OutputFolder folder to your radio's SD card" -ForegroundColor White
Write-Host "  2. Folder structure should be: /SOUNDS/en/*.wav" -ForegroundColor White
Write-Host "  3. Test on radio: SYS → SD Card Browser → SOUNDS/en" -ForegroundColor White
Write-Host ""

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
    Write-Host "TIP: Install FFmpeg for better compatibility:" -ForegroundColor Cyan
    Write-Host "  - Download from: https://ffmpeg.org/download.html" -ForegroundColor Gray
    Write-Host "  - Or via Chocolatey: choco install ffmpeg" -ForegroundColor Gray
    Write-Host "  - Or via Scoop: scoop install ffmpeg" -ForegroundColor Gray
    Write-Host ""
}

Write-Host "Optional: Preview a sound file" -ForegroundColor Cyan
Write-Host "  Play-Sound `"$OutputFolder\armed.wav`"" -ForegroundColor Gray
Write-Host ""

# Function to play a sound (optional)
function Play-Sound {
    param([string]$Path)
    
    if (Test-Path $Path) {
        $player = New-Object System.Media.SoundPlayer
        $player.SoundLocation = $Path
        $player.PlaySync()
    }
    else {
        Write-Host "File not found: $Path" -ForegroundColor Red
    }
}

# Offer to play a sample
$response = Read-Host "Would you like to hear a sample? (y/n)"
if ($response -eq 'y' -or $response -eq 'Y') {
    $sampleFile = Join-Path $OutputFolder "armed.wav"
    if (Test-Path $sampleFile) {
        Write-Host "Playing: armed.wav" -ForegroundColor Cyan
        Play-Sound $sampleFile
    }
}

Write-Host "Done! 🎙️" -ForegroundColor Green
