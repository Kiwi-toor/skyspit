local dir = arg[0]:match("(.*/)tests/") or "./"
local unpack = table.unpack or unpack

local now = 1000
local units, emotes, printed = {}, {}, {}
local playerDead = false
local handler, frame

function GetTime() return now end
function UnitExists(u) return units[u] ~= nil end
function UnitIsPlayer(u) return units[u] and units[u].player end
function UnitIsUnit(a, b) return units[a] ~= nil and units[a] == units[b] end
function UnitIsDeadOrGhost() return playerDead end
function UnitRace(u) local x = units[u]; if x then return x.race, x.raceFile, x.raceId end end
function GetUnitName(u) return units[u] and units[u].name end
function DoEmote(token, u) emotes[#emotes + 1] = { token, units[u].name } end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function print(s) printed[#printed + 1] = s end
function CreateFrame()
  frame = { events = {} }
  function frame:RegisterEvent(e) self.events[e] = true end
  function frame:UnregisterEvent(e) self.events[e] = nil end
  function frame:SetScript(_, fn) handler = fn end
  return frame
end
SlashCmdList = {}

local chunk = assert(loadfile(dir .. "SkySpit/SkySpit.lua"))
chunk("SkySpit")

local function fire(event, ...) handler(frame, event, ...) end
local function sky(name, id) return { name = name, player = true, race = "Skyborne", raceFile = "Skyborne", raceId = id or 95 } end
local function orc(name) return { name = name, player = true, race = "Orc", raceFile = "Orc", raceId = 2 } end
local function slash(s) SlashCmdList.SKYSPIT(s) end

local passed, failed = 0, 0
local function test(name, fn)
  wipe(emotes); wipe(printed); wipe(units)
  units.player = orc("Me")
  playerDead = false
  now = now + 10000
  local ok, err = pcall(fn)
  if ok then passed = passed + 1; io.write("ok   ", name, "\n")
  else failed = failed + 1; io.write("FAIL ", name, ": ", tostring(err), "\n") end
end
local function eq(a, b, msg) if a ~= b then error((msg or "") .. " expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end

fire("ADDON_LOADED", "OtherAddon")
assert(SkySpitDB == nil, "ignores other addons loading")
SkySpitDB = { on = true, playerCooldown = 300 }
fire("ADDON_LOADED", "SkySpit")

test("fills in missing settings and stops listening for ADDON_LOADED", function()
  eq(SkySpitDB.globalCooldown, 10)
  eq(SkySpitDB.playerCooldown, 300)
  eq(frame.events.ADDON_LOADED, nil)
end)

test("spits at a Skyborne nameplate", function()
  units.nameplate1 = sky("Aeri")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 1); eq(emotes[1][1], "SPIT"); eq(emotes[1][2], "Aeri")
end)

test("matches Windshaper race id 96 without the race token", function()
  units.nameplate1 = { name = "Zeph", player = true, race = "Windshaper", raceFile = "Windshaper", raceId = 96 }
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 1)
end)

test("ignores other races", function()
  units.nameplate1 = orc("Grom")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 0)
end)

test("ignores Skyborne NPCs", function()
  units.nameplate1 = sky("Guard"); units.nameplate1.player = false
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 0)
end)

test("ignores yourself", function()
  units.player = sky("Me"); units.target = units.player
  fire("PLAYER_TARGET_CHANGED")
  eq(#emotes, 0)
end)

test("doesn't spit while you are dead", function()
  playerDead = true
  units.nameplate1 = sky("Aeri")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 0)
end)

test("mouseover and target also trigger", function()
  units.mouseover = sky("Aeri")
  fire("UPDATE_MOUSEOVER_UNIT")
  now = now + 11
  units.target = sky("Brisa")
  fire("PLAYER_TARGET_CHANGED")
  eq(#emotes, 2)
end)

test("global cooldown of 10 s", function()
  units.nameplate1, units.nameplate2 = sky("Aeri"), sky("Brisa")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  now = now + 5
  fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  eq(#emotes, 1, "within 10 s")
  now = now + 6
  fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
  eq(#emotes, 2, "after 10 s")
end)

test("per-player cooldown of 5 min", function()
  units.nameplate1 = sky("Aeri")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  now = now + 299
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 1, "before 5 min")
  now = now + 2
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 2, "after 5 min")
end)

test("/skyspit cooldown changes the per-player cooldown", function()
  slash("cooldown 60")
  eq(SkySpitDB.playerCooldown, 60)
  units.nameplate1 = sky("Aeri")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  now = now + 61
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 2)
  slash("cooldown abc")
  eq(SkySpitDB.playerCooldown, 60, "ignores bad input")
  slash("cooldown 300")
end)

test("/skyspit off and on", function()
  units.nameplate1 = sky("Aeri")
  slash("off")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 0, "while off")
  slash("on")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  eq(#emotes, 1, "after turning back on")
end)

test("unknown commands show help instead of toggling", function()
  slash("halp")
  eq(SkySpitDB.on, true)
  assert(#printed > 1, "printed help")
  slash("")
  eq(SkySpitDB.on, true)
end)

test("/skyspit test makes any player count", function()
  units.nameplate1 = orc("Grom")
  slash("test")
  fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
  slash("test")
  eq(#emotes, 1)
end)

test("/skyspit check reports the target's race", function()
  units.target = sky("Aeri", 96)
  slash("check")
  eq(printed[1], "|cffF7E08ASkySpit|r Aeri is Skyborne (Skyborne, 96): Skyborne")
end)

io.write(("\n%d passed, %d failed\n"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
