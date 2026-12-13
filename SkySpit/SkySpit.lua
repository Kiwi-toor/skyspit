local SKYBORNE_IDS = { [95] = true, [96] = true }
local PER_PLAYER_COOLDOWN = 300
local GLOBAL_COOLDOWN = 10

local lastByName, lastAny = {}, 0
local testMode = false

local function isSkyborne(unit)
  local _, raceFile, raceId = UnitRace(unit)
  return raceFile == "Skyborne" or SKYBORNE_IDS[raceId] == true
end

local function try(unit)
  if not SkySpitDB.on or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
  if UnitIsUnit(unit, "player") then return end
  if not testMode and not isSkyborne(unit) then return end
  local now, name = GetTime(), GetUnitName(unit, true)
  if now - lastAny < GLOBAL_COOLDOWN then return end
  if now - (lastByName[name] or 0) < PER_PLAYER_COOLDOWN then return end
  lastAny, lastByName[name] = now, now
  DoEmote("SPIT", unit)
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:SetScript("OnEvent", function(_, event, arg)
  if event == "ADDON_LOADED" then
    if arg == "SkySpit" then SkySpitDB = SkySpitDB or { on = true } end
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    try(arg)
  elseif event == "UPDATE_MOUSEOVER_UNIT" then
    try("mouseover")
  else
    try("target")
  end
end)

SLASH_SKYSPIT1 = "/skyspit"
SlashCmdList.SKYSPIT = function(msg)
  msg = (msg or ""):lower()
  if msg == "test" then
    testMode = not testMode
    wipe(lastByName)
    lastAny = 0
    print("SkySpit test mode " .. (testMode and "on: every player counts as Skyborne" or "off"))
  elseif msg == "check" then
    if not UnitExists("target") then return print("SkySpit: no target") end
    local race, raceFile, raceId = UnitRace("target")
    print(("SkySpit: %s is %s (%s, %s) -> %s"):format(
      GetUnitName("target", true), tostring(race), tostring(raceFile), tostring(raceId),
      isSkyborne("target") and "Skyborne" or "not Skyborne"))
  else
    SkySpitDB.on = not SkySpitDB.on
    print("SkySpit " .. (SkySpitDB.on and "on" or "off"))
  end
end
