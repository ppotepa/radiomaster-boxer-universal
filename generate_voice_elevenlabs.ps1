# Generate EdgeTX Voice Files using ElevenLabs (BEST quality, sounds completely human)
# Free tier: 10,000 characters/month (limited but sounds amazing)
# Sign up: https://elevenlabs.io/

param(
    [string]$OutputFolder = ".\SOUNDS\en",
    [string]$ApiKey = "",
    [string]$VoiceId = "21m00Tcm4TlvDq8ikWAM",  # Rachel (default free voice)
    [double]$Stability = 0.5,
    [double]$SimilarityBoost = 0.75
)

if ([string]::IsNullOrEmpty($ApiKey)) {
    Write-Host "========================================" -ForegroundColor Magenta
    Write-Host "ElevenLabs TTS Setup (BEST Quality)" -ForegroundColor Magenta
    Write-Host "========================================" -ForegroundColor Magenta
    Write-Host ""
    Write-Host "This uses AI voices that sound 100% human (seriously impressive)" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "FREE TIER: 10,000 characters/month (enough for ~50 short phrases)" -ForegroundColor Green
    Write-Host ""
    Write-Host "Setup steps:" -ForegroundColor Cyan
    Write-Host "  1. Go to: https://elevenlabs.io" -ForegroundColor White
    Write-Host "  2. Sign up (free, no credit card)" -ForegroundColor White
    Write-Host "  3. Go to Profile → API Key" -ForegroundColor White
    Write-Host "  4. Copy your API key" -ForegroundColor White
    Write-Host ""
    Write-Host "Then run:" -ForegroundColor Cyan
    Write-Host "  .\generate_voice_elevenlabs.ps1 -ApiKey 'YOUR_API_KEY'" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Popular Free Voices:" -ForegroundColor Cyan
    Write-Host "  Rachel (21m00Tcm4TlvDq8ikWAM) - Female, calm [default]" -ForegroundColor White
    Write-Host "  Drew (29vD33N1CtxCmqQRPOHJ)   - Male, deep" -ForegroundColor White
    Write-Host "  Clyde (2EiwWnXFnvU5JabPnv8n)  - Male, energetic" -ForegroundColor White
    Write-Host "  Domi (AZnzlk1XvdvUeBnXmlld)   - Female, strong" -ForegroundColor White
    Write-Host ""
    Write-Host "Or clone your own voice: https://elevenlabs.io/voice-lab" -ForegroundColor Gray
    Write-Host ""
    exit
}

# Create output folder
if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
}

# Short, punchy announcements (save free tier credits)
$announcements = @{
    "armed"    = "Armed"
    "disarm"   = "Disarmed"
    "rescue"   = "Rescue!"
    "tune_on"  = "Tune on"
    "tune_off" = "Tune off"
    "mode1"    = "Mode one"
    "mode2"    = "Mode two"
    "mode3"    = "Mode three"
    "mode4"    = "Mode four"
    "mode5"    = "Mode five"
    "mode6"    = "Mode six"
    "turtle"   = "Turtle"
    "lowbat"   = "Low battery!"
    "rssi"     = "Low signal!"
    "gpsfix"   = "GPS locked"
    "nofix"    = "No GPS"
    "profile1" = "Indoor"
    "profile2" = "Outdoor"
}

Write-Host "========================================" -ForegroundColor Magenta
Write-Host "ElevenLabs Voice Generator" -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""
Write-Host "Voice ID: $VoiceId" -ForegroundColor Green
Write-Host "Output: $OutputFolder" -ForegroundColor Yellow
Write-Host ""

$endpoint = "https://api.elevenlabs.io/v1/text-to-speech/$VoiceId"
$count = 0
$total = $announcements.Count
$totalChars = 0

foreach ($key in $announcements.Keys) {
    $count++
    $text = $announcements[$key]
    $totalChars += $text.Length
    $outputFile = Join-Path $OutputFolder "$key.wav"
    
    Write-Host "[$count/$total] Generating: $key.wav - '$text'" -ForegroundColor White
    
    # Build request body
    $body = @{
        text           = $text
        model_id       = "eleven_monolingual_v1"
        voice_settings = @{
            stability        = $Stability
            similarity_boost = $SimilarityBoost
        }
    } | ConvertTo-Json
    
    try {
        # Call ElevenLabs API
        $headers = @{
            'xi-api-key'   = $ApiKey
            'Content-Type' = 'application/json'
        }
        
        Invoke-RestMethod -Uri $endpoint -Method Post -Headers $headers -Body $body -OutFile $outputFile
        
        # Convert to EdgeTX format if ffmpeg is available
        $ffmpegPath = Get-Command ffmpeg -ErrorAction SilentlyContinue
        if ($ffmpegPath) {
            $tempFile = $outputFile + ".tmp"
            Move-Item $outputFile $tempFile -Force
            
            $ffmpegArgs = @(
                "-i", $tempFile,
                "-ar", "32000",
                "-ac", "1",
                "-sample_fmt", "s16",
                "-acodec", "pcm_s16le",
                "-y",
                $outputFile
            )
            
            Start-Process -FilePath "ffmpeg" -ArgumentList $ffmpegArgs -NoNewWindow -Wait -PassThru | Out-Null
            Remove-Item $tempFile -Force
            
            Write-Host "  ✓ Generated and converted" -ForegroundColor Green
        }
        else {
            Write-Host "  ✓ Generated (install ffmpeg for EdgeTX format)" -ForegroundColor Yellow
        }
        
    }
    catch {
        Write-Host "  ✗ Error: $($_.Exception.Message)" -ForegroundColor Red
        if ($_.Exception.Response) {
            $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
            $responseBody = $reader.ReadToEnd()
            Write-Host "  Details: $responseBody" -ForegroundColor Red
        }
    }
    
    Start-Sleep -Milliseconds 200  # Rate limiting
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Magenta
Write-Host "Generation Complete! 🎙️" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""
Write-Host "Generated: $count files" -ForegroundColor Green
Write-Host "Characters used: $totalChars / 10,000 (free tier)" -ForegroundColor Yellow
Write-Host ""
Write-Host "Quality: These voices sound completely human!" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Copy SOUNDS folder to SD card" -ForegroundColor White
Write-Host "  2. Path: /SOUNDS/en/*.wav" -ForegroundColor White
Write-Host "  3. Test on radio and enjoy the quality!" -ForegroundColor White
Write-Host ""

# Play sample
$response = Read-Host "Play a sample? (y/n)"
if ($response -eq 'y' -or $response -eq 'Y') {
    $sampleFile = Join-Path $OutputFolder "armed.wav"
    if (Test-Path $sampleFile) {
        Write-Host "Playing: armed.wav (notice how natural it sounds!)" -ForegroundColor Cyan
        $player = New-Object System.Media.SoundPlayer
        $player.SoundLocation = $sampleFile
        $player.PlaySync()
    }
}

Write-Host ""
Write-Host "Tip: For paid tier, you can clone your own voice!" -ForegroundColor Gray
Write-Host "Done!" -ForegroundColor Green
