local function updateLiveStatus()
  local armed = getValue("SC") > 0
  local rescueActive = getValue("SF") > 0
  local throttle = getValue("thr")
  local mode = getValue("CH6")  -- Assuming CH6 is used for modes

  if armed then
    playFile("armed.wav")
  else
    playFile("disarm.wav")
  end

  if rescueActive then
    playFile("rescue.wav")
  end

  if throttle < 5 then
    -- Display throttle low warning or status
    lcd.drawText(10, 10, "Throttle Low", 0)
  end

  -- Display current mode
  if mode == -100 then
    playFile("mode1.wav")
    lcd.drawText(10, 30, "Mode 1: Indoor Angle", 0)
  elseif mode == -60 then
    playFile("mode2.wav")
    lcd.drawText(10, 30, "Mode 2: Indoor Horizon", 0)
  elseif mode == -20 then
    playFile("mode3.wav")
    lcd.drawText(10, 30, "Mode 3: Indoor Acro", 0)
  elseif mode == 20 then
    playFile("mode4.wav")
    lcd.drawText(10, 30, "Mode 4: Outdoor Angle", 0)
  elseif mode == 60 then
    playFile("mode5.wav")
    lcd.drawText(10, 30, "Mode 5: Outdoor Horizon", 0)
  elseif mode == 100 then
    playFile("mode6.wav")
    lcd.drawText(10, 30, "Mode 6: Outdoor Acro", 0)
  end
end

local function run()
  updateLiveStatus()
end

return { init=run, run=run }