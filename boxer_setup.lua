-- Boxer Universal Setup - Safety-First 6-Mode Layout
-- This script configures mixes, logical switches, and special functions
-- for a comprehensive indoor/outdoor FPV setup on Radiomaster Boxer EdgeTX

local FORCE = true  -- Set to true to overwrite existing configuration

local result_lines = {}
local LOG_PATH = "/LOGS/boxer_setup.log"

-- ---------- EdgeTX Source IDs for Boxer ------------------
local SRC = {
  -- Sticks
  AIL = 1, ELE = 2, THR = 3, RUD = 4,
  
  -- Switches (adjust these if needed for your Boxer)
  SA = 33,  -- 3-pos Mode Bank A
  SB = 34,  -- 2-pos Mode Bank B  
  SC = 35,  -- 2-pos ARM
  SD = 36,  -- 2-pos Throttle Cut
  SE = 37,  -- 2-pos TUNE
  SF = 38,  -- 2-pos GPS Rescue (guarded)
  SG = 39,  -- 2-pos Turtle Ready
  SH = 40,  -- Momentary PRE-ARM/Beeper
  
  -- Knobs/Wheels
  S1 = 17,  -- Wheel 1
  S2 = 18,  -- Wheel 2
  
  -- Constants
  MAX = 212,  -- MAX source (constant 100)
  
  -- Logical switches (for reference)
  L01 = 220, L02 = 221, L03 = 222, L04 = 223, L05 = 224,
}

-- ---------- Helper Functions ------------------

