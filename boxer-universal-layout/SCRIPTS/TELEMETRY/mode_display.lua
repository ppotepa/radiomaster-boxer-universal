local function displayMode()
  local mode = getValue("CH6")  -- Get the current mode from channel 6
  local modeText = ""

  if mode == -100 then
    modeText = "Mode 1: Indoor Angle"
    playFile("SOUNDS/en/mode1.wav")
  elseif mode == -60 then
    modeText = "Mode 2: Indoor Horizon"
    playFile("SOUNDS/en/mode2.wav")
  elseif mode == -20 then
    modeText = "Mode 3: Indoor Acro"
    playFile("SOUNDS/en/mode3.wav")
  elseif mode == 20 then
    modeText = "Mode 4: Outdoor Angle"
    playFile("SOUNDS/en/mode4.wav")
  elseif mode == 60 then
    modeText = "Mode 5: Outdoor Horizon"
    playFile("SOUNDS/en/mode5.wav")
  elseif mode == 100 then
    modeText = "Mode 6: Outdoor Acro"
    playFile("SOUNDS/en/mode6.wav")
  else
    modeText = "Unknown Mode"
  end

  -- Display the current mode on the telemetry screen
  lcd.clear()
  lcd.drawText(10, 10, modeText, 0)
end

local function run()
  displayMode()
end

return { init=run, run=run }