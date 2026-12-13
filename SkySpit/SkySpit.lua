local ADDON = ...

local SKYBORNE_RACE = "Skyborne"
local SKYBORNE_IDS = { [95] = true, [96] = true }
local DEFAULTS = { on = true, playerCooldown = 300, globalCooldown = 10 }

local db
local lastByName, lastAny = {}, 0
local testMode = false

local function say(msg) print("|cffF7E08ASkySpit|r " .. msg) end

local function isSkyborne(unit)
  local _, raceFile, raceId = UnitRace(unit)
  return raceFile == SKYBORNE_RACE or SKYBORNE_IDS[raceId] == true
end

local function forgetOld(now)
  for name, t in pairs(lastByName) do
    if now - t >= db.playerCooldown then lastByName[name] = nil end
  end
end

local function shouldSpit(unit)
  if not db.on or UnitIsDeadOrGhost("player") then return false end
  if not UnitExists(unit) or not UnitIsPlayer(unit) or UnitIsUnit(unit, "player") then return false end
  return testMode or isSkyborne(unit)
end

local function try(unit)
  if not shouldSpit(unit) then return end
  local name = GetUnitName(unit, true)
  if not name then return end
  local now = GetTime()
  if now - lastAny < db.globalCooldown then return end
  if now - (lastByName[name] or 0) < db.playerCooldown then return end
  forgetOld(now)
  lastAny, lastByName[name] = now, now
  DoEmote("SPIT", unit)
end

local handlers = {}

function handlers.ADDON_LOADED(frame, name)
  if name ~= ADDON then return end
  SkySpitDB = SkySpitDB or {}
  for k, v in pairs(DEFAULTS) do
    if SkySpitDB[k] == nil then SkySpitDB[k] = v end
  end
  db = SkySpitDB
  frame:UnregisterEvent("ADDON_LOADED")
end

function handlers.NAME_PLATE_UNIT_ADDED(_, unit) try(unit) end
function handlers.UPDATE_MOUSEOVER_UNIT() try("mouseover") end
function handlers.PLAYER_TARGET_CHANGED() try("target") end

local frame = CreateFrame("Frame")
for event in pairs(handlers) do frame:RegisterEvent(event) end
frame:SetScript("OnEvent", function(self, event, ...) handlers[event](self, ...) end)

local commands = {}

function commands.on() db.on = true; say("on") end
function commands.off() db.on = false; say("off") end

function commands.test()
  testMode = not testMode
  wipe(lastByName)
  lastAny = 0
  say(testMode and "test mode on: every player counts as Skyborne" or "test mode off")
end

function commands.check()
  if not UnitExists("target") then return say("no target") end
  local race, raceFile, raceId = UnitRace("target")
  say(("%s is %s (%s, %s): %s"):format(
    GetUnitName("target", true), tostring(race), tostring(raceFile), tostring(raceId),
    isSkyborne("target") and "Skyborne" or "not Skyborne"))
end

function commands.cooldown(arg)
  local seconds = tonumber(arg)
  if not seconds or seconds < 0 then
    return say(("per-player cooldown is %ds. Change it with /skyspit cooldown <seconds>"):format(db.playerCooldown))
  end
  db.playerCooldown = math.floor(seconds)
  say(("per-player cooldown set to %ds"):format(db.playerCooldown))
end

local function help()
  say(db.on and "is on" or "is off")
  print("  /skyspit on | off")
  print("  /skyspit check: is your target Skyborne?")
  print("  /skyspit test: treat every player as Skyborne")
  print("  /skyspit cooldown <seconds>: how often the same player gets spat at")
end

SLASH_SKYSPIT1 = "/skyspit"
SlashCmdList.SKYSPIT = function(msg)
  local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  local run = commands[cmd]
  if run then run(arg) else help() end
end