local function log(msg)
  result_lines[#result_lines+1] = msg
  print(msg)
end

local function ensureLogical(idx, func, v1, v2, v3, andSwitch)
  -- Create/replace logical switch
  -- idx: 0-based index (L1=0, L2=1, etc)
  local ls = {
    func = func,  -- LS_FUNC_* constant
    v1 = v1 or 0,
    v2 = v2 or 0,
    v3 = v3 or 0,
    andsw = andSwitch or 0
  }
  model.setLogicalSwitch(idx, ls)
  log(string.format("L%02d: Set to func=%d, v1=%d, v2=%d", idx+1, func, v1, v2))
end

local function clearMixes(ch)
  -- Clear all mixes on a channel (0-based)
  while model.getMixesCount(ch) > 0 do
    model.deleteMix(ch, 0)
  end
end

local function addMix(ch, spec)
  -- Add a mix to channel (0-based)
  local idx = model.getMixesCount(ch)
  model.insertMix(ch, idx, spec)
end

local function ensureMix(ch, mixList)
  -- Replace all mixes on channel with mixList
  clearMixes(ch)
  for i, spec in ipairs(mixList) do
    addMix(ch, spec)
  end
  log(string.format("CH%d: Set %d mixes", ch+1, #mixList))
end

local function ensureSF(idx, switch, func, value, mode)
  -- Create/replace special function (custom function)
  -- idx: 0-based
  local cf = {
    switch = switch or 0,
    func = func,
    value = value or 0,
    mode = mode or 0
  }
  model.setCustomFunction(idx, cf)
  log(string.format("SF%d: Set func=%d, switch=%d", idx+1, func, switch))
end

local function setGlobalVar(idx, phase, value)
  -- Set global variable (0-based idx and phase)
  model.setGlobalVariable(idx, phase, value)
  log(string.format("GV%d (phase %d) = %d", idx+1, phase, value))
end

-- ---------- Configuration Functions ------------------

local function initGlobals()
  log("=== Initializing Global Variables ===")
  -- GV1 = Master Rates (%)
  setGlobalVar(0, 0, 70)  -- Conservative default
  
  -- GV2 = Expo (%)
  setGlobalVar(1, 0, 40)
  
  -- GV3 = Smoothness/Filter (indoor)
  setGlobalVar(2, 0, 0)
  
  -- GV4 = Sensitivity/RC Rate (outdoor)
  setGlobalVar(3, 0, 60)
end

local function defineSafetyLogic()
  log("=== Defining Safety Logical Switches ===")
  
  -- L01: Throttle low (Thr < -95%)
  -- func=1 is LS_FUNC_VPOS (a<x)
  ensureLogical(0, 1, SRC.THR, -95, 0)
  
  -- L02: Throttle cut NOT active (SD in up position)
  -- func=9 is LS_FUNC_EQUAL (a=x)
  ensureLogical(1, 9, SRC.SD, 100, 0)  -- SD up = 100
  
  -- L03: Pre-arm held (SH pressed)
  -- func=9 is LS_FUNC_EQUAL
  ensureLogical(2, 9, SRC.SH, 100, 0)  -- SH down = 100
  
  -- L04: L01 AND L02
  -- func=11 is LS_FUNC_AND
  ensureLogical(3, 11, SRC.L01, SRC.L02, 0)
  
  -- L05: L04 AND L03 (all-safe gate for arming)
  ensureLogical(4, 11, SRC.L04, SRC.L03, 0)
end

local function configureMixes()
  log("=== Configuring Channel Mixes ===")
  
  -- CH1-4: Direct stick mapping (standard AETR)
  ensureMix(0, { {source=SRC.AIL, weight=100, name="Aileron"} })
  ensureMix(1, { {source=SRC.ELE, weight=100, name="Elevator"} })
  ensureMix(2, { {source=SRC.THR, weight=100, name="Throttle"} })
  ensureMix(3, { {source=SRC.RUD, weight=100, name="Rudder"} })
  
  -- CH5: ARM (gated by safety logic L05)
  ensureMix(4, {
    {source=SRC.MAX, weight=-100, name="DISARM"},
    {source=SRC.SC, weight=100, switch=SRC.L05, multiplex=2, name="ARM"}  -- multiplex=2 is REPLACE
  })
  
  -- CH6: Flight Modes 1-6 (SA 3-pos + SB 2-pos)
  -- Values: -100, -60, -20, 20, 60, 100
  ensureMix(5, {
    {source=SRC.MAX, weight=-100, switch=33, name="Mode1"},  -- SA down
    {source=SRC.MAX, weight=-60, switch=34, name="Mode2"},   -- SA mid
    {source=SRC.MAX, weight=-20, switch=35, name="Mode3"},   -- SA up
    {source=SRC.MAX, weight=40, switch=SRC.SB, multiplex=1, name="BankB"}  -- multiplex=1 is ADD
  })
  
  -- CH7: GPS Rescue (SF switch)
  ensureMix(6, {
    {source=SRC.SF, weight=100, name="Rescue"}
  })
  
  -- CH8: Turtle Mode (SG latch + SH momentary when disarmed)
  ensureMix(7, {
    {source=SRC.SG, weight=100, name="TurtleRdy"},
    {source=SRC.SH, weight=100, switch=-SRC.SC, multiplex=1, name="TurtleSpin"}  -- negative = inverted
  })
  
  -- CH9: Tune Flag (SE switch)
  ensureMix(8, {
    {source=SRC.SE, weight=100, name="Tune"}
  })
  
  -- CH10: Wheel 1 (S1) - default camera tilt, or tuning when SE is on
  ensureMix(9, {
    {source=SRC.S1, weight=100, switch=-SRC.SE, name="W1_Normal"},  -- When SE off
  })
  
  -- CH11: Wheel 2 (S2) - default vTX/fan, or tuning when SE is on
  ensureMix(10, {
    {source=SRC.S2, weight=100, switch=-SRC.SE, name="W2_Normal"},  -- When SE off
  })
  
  -- CH12: Beeper (SH momentary)
  ensureMix(11, {
    {source=SRC.SH, weight=100, name="Beeper"}
  })
  
  -- CH13: PID Profile select (SB switch for indoor/outdoor)
  ensureMix(12, {
    {source=SRC.MAX, weight=-100, switch=-SRC.SB, name="Profile1"},  -- SB down = Indoor
    {source=SRC.MAX, weight=100, switch=SRC.SB, multiplex=2, name="Profile2"}   -- SB up = Outdoor
  })
  
  -- CH14: Rate Profile select (same as PID)
  ensureMix(13, {
    {source=SRC.MAX, weight=-100, switch=-SRC.SB, name="RateProf1"},
    {source=SRC.MAX, weight=100, switch=SRC.SB, multiplex=2, name="RateProf2"}
  })
end

local function configureSpecialFunctions()
  log("=== Configuring Special Functions ===")
  
  -- Voice announcements (func=19 is PLAY_TRACK)
  -- Note: Sound files must exist in /SOUNDS/en/ folder
  
  -- SF1: Armed announcement
  ensureSF(0, SRC.SC, 19, 0, 0)  -- Play "armed.wav"
  
  -- SF2: Disarmed announcement  
  ensureSF(1, -SRC.SC, 19, 1, 0)  -- Play "disarm.wav"
  
  -- SF3: Rescue active
  ensureSF(2, SRC.SF, 19, 2, 0)  -- Play "rescue.wav"
  
  -- SF4: Tune mode on
  ensureSF(3, SRC.SE, 19, 3, 0)  -- Play "tune_on.wav"
  
  -- SF5: Tune mode off
  ensureSF(4, -SRC.SE, 19, 4, 0)  -- Play "tune_off.wav"
  
  -- Note: Adjust GVar functions would require EdgeTX 2.9+ with AGV function
  -- For now, tuning would be done via Betaflight/INAV adjustments on CH10/CH11
end

local function writeLog()
  local f = io.open(LOG_PATH, "w")
  if not f then
    log("ERROR: Could not write log file")
    return
  end
  
  f:write("Boxer Universal Setup - Configuration Log\n")
  f:write("==========================================\n\n")
  
  for i=1,#result_lines do
    f:write(result_lines[i].."\n")
  end
  
  f:write("\n=== Configuration Complete ===\n")
  f:write("Channel Map:\n")
  f:write("  CH1: Aileron\n")
  f:write("  CH2: Elevator\n")
  f:write("  CH3: Throttle\n")
  f:write("  CH4: Rudder\n")
  f:write("  CH5: ARM (safety gated)\n")
  f:write("  CH6: Flight Modes 1-6\n")
  f:write("  CH7: GPS Rescue\n")
  f:write("  CH8: Turtle Mode\n")
  f:write("  CH9: Tune Flag\n")
  f:write("  CH10: Wheel 1 (Camera/Tune)\n")
  f:write("  CH11: Wheel 2 (vTX/Tune)\n")
  f:write("  CH12: Beeper\n")
  f:write("  CH13: PID Profile\n")
  f:write("  CH14: Rate Profile\n")
  f:write("\nSwitch Map:\n")
  f:write("  SA (3-pos): Mode Bank A\n")
  f:write("  SB (2-pos): Mode Bank B / Profile Select\n")
  f:write("  SC (2-pos): ARM\n")
  f:write("  SD (2-pos): Throttle Cut\n")
  f:write("  SE (2-pos): TUNE Mode\n")
  f:write("  SF (2-pos): GPS Rescue\n")
  f:write("  SG (2-pos): Turtle Ready\n")
  f:write("  SH (moment): PRE-ARM / Beeper\n")
  f:write("\nSafety Logic:\n")
  f:write("  L01: Throttle < -95%\n")
  f:write("  L02: Throttle Cut OFF (SD up)\n")
  f:write("  L03: PRE-ARM held (SH)\n")
  f:write("  L04: L01 AND L02\n")
  f:write("  L05: L04 AND L03 (ARM gate)\n")
  
  f:close()
  log("Log saved to: "..LOG_PATH)
end

-- ---------- Main Setup Function ------------------

local function setup()
  result_lines = {}
  log("=== Boxer Universal Setup Started ===")
  log("FORCE mode: "..tostring(FORCE))
  
  if not FORCE then
    log("ERROR: Set FORCE=true to run configuration")
    return false
  end
  
  initGlobals()
  defineSafetyLogic()
  configureMixes()
  configureSpecialFunctions()
  
  writeLog()
  
  log("=== Setup Complete ===")
  log("Please review the configuration and test thoroughly!")
  
  return true
end

-- ---------- UI for One-Time Tool ------------------

local page = 0
local done = false

local function draw()
  lcd.clear()
  
  if not done then
    lcd.drawText(10, 10, "Boxer Universal Setup", MIDSIZE)
    lcd.drawText(10, 30, "This will configure:", 0)
    lcd.drawText(10, 40, "- 6 Flight Modes", 0)
    lcd.drawText(10, 50, "- Safety ARM logic", 0)
    lcd.drawText(10, 60, "- Channels 1-14", 0)
    lcd.drawText(10, 80, "[ENTER] Run Setup", BLINK)
    lcd.drawText(10, 100, "[EXIT] Cancel", 0)
  else
    lcd.drawText(10, 10, "Setup Complete!", MIDSIZE)
    lcd.drawText(10, 30, "Results: "..#result_lines.." operations", 0)
    lcd.drawText(10, 50, "Check log:", 0)
    lcd.drawText(10, 60, LOG_PATH, SMLSIZE)
    lcd.drawText(10, 90, "Test all switches!", BLINK)
    lcd.drawText(10, 110, "[EXIT] Close", 0)
  end
end

local function run(event)
  if event == EVT_ENTER_BREAK and not done then
    setup()
    done = true
  end
  
  draw()
  return 0
end

return { run = run }
