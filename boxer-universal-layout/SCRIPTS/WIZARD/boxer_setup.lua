local function ensureLogical(idx, fn, a, b, c)
  model.setLogicalSwitch(idx, {func=fn, v1=a, v2=b, v3=c})
end

local function ensureMix(ch, specList)
  model.clearMix(ch)
  for i,s in ipairs(specList) do model.insertMix(ch, i, s) end
end

local function ensureSF(idx, sw, action, p1, p2)
  model.setCustomFunction(idx, {switch=sw, func=action, value=p1, mode=p2})
end

local function setGV(idx, phase, val)
  model.setGlobalVariable(idx, phase, val)
end

local function initGlobals()
  setGV(1, 0, 70)
  setGV(2, 0, 40)
  setGV(3, 0, 0)
  setGV(4, 0, 60)
end

local function defineSafetyLogic()
  ensureLogical(1, "a<x", "thr", -95, 0)
  ensureLogical(2, "sw",  "SD↑", 0, 0)
  ensureLogical(3, "sw",  "SH↓", 0, 0)
  ensureLogical(4, "and", "L01", "L02", 0)
  ensureLogical(5, "and", "L04", "L03", 0)
end

local function mixes()
  ensureMix(5, {
    { source="MAX", weight=-100 },
    { source="SC",  weight=100, switch="L05", multiplex="REPLACE" },
  })

  ensureMix(6, {
    { source="MAX", weight=-100, switch="SA↓" },
    { source="MAX", weight=-60,  switch="SA–" },
    { source="MAX", weight=-20,  switch="SA↑" },
    { source="MAX", weight= 40,  switch="SB↑", multiplex="ADD" },
  })

  ensureMix(7, {
    { source="SF", weight=100 },
  })

  ensureMix(8, {
    { source="SG", weight=100 },
    { source="SH", weight=100, switch="!SC↑", multiplex="ADD" },
  })

  ensureMix(9, {
    { source="SE", weight=100 },
  })

  ensureMix(10, {
    { source="S1", weight=100, switch="SE↓" },
  })
  ensureMix(11, {
    { source="S2", weight=100, switch="SE↓" },
  })

  ensureMix(12, {
    { source="SH", weight=100 },
  })
end

local function inputs()
  model.setInput(roll,  {src="Ail", weight="GV1", expo="GV2"})
  model.setInput(pitch, {src="Ele", weight="GV1", expo="GV2"})
  model.setInput(yaw,   {src="Rud", weight="GV1"})
  model.setInput(thr,   {src="Thr"})
end

local function profilesGlue()
end

local function specialFunctions()
  ensureSF(1,  "SC↑", "PLAY_TRACK", "armed",    "ONCE")
  ensureSF(2,  "SC↓", "PLAY_TRACK", "disarm",   "ONCE")
  ensureSF(3,  "SF↑", "PLAY_TRACK", "rescue",   "ONCE")
  ensureSF(4,  "SE↑", "PLAY_TRACK", "tune_on",  "ONCE")
  ensureSF(5,  "SE↓", "PLAY_TRACK", "tune_off", "ONCE")

  ensureSF(10, "SE↑&L01", "ADJ_GVAR", {idx=1, src="S1"}, "ON")
  ensureSF(11, "SE↑&L01", "ADJ_GVAR", {idx=2, src="S2"}, "ON")
  ensureSF(12, "SE↑&L01&SB↓", "ADJ_GVAR", {idx=3, src="S1"}, "ON")
  ensureSF(13, "SE↑&L01&SB↑", "ADJ_GVAR", {idx=4, src="S1"}, "ON")
end

local function run()
  initGlobals()
  defineSafetyLogic()
  inputs()
  mixes()
  profilesGlue()
  specialFunctions()
end

return { init=run, run=run }