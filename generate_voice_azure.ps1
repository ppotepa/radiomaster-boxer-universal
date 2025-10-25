# Generate EdgeTX Voice Files using Azure Neural TTS (sounds MUCH better)
# Free tier: 500,000 characters/month (more than enough)
# Sign up: https://azure.microsoft.com/en-us/services/cognitive-services/text-to-speech/

param(
    [string]$OutputFolder = ".\SOUNDS\en",
    [string]$SubscriptionKey = "",  # Your Azure key
    [string]$Region = "eastus",     # Your Azure region
    [string]$Voice = "en-US-JennyNeural",  # Neural voice (sounds human!)
    [int]$SampleRate = 32000,
    [switch]$EasterEgg = $false  # Cockpit GPWS mode!
)

if ([string]::IsNullOrEmpty($SubscriptionKey)) {
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "Azure Speech Service Setup Required" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "This uses Azure's Neural TTS (sounds WAY better than Windows TTS)" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "FREE TIER: 500,000 characters/month (plenty for radio voices)" -ForegroundColor Green
    Write-Host ""
    Write-Host "Setup steps:" -ForegroundColor Cyan
    Write-Host "  1. Go to: https://portal.azure.com" -ForegroundColor White
    Write-Host "  2. Create free account (credit card needed but NOT charged)" -ForegroundColor White
    Write-Host "  3. Create 'Speech Service' resource" -ForegroundColor White
    Write-Host "  4. Copy the Key and Region from the resource" -ForegroundColor White
    Write-Host ""
    Write-Host "Then run:" -ForegroundColor Cyan
    Write-Host "  .\generate_voice_azure.ps1 -SubscriptionKey 'YOUR_KEY' -Region 'eastus'" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Popular Neural Voices:" -ForegroundColor Cyan
    Write-Host "  en-US-JennyNeural    - Female, friendly (default)" -ForegroundColor White
    Write-Host "  en-US-GuyNeural      - Male, casual" -ForegroundColor White
    Write-Host "  en-US-AriaNeural     - Female, professional" -ForegroundColor White
    Write-Host "  en-US-DavisNeural    - Male, authoritative" -ForegroundColor White
    Write-Host "  en-US-TonyNeural     - Male, energetic" -ForegroundColor White
    Write-Host "  en-GB-SoniaNeural    - Female, British" -ForegroundColor White
    Write-Host "  en-GB-RyanNeural     - Male, British" -ForegroundColor White
    Write-Host ""
    Write-Host "Full list: https://learn.microsoft.com/en-us/azure/cognitive-services/speech-service/language-support" -ForegroundColor Gray
    Write-Host ""
    exit
}

# Create output folder
if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
}

# Voice announcements - Cockpit style: clear, commanding, consistent tempo
if ($EasterEgg) {
    Write-Host "🚁 COCKPIT GPWS MODE ACTIVATED! 🚁" -ForegroundColor Red
    # Override voice to male cockpit style
    $Voice = "en-US-GuyNeural"  # Deep male voice
    $announcements = @{
        "armed"    = "<prosody pitch='-5%' rate='medium'>System Armed</prosody>"
        "disarm"   = "<prosody pitch='-5%' rate='medium'>System Disarmed</prosody>"
        "rescue"   = "<prosody pitch='-8%' rate='fast' volume='loud'>Pull Up! Pull Up! Terrain Ahead!</prosody>"
        "tune_on"  = "<prosody pitch='-5%' rate='medium'>Configuration Mode</prosody>"
        "tune_off" = "<prosody pitch='-5%' rate='medium'>Normal Mode</prosody>"
        "mode1"    = "<prosody pitch='-5%' rate='medium'>Flight Mode <say-as interpret-as='cardinal'>1</say-as></prosody>"
        "mode2"    = "<prosody pitch='-5%' rate='medium'>Flight Mode <say-as interpret-as='cardinal'>2</say-as></prosody>"
        "mode3"    = "<prosody pitch='-5%' rate='medium'>Flight Mode <say-as interpret-as='cardinal'>3</say-as></prosody>"
        "mode4"    = "<prosody pitch='-5%' rate='medium'>Flight Mode <say-as interpret-as='cardinal'>4</say-as></prosody>"
        "mode5"    = "<prosody pitch='-5%' rate='medium'>Flight Mode <say-as interpret-as='cardinal'>5</say-as></prosody>"
        "mode6"    = "<prosody pitch='-5%' rate='medium'>Flight Mode <say-as interpret-as='cardinal'>6</say-as></prosody>"
        "turtle"   = "<prosody pitch='-5%' rate='medium'>Recovery Mode</prosody>"
        "lowbat"   = "<prosody pitch='-8%' rate='fast' volume='loud'>Warning! Low Battery!</prosody>"
        "rssi"     = "<prosody pitch='-8%' rate='fast' volume='loud'>Warning! Low Signal!</prosody>"
        "gpsfix"   = "<prosody pitch='-5%' rate='medium'>GPS Acquired</prosody>"
        "nofix"    = "<prosody pitch='-8%' rate='medium' volume='loud'>Caution! No GPS Fix!</prosody>"
        "profile1" = "<prosody pitch='-5%' rate='medium'>Profile One</prosody>"
        "profile2" = "<prosody pitch='-5%' rate='medium'>Profile Two</prosody>"
    }
}
else {
    $announcements = @{
        "armed"    = "<prosody pitch='+5%'>Armed</prosody>"
        "disarm"   = "<prosody pitch='+5%'>Disarmed</prosody>"
        "rescue"   = "<prosody pitch='+8%'>Rescue Active</prosody>"
        "tune_on"  = "<prosody pitch='+5%'>Tune Mode On</prosody>"
        "tune_off" = "<prosody pitch='+5%'>Tune Mode Off</prosody>"
        "mode1"    = "<prosody pitch='+5%'>Mode <say-as interpret-as='cardinal'>1</say-as></prosody>"
        "mode2"    = "<prosody pitch='+5%'>Mode <say-as interpret-as='cardinal'>2</say-as></prosody>"
        "mode3"    = "<prosody pitch='+5%'>Mode <say-as interpret-as='cardinal'>3</say-as></prosody>"
        "mode4"    = "<prosody pitch='+5%'>Mode <say-as interpret-as='cardinal'>4</say-as></prosody>"
        "mode5"    = "<prosody pitch='+5%'>Mode <say-as interpret-as='cardinal'>5</say-as></prosody>"
        "mode6"    = "<prosody pitch='+5%'>Mode <say-as interpret-as='cardinal'>6</say-as></prosody>"
        "turtle"   = "<prosody pitch='+5%'>Turtle Mode</prosody>"
        "lowbat"   = "<prosody pitch='+8%'>Low Battery</prosody>"
        "rssi"     = "<prosody pitch='+8%'>Low Signal</prosody>"
        "gpsfix"   = "<prosody pitch='+5%'>GPS Fixed</prosody>"
        "nofix"    = "<prosody pitch='+8%'>No GPS Fix</prosody>"
        "profile1" = "<prosody pitch='+5%'>Indoor Profile</prosody>"
        "profile2" = "<prosody pitch='+5%'>Outdoor Profile</prosody>"
    }
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Azure Neural TTS Voice Generator" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Voice: $Voice" -ForegroundColor Green
Write-Host "Region: $Region" -ForegroundColor Yellow
Write-Host "Output: $OutputFolder" -ForegroundColor Yellow
Write-Host ""

$endpoint = "https://$Region.tts.speech.microsoft.com/cognitiveservices/v1"
$count = 0
$total = $announcements.Count

foreach ($key in $announcements.Keys) {
    $count++
    $text = $announcements[$key]
    $outputFile = Join-Path $OutputFolder "$key.wav"
    
    Write-Host "[$count/$total] Generating: $key.wav" -ForegroundColor White
    
    # Build SSML
    $ssml = @"
<speak version='1.0' xml:lang='en-US'>
    <voice name='$Voice'>
        $text
    </voice>
</speak>
"@
    
    try {
        # Call Azure TTS API
        $headers = @{
            'Ocp-Apim-Subscription-Key' = $SubscriptionKey
            'Content-Type'              = 'application/ssml+xml'
            'X-Microsoft-OutputFormat'  = 'riff-16khz-16bit-mono-pcm'  # Compatible format
        }
        
        $response = Invoke-RestMethod -Uri $endpoint -Method Post -Headers $headers -Body $ssml -OutFile $outputFile
        
        Write-Host "  ✓ Generated successfully" -ForegroundColor Green
        
    }
    catch {
        Write-Host "  ✗ Error: $($_.Exception.Message)" -ForegroundColor Red
        if ($_.Exception.Response) {
            $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
            $responseBody = $reader.ReadToEnd()
            Write-Host "  Details: $responseBody" -ForegroundColor Red
        }
    }
    
    Start-Sleep -Milliseconds 100  # Be nice to the API
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Generation Complete! 🎙️" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Generated $count neural voice files in: $OutputFolder" -ForegroundColor Green
Write-Host "These sound MUCH better than Windows TTS!" -ForegroundColor Yellow
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Copy SOUNDS folder to your radio's SD card" -ForegroundColor White
Write-Host "  2. Path should be: /SOUNDS/en/*.wav" -ForegroundColor White
Write-Host "  3. Test on radio: SYS → SD Card Browser → SOUNDS/en" -ForegroundColor White
Write-Host ""

# Offer to play a sample
$response = Read-Host "Play a sample? (y/n)"
if ($response -eq 'y' -or $response -eq 'Y') {
    $sampleFile = Join-Path $OutputFolder "armed.wav"
    if (Test-Path $sampleFile) {
        Write-Host "Playing: armed.wav" -ForegroundColor Cyan
        $player = New-Object System.Media.SoundPlayer
        $player.SoundLocation = $sampleFile
        $player.PlaySync()
    }
}

Write-Host "Done!" -ForegroundColor Green
