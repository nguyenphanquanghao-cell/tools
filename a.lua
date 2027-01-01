-- Paste and execute this one file. The script stays inside it, so nothing is written to the workspace folder.
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ArceusRun", false, 1000
local box = Instance.new("TextButton")
box.Size, box.Position = UDim2.new(0.7, 0, 0.6, 0), UDim2.new(0.15, 0, 0.15, 0)
box.BackgroundColor3, box.TextColor3 = Color3.new(), Color3.new(1, 1, 1)
box.TextSize, box.TextWrapped, box.TextXAlignment = 14, true, Enum.TextXAlignment.Left
box.Activated:Connect(function() gui:Destroy() end)
box.Parent = gui
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local function show(text) box.Text = tostring(text) .. "\n\n(tap to close)" end

local source = [======[
--!nocheck

getgenv().cfg = {
    ["Hive"] = {
        ["Hive Slot"] = 45,     -- stops buying slots and filling the hive at this many
        ["Hive Level"] = 15,    -- stops using treats once every bee has this level
        ["Build Hive"] = true,  -- rolls the hive into the midgame build
        ["Blue HQ"] = true,     -- rolls for the 4 blue bee types that open Blue HQ
        ["Auto SSA"] = true,    -- discovers 40 gifted bee types for the Supreme Star Amulet
        ["Hive Combo"] = {},    -- in-game combo names, e.g. "Blue Team Go!", "Emboldening Song"
        ["Auto Slot Swap"] = true, -- arranges combos with Slot Swappers and buys them when cheap enough
    },

    ["Farm"] = {
        ["Field"] = {"Dandelion", "Bamboo", "Pineapple", "Pine Tree Forest"},
        ["Quests"] = {"Mother Bear", "Black Bear", "Science Bear", "Polar Bear", "Spirit Bear"},
        ["Instant Convert"] = {"Micro-Converter", "Honey Wreath"},
    },

    ["Misc"] = {
        ["Use Tickets"] = {"Blender", "Ticket Tent"},
        ["Stickers"] = {"Collect", "Stack", "Discard"},
    },

    ["Performance"] = {
        ["CPU Saver"] = true,   -- hides textures, effects, tokens, marks, bees, players and balloons, deletes scenery
    },

    ["Report"] = {
        ["Webhook"] = "",          
        ["Webhook Minutes"] = 10,
    },
}

local env = getgenv()
if env.HakkaBSS and env.HakkaBSS.Stop then pcall(env.HakkaBSS.Stop) end

--============================== ADVANCED SETTINGS ==============================
env.CFG = env.CFG or {}
local CFG = env.CFG
local function SetDefault(key, value)
	if CFG[key] == nil then CFG[key] = value end
end

SetDefault("Enabled", true)
SetDefault("FPSCap", 30)               -- 0 leaves the frame rate alone
SetDefault("AntiAFK", true)
SetDefault("FarmSlice", 25)            -- seconds before the scheduler re-evaluates priorities
SetDefault("BossMinBees", 35)
SetDefault("BossDeaths", 3)            -- skip a boss after this many deaths until new gear is worn
SetDefault("ViciousMaxSeconds", 240)   -- leave a rogue Vicious Bee the hive cannot kill in this time
SetDefault("ViciousLevelMargin", 3)    -- skip rogue Vicious Bees this far above the hive's average level
SetDefault("MaxSlotSwapperTicketPrice", 25)
SetDefault("SlotSwapperReserve", 0)    -- Tickets never spent on Slot Swappers
SetDefault("AutoUseRuneShards", true)
SetDefault("RuneShardField", "Sunflower Field") -- or "Bamboo Field", "Rose Field"
SetDefault("AutoBambooShoots", true)
SetDefault("AutoSunflowerBeams", true)
SetDefault("AutoRosebudBrambles", true)
SetDefault("AutoCatchLobs", true)
SetDefault("AutoOpenGiftBoxes", true)
SetDefault("ProtectedSlots", {})       -- slot indexes, (y-1)*5+x, e.g. { 3, 17 }
SetDefault("MinHoneyReserve", 500000000)
SetDefault("CraftRJBelowReserve", true) -- false makes Blender ingredients respect the honey reserve too
SetDefault("AutoBuyRJ", true)
SetDefault("HiveBuilderBees", 35)
SetDefault("HiveRJTarget", 1500)       -- Royal Jelly held before the Hive Builder starts rolling
SetDefault("RJBuyBatchSize", 100)
SetDefault("MaxRJPerSlotAttempt", 200)
SetDefault("MaxRJPerRun", 2000)
SetDefault("RollDelay", 0.35)
SetDefault("ConvertTimeout", 240)
SetDefault("BalloonWait", 5)
SetDefault("BalloonBlessingMinutes", 30) -- go home and convert the hive balloon once its blessing has less time left
SetDefault("MaintainBlessing", true)   -- at 100x Puffshroom Blessing with time left, only Epic or better puffshrooms are farmed
SetDefault("PlanterHours", 2)           -- planters are collected this long after planting, grown or not
SetDefault("GiftedTypesTarget", 40)    -- distinct gifted bee types to discover, as the Supreme Star Amulet asks
SetDefault("GiftedBasicBees", 42)
SetDefault("GiftedBasicBudget", 3000000000) -- honey needed to start, and spent on Basic Eggs

-- Fixed on purpose: speed 6 = 60 studs/s. Walking uses the game's own speed and is never modified.
local TWEEN_SPEED = 6
local MAX_VELOCITY = TWEEN_SPEED * 10

local BLUEPRINT_JSON = [==[[{"Type":"Codes","Data":["38217","BeesBuzz123","BopMaster","Connoisseur","Nectar","Roof","Wax"]},
{"Type":"Field","Data":["Dandelion Field","Bamboo Field","Pineapple Patch","Pine Tree Forest"]},
{"Type":"Event Bee","Data":["Tabby","Photon","Cobalt","Vicious","Festive","Gummy","Puppy"]},
{"Type":"Purchase","Data":["Backpack","Magnet","Canister","Belt Pocket","Basic Boots","Compressor","Super-Scooper","Helmet","Port-O-Hive","Electro-Magnet","Honey Dipper","Bubble Wand","Propeller Hat","Looker Guard","Hiking Boots","Belt Bag","Basic Sprinkler","Beekeeper's Mask","Beekeeper's Boots","Mondo Belt Bag","Blue Port-O-Hive","Silver Soakers","Elite Blue Guard","Elite Red Guard","Glider","Porcelain Dipper","Porcelain Port-O-Hive","PlasticPlanter","CandyPlanter","Red ClayPlanter","Blue ClayPlanter","Bubble Mask","Golden Gushers","PesticidePlanter","Petal Belt","Diamond Drenchers","Coconut Clogs","Diamond Mask","Coconut Canister","The Supreme Saturator"],"Craft":true},
{"Type":"Bees","Data":45}]]==]

--============================== SERVICES / REFS ==============================
local function Service(name)
	local s = game:GetService(name)
	return cloneref and cloneref(s) or s
end
local Players, RunService, HttpService = Service("Players"), Service("RunService"), Service("HttpService")
local TweenService, ReplicatedStorage = Service("TweenService"), Service("ReplicatedStorage")
local GuiService = Service("GuiService")
local LP = Players.LocalPlayer
local V3 = Vector3.new

local function Path(root, ...)
	local node = root
	for _, name in { ... } do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local PlayerGui = LP:WaitForChild("PlayerGui", 60)
local ScreenGui = PlayerGui:WaitForChild("ScreenGui", 60)
local EventsFolder = ReplicatedStorage:WaitForChild("Events", 60)
assert(ScreenGui and EventsFolder, "HakkaBSS: this is not a loaded Bee Swarm Simulator client")

local GameRefs = {
	Workspace = {
		Honeycombs = workspace:WaitForChild("Honeycombs", 30),
		FlowerZones = workspace:WaitForChild("FlowerZones", 30),
		Collectibles = workspace:WaitForChild("Collectibles", 30),
		Monsters = workspace:WaitForChild("Monsters", 30),
		Spawners = workspace:WaitForChild("MonsterSpawners", 30),
		Toys = workspace:WaitForChild("Toys", 30),
		Shops = workspace:WaitForChild("Shops", 30),
		NPCs = workspace:WaitForChild("NPCs", 30),
		Cave = workspace:FindFirstChild("Cave"),
	},
	Gui = {
		ActivateButton = ScreenGui:WaitForChild("ActivateButton", 30),
		NPC = ScreenGui:FindFirstChild("NPC"),
		QuestionBox = ScreenGui:FindFirstChild("QuestionBox"),
		QuantityBox = ScreenGui:FindFirstChild("QuantityBox"),
		WindShrine = ScreenGui:FindFirstChild("WindShrineGui"),
		Loading = Path(PlayerGui, "LoadingScreenGui", "LoadingMessage"),
		NPCController = Path(PlayerGui, "Camera", "Controllers", "NPC"),
	},
	Remotes = {},
	Modules = {},
}
for _, name in {
	"PromoCodeEvent", "ItemPackageEvent", "ConstructHiveCellFromEgg", "PlayerActivesCommand", "PlayerSettingsEvent",
	"PlanterModelCollect", "BlenderCommand", "NectarCondenser", "BadgeEvent", "ClaimHive", "PlayerHiveCommand", "ToyEvent",
	"WindShrineDonation", "WindShrineTrigger", "GetBondToLevel", "StickerStackActivate", "StickerDiscard", "StickerClaimFromInbox", "SwapHiveSlots",
} do
	GameRefs.Remotes[name] = EventsFolder:FindFirstChild(name)
end

--============================== RUNTIME ==============================
local App = { alive = true, hold = {}, status = { now = "Starting", field = "-", goal = "Starting", goalPct = 0, since = os.clock() }, log = {} }
env.HakkaBSS = App

local Janitor = {}
Janitor.__index = Janitor
function Janitor.new() return setmetatable({ items = {} }, Janitor) end
function Janitor:Add(item) table.insert(self.items, item) return item end
function Janitor:Clean()
	local items = self.items
	self.items = {}
	for i = #items, 1, -1 do
		local item = items[i]
		pcall(function()
			if type(item) == "function" then item()
			elseif typeof(item) == "RBXScriptConnection" then item:Disconnect()
			elseif typeof(item) == "Instance" then item:Destroy()
			elseif type(item) == "thread" then task.cancel(item) end
		end)
	end
end
local Root = Janitor.new()
function App.Stop()
	if not App.alive then return end
	App.alive = false
	Root:Clean()
	if env.HakkaBSS == App then env.HakkaBSS = nil end
end

-- One timed list feeds the watchdog console. A status that only counts up replaces the line before it.
local function Record(line, live)
	local log, last = App.log, App.log[#App.log]
	local text = os.date("%X ") .. line
	if live and last and last:sub(10):gsub("%d+", "") == line:gsub("%d+", "") then log[#log] = text return end
	-- "Buying X" shows again after the trip there, so the trip is dropped from the list.
	if live and #log > 1 and last:sub(10, 19) == "Travelling" and log[#log - 1]:sub(10) == line then log[#log] = nil return end
	table.insert(log, text)
	if #log > 100 then table.remove(log, 1) end
end
local function Log(...)
	local parts = {}
	for _, v in { ... } do table.insert(parts, tostring(v)) end
	Record(table.concat(parts, " "))
end

local function Now(text)
	if App.status.now == text then return end
	App.status.now, App.status.since = text, os.clock()
	Record(text, true)
end
-- What honey, tickets and jellies went to, and the bosses that keep winning. Kept between sessions with the account's report.
local STATS = "reportstats"
App.saved = { spent = { Honey = {}, Ticket = {}, RoyalJelly = {} }, losses = {} }
pcall(function()
	local old = HttpService:JSONDecode(readfile(("%s/%s.json"):format(STATS, LP.Name)))
	for key in App.saved.spent do if type(old.spent[key]) == "table" then App.saved.spent[key] = old.spent[key] end end
	if type(old.losses) == "table" then App.saved.losses = old.losses end
end)
local function Spend(key, amount, on)
	local book = App.saved.spent[key]
	if book and amount and amount > 0 then book[on] = (book[on] or 0) + amount end
end
local function Check() if not App.alive then error("stopped", 0) end end
-- Wait() is one frame. Every feature below starts with it, so phones load the script in small steps.
local function Wait(seconds)
	local stop = os.clock() + (seconds or 0)
	repeat task.wait() Check() until os.clock() >= stop
end
-- For long loops: gives the game a frame after every 5 ms of work, however fast the device is.
local stepAt = os.clock()
local function Breathe()
	if os.clock() - stepAt > 0.005 then
		task.wait()
		Check()
		stepAt = os.clock()
	end
end
local function WaitUntil(seconds, predicate)
	local stop = os.clock() + seconds
	while os.clock() < stop do
		local result = predicate()
		if result then return result end
		task.wait(0.05)
		Check()
	end
	return nil
end

-- Game modules only run at identity 5. Returns ok, results...
local function Secure(fn, ...)
	if type(fn) ~= "function" then return false, "missing function" end
	local args, result = table.pack(...), nil
	task.spawn(function()
		if setthreadidentity then setthreadidentity(5) end
		result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
	end)
	local start = os.clock()
	while not result and os.clock() - start < 10 do task.wait() end
	if not result then return false, "timeout" end
	return table.unpack(result, 1, result.n)
end
local function Value(fn, ...)
	local ok, result = Secure(fn, ...)
	if ok then return result end
	return nil
end

local M = GameRefs.Modules
do
	local function Load(key, ...)
		local module = Path(ReplicatedStorage, ...)
		if not module then Log("module missing:", key) return end
		Wait()
		local ok, result = Secure(require, module)
		if ok then M[key] = result else Log("module failed:", key, result) end
	end
	Load("Stats", "ClientStatCache")
	Load("Packages", "ItemPackages")
	Load("Quests", "Quests")
	Load("Collect", "Collectors", "LocalCollect")
	Load("Planters", "LocalPlanters")
	Load("PlanterTypes", "PlanterTypes")
	Load("MonsterTools", "ClientMonsterTools")
	Load("Recipes", "BlenderRecipes")
	Load("EggTypes", "EggTypes")
	Load("BeeTypes", "BeeTypes")
	Load("BeeStats", "BeeStats")
	Load("StatReqs", "StatReqs")
	Load("StatTools", "StatTools")
	Load("Badges", "Badges")
	Load("Gates", "GateManager")
	Load("Hives", "Activatables", "Hives")
	Load("NPCs", "Activatables", "NPCs")
	Load("Toys", "Activatables", "Toys")
	Load("BuffTile", "Gui", "TileDisplay", "BuffTile")
	Load("Buffs", "Buffs")
	Load("Stickers", "Stickers")
	Load("StickerTypes", "Stickers", "StickerTypes")
	Load("StickerFile", "Stickers", "StickerFile")
	Load("StickerStack", "StickerStack")
	Load("MatchManager", "MemoryMatchManager")
	Load("MemoryMatch", "Gui", "MemoryMatch")
end
assert(M.Stats and M.Packages, "HakkaBSS: core game modules did not load")

--============================== PLAYER DATA ==============================
Wait()
local Data = { cached = nil, at = 0 }
function Data.Get()
	if not Data.cached or os.clock() - Data.at > 1 then
		local ok, result = Secure(M.Stats.Get, M.Stats)
		if ok and type(result) == "table" then Data.cached, Data.at = result, os.clock() end
	end
	return Data.cached or {}
end
function Data.Refresh()
	Secure(M.Stats.Update, M.Stats)
	Data.at = 0
	return Data.Get()
end
function Data.Set(path, value)
	if value ~= nil then Secure(M.Stats.Set, M.Stats, path, value) end
	Data.at = 0
end
function Data.Core(name)
	local v = Path(LP, "CoreStats", name)
	return v and v.Value or 0
end
function Data.Honey() return Data.Core("Honey") end
function Data.Bag()
	local capacity = Data.Core("Capacity")
	return capacity > 0 and Data.Core("Pollen") / capacity or 0
end
function Data.Item(key) return tonumber((Data.Get().Eggs or {})[key]) or 0 end

--============================== MOVEMENT ==============================
Wait()
local Move = {}
function Move.Char()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return char, hum, root end
	return nil
end
function Move.Need()
	Check()
	local char, hum, root = Move.Char()
	if not char then error("character is dead", 0) end
	return char, hum, root
end
function Move.Release()
	if Move.rig then Move.rig:Clean() Move.rig = nil end
end
Root:Add(Move.Release)

function Move.Flat(a, b) return (V3(a.X, 0, a.Z) - V3(b.X, 0, b.Z)).Magnitude end

function Move.Tween(goal)
	local char, hum, root = Move.Need()
	Move.Release()
	local attachment = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
	if not attachment then error("character has no root attachment", 0) end
	local rig = Janitor.new()
	Move.rig = rig

	-- Every part, not only the solid ones: the Physics state turns R15 limbs solid after the tween starts.
	local wasSolid = {}
	local function Ghost(part)
		if part:IsA("BasePart") then
			wasSolid[part] = part.CanCollide
			part.CanCollide = false
		end
	end
	for _, d in char:GetDescendants() do Ghost(d) end
	rig:Add(function()
		for part, solid in wasSolid do if part.Parent then part.CanCollide = solid end end
	end)
	rig:Add(char.DescendantAdded:Connect(Ghost))
	rig:Add(RunService.Stepped:Connect(function()
		for part in wasSolid do part.CanCollide = false end
	end))

	local position = rig:Add(Instance.new("AlignPosition"))
	position.Mode = Enum.PositionAlignmentMode.OneAttachment
	position.Attachment0 = attachment
	position.Responsiveness = 20
	position.MaxForce = math.huge
	position.MaxVelocity = MAX_VELOCITY
	position.Position = goal
	position.Parent = root
	local orientation = rig:Add(Instance.new("AlignOrientation"))
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attachment
	orientation.RigidityEnabled = true
	orientation.CFrame = root.CFrame.Rotation
	orientation.Parent = root
	hum:ChangeState(Enum.HumanoidStateType.Physics)

	local deadline = os.clock() + (root.Position - goal).Magnitude / MAX_VELOCITY + 4
	while App.alive and hum.Health > 0 and root.Parent and (root.Position - goal).Magnitude > 4 and os.clock() < deadline do
		RunService.Heartbeat:Wait()
	end
	Move.Release()
	if hum.Parent then hum:ChangeState(Enum.HumanoidStateType.Freefall) end
	Move.Need()
	return (root.Position - goal).Magnitude <= 8
end

-- A straight line through the cave model snags on its triggers, so go over the top first.
function Move.AvoidCave(goal)
	local cave = GameRefs.Workspace.Cave
	local _, _, root = Move.Need()
	if not cave then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cave }
	if not workspace:Raycast(root.Position, goal - root.Position, params) then return end
	local high = (Data.bees or 0) >= 25
	local zone = GameRefs.Workspace.FlowerZones:FindFirstChild(high and "Mountain Top Field" or "Spider Field")
	if zone then Move.Tween(zone.Position + V3(0, high and 20 or 60, 0)) end
end

function Move.GoTo(pos, radius)
	radius = radius or 10
	local _, body, at = Move.Need()
	if at.Position.Y > 20000 and pos.Y < 5000 then -- the Gummy Bear's lair has no way out except respawning
		body.Health = 0
		error("left the Gummy Bear's lair", 0)
	end
	for _ = 1, 3 do
		Move.AvoidCave(pos)
		Move.Tween(pos + V3(0, 5, 0))
		local _, hum, root = Move.Need()
		WaitUntil(2, function() return hum.FloorMaterial ~= Enum.Material.Air end)
		if Move.Flat(root.Position, pos) <= radius and math.abs(root.Position.Y - pos.Y) < 25 then return true end
	end
	error(("could not reach %d, %d, %d"):format(pos.X, pos.Y, pos.Z), 0)
end

function Move.Walk(pos, timeout, reach)
	local _, hum, root = Move.Need()
	local stop, lastPos, lastMove = os.clock() + (timeout or 3), root.Position, os.clock()
	hum:MoveTo(pos)
	while os.clock() < stop do
		if Move.Flat(root.Position, pos) <= (reach or 4) then return true end
		RunService.Heartbeat:Wait()
		Move.Need()
		if (root.Position - lastPos).Magnitude > 1.5 then
			lastPos, lastMove = root.Position, os.clock()
		elseif os.clock() - lastMove > 1 then
			hum.Jump = true
			hum:MoveTo(pos)
			lastMove = os.clock()
		end
	end
	return false
end

--============================== PLACES + REMOTE GATE ==============================
Wait()
-- Every remote names the place it belongs to. Net.At tweens there and re-checks the distance
-- immediately before firing, so nothing is ever sent from across the map.
local LOCATIONS = {
	["Petal Shop"] = V3(-500, 50, 450), EggDispenser = V3(-140, 2, 240), BasicShop = V3(77, 5, 293),
	ProShop = V3(165, 69, -155), BlueHQ = V3(282, 5, 83), RedHQ = V3(-325, 21, 197),
	Mountaintop = V3(-19, 177, -160), CoconutShop = V3(-140, 72, 500), DiamondMaskShop = V3(-337, 132, -390),
	DapperPlanterShop = V3(540, 139, -325), BadgeBearersGuild = V3(-390, 69, -25), MasterRoomShop = V3(-487, 70, 1),
}
local Place = {}
Place.Anywhere = { anywhere = true, name = "no location" } -- codes and badge menu have no spot in the world
function Place.At(name, pos, radius) return { name = name, pos = pos, radius = radius or 10 } end
function Place.Hive()
	local spawn = LP:FindFirstChild("SpawnPos")
	if not LP:FindFirstChild("Honeycomb") or not spawn then error("no hive claimed", 0) end
	return Place.At("Hive", spawn.Value.Position, 8)
end
function Place.Convert()
	return Place.At("Hive", Place.Hive().pos + V3(0, 0, 8), 6)
end
function Place.Shop(name)
	local pos = LOCATIONS[name]
	if not pos then
		local shop = GameRefs.Workspace.Shops:FindFirstChild(name)
		local floor = shop and shop:FindFirstChild("Floor")
		local part = floor and floor:IsA("ObjectValue") and floor.Value
		if part and part:IsA("BasePart") then
			pos = part.Position + V3(0, part.Size.Y / 2, 0)
		else
			local item = shop and shop:FindFirstChild("Items") and shop.Items:FindFirstChildWhichIsA("BasePart", true)
			if not item then error("shop has no known position: " .. name, 0) end
			pos = item.Position
		end
	end
	return Place.At(name, pos, 10)
end
function Place.Toy(name)
	local platform = Path(GameRefs.Workspace.Toys, name, "Platform")
	if not platform then error("toy missing: " .. name, 0) end
	return Place.At(name, platform.Position, 8)
end
function Place.Field(name)
	local zone = GameRefs.Workspace.FlowerZones:FindFirstChild(name)
	if not zone then error("field missing: " .. name, 0) end
	return Place.At(name, zone.Position, 12)
end

local Net = { last = 0 }
function Net.Near(place)
	if place.anywhere then return true end
	local _, _, root = Move.Char()
	return root ~= nil and Move.Flat(root.Position, place.pos) <= place.radius and math.abs(root.Position.Y - place.pos.Y) < 25
end
function Net.Go(place)
	if Net.Near(place) then return end
	local before = App.status.now
	Now("Travelling to " .. place.name)
	Move.GoTo(place.pos, place.radius)
	Now(before)
	Wait(0.4)
end
function Net.At(place, name, ...)
	local remote = GameRefs.Remotes[name]
	if not remote then error("remote missing: " .. name, 0) end
	Net.Go(place)
	local gap = 0.2 - (os.clock() - Net.last)
	if gap > 0 then Wait(gap) end
	if not Net.Near(place) then Net.Go(place) end -- a knock or a slide on landing gets one more try
	if not Net.Near(place) then error("moved away from " .. place.name .. " before " .. name, 0) end
	Net.last = os.clock()
	if remote:IsA("RemoteFunction") then
		local args, result = table.pack(...), nil
		task.spawn(function() result = table.pack(pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n))) end)
		WaitUntil(10, function() return result end)
		if not result then error(name .. " timed out", 0) end
		if not result[1] then error(name .. ": " .. tostring(result[2]), 0) end
		return table.unpack(result, 2, result.n)
	end
	remote:FireServer(...)
	return true
end

--============================== GUI HELPERS ==============================
Wait()
local Gui = {}
local Press = function(button)
	pcall(firesignal, button.MouseButton1Click)
	pcall(firesignal, button.Activated)
end
function Gui.Prompt()
	local button = GameRefs.Gui.ActivateButton
	local box = button and button:FindFirstChild("TextBox")
	if not box or button.Position.Y.Offset < 0 then return "" end
	return box.Text
end
function Gui.SkipDialog(first)
	local dialog = GameRefs.Gui.NPC
	local stop = os.clock() + 25
	while dialog and dialog.Visible and os.clock() < stop do
		Check()
		local options = dialog:FindFirstChild("OptionFrame")
		if options and options.Visible then
			local pick
			for _, name in first and { "Option1", "Option2", "Option3" } or { "Option3", "Option2", "Option1" } do
				local option = options:FindFirstChild(name)
				if option and option.Visible then pick = option break end
			end
			if pick then Press(pick) end
			task.wait(0.2)
		else
			local step = GameRefs.Gui.NPCController and GameRefs.Gui.NPCController:FindFirstChild("IncrementDialogue")
			if step then Secure(step.Invoke, step) end
			task.wait(0.05)
		end
	end
end
function Gui.Confirm()
	local box = GameRefs.Gui.QuestionBox
	local yes = box and box.Visible and box:FindFirstChild("YesButton", true)
	if yes then Press(yes) end
end
function Gui.ClosePopups()
	local g = GameRefs.Gui
	if g.NPC and g.NPC.Visible then Gui.SkipDialog() end
	for _, pair in { { g.WindShrine, "CancelButton" }, { g.QuestionBox, "NoButton" }, { g.QuantityBox, "CancelButton" } } do
		local gui, name = pair[1], pair[2]
		if gui and gui:IsA("GuiObject") and gui.Visible then
			local button = gui:FindFirstChild(name, true)
			if button then Press(button) end
		end
	end
end

--============================== BLUEPRINT + PURE LOGIC ==============================
Wait()
local Blueprint = { Codes = {}, Fields = {}, EventBees = {}, Queue = {}, Bees = 45 }
for _, step in HttpService:JSONDecode(BLUEPRINT_JSON) do
	if step.Type == "Codes" then Blueprint.Codes = step.Data
	elseif step.Type == "Field" then Blueprint.Fields = step.Data
	elseif step.Type == "Event Bee" then Blueprint.EventBees = step.Data
	elseif step.Type == "Purchase" then Blueprint.Queue = step.Data
	elseif step.Type == "Bees" then Blueprint.Bees = step.Data end
end

local FINAL_ITEMS = { "Petal Belt", "Coconut Clogs", "Diamond Mask", "Coconut Canister", "The Supreme Saturator" }
local PHASE_FLOOR = { 0, 15, 25, 35, 40 }       -- bees owned when each phase starts
local PHASE_LAST_ITEM = { 17, 25, 34, 39, 40 }  -- last queue index that belongs to each phase
local EVENT_FROM_PHASE = { Tabby = 2, Photon = 2, Cobalt = 2, Festive = 3, Gummy = 3, Puppy = 3 } -- Vicious is claimed as soon as the Stingers are there

-- Slot marks items that replace each other, so an owned upgrade skips its older versions.
local ITEMS = {}
for category, slots in {
	Accessory = {
		Bag = { "Backpack", "Canister", "Compressor", "Port-O-Hive", "Blue Port-O-Hive", "Porcelain Port-O-Hive", "Coconut Canister" },
		Belt = { "Belt Pocket", "Belt Bag", "Mondo Belt Bag", "Petal Belt" },
		Boots = { "Basic Boots", "Hiking Boots", "Beekeeper's Boots", "Coconut Clogs" },
		Hat = { "Helmet", "Propeller Hat", "Beekeeper's Mask", "Bubble Mask", "Diamond Mask" },
		Guard1 = { "Looker Guard" }, Guard2 = { "Elite Blue Guard" }, Guard3 = { "Elite Red Guard" },
	},
	Collector = { Tool = { "Magnet", "Super-Scooper", "Electro-Magnet", "Honey Dipper", "Bubble Wand", "Porcelain Dipper" } },
	Sprinkler = { Sprinkler = { "Basic Sprinkler", "Silver Soakers", "Golden Gushers", "Diamond Drenchers", "The Supreme Saturator" } },
	Parachute = { Glider = { "Glider" } },
	Eggs = { P1 = { "PlasticPlanter" }, P2 = { "CandyPlanter" }, P3 = { "Red ClayPlanter" }, P4 = { "Blue ClayPlanter" }, P5 = { "PesticidePlanter" } },
} do
	for slot, names in slots do
		for rank, name in names do ITEMS[name] = { category = category, slot = slot, rank = rank } end
	end
end
for _, name in Blueprint.Queue do assert(ITEMS[name], "HakkaBSS: no category known for " .. name) end

local BEFORE_BUBBLE_MASK = { "PlasticPlanter", "CandyPlanter", "Red ClayPlanter", "Blue ClayPlanter" }
local HIVE_TARGET = { Hasty = 2, Ninja = 2, Music = 4, Baby = 4, Bubble = 7, Frosty = 7, Carpenter = 4, Shocked = 2, Diamond = 5 }
local HIVE_CORE = { "Music", "Baby", "Carpenter", "Shocked", "Ninja", "Hasty" }
local HIVE_FILLER = { "Bubble", "Frosty", "Diamond" }
-- The build in order of importance. A hive takes as many from the front as it has room for: supports first, then filler.
local HIVE_ORDER = {}
do
	local function Add(name, count) for _ = 1, count do table.insert(HIVE_ORDER, name) end end
	Add("Music", 4)
	Add("Baby", 4)
	for _ = 1, 2 do for _, name in { "Carpenter", "Shocked", "Ninja", "Hasty" } do Add(name, 1) end end
	for i = 1, 7 do
		Add("Bubble", 1)
		Add("Frosty", 1)
		if i <= HIVE_TARGET.Diamond then Add("Diamond", 1) end
	end
	Add("Carpenter", 2)
end
local TREAT_ORDER = { { "Tabby" }, { "Vicious" }, { "Cobalt", "Gummy" }, { "Photon" }, { "Festive" }, { "Puppy" } } -- bees in one group: whichever is owned first
local CORE_BEES = 40 -- hive slots past this wait until the gear is done and the event bees are gifted

-- last: the quest after which a giver is finished. "Quest Of Legends" is the Black Bear quest that rewards the Diamond Egg.
local GIVERS = {
	{ npc = "Mother Bear", bees = 0, last = "The Family Final", event = "MotherBearXmas26" },
	{ npc = "Black Bear", bees = 0, last = "Quest Of Legends", event = "BlackBearXmas26" },
	{ npc = "Science Bear", bees = 10, last = "Limits of Language", buff = "Science Enhancement", stacks = 21 },
	{ npc = "Polar Bear", bees = 15, repeatable = true },
	{ npc = "Spirit Bear", bees = 35, last = "Tickle The Wind" },
}

local FIELD_BEES = {
	["Dandelion Field"] = 0, ["Sunflower Field"] = 0, ["Mushroom Field"] = 0, ["Blue Flower Field"] = 0, ["Clover Field"] = 0,
	["Strawberry Field"] = 5, ["Spider Field"] = 5, ["Bamboo Field"] = 5, ["Pineapple Patch"] = 10, ["Stump Field"] = 10,
	["Cactus Field"] = 15, ["Pumpkin Patch"] = 15, ["Pine Tree Forest"] = 15, ["Rose Field"] = 15, ["Mountain Top Field"] = 25,
	["Pepper Patch"] = 35, ["Coconut Field"] = 35,
}
local TICKET_USES = { "Blender", "Ticket Tent" }
local STICKERS = { "Collect", "Stack", "Discard" }
local INSTANT = { "Micro-Converter", "Honey Wreath" }
-- Sprouts, puffshrooms and meteors run out, so field events go before the hive jobs, which can wait.
local PRIORITIES = { "Codes", "Quest turn-in", "Bosses", "Anomalies", "Planters", "Gifted Basic Bee", "Stickers", "Quest givers", "Economy",
	"Field events", "Blue HQ", "Hive Builder", "Gifted types", "Hive Combo", "Gift boxes", "Quests" }
local Config -- the checked getgenv().cfg

local Logic = {}

-- An option counts in any section. A missing or unusable one gets its default, and every problem is returned as text.
function Logic.ReadConfig(cfg)
	local npcs, fields = {}, {}
	for _, giver in GIVERS do table.insert(npcs, giver.npc) end
	for name in FIELD_BEES do table.insert(fields, name) end
	local rules = {
		["Hive Slot"] = { default = 45, max = 50 }, ["Hive Level"] = { default = 15, max = 25 },
		["Build Hive"] = { default = true }, ["Blue HQ"] = { default = true }, ["Auto SSA"] = { default = true },
		["Field"] = { default = { "Dandelion Field", "Bamboo Field", "Pineapple Patch", "Pine Tree Forest" }, names = fields },
		["Webhook"] = { default = "" }, ["Webhook Minutes"] = { default = 10, max = 1440 },
		["Instant Convert"] = { default = INSTANT, names = INSTANT }, ["Stickers"] = { default = STICKERS, names = STICKERS }, ["Quests"] = { default = npcs, names = npcs }, ["Use Tickets"] = { default = TICKET_USES, names = TICKET_USES },
		["CPU Saver"] = { default = true },
		["Hive Combo"] = { default = {}, text = true }, ["Auto Slot Swap"] = { default = true },
	}
	local given, out, problems = {}, {}, {}
	for section, options in type(cfg) == "table" and cfg or {} do
		if rules[section] or type(options) ~= "table" then given[section] = options
		else for key, value in options do given[key] = value end end
	end
	for key in given do if not rules[key] then table.insert(problems, ("unknown option %q"):format(tostring(key))) end end
	for key, rule in rules do
		local value = given[key]
		out[key] = rule.default
		if value == nil then continue end
		if rule.text then
			local list = {}
			for _, name in type(value) == "table" and value or { value } do table.insert(list, tostring(name)) end
			out[key] = list
		elseif rule.names then
			local list = {}
			for _, wanted in type(value) == "table" and value or { value } do
				local text, match, count = tostring(wanted):lower(), nil, 0
				for _, name in rule.names do if name:lower():find(text, 1, true) == 1 then match, count = name, count + 1 end end
				if count ~= 1 then table.insert(problems, ("%s: %q is not known"):format(key, tostring(wanted)))
				elseif not table.find(list, match) then table.insert(list, match) end
			end
			if #list > 0 or key ~= "Field" then out[key] = list else table.insert(problems, "Field: nothing usable, using the default") end
		elseif rule.max then
			local number = tonumber(value)
			if number and number >= 1 and number <= rule.max then out[key] = math.floor(number)
			else table.insert(problems, ("%s: must be 1 to %d, using %d"):format(key, rule.max, rule.default)) end
		elseif type(value) == type(rule.default) and (value == true or value == false or value == "" or value:find("^https://")) then out[key] = value
		elseif key == "Webhook" then table.insert(problems, "Webhook: must be a link that starts with https://")
		else table.insert(problems, key .. ": must be true or false, using true") end
	end
	return out, problems
end

function Logic.Phase(bees)
	if bees >= Blueprint.Bees then return #PHASE_FLOOR end -- a smaller hive still gets the late-game gear
	local phase = 1
	for i, floor in PHASE_FLOOR do if bees >= floor then phase = i end end
	return phase
end

-- The second field starts at 15 bees and the last of a longer list at 25. A field the hive cannot enter yet is passed over.
function Logic.PhaseField(bees)
	local fields = Blueprint.Fields
	for i = #fields, 1, -1 do
		local from = i == 1 and 0 or 15 + (i - 2) * 10 / math.max(#fields - 2, 1)
		if bees >= math.max(from, FIELD_BEES[fields[i]]) then return fields[i] end
	end
	return "Dandelion Field"
end

-- Diamond Eggs and the 1st Spirit Petal each have exactly one legal use before their item is owned.
function Logic.SpendAllowed(key, purpose, ownsMask, ownsPetalBelt)
	if key == "Diamond" or key == "GiftedDiamond" then return ownsMask or (purpose == "Diamond Mask" and key == "Diamond") end
	if key == "SpiritPetal" then return ownsPetalBelt or purpose == "Petal Belt" end
	return true
end

function Logic.Superseded(name, owned)
	local item = ITEMS[name]
	for other, info in ITEMS do
		if info.slot == item.slot and info.category == item.category and info.rank > item.rank and owned(other) then return true end
	end
	return false
end

-- Alternates gear and hive slots. The chosen side is saved for, never skipped, unless gear costs over 4 slots.
function Logic.Decide(itemHoney, slotHoney, honey, turn)
	local pick
	if itemHoney and slotHoney then
		pick = itemHoney > slotHoney * 4 and honey < itemHoney and "slot" or turn
	else
		pick = itemHoney and "item" or slotHoney and "slot" or nil
	end
	if not pick then return nil, false end
	return pick, honey >= (pick == "item" and itemHoney or slotHoney)
end

local function LowestFirst(a, b) return a.level < b.level or (a.level == b.level and a.index < b.index) end
local function Locked(cell, userSlots)
	return cell.rarity == "Event" or cell.rarity == "Mythic" or table.find(userSlots, cell.index) ~= nil
end

-- How many of each build bee fit, after the event bees, the gifted Basic Bee and every locked bee outside the build.
function Logic.HiveTargets(cells, userSlots)
	local room, kept = #cells - #Blueprint.EventBees - 1, {}
	for _, cell in cells do
		if HIVE_TARGET[cell.name] and (cell.gifted or Locked(cell, userSlots)) then kept[cell.name] = (kept[cell.name] or 0) + 1 end
		local counted = HIVE_TARGET[cell.name] or table.find(Blueprint.EventBees, cell.name) or (cell.name == "Basic" and cell.gifted)
		if not counted and Locked(cell, userSlots) then room -= 1 end
	end
	-- Kept bees above their target take a place too, so the list is cut until both fit.
	for take = math.clamp(room, 0, #HIVE_ORDER), 1, -1 do
		local targets, over = {}, 0
		for i = 1, take do targets[HIVE_ORDER[i]] = (targets[HIVE_ORDER[i]] or 0) + 1 end
		for name, count in kept do over += math.max(count - (targets[name] or 0), 0) end
		if take + over <= room then return targets end
	end
	return {}
end
-- cells: { {index, name, level, rarity, gifted, blue} }. Returns missing counts, ordered victims, total missing.
-- Gifted bees of the build and the gifted Basic Bee are never victims; other gifted bees go last.
function Logic.HivePlan(cells, userSlots)
	local targets, ordered, count, missing, total = Logic.HiveTargets(cells, userSlots), table.clone(cells), {}, {}, 0
	local function Rank(cell) return Locked(cell, userSlots) and 2 or cell.gifted and 1 or 0 end
	table.sort(ordered, function(a, b)
		if Rank(a) ~= Rank(b) then return Rank(a) > Rank(b) end
		if a.level ~= b.level then return a.level > b.level end
		return a.index < b.index
	end)
	local victims = {}
	for _, cell in ordered do
		local kept = Locked(cell, userSlots) or (cell.gifted and (HIVE_TARGET[cell.name] or cell.name == "Basic"))
		if (count[cell.name] or 0) < (targets[cell.name] or 0) then count[cell.name] = (count[cell.name] or 0) + 1
		elseif not kept then table.insert(victims, cell) end
	end
	for name, quota in targets do
		local short = quota - (count[name] or 0)
		if short > 0 then missing[name] = short total += short end
	end
	table.sort(victims, function(a, b)
		if (a.gifted == true) ~= (b.gifted == true) then return not a.gifted end
		if (HIVE_TARGET[a.name] == nil) ~= (HIVE_TARGET[b.name] == nil) then return HIVE_TARGET[a.name] == nil end
		return LowestFirst(a, b)
	end)
	return missing, victims, total
end
-- The one slot used to discover gifted types: a bee outside the build, else the weakest spare Bubble, Frosty or Diamond,
-- else a spare support. The last copy of a type is never used.
function Logic.DiscoverySlot(cells, userSlots)
	local _, victims = Logic.HivePlan(cells, userSlots)
	if victims[1] then return victims[1] end
	local count, pick = {}, nil
	for _, cell in cells do count[cell.name] = (count[cell.name] or 0) + 1 end
	for _, names in { HIVE_FILLER, HIVE_CORE } do
		for _, cell in cells do
			if table.find(names, cell.name) and count[cell.name] > 1 and not cell.gifted and not Locked(cell, userSlots)
				and (not pick or LowestFirst(cell, pick)) then pick = cell end
		end
		if pick then return pick end
	end
	return nil
end
-- True when the bee now in the discovery slot has earned its place: mythic, event, or a gifted build bee the hive can use.
function Logic.DiscoveryKeep(cell, cells, userSlots)
	if Locked(cell, userSlots) then return true end
	if not cell.gifted then return false end
	if cell.name == "Basic" then return true end
	if not HIVE_TARGET[cell.name] then return false end
	local anotherGifted, plainCopy = false, false
	for _, other in cells do
		if other.name == cell.name and other.index ~= cell.index then
			if other.gifted then anotherGifted = true else plainCopy = true end
		end
	end
	-- A second gifted filler bee is rolled over, or the hive would run out of slots to discover with.
	return not anotherGifted or (plainCopy and table.find(HIVE_CORE, cell.name) ~= nil)
end
-- found: { [type] = true }, byRarity: { [rarity] = { type, ... } }. What is left to do for the gifted types, and how many are found.
function Logic.DiscoveryState(found, byRarity, target, starEggs)
	local count = 0
	for _ in found do count += 1 end
	if count >= target then return "done", count end
	local function Missing(rarity)
		for _, name in byRarity[rarity] or {} do if not found[name] then return true end end
		return false
	end
	if Missing("Rare") or Missing("Epic") or Missing("Legendary") then return "types", count end
	if Missing("Common") then return "basic", count end -- the gifted Basic Bee has its own job
	if starEggs > 0 then return "star", count end
	return Missing("Mythic") and "mythic" or "done", count
end
-- Star Treats go to the event bees in a fixed order, waiting for one that is not owned yet, then to an undiscovered mythic bee.
-- While Treats are fed in bulk Puppy goes first, since a gifted Puppy adds bond from Treats.
function Logic.TreatTarget(cells, found, bulk)
	local plain, gifted = {}, {}
	for _, cell in cells do (cell.gifted and gifted or plain)[cell.name] = cell end
	if bulk and plain.Puppy and not gifted.Puppy then return plain.Puppy end
	for _, group in TREAT_ORDER do
		local waiting = false
		for _, name in group do
			if not gifted[name] then
				if plain[name] then return plain[name] end
				waiting = true
			end
		end
		if waiting then break end
	end
	for _, cell in found and cells or {} do
		if cell.rarity == "Mythic" and not cell.gifted and not found[cell.name] then return cell end
	end
	return nil
end
-- The last stretch: level the first 40 bees, gift the event bees, then grow to the full hive.
function Logic.Stage(coreDone, cells, treats)
	local core = math.min(CORE_BEES, Blueprint.Bees)
	if not coreDone or #cells < core then return nil end
	local levelled = 0
	for _, cell in cells do if cell.level >= math.min(14, Config["Hive Level"]) then levelled += 1 end end
	if levelled < core then return "level" end
	return treats and "gift" or "push"
end

-- Returns distinct blue types owned and the cells that may be rolled to find more.
function Logic.BluePlan(cells, userSlots)
	local types, blues, hasty, victims = {}, 0, 0, {}
	local ordered = table.clone(cells)
	table.sort(ordered, function(a, b) return LowestFirst(b, a) end)
	for _, cell in ordered do
		if cell.blue and not types[cell.name] then types[cell.name] = true blues += 1 end
		if cell.name == "Hasty" then hasty += 1 end
		local kept = cell.blue or cell.gifted or cell.name == "Looker" or (cell.name == "Hasty" and hasty <= 2)
		if not kept and not Locked(cell, userSlots) then table.insert(victims, 1, cell) end
	end
	return blues, victims
end

-- Lowest level first, so the hive climbs together. Vicious goes one level ahead of the rest on levels 9 to 12 only.
function Logic.FeedPick(cells, cap)
	local pick, vicious
	for _, cell in cells do
		if cell.level < cap then
			if cell.name == "Vicious" then vicious = cell end
			if not pick or cell.level < pick.level or (cell.level == pick.level and cell.bond > pick.bond) then pick = cell end
		end
	end
	if vicious and vicious.level == pick.level and vicious.level >= 8 and vicious.level <= 11 then return vicious end
	return pick
end

function Logic.QuestAllowed(giver, def)
	if giver.event and def.Name == giver.event then return true end
	if def.NPC ~= giver.npc or def.Theme or def.Xmas or (def.Expiration or 0) > 0 then return false end
	for _, req in def.Requirements or {} do if type(req) == "table" and req.Type == "Before Deadline" then return false end end
	return (def.Repeatable == true) == (giver.repeatable == true)
end

-- Memory match: a known partner or pair first, then an unseen tile.
function Logic.PickTile(count, revealed, matched, last)
	local seen, unseen, spare = {}, nil, nil
	for i = 1, count do
		if not matched[i] and i ~= last then
			local kind = revealed[i]
			if kind == nil then unseen = unseen or i
			elseif last then
				if kind == revealed[last] then return i end
				spare = spare or i
			elseif seen[kind] then return i
			else seen[kind] = i end
		end
	end
	return unseen or spare
end

-- Stays in the current field on a tie, so quests do not bounce between fields.
function Logic.PickField(votes, current)
	local best
	for field, score in votes do if not best or score > votes[best] or (score == votes[best] and field < best) then best = field end end
	return best and votes[current] == votes[best] and current or best
end

function Logic.LevelRange(low, high) return (low == high and "%d" or "%d-%d"):format(low, high) .. "/" .. Config["Hive Level"] end

-- The slot a must-have bee goes into: an expendable one, else the weakest bee of the build. Never gifted, mythic, event or protected.
function Logic.Sacrifice(cells, userSlots)
	local _, victims = Logic.HivePlan(cells, userSlots)
	if victims[1] and not victims[1].gifted then return victims[1] end
	local pick
	for _, cell in cells do
		if not cell.gifted and not Locked(cell, userSlots) and (not pick or LowestFirst(cell, pick)) then pick = cell end
	end
	return pick
end

-- rows: { {rarity, level, distance} }. Best rarity, then level, then the closest.
local PUFF_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }
function Logic.PickPuff(rows, capped)
	local best
	for _, row in rows do
		local rank = PUFF_RANK[row.rarity] or 1
		if not capped or rank >= 3 then
			local other = best and (PUFF_RANK[best.rarity] or 1)
			if not best or rank > other or (rank == other and (row.level > best.level or (row.level == best.level and row.distance < best.distance))) then best = row end
		end
	end
	return best
end

function Logic.Backoff(fails) return math.min(2 ^ fails, 300) end

function App.SelfTest()
	assert(Logic.Phase(0) == 1 and Logic.Phase(14) == 1 and Logic.Phase(15) == 2 and Logic.Phase(34) == 3 and Logic.Phase(40) == 5)
	assert(#Blueprint.Queue == PHASE_LAST_ITEM[5] and Blueprint.Queue[17] == "Basic Sprinkler" and Blueprint.Queue[25] == "Glider"
		and Blueprint.Queue[34] == "PesticidePlanter" and Blueprint.Queue[39] == "Coconut Canister", "phase boundaries")
	assert(table.find(Blueprint.Queue, "Blue ClayPlanter") < table.find(Blueprint.Queue, "Bubble Mask"))
	assert(not Logic.SpendAllowed("Diamond", "hatch", false, false), "egg lock")
	assert(Logic.SpendAllowed("Diamond", "Diamond Mask", false, false) and Logic.SpendAllowed("Diamond", "hatch", true, false))
	assert(not Logic.SpendAllowed("SpiritPetal", "Petal Wand", false, false) and Logic.SpendAllowed("SpiritPetal", "Petal Belt", false, false))
	local owned = function(n) return n == "Port-O-Hive" end
	assert(Logic.Superseded("Backpack", owned) and not Logic.Superseded("Blue Port-O-Hive", owned) and not Logic.Superseded("Helmet", owned))
	local pick, ok = Logic.Decide(20, 5, 10, "item") assert(pick == "item" and not ok, "saves for its turn")
	pick, ok = Logic.Decide(1000, 5, 10, "item") assert(pick == "slot" and ok, "cheap slot first")
	pick, ok = Logic.Decide(nil, nil, 10, "item") assert(pick == nil and not ok)
	local function Cell(i, name, level, rarity, gifted) return { index = i, name = name, level = level, rarity = rarity, gifted = gifted } end
	local missing, victims, total
	do
		local cells = {}
		local function Fill(name, count, rarity, gifted)
			for _ = 1, count do table.insert(cells, Cell(#cells + 1, name, #cells + 1, rarity or "Epic", gifted)) end
		end
		for _, name in Blueprint.EventBees do Fill(name, 1, "Event") end
		Fill("Basic", 1, "Common", true)
		Fill("Rad", 25, "Rare")
		Fill("Rad", 1, "Rare", true)
		Fill("Hasty", 1, "Rare", true)
		missing, victims, total = Logic.HivePlan(cells, { 9 })
		assert(#cells == 35 and total == 25 and missing.Music == 4 and missing.Baby == 4 and missing.Hasty == 1 and missing.Carpenter == 2, "supports first in 35 slots")
		assert(missing.Bubble + missing.Frosty + missing.Diamond == 10, "filler only takes what is left")
		assert(#victims == 25 and victims[1].index == 10 and victims[25].gifted, "event, gifted Basic, gifted build and locked bees are safe")
		cells = {}
		for _, name in Blueprint.EventBees do Fill(name, 1, "Event") end
		Fill("Basic", 1, "Common", true)
		for name, count in { Music = 4, Baby = 4, Carpenter = 2, Shocked = 1, Ninja = 2, Hasty = 3 } do Fill(name, count, "Epic", true) end
		for name, count in { Bubble = 5, Frosty = 5, Diamond = 4 } do Fill(name, count) end
		missing, victims, total = Logic.HivePlan(cells, {})
		assert(#cells == 38 and missing.Shocked == 1 and #victims == total, "a surplus gifted support never blocks a missing one")
		cells = {}
		for name, count in HIVE_TARGET do Fill(name, count) end
		for _, name in Blueprint.EventBees do Fill(name, 1, "Event") end
		Fill("Basic", 1, "Common", true)
		missing, victims, total = Logic.HivePlan(cells, {})
		assert(#cells == 45 and total == 0 and #victims == 0, "the full build fits 45 slots")
		assert(table.find(HIVE_FILLER, Logic.DiscoverySlot(cells, {}).name), "a full build lends one filler bee")
		local slot = Logic.DiscoverySlot(cells, {})
		local function Rolled(name, rarity, gifted) slot.name, slot.rarity, slot.gifted = name, rarity, gifted return Logic.DiscoveryKeep(slot, cells, {}) end
		assert(not Rolled("Music", "Legendary", false) and Rolled("Music", "Legendary", true) and Rolled("Vector", "Mythic", false) and not Rolled("Rad", "Rare", true), "what the discovery slot keeps")
		slot.name, slot.gifted = "Bubble", true
		table.insert(cells, Cell(46, "Bubble", 1, "Rare", true))
		assert(not Logic.DiscoveryKeep(slot, cells, {}), "a second gifted filler is rolled over")
		local rarities, found = { Common = { "Basic" }, Rare = { "Rad" }, Mythic = { "Vector" } }, {}
		local function State(eggs) return (Logic.DiscoveryState(found, rarities, 4, eggs)) end
		assert(State(1) == "types") found.Rad = true
		assert(State(1) == "basic") found.Basic = true
		assert(State(1) == "star" and State(0) == "mythic") found.Vector = true
		assert(State(0) == "done")
		local bees = { Cell(1, "Tabby", 1, "Event", true), Cell(2, "Photon", 1, "Event"), Cell(3, "Vector", 1, "Mythic") }
		assert(Logic.TreatTarget(bees) == nil and Logic.TreatTarget(bees, {}).index == 3, "Photon waits for Vicious and Gummy")
		table.insert(bees, Cell(4, "Vicious", 1, "Event"))
		assert(Logic.TreatTarget(bees).index == 4)
		local owned = { Cell(1, "Tabby", 1, "Event", true), Cell(2, "Vicious", 1, "Event", true), Cell(3, "Gummy", 1, "Event"), Cell(4, "Photon", 1, "Event"), Cell(5, "Puppy", 1, "Event") }
		assert(Logic.TreatTarget(owned).name == "Gummy" and Logic.TreatTarget(owned, nil, true).name == "Puppy", "Puppy goes first during bulk feeding")
		owned[3].gifted = true
		assert(Logic.TreatTarget(owned) == nil, "Photon waits for both Cobalt and Gummy")
		table.insert(owned, Cell(6, "Cobalt", 1, "Event"))
		assert(Logic.TreatTarget(owned).name == "Cobalt")
		owned[6].gifted = true
		assert(Logic.TreatTarget(owned).name == "Photon")
		assert(Logic.Stage(true, bees, true) == nil)
		for i = 5, 40 do table.insert(bees, Cell(i, "Rad", 14, "Rare")) end
		assert(Logic.Stage(true, bees, true) == "level" and Logic.Stage(false, bees, true) == nil)
		for _, cell in bees do cell.level = 14 end
		assert(Logic.Stage(true, bees, true) == "gift" and Logic.Stage(true, bees, false) == "push")
	end
	local function Blue(i, name) local cell = Cell(i, name, i, "Rare") cell.blue = true return cell end
	local blues
	blues, victims = Logic.BluePlan({ Blue(1, "Cool"), Blue(2, "Cool"), Blue(3, "Bubble"), Cell(4, "Looker", 1, "Rare"),
		Cell(5, "Hasty", 1, "Rare"), Cell(6, "Hasty", 2, "Rare"), Cell(7, "Hasty", 3, "Rare"), Cell(8, "Rad", 5, "Rare"), Cell(9, "Rad", 2, "Rare", true) }, {})
	assert(blues == 2 and #victims == 2 and victims[1].index == 5 and victims[2].index == 8, "blue HQ keeps blues, Looker, 2 Hasty, gifted")
	local function Fed(i, name, level, bond) return { index = i, name = name, level = level, bond = bond } end
	assert(Logic.FeedPick({ Fed(1, "Baby", 9, 5), Fed(2, "Vicious", 9, 1) }, 25).name == "Vicious", "Vicious leads by one")
	assert(Logic.FeedPick({ Fed(1, "Baby", 9, 5), Fed(2, "Vicious", 10, 1) }, 25).name == "Baby", "but only by one")
	assert(Logic.FeedPick({ Fed(1, "Baby", 12, 5), Fed(2, "Vicious", 12, 1) }, 25).name == "Baby", "and not past level 12")
	assert(Logic.QuestAllowed(GIVERS[1], { NPC = "Mother Bear", Name = "x" }) and Logic.QuestAllowed(GIVERS[1], { Name = "MotherBearXmas26", Expiration = 9 }))
	assert(not Logic.QuestAllowed(GIVERS[2], { NPC = "Black Bear", Name = "x", Theme = "Xmas" }) and not Logic.QuestAllowed(GIVERS[2], { NPC = "Black Bear", Name = "x", Repeatable = true }))
	assert(Logic.PickTile(4, { "a", nil, "a" }, {}, nil) == 3 and Logic.PickTile(4, { "a", "b" }, {}, 2) == 3 and Logic.PickTile(4, { "a", "b", "a" }, {}, 1) == 3)
	assert(Logic.LevelRange(5, 6) == "5-6/15" and Logic.LevelRange(7, 7) == "7/15")
	local weak = Logic.Sacrifice({ Cell(1, "Tabby", 1, "Event"), Cell(2, "Bubble", 3, "Rare"), Cell(3, "Bubble", 2, "Rare"), Cell(4, "Basic", 1, "Common", true) }, {})
	assert(weak.index == 3, "a must-have replaces the weakest build bee, never an event or gifted one")
	assert(Logic.Sacrifice({ Cell(1, "Rad", 9, "Rare"), Cell(2, "Bubble", 1, "Rare") }, {}).index == 1, "expendable bees go first")
	local puffs = { { rarity = "Common", level = 9, distance = 1 }, { rarity = "Rare", level = 1, distance = 5 }, { rarity = "Rare", level = 2, distance = 9 } }
	assert(Logic.PickPuff(puffs).level == 2 and Logic.PickPuff(puffs, true) == nil, "best puffshroom, and none while the blessing is full")
	assert(Logic.PickField({ a = 1, b = 2, c = 2 }, "c") == "c" and Logic.PickField({ a = 1, b = 2 }, "a") == "b" and Logic.PickField({}, "a") == nil)
	local read, problems = Logic.ReadConfig({ Hive = { ["Hive Slot"] = 30, ["Auto SSA"] = false, ["Hive Level"] = "x" },
		Farm = { Field = { "pineapple", "Pine Tree", "Pine" }, Quests = "Black Bear" }, ["Use Tickets"] = {}, Webhook = "https://x", Typo = 1 })
	assert(read["Hive Slot"] == 30 and read["Auto SSA"] == false and read["Blue HQ"] == true and read["Hive Level"] == 15 and #read["Use Tickets"] == 0 and read.Webhook == "https://x")
	assert(Logic.ReadConfig({ Webhook = "x" }).Webhook == "" and Logic.ReadConfig({ Webhook = true }).Webhook == "" and Logic.ReadConfig({ ["Auto SSA"] = "x" })["Auto SSA"] == true)
	assert(table.concat(read.Field, ",") == "Pineapple Patch,Pine Tree Forest" and #read.Quests == 1 and #problems == 3, "bad options are reported")
	assert(read["CPU Saver"] == true and Logic.ReadConfig({ Performance = { ["CPU Saver"] = false } })["CPU Saver"] == false)
	local all, bees = Blueprint.Fields, Blueprint.Bees
	assert(Logic.PhaseField(14) == all[1] and Logic.PhaseField(15) == all[2] and Logic.PhaseField(20) == all[3] and Logic.PhaseField(25) == all[4])
	Blueprint.Fields, Blueprint.Bees = { "Pine Tree Forest" }, 30
	local early, late, capped = Logic.PhaseField(5), Logic.PhaseField(15), Logic.Phase(30)
	Blueprint.Fields, Blueprint.Bees = all, bees
	assert(early == "Dandelion Field" and late == "Pine Tree Forest" and capped == 5)
	return true
end

-- The tests describe the default build, so your config is applied after them.
Config = Logic.ReadConfig(nil)
App.SelfTest()
do
	local problems
	Config, problems = Logic.ReadConfig(env.cfg)
	for _, problem in problems do Log("cfg:", problem) end
	Blueprint.Bees, Blueprint.Fields = Config["Hive Slot"], Config["Field"]
	-- Without the Ticket Tent only the bees claimed with Stingers and Gumdrops are possible.
	if not table.find(Config["Use Tickets"], "Ticket Tent") then Blueprint.EventBees = { "Vicious", "Gummy" } end
	for i = #GIVERS, 1, -1 do if not table.find(Config["Quests"], GIVERS[i].npc) then table.remove(GIVERS, i) end end
end

--============================== HIVE ==============================
Wait()
local Hive = {}
local beeTypes, eggTypes
local function BeeInfo(name)
	beeTypes = beeTypes or Value(M.BeeTypes and M.BeeTypes.GetTypes) or {}
	return beeTypes[name] or {}
end
local function EggInfo(key)
	eggTypes = eggTypes or Value(M.EggTypes and M.EggTypes.GetTypes) or {}
	return eggTypes[key] or {}
end
local function Plural(key)
	local info = EggInfo(key)
	return info.PluralDisplayName or info.DisplayName or key
end
function Hive.Model()
	local ref = LP:FindFirstChild("Honeycomb")
	return ref and ref.Value
end
function Hive.CellModel(x, y) return Path(Hive.Model(), "Cells", ("C%d,%d"):format(x, y)) end
function Hive.Snapshot()
	local cells, total, low, high = {}, 0, math.huge, 0
	for xKey, column in Data.Get().Honeycomb or {} do
		local x = tonumber(tostring(xKey):match("%d+"))
		for yKey, bee in column do
			local y = tonumber(tostring(yKey):match("%d+"))
			if type(bee) == "table" and bee.Type then
				local model = Hive.CellModel(x, y)
				local level = tonumber(bee.Lvl) or 1
				total += level
				low, high = math.min(low, level), math.max(high, level)
				table.insert(cells, {
					x = x, y = y, index = (y - 1) * 5 + x, name = bee.Type, level = level, bond = tonumber(bee.Bond) or 0,
					rarity = BeeInfo(bee.Type).Rarity,
					blue = table.find(BeeInfo(bee.Type).Tags or {}, "Blue Bee") ~= nil,
					gifted = bee.Gifted == true or (type(bee.Traits) == "table" and (bee.Traits.Gifted ~= nil or table.find(bee.Traits, "Gifted") ~= nil))
						or (model ~= nil and model:FindFirstChild("GiftedCell") ~= nil),
				})
			end
		end
	end
	table.sort(cells, function(a, b) return a.index < b.index end)
	Data.bees = #cells
	Data.average = #cells > 0 and total / #cells or 0
	Data.levels = Logic.LevelRange(#cells > 0 and low or 0, high)
	Data.slots = tonumber(Data.Get().UnlockedCells) or #cells
	return cells
end
function Hive.Has(name)
	for _, cell in Hive.Snapshot() do if cell.name == name then return cell end end
	return nil
end
function Hive.EmptyCell()
	local used, first = {}, nil
	for _, cell in Hive.Snapshot() do used[cell.index] = true end
	local function Taken(x, y) return x >= 1 and x <= 5 and y >= 1 and used[(y - 1) * 5 + x] end
	for y = 1, 10 do
		for x = 1, 5 do
			local model = Hive.CellModel(x, y)
			local lock = model and model:FindFirstChild("CellLocked")
			if model and not used[(y - 1) * 5 + x] and lock and lock.Value == false then
				if next(used) == nil or Taken(x - 1, y) or Taken(x + 1, y) or Taken(x, y - 1) or Taken(x, y + 1) then
					return { x = x, y = y, index = (y - 1) * 5 + x }
				end
				first = first or { x = x, y = y, index = (y - 1) * 5 + x }
			end
		end
	end
	return first
end
-- The game's Auto-Jelly switches. With one on, a single use keeps rolling until it hits, so they are set before every jelly.
function Hive.Filter(wanted)
	if Hive.filter == wanted then return end
	for _, key in { "RollToLegendary", "RollToMythic", "RollToMutation", "RollToGifted" } do Net.At(Place.Hive(), "PlayerSettingsEvent", key, key == wanted) end
	Hive.filter = wanted
end
-- Used for eggs, Royal Jelly and treats. All three are only valid next to the player's own hive.
function Hive.Apply(cell, eggKey, amount, place, filter)
	if eggKey == "RoyalJelly" then Hive.Filter(filter or "off") end
	if not Logic.SpendAllowed(eggKey, "hatch", App.Owned("Diamond Mask"), App.Owned("Petal Belt")) then
		error("protected item: " .. eggKey, 0)
	end
	local count, ok, honeycomb, discovered, uses =
		Net.At(place or Place.Hive(), "ConstructHiveCellFromEgg", cell.x, cell.y, eggKey, amount or 1, false)
	if not ok then Data.Refresh() error("the hive refused " .. eggKey, 0) end
	Spend(eggKey, amount or 1, App.status.job or "hive")
	Data.Set({ "Eggs", eggKey }, count)
	Data.Set("Honeycomb", honeycomb)
	Data.Set("DiscoveredBees", discovered)
	Data.Set({ "Totals", "EggUses" }, uses)
	Wait(0.3)
	local column = type(honeycomb) == "table" and honeycomb["x" .. cell.x]
	return column and column["y" .. cell.y]
end
function Hive.Claim()
	Now("Claiming a hive")
	for i = 6, 1, -1 do
		local hive = GameRefs.Workspace.Honeycombs:FindFirstChild("Hive" .. i)
		local owner, id, base = Path(hive, "Owner"), Path(hive, "HiveID"), Path(hive, "patharrow", "Base")
		if owner and id and base and owner.Value == nil then
			Net.At(Place.At("free hive", base.Position, 8), "ClaimHive", id.Value)
			if WaitUntil(3, function() return LP:FindFirstChild("Honeycomb") end) then
				WaitUntil(10, function()
					local spawn = LP:FindFirstChild("SpawnPos")
					return spawn and spawn.Value.Position.Y >= 0
				end)
				Log("claimed hive", i)
				return
			end
		end
	end
	error("no free hive in this server", 0)
end

--============================== ECONOMY ==============================
Wait()
local Mats = {}
local Eco = { turn = "item", costs = {}, blocked = {}, goal = nil }
local Planters = {}
local shopOf

local SHOP_GATE = {
	ProShop = { bees = 10 }, DiamondMaskShop = { bees = 15 }, Mountaintop = { bees = 25 }, ["Petal Shop"] = { bees = 35 },
	BlueHQ = { gate = "Blue HQ Gate" }, RedHQ = { gate = "Red HQ Gate" }, DapperPlanterShop = { gate = "Dapper Shop" },
	BadgeBearersGuild = { gate = "Badge Build Gate" }, CoconutShop = { gate = "Coconut Gate" }, MasterRoomShop = { gate = "Master Room Gate" },
}
function Eco.ShopOpen(shop)
	local gate = SHOP_GATE[shop]
	if not gate then return true end
	if gate.bees and (Data.bees or 0) < gate.bees then return false end
	return not gate.gate or (Data.Get().GatesUnlocked or {})[gate.gate] == true
end
function Eco.ShopFor(name)
	if not shopOf then
		shopOf = {}
		for _, shop in GameRefs.Workspace.Shops:GetChildren() do
			local items = shop:FindFirstChild("Items")
			if items then for _, item in items:GetChildren() do shopOf[item.Name] = shopOf[item.Name] or shop.Name end end
		end
	end
	return shopOf[name]
end
function Eco.Owned(name)
	local item, d = ITEMS[name], Data.Get()
	if item.category == "Eggs" then
		return Data.Item(name) > 0 or ((d.Totals and d.Totals.Purchases and d.Totals.Purchases.Eggs or {})[name] or 0) > 0 or Planters.Placed(name)
	end
	local list = d[({ Accessory = "Accessories", Collector = "Collectors", Sprinkler = "Sprinklers", Parachute = "Parachutes" })[item.category]] or {}
	return table.find(list, name) ~= nil or list[name] == true
end
App.Owned = Eco.Owned
function Eco.Package(name) return { Type = name, Category = ITEMS[name].category, Amount = 1 } end
-- Returns honey, materials. Always read from the game, never stored in this file.
function Eco.Cost(package)
	local key = package.Category .. package.Type .. package.Amount
	local hit = Eco.costs[key]
	if hit and os.clock() - hit.at < 20 then return hit.honey, hit.mats end
	local raw = Value(M.Packages.GetCost, package, Data.Get())
	if type(raw) ~= "table" then return nil end
	local honey, mats = 0, {}
	for _, part in raw[1] and raw or { raw } do
		if part.Category == "Honey" then honey += part.Amount
		elseif part.Category == "Eggs" then mats[part.Type] = (mats[part.Type] or 0) + part.Amount
		else return nil end
	end
	Eco.costs[key] = { honey = honey, mats = mats, at = os.clock() }
	return honey, mats
end
function Eco.RequirementsMet(package)
	local reqs = Value(M.Packages.PurchaseRequirements, package, Data.Get())
	if type(reqs) ~= "table" then return true end
	for _, req in reqs[1] and reqs or { reqs } do
		if Value(M.StatReqs.Check, Data.Get(), req) == false then return false end
	end
	return true
end
-- The badge tier a package asks for and the player does not have yet.
function Eco.BadgeTier(package)
	local reqs = Value(M.Packages.PurchaseRequirements, package, Data.Get())
	for _, req in type(reqs) == "table" and (reqs[1] and reqs or { reqs }) or {} do
		if req.Type == "Earn Badges" and not req.Set and Value(M.StatReqs.Check, Data.Get(), req) == false then return req.Tier or 1 end
	end
	return nil
end
function Eco.Reserve()
	for i = 1, PHASE_LAST_ITEM[Logic.Phase(Data.bees or 0)] do
		local name = Blueprint.Queue[i]
		if not Eco.Owned(name) and not Logic.Superseded(name, Eco.Owned) then return CFG.MinHoneyReserve end
	end
	return 0
end
function Eco.Buy(package, shop)
	local honey, mats = Eco.Cost(package)
	local before, tickets = Data.Honey(), Data.Item("Ticket")
	Now(("Buying %s"):format(package.Type))
	Net.At(Place.Shop(shop), "ItemPackageEvent", "Purchase", package)
	Wait(0.3)
	Eco.costs = {}
	Data.Refresh()
	-- A refused purchase takes nothing, so only what really left the account is booked.
	if honey and honey > 0 and Data.Honey() < before - honey / 2 or tickets > Data.Item("Ticket") then
		Spend("Honey", honey, package.Type)
		for key, amount in mats or {} do Spend(key, amount, package.Type) end
		if honey and honey > 0 then Log("spent", App.Short(honey), "honey on", package.Amount, package.Type) end
		if mats and mats.Ticket then Log("spent", mats.Ticket, "tickets on", package.Amount, package.Type) end
	end
end

-- Buys the cheapest item that is ready. Only the first blocked item keeps its materials reserved, so the rest can still progress.
function Eco.Scan()
	local phase = Logic.Phase(Data.bees or 0)
	local buyable, blocked, waiting, promised, badge = nil, nil, {}, {}, nil
	for i = 1, PHASE_LAST_ITEM[phase] do
		local name = Blueprint.Queue[i]
		if not Eco.Owned(name) and not Logic.Superseded(name, Eco.Owned) then
			local shop, package = Eco.ShopFor(name), Eco.Package(name)
			local honey, mats = Eco.Cost(package)
			local entry = { name = name, shop = shop, package = package, honey = honey, mats = mats, missing = {} }
			local ready = honey ~= nil and shop ~= nil and (Eco.blocked[name] or 0) < os.clock()
			if ready and name == "Bubble Mask" then
				for _, planter in BEFORE_BUBBLE_MASK do ready = ready and Eco.Owned(planter) end
			end
			if honey then
				for key, need in mats do
					local have = Data.Item(key) - (promised[key] or 0)
					if have < need then entry.missing[key] = need - math.max(have, 0) end
				end
			end
			if not Eco.ShopOpen(shop) then entry.reason = "shop locked" ready = false end
			if ready and not Eco.RequirementsMet(package) then entry.reason, ready, badge = "requirements", false, badge or Eco.BadgeTier(package) end
			if ready and next(entry.missing) then ready = false end
			-- Items that need a Spirit Petal wait for Spirit Bear without holding up other gear or its materials.
			if ready then
				if not buyable or entry.honey < buyable.honey then buyable = entry end
			elseif honey and not entry.missing.SpiritPetal then
				if next(entry.missing) and not entry.reason then
					table.insert(waiting, entry)
					if not blocked then
						blocked = entry
						for key, need in mats do promised[key] = need end
					end
				end
			end
		end
	end
	return buyable, blocked, waiting, badge
end

-- BasicBee is the egg every new player starts with.
local HATCHABLE = { "BasicBee", "Basic", "Silver", "Gold" }
function Eco.SlotStep()
	if (Data.bees or 0) >= Blueprint.Bees then return nil end
	if Hive.EmptyCell() then
		for _, key in HATCHABLE do if Data.Item(key) > 0 then return { kind = "hatch", egg = key, honey = 0 } end end
		local package = { Type = "Basic", Category = "Eggs", Amount = 1 }
		return { kind = "egg", honey = Eco.Cost(package), package = package, shop = "EggDispenser", name = "Basic Egg" }
	end
	if not Eco.ShopOpen("Mountaintop") or ((Data.bees or 0) >= math.min(CORE_BEES, Blueprint.Bees) and Eco.Stage() ~= "push") then return nil end
	local package = { Type = "Hive Slot", Category = "HiveSlot", Amount = 1 }
	return { kind = "slot", honey = Eco.Cost(package), package = package, shop = "Mountaintop", name = "Hive Slot" }
end

local CLAIMERS = { Vicious = "Vicious Bee Claimer", Gummy = "Gummy Bee Claimer" }
function Eco.EventStep(name)
	local step = { name = name, egg = name .. "Bee" }
	for _, key in { step.egg, "Gifted" .. step.egg, step.egg .. "Jelly" } do
		if Data.Item(key) > 0 then step.egg, step.ready = key, true return step end
	end
	if CLAIMERS[name] then
		step.toy = CLAIMERS[name]
		local amount, kind = Path(GameRefs.Workspace.Toys, step.toy, "CostAmount"), Path(GameRefs.Workspace.Toys, step.toy, "CostType")
		if not amount or not kind then return nil end
		step.key, step.need = kind.Value, amount.Value
	else
		step.package = { Type = step.egg, Category = "Eggs", Amount = 1 }
		local _, mats = Eco.Cost(step.package)
		if not mats or not next(mats) then return nil end
		step.key, step.need = next(mats)
	end
	step.ready = Data.Item(step.key) >= step.need
	return step
end
-- Vicious costs Stingers, which nothing else here needs: it is claimed the moment they are there and never holds up the others.
function Eco.NextEventBee()
	local vicious = not Hive.Has("Vicious") and Eco.EventStep("Vicious")
	if vicious and vicious.ready then return vicious end
	local phase = Logic.Phase(Data.bees or 0)
	for _, name in Blueprint.EventBees do
		if name ~= "Vicious" and not Hive.Has(name) then
			return phase >= EVENT_FROM_PHASE[name] and Eco.EventStep(name) or nil
		end
	end
	return vicious or nil
end
-- The Gummy Bee costs Gumdrops. Returns the missing ones as a plan entry, plus the fruit that is still short for them.
function Eco.GumdropGap(step)
	if not step or step.name ~= "Gummy" or step.ready then return nil end
	local entry = { name = "Gummy Bee", mats = { [step.key] = step.need }, missing = { [step.key] = step.need - Data.Item(step.key) } }
	entry.fruit = Mats.Raw(entry.missing)
	return entry
end
function Eco.PlaceBee(egg)
	-- A bee's own jelly only works on a slot that already holds a bee.
	local cell = not egg:find("Jelly", 1, true) and Hive.EmptyCell() or Logic.Sacrifice(Hive.Snapshot(), Hive.Protected())
	if not cell then error("no expendable hive slot for " .. egg, 0) end
	Now("Hatching " .. Plural(egg))
	local bee = Hive.Apply(cell, egg, 1)
	if M.Gates then Secure(M.Gates) end
	Log("hatched", egg, "->", bee and bee.Type or "?", "in slot", cell.index)
end
-- A plain Basic Bee gets one Royal Jelly; a gifted one is kept.
function Eco.PlainBasic()
	for _, cell in Hive.Snapshot() do
		if cell.name == "Basic" and not cell.gifted and not table.find(Hive.Protected(), cell.index)
			and (Data.Item("RoyalJelly") > 0 or Eco.CanGetRJ(1, 0)) then return cell end
	end
	return nil
end
function Eco.JellyBasic(cell)
	if not Eco.EnsureRJ(1, 0) then return end
	Now(("Royal Jelly on the Basic Bee in slot %d"):format(cell.index))
	local bee = Hive.Apply(cell, "RoyalJelly", 1)
	Log("jellied Basic ->", bee and bee.Type or "?", "in slot", cell.index)
end
function Eco.GetEventBee(step)
	if Data.Item(step.egg) == 0 then
		if step.toy then
			Now("Claiming " .. step.name .. " Bee")
			Net.At(Place.Toy(step.toy), "ToyEvent", step.toy)
			WaitUntil(5, function() Data.Refresh() Wait(0.5) return Data.Item(step.egg) > 0 end)
		else
			Eco.Buy(step.package, "TicketShop")
		end
	end
	if Data.Item(step.egg) == 0 then error("no egg received for " .. step.name .. " Bee", 0) end
	Eco.PlaceBee(step.egg)
end

function Eco.EnsureRJ(amount, floor)
	while Data.Item("RoyalJelly") < amount do
		if not CFG.AutoBuyRJ then return false end
		local batch = math.min(math.max(1, CFG.RJBuyBatchSize), amount - Data.Item("RoyalJelly"))
		local package = { Type = "RoyalJelly", Category = "Eggs", Amount = batch }
		local honey = Eco.Cost(package)
		if not honey or Data.Honey() - honey < floor then return false end
		local before = Data.Item("RoyalJelly")
		Eco.Buy(package, "JellyDispenser")
		if Data.Item("RoyalJelly") <= before then error("Royal Jelly purchase was refused", 0) end
	end
	return true
end
-- Jellies promised to a quest or to the crafts of the next gear item; the hive jobs only use what is above this.
function Eco.KeptRJ() return (App.hold.RoyalJelly or 0) + (App.plan and App.plan.jellies or 0) end
function Eco.CanGetRJ(amount, floor)
	if Data.Item("RoyalJelly") >= amount then return true end
	local honey = CFG.AutoBuyRJ and Eco.Cost({ Type = "RoyalJelly", Category = "Eggs", Amount = amount - Data.Item("RoyalJelly") })
	return honey and Data.Honey() - honey >= floor or false
end

--============================== MATERIALS + BLENDER ==============================
Wait()
local RAW_FIELDS = {
	SunflowerSeed = { "Sunflower Field" }, Pineapple = { "Pineapple Patch" }, Strawberry = { "Strawberry Field", "Rose Field" },
	Blueberry = { "Pine Tree Forest", "Bamboo Field", "Blue Flower Field" }, Coconut = { "Coconut Field" },
}
function Mats.BlenderOpen() return (Data.bees or 0) >= 15 end -- it stands behind the 15 bee gate
function Mats.FieldOpen(name) return FIELD_BEES[name] ~= nil and (Data.bees or 0) >= FIELD_BEES[name] end
function Mats.Recipe(key)
	local recipe = M.Recipes and Value(M.Recipes.Get, key)
	return type(recipe) == "table" and type(recipe.Ingredients) == "table" and recipe or nil
end
-- Expands crafted materials down to what must be gathered, after using what is already held.
-- Also returns what is left of every item it counted.
function Mats.Raw(missing)
	local held, raw = {}, {}
	local order = Data.Get().BlenderState
	local function Blending(key) return type(order) == "table" and order.Recipe == key and order.Count or 0 end
	local function Need(key, amount, depth)
		held[key] = held[key] or Data.Item(key) + Blending(key)
		local use = math.min(held[key], amount)
		held[key] -= use
		amount -= use
		if amount <= 0 then return end
		local recipe = depth < 6 and Mats.Recipe(key)
		if not recipe then raw[key] = (raw[key] or 0) + amount return end
		for _, part in recipe.Ingredients do Need(part.Type, part.Amount * amount, depth + 1) end
	end
	for key, short in missing do
		held[key] = Blending(key)
		Need(key, short, 0)
	end
	return raw, held
end
-- Royal Jelly the missing materials still need, and how much of the stock is already meant for them.
function Mats.Jellies(missing)
	local raw, held = Mats.Raw(missing)
	return raw.RoyalJelly or 0, held.RoyalJelly and Data.Item("RoyalJelly") - held.RoyalJelly or 0
end
-- Honey that buying Royal Jelly for a craft must leave. Gear crafts pause while it is the hive slot's turn.
function Mats.RJFloor()
	if not CFG.CraftRJBelowReserve then return Eco.Reserve() end
	local slot = App.plan and App.plan.slot
	return Eco.turn == "slot" and slot and slot.honey or 0
end
-- reserved: materials another item is waiting for, which this craft must not use.
function Mats.NextCraft(missing, reserved, floor)
	if not Mats.BlenderOpen() then return nil end
	local function Have(key) return Data.Item(key) - (reserved and reserved[key] or 0) end
	local function Try(key, amount, depth)
		local recipe = depth < 6 and Mats.Recipe(key)
		if not recipe then return nil end
		local count = math.min(amount, 10)
		floor = floor or Mats.RJFloor()
		for _, part in recipe.Ingredients do
			if part.Type == "RoyalJelly" then
				while count > 0 and not Eco.CanGetRJ(part.Amount * count + (reserved and reserved.RoyalJelly or 0), floor) do count -= 1 end
			else
				count = math.min(count, math.floor(Have(part.Type) / part.Amount))
			end
		end
		if count >= 1 then return key, count, recipe end
		for _, part in recipe.Ingredients do
			local short = part.Amount * amount - Have(part.Type)
			if short > 0 and part.Type ~= "RoyalJelly" then
				local a, b, c = Try(part.Type, short, depth + 1)
				if a then return a, b, c end
			end
		end
		return nil
	end
	for key, short in missing do
		local a, b, c = Try(key, short, 0)
		if a then return a, b, c end
	end
	return nil
end
function Mats.BlenderDone()
	local d = Data.Get()
	local order = d.BlenderState
	if type(order) ~= "table" or not order.Recipe then return nil end
	local recipe = Mats.Recipe(order.Recipe)
	if not recipe then return nil end
	local played = (d.PlaytimeAtLoad or 0) + (d.OfflineProgressTime or 0) + (workspace:GetServerTimeNow() - (d.LoadTime or 0))
	return played - (order.StartTime or played) >= (order.Count or 1) * (recipe.Time or 300)
end
function Mats.Collect()
	Now("Collecting the Blender order")
	Net.At(Place.Toy("Blender"), "BlenderCommand", "StopOrder")
	Data.Refresh()
end
function Mats.Craft(key, count, recipe, floor, kept)
	for _, part in recipe.Ingredients do
		if part.Type == "RoyalJelly" and not Eco.EnsureRJ(part.Amount * count + (kept or 0), floor or Mats.RJFloor()) then return end
	end
	Now(("Blending %d %s"):format(count, Plural(key)))
	local state = Net.At(Place.Toy("Blender"), "BlenderCommand", "PlaceOrder", { Recipe = key, Count = count })
	if type(state) ~= "table" then Data.Refresh() error("the Blender refused " .. key, 0) end
	Data.Refresh()
	for _, part in recipe.Ingredients do Spend(part.Type, part.Amount * count, "blending " .. key) end
	Log("blending", count, key)
end

-- One ticket finishes 10 items, and the finished order is delivered at once.
function Mats.SpeedUp()
	local before = Data.Item("Ticket")
	if before < 1 or not table.find(Config["Use Tickets"], "Blender") then return end
	Now("Speeding up the Blender with a ticket")
	Net.At(Place.Toy("Blender"), "BlenderCommand", "SpeedUpOrder")
	Wait(0.5)
	Data.Refresh()
	if Data.Item("Ticket") >= before then error("the Blender refused the ticket", 0) end
	Spend("Ticket", before - Data.Item("Ticket"), "Blender")
end

local FREE_TOYS = {
	"Free Royal Jelly Dispenser", "Blueberry Dispenser", "Strawberry Dispenser", "Coconut Dispenser", "Treat Dispenser",
	"Honey Dispenser", "Wealth Clock", "Free Ant Pass Dispenser", "Glue Dispenser", "Sprout Summoner", "Honeystorm", "Mythic Meteor Shower",
}
local BOOSTERS = { "Blue Field Booster", "Field Booster", "Red Field Booster" }
local toyBlocked, toyReqs = {}, {}
-- spend allows toys with a price: honey up to a tenth of what is held, or items already owned.
function Mats.ToyReady(name, spend)
	local toy = GameRefs.Workspace.Toys:FindFirstChild(name)
	local cooldown, cost = Path(toy, "Cooldown"), Path(toy, "CostAmount")
	if not toy or (toyBlocked[name] or 0) > os.clock() or not (cooldown or spend) then return false end
	if cooldown and workspace:GetServerTimeNow() - ((Data.Get().ToyTimes or {})[name] or 0) <= cooldown.Value + 5 then return false end
	if cost and cost.Value > 0 then
		local kind = toy:FindFirstChild("CostType")
		if not spend or cost.Value > (kind and Data.Item(kind.Value) - (App.hold[kind.Value] or 0) or Data.Honey() * 0.1) then return false end
	end
	local module = toy:FindFirstChild("Requirements")
	if module and module:IsA("ModuleScript") then
		toyReqs[name] = toyReqs[name] or Value(require, module) or {}
		for _, req in toyReqs[name] do
			if type(req) == "table" and not Value(M.StatReqs.Check, Data.Get(), req) then
				toyBlocked[name] = os.clock() + 1800
				return false
			end
		end
	end
	return true
end
function Mats.NextToy()
	for _, name in FREE_TOYS do
		-- The Glue Dispenser stands in the Gummy Bear's lair, and only a Gumdrop used at the claimer opens the way.
		if Mats.ToyReady(name) and (name ~= "Glue Dispenser" or Data.Item("Gumdrops") > 0) then return name end
	end
	if os.clock() > (Mats.boostAt or 0) and not Mats.BoostedField() then
		for _, name in BOOSTERS do if Mats.ToyReady(name) then return name end end
	end
	return nil
end
function Mats.Buff(name)
	local tile = Value(M.BuffTile and M.BuffTile.GetBuffTile, name)
	return type(tile) == "table" and tile or nil
end
function Mats.BuffLeft(name)
	local tile = Mats.Buff(name)
	return tile and (tonumber(tile.TimerStart) or 0) + (tonumber(tile.TimerDur) or 0) - workspace:GetServerTimeNow() or 0, tile
end
-- The open field with the strongest boost still running.
function Mats.BoostedField()
	local best, stacks
	for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do
		local left, tile = Mats.BuffLeft(zone.Name .. " Boost")
		local count = tile and tonumber(tile.Combo) or 1
		if left > 30 and Mats.FieldOpen(zone.Name) and (not best or count > stacks or count == stacks and FIELD_BEES[zone.Name] > FIELD_BEES[best]) then best, stacks = zone.Name, count end
	end
	return best
end
function Mats.EnterGummyLair()
	local place, claimer = Place.Toy("Glue Dispenser"), Place.Toy("Gummy Bee Claimer")
	claimer = Place.At(claimer.name, claimer.pos + V3(-2, 0, 8), 6)
	Net.Go(claimer)
	Wait(1)
	Net.At(claimer, "PlayerActivesCommand", { Name = EggInfo("Gumdrops").DisplayName or "Gumdrops" })
	if not WaitUntil(5, function()
		local _, _, root = Move.Char()
		return root and (root.Position - place.pos).Magnitude < 500
	end) then error("the Gummy Bear's lair did not open", 0) end
	Wait(0.5)
	Move.Walk(place.pos, 6, 10)
end
function Mats.UseToy(name)
	toyBlocked[name] = os.clock() + 600
	if table.find(BOOSTERS, name) then Mats.boostAt = os.clock() + 120 end -- the boost shows up with a delay
	Now("Using " .. name)
	if name == "Glue Dispenser" then Mats.EnterGummyLair() end
	local place, toy = Place.Toy(name), GameRefs.Workspace.Toys[name]
	local price, honey, tickets, jellies = Path(toy, "CostAmount"), Data.Honey(), Data.Item("Ticket"), Data.Item("RoyalJelly")
	if toy:FindFirstChild("ClientEffect") and M.Toys then -- the board or menu opens on the client, so the remote alone would only spend the price
		Net.Go(place)
		Secure(M.Toys.ButtonEffect, LP, toy)
	else
		Net.At(place, "ToyEvent", name)
	end
	Wait(1)
	Data.Refresh()
	Spend("Ticket", tickets - Data.Item("Ticket"), name)
	Spend("RoyalJelly", jellies - Data.Item("RoyalJelly"), name)
	if price and not toy:FindFirstChild("CostType") and Data.Honey() < honey - price.Value / 2 then Spend("Honey", price.Value, name) end
end

--============================== TREATS ==============================
Wait()
local Feed = {}
-- One bee, at most one level, so the whole hive climbs together. Quests feed past the configured level, or they could not finish.
function Feed.Give(key, amount, place, cap)
	local cell = Logic.FeedPick(Hive.Snapshot(), cap or 25)
	if not cell then return 0 end
	local need, mult = Net.At(place, "GetBondToLevel", cell.x, cell.y)
	local bond = (EggInfo(key).TreatValue or 10) * (tonumber(mult) or 1)
	local count = math.clamp(math.ceil((tonumber(need) or bond) / bond), 1, amount)
	Now(("Feeding %d %s to %s Bee"):format(count, Plural(key), cell.name))
	Hive.Apply(cell, key, count, place)
	return count
end
function Feed.Spare()
	local blocked = App.plan and App.plan.blocked
	return Data.Item("Treat") - (App.hold.Treat or 0) - (blocked and blocked.mats.Treat or 0)
end
-- Called while the hive converts. A refusal pauses feeding, never the conversion.
function Feed.Tick(place)
	if os.clock() < (Feed.offAt or 0) or Feed.Spare() < 1 then return false end
	local ok, err = pcall(Feed.Give, "Treat", Feed.Spare(), place, Config["Hive Level"])
	if not ok then
		Check()
		Feed.offAt = os.clock() + 60
		Log("feeding paused:", err)
	end
	return ok and err > 0
end

--============================== FARMING ==============================
Wait()
local Farm = { digging = false, touched = {}, sprinklerField = nil, sprinklerAt = 0 }
function Farm.Zone(name) return GameRefs.Workspace.FlowerZones:FindFirstChild(name) end
function Farm.Inside(zone, pos, margin)
	margin = margin or 0
	local d = pos - zone.Position
	return math.abs(d.X) <= zone.Size.X / 2 + margin and math.abs(d.Z) <= zone.Size.Z / 2 + margin and d.Y > -15 and d.Y < 30
end
-- Token Link first, then Haste, Tabby Love, dropped items, the other event bee tokens, and everything else last.
local TOKEN_RANK, OTHER_TOKEN = {}, 6
Secure(function()
	local function Rank(rank, texture)
		local id = tostring(texture):match("%d+$")
		if id and not TOKEN_RANK[id] then TOKEN_RANK[id] = rank end
	end
	local function Buff(rank, name)
		local buff = M.Buffs and M.Buffs.Get(name)
		if buff then Rank(rank, buff.Icon) end
	end
	local function Ability(rank, name)
		local icon = Path(ReplicatedStorage, "Collectibles", name, "Icon")
		if icon then Rank(rank, icon.Texture) end
	end
	Ability(1, "Token Link")
	Buff(2, "Haste")
	Buff(3, "Tabby Love")
	Rank(4, M.Packages.Icon({ Category = "Honey", Amount = 1 }))
	for name in M.EggTypes.GetTypes() do Rank(4, M.Packages.Icon({ Category = "Eggs", Type = name, Amount = 1 })) end
	for _, sticker in M.StickerTypes and M.StickerTypes.GetTypes() or {} do Rank(4, sticker.Image) end
	for _, name in { "Scratch", "Beamstorm", "Pulse", "Impale", "Festive Mark", "Gummy Storm", "Glob", "Fetch", "Tornado", "Rain Call", "Bear Morph", "Glitch", "Map Corruption", "Mind Hack" } do Ability(5, name) end
	for _, name in { "Puppy Love", "Festive Blessing" } do Buff(5, name) end
end)
local rankOf = setmetatable({}, { __mode = "k" })
function Farm.Rank(token)
	local rank = rankOf[token]
	if not rank then
		local decal = token:FindFirstChild("FrontDecal")
		local id = decal and decal.Texture:match("%d+$")
		rank = TOKEN_RANK[id or ""] or OTHER_TOKEN
		if id then rankOf[token] = rank end
	end
	return rank
end
-- rows: { {rank, pos} }. Returns the row to walk to and the rank it is walked for.
-- Token Link, Haste and Tabby Love win outright. The rest is worth its value plus half of what lies around it, per stud of walking.
local TOKEN_VALUE = { 5, 5, 5, 5, 3, 1 }
function Logic.PickToken(from, rows)
	local best, bestScore
	for _, row in rows do
		row.distance = Move.Flat(from, row.pos)
		local score
		if row.rank <= 3 then
			score = (4 - row.rank) * 10000 - row.distance
		else
			local value = TOKEN_VALUE[row.rank]
			for _, other in rows do
				if other ~= row and Move.Flat(row.pos, other.pos) < 12 then value += TOKEN_VALUE[other.rank] / 2 end
			end
			score = value / (row.distance + 8)
		end
		if not best or score > bestScore then best, bestScore = row, score end
	end
	if not best then return nil end
	-- Whatever lies on the way is taken first when it costs no more than 3 studs of detour.
	local first = best
	for _, row in rows do
		if row.distance < first.distance and row.distance + Move.Flat(row.pos, best.pos) - best.distance <= 3 then first = row end
	end
	return first, best.rank
end
do
	local function Row(rank, x, z) return { rank = rank, pos = V3(x, 0, z or 0) } end
	local here, link, near = V3(), Row(1, 40), Row(6, -5)
	local pick, rank = Logic.PickToken(here, { near, link })
	assert(pick == link and rank == 1, "Token Link beats a closer token")
	local passed = Row(6, 20, 2)
	pick, rank = Logic.PickToken(here, { near, link, passed })
	assert(pick == passed and rank == 1, "a token on the way is taken first")
	pick = Logic.PickToken(here, { Row(6, -10), Row(6, 12), Row(6, 14, 3), Row(6, 14, -3) })
	assert(pick.pos.X > 0, "a group beats a single token")
	assert(Logic.PickToken(here, { near, Row(4, 60) }) == near, "a far item does not pass up a close token")
	assert(Logic.PickToken(here, {}) == nil)
end
-- touched: token -> the time until which it is left alone.
function Farm.NextToken(accept)
	local _, _, root = Move.Need()
	local rows, now = {}, os.clock()
	for token, untilAt in Farm.touched do if now > untilAt or not token.Parent then Farm.touched[token] = nil end end
	-- A one-time token that was already collected stays in the field at transparency 0.7, stored as 0.69999999.
	for _, token in GameRefs.Workspace.Collectibles:GetChildren() do
		if token:IsA("BasePart") and not Farm.touched[token] and token.Transparency < 0.69 and token:FindFirstChild("FrontDecal")
			and math.abs(token.Position.Y - root.Position.Y) < 12 and accept(token.Position) then
			table.insert(rows, { token = token, rank = Farm.Rank(token), pos = token.Position })
		end
	end
	local row, rank = Logic.PickToken(root.Position, rows)
	return row and row.token, rank
end
-- Field mobs that chase the player. keep: distance held from the mob, far: distance not exceeded, see: when to react.
-- A Mantis strikes from 14 studs and waits there, so the player stays close enough for the bees to reach it.
local MOB = { keep = 14, far = math.huge, see = 26 }
local MOBS = { ["Rhino Beetle"] = MOB, Ladybug = MOB, Spider = MOB, Scorpion = MOB, Werewolf = MOB, Mantis = { keep = 10, far = 12, see = 45, hop = true } }
function Farm.Threats()
	local _, _, root = Move.Char()
	local list = {}
	for _, monster in root and GameRefs.Workspace.Monsters:GetChildren() or {} do
		local rule = MOBS[monster.Name:gsub(" %(Lvl.*", "")]
		local target, body = monster:FindFirstChild("Target"), monster:FindFirstChild("HumanoidRootPart")
		if rule and body and target and target.Value and target.Value.Name == LP.Name and Move.Flat(root.Position, body.Position) < rule.see then
			table.insert(list, { pos = body.Position, keep = rule.keep, far = rule.far, hop = rule.hop })
		end
	end
	return list
end
-- Returns where to run, or nil when every mob is at its distance. Never fails: a cornered player gets the least bad spot.
function Logic.KiteSpot(from, mobs, allowed)
	local function Cost(pos)
		local cost = 0
		for _, mob in mobs do
			local distance = Move.Flat(pos, mob.pos)
			cost += math.max(mob.keep - distance, 0) * 10 + math.max(distance - mob.far, 0) * 4
			-- halfway point: running through a mob to reach the far side is a hit
			cost += math.max(mob.keep * 0.6 - Move.Flat(from:Lerp(pos, 0.5), mob.pos), 0) * 6
		end
		return cost
	end
	if Cost(from) == 0 then return nil end
	local best, bestCost = nil, math.huge
	for _, reach in { 3, 6, 10, 15, 20, 26 } do
		for i = 0, 15 do
			local angle = i * math.pi / 8
			local pos = from + V3(math.cos(angle) * reach, 0, math.sin(angle) * reach)
			if allowed(pos) then
				local cost = Cost(pos) + reach * 0.5
				if cost < bestCost then best, bestCost = pos, cost end
			end
		end
	end
	return best
end
do
	local function Any() return true end
	local here = V3()
	local function Away(spot, mob) return Move.Flat(spot, mob.pos) end
	local beetle, mantis = { pos = V3(5, 0, 0), keep = 14, far = math.huge }, { pos = V3(20, 0, 0), keep = 10, far = 12 }
	assert(Away(Logic.KiteSpot(here, { beetle }, Any), beetle) >= 13.5, "runs out of a beetle's reach")
	beetle.pos = V3(15, 0, 0)
	assert(Logic.KiteSpot(here, { beetle }, Any) == nil, "holds and jumps once it is out")
	local gap = Away(Logic.KiteSpot(here, { mantis }, Any), mantis)
	assert(gap >= 9.5 and gap <= 12.5, "closes in on a mantis")
	beetle.pos = V3(5, 0, 0)
	assert(Logic.KiteSpot(here, { beetle }, function(pos) return pos.X >= 0 end).X >= 0, "stays inside the field")
end
-- One step of mob avoidance: get to distance first, then jump over the lunges. False when nothing is chasing.
function Farm.Dodge(allowed)
	local mobs = Farm.Threats()
	if #mobs == 0 then return false end
	local _, hum, root = Move.Need()
	local spot = Logic.KiteSpot(root.Position, mobs, allowed)
	if spot then
		hum:MoveTo(spot)
	else
		hum:MoveTo(root.Position)
	end
	-- Out of reach first, then jump. The Mantis spot lies inside its reach, so there the jumping starts at once.
	local jump = not spot
	for _, mob in mobs do jump = jump or mob.hop end
	if jump and hum.FloorMaterial ~= Enum.Material.Air then hum.Jump = true end
	Wait()
	return true
end
-- rank: what the walk is for, which beats the token's own rank when the token only lies on the way to a better one.
-- A better token that shows up is taken instead. One that cannot be reached is left alone for a while.
function Farm.Take(token, accept, rank)
	local _, hum, root = Move.Need()
	local now, closest = os.clock(), Move.Flat(root.Position, token.Position)
	local stop, look, movedAt = now + math.clamp(closest / math.max(hum.WalkSpeed, 1) + 1.5, 2, 6), now + 0.25, now
	Farm.touched[token] = stop + 4
	while token.Parent and token.Transparency < 0.69 do
		now = os.clock()
		local distance = Move.Flat(root.Position, token.Position)
		if distance <= 3 then Farm.touched[token] = now + 4 return end
		if now > stop then Farm.touched[token] = now + 15 return end
		if #Farm.Threats() > 0 then Farm.touched[token] = nil return end
		if distance < closest - 1 then
			closest, movedAt = distance, now
		elseif now - movedAt > 0.7 then
			hum.Jump, movedAt = true, now
		end
		hum:MoveTo(token.Position)
		RunService.Heartbeat:Wait()
		Move.Need()
		if now > look then
			look = now + 0.25
			local _, other = Farm.NextToken(accept)
			if other and other < rank then Farm.touched[token] = nil return end
		end
	end
end
function Farm.Loot(center, radius, seconds)
	local stop, idle = os.clock() + seconds, os.clock()
	local function Near(pos) return Move.Flat(pos, center) <= radius end
	while os.clock() < stop and os.clock() - idle < 5 do
		local token, rank = Farm.NextToken(Near)
		if token then Farm.Take(token, Near, rank) idle = os.clock() else Wait(0.1) end
	end
end

local SPRINKLER_SPOTS = {
	["Silver Soakers"] = { V3(-12, 0, -12), V3(12, 0, 12) },
	["Golden Gushers"] = { V3(-12, 0, -12), V3(12, 0, -12), V3(0, 0, 12) },
	["Diamond Drenchers"] = { V3(-12, 0, -12), V3(12, 0, -12), V3(-12, 0, 12), V3(12, 0, 12) },
}
function Farm.Sprinkle(name, zone, center)
	local equipped = Data.Get().EquippedSprinkler
	if not equipped or equipped == "" then return end
	local key = center and name .. tostring(center) or name
	if Farm.sprinklerField == key and os.clock() - Farm.sprinklerAt < 600 then return end
	Farm.sprinklerField, Farm.sprinklerAt = key, os.clock()
	Now("Placing sprinklers in " .. name)
	local spot, half = Place.Field(name), zone.Size / 2 - V3(4, 0, 4)
	spot.radius = math.max(25, half.Magnitude)
	for _, offset in SPRINKLER_SPOTS[equipped] or { V3() } do
		local d = (center or zone.Position) + offset - zone.Position
		Move.Walk(zone.Position + V3(math.clamp(d.X, -half.X, half.X), 0, math.clamp(d.Z, -half.Z, half.Z)), 6)
		Wait(0.3)
		Net.At(spot, "PlayerActivesCommand", { Name = "Sprinkler Builder" })
		Wait(0.8)
	end
end

function Farm.HiveBalloon()
	local spawn = LP:FindFirstChild("SpawnPos")
	for _, balloon in spawn and Path(workspace, "Balloons", "HiveBalloons"):GetChildren() or {} do
		local root = balloon:FindFirstChild("BalloonRoot")
		if root and math.abs(root.Position.X - spawn.Value.Position.X) < 2 then return balloon end
	end
	return nil
end
-- True when the hive balloon should be turned into honey to renew its blessing.
function Farm.BalloonDue()
	return os.clock() > (Farm.balloonAt or 0) and Mats.BuffLeft("Balloon Blessing") < CFG.BalloonBlessingMinutes * 60 and Farm.HiveBalloon() ~= nil
end
-- While a Pop Star is up, bubbles in the current field are worth more than anything else, so nothing else runs.
function Farm.Popping()
	if os.clock() > (Farm.popAt or 0) then
		Farm.popAt = os.clock() + 1
		Farm.popping = Mats.BuffLeft("Pop Star Aura") > 0 or Mats.BuffLeft("Tidal Surge") > 0
	end
	return Farm.popping
end
function Farm.HiveDue() return not Farm.Popping() and (Data.Bag() >= 0.98 or Farm.BalloonDue()) end
-- Empties the bag without the hive. Returns false when neither way is available.
function Farm.Instant()
	local ways, before = Config["Instant Convert"], Data.Core("Pollen")
	if before <= 0 or os.clock() < (Farm.instantAt or 0) then return false end
	local wreath = table.find(ways, "Honey Wreath") and Mats.ToyReady("Honey Wreath")
	if wreath then
		Mats.UseToy("Honey Wreath")
		Now("Collecting honey at the Honey Wreath")
		Farm.Loot(Place.Toy("Honey Wreath").pos, 50, 20)
	elseif table.find(ways, "Micro-Converter") and Farm.field and Data.Item("Micro-Converter") > (App.hold["Micro-Converter"] or 0) then
		local place = Place.Field(Farm.field)
		place.radius = Farm.Zone(Farm.field).Size.Magnitude / 2
		Now("Using a Micro-Converter")
		Net.At(place, "PlayerActivesCommand", { Name = "Micro-Converter" })
	else
		return false
	end
	local done = WaitUntil(3, function() return Data.Core("Pollen") < before * 0.5 end) ~= nil
	if not done then Farm.instantAt = os.clock() + 300 end
	Log(wreath and "Honey Wreath" or "Micro-Converter", done and "converted the bag" or "did not convert the bag")
	Data.Refresh()
	return done
end
function Farm.Convert()
	Farm.digging = false
	if not Farm.BalloonDue() then
		local ok, done = pcall(Farm.Instant)
		Check()
		if not ok then Farm.instantAt = os.clock() + 300 Log("instant conversion failed:", done) end
		if done == true then return end
	end
	App.status.field = "Hive"
	Now("Converting pollen to honey")
	local hive = Hive.Model()
	if not hive then error("no hive claimed", 0) end
	local stop, presses, balloon = os.clock() + CFG.ConvertTimeout, 0, Farm.BalloonDue()
	while (Data.Core("Pollen") > 0 or balloon and Farm.HiveBalloon()) and os.clock() < stop do
		if balloon and Data.Core("Pollen") <= 0 then Now("Converting the hive balloon") end
		Net.Go(Place.Convert())
		local prompt = Gui.Prompt()
		if prompt:find("Stop Making", 1, true) then
			presses = 0
			if not Feed.Tick(Place.Convert()) then Wait(0.5) end
		elseif prompt:find("Collect Pollen", 1, true) then
			break
		else
			presses += 1
			if presses > 8 then
				if Data.Core("Pollen") <= 0 then break end -- an empty balloon has nothing to convert
				error("the hive did not start converting", 0)
			end
			if M.Hives and hive:FindFirstChild("Platform") then
				Secure(M.Hives.ButtonEffect, LP, hive.Platform.Value)
			end
			WaitUntil(2, function() return Gui.Prompt():find("Stop Making", 1, true) end)
		end
	end
	if balloon then
		Farm.balloonAt = os.clock() + 900 -- a small balloon renews only part of the blessing, so it gets time to grow
		Log("hive balloon", Farm.HiveBalloon() and "not finished in time" or "converted")
	elseif Data.Core("Pollen") <= 0 then Wait(CFG.BalloonWait) end
	Data.Refresh()
end

-- Field mobs follow the player until it dies or leaves, so a hurt player goes home first.
function Farm.Heal(hum)
	Farm.digging = false
	Net.Go(Place.Hive())
	Now("Healing at the hive")
	WaitUntil(45, function() return hum.Health <= 0 or hum.Health >= hum.MaxHealth * 0.9 end)
end
local function Children(folder) return folder and folder:GetChildren() or {} end
function Farm.IsMeteor(part) return part.Name == "WarningDisk" and part:IsA("BasePart") and part.BrickColor.Name == "Royal purple" end
-- The mark ring that shares its ground with the most other rings, or nil when already standing in it.
function Logic.MarkSpot(from, rings)
	local best, most
	for _, ring in rings do
		local count = 0
		for _, other in rings do if Move.Flat(ring.pos, other.pos) < other.radius then count += 1 end end
		if not best or count > most then best, most = ring, count end
	end
	return best and Move.Flat(from, best.pos) > best.radius * 0.6 and best.pos or nil
end
do
	local rings = { { pos = V3(50, 0, 0), radius = 10 }, { pos = V3(0, 0, 0), radius = 10 }, { pos = V3(6, 0, 0), radius = 10 } }
	assert(Logic.MarkSpot(V3(30, 0, 0), rings) == rings[2].pos and Logic.MarkSpot(V3(1, 0, 0), rings) == nil and Logic.MarkSpot(V3(), {}) == nil, "mark spot")
end
-- Spots worth standing on besides tokens: the puppy's ball, clouds, fuzz bombs, bubbles, crosshairs, flames, leaves and sparkles, marks, own balloons.
local spotDone = setmetatable({}, { __mode = "k" })
function Farm.Extra(zone, root, near)
	local function Best(objects, position, pause)
		local best, distance
		for key, object in objects do
			local part = position(object, key)
			if part and (spotDone[part] or 0) < os.clock() and Farm.Inside(zone, part.Position) and near(part.Position) then
				local d = Move.Flat(part.Position, root.Position)
				if not best or d < distance then best, distance = part, d end
			end
		end
		if best and distance < 5 and pause > 0 then spotDone[best] = os.clock() + pause end
		return best and best.Position
	end
	local particles = Children(workspace:FindFirstChild("Particles"))
	local function Named(name) return function(part) return part.Name == name and part:IsA("BasePart") and part end end
	local function Bubble() return Best(particles, Named("Bubble"), 0) end
	local function Mark()
		local rings = {}
		for _, part in particles do
			if part.Name == "AreaRing" and part:IsA("BasePart") and near(part.Position) then table.insert(rings, { pos = part.Position, radius = part.Size.X / 2 }) end
		end
		return Logic.MarkSpot(root.Position, rings)
	end
	local function Plane(model) return model:FindFirstChild("Plane") end
	return Farm.Popping() and Bubble()
		or Best({ workspace:FindFirstChild("TennisBall") or workspace:FindFirstChild("ReindeerBall") }, function(ball) return ball:IsA("BasePart") and ball end, 0)
		or Mats.BuffLeft("Cloud Boost") < 15 and Best(Children(workspace:FindFirstChild("Clouds")), Plane, 0)
		or Best(particles, function(part) return part.Name == "DustBunnyInstance" and Plane(part) end, 2)
		or Bubble()
		or Best(particles, Named("Crosshair"), 4)
		or Best(Children(workspace:FindFirstChild("PlayerFlames")), function(part) return part:IsA("BasePart") and part end, 4)
		or Best(Farm.bursts, function(_, part) return part end, 8)
		or Mark()
		or Best(Children(Path(workspace, "Balloons", "FieldBalloons")), function(balloon)
			local owner = balloon:FindFirstChild("PlayerName")
			return owner and owner.Value == LP.Name and balloon:FindFirstChild("BalloonBody")
		end, 0)
end
-- A meteor lands three seconds after its disk appears.
function Farm.Meteor(root, near)
	local best, distance
	for _, part in Children(workspace:FindFirstChild("Particles")) do
		local d = Farm.IsMeteor(part) and near(part.Position) and Move.Flat(part.Position, root.Position)
		if d and (not best or d < distance) then best, distance = part.Position, d end
	end
	return best
end
-- special(zone, root) may name a spot to stand on, which takes turns with tokens.
-- goal { pos, radius, alive } keeps the player around one object, such as a sprout, until it is gone.
-- A finished quest ends the slice, unless goal.hold is set because the loot would be gone afterwards.
function Farm.Slice(name, seconds, label, special, goal)
	local zone = Farm.Zone(name)
	if not zone then error("field missing: " .. name, 0) end
	local center = goal and goal.pos or zone.Position
	local function Near(pos) return Farm.Inside(zone, pos) and (not goal or Move.Flat(pos, goal.pos) <= goal.radius) end
	if Farm.HiveDue() then Farm.Convert() end
	App.status.field, Farm.field = name, name
	local _, hum, root = Move.Need()
	if not Farm.Inside(zone, root.Position) then
		Now("Travelling to " .. name)
		Move.GoTo(center, 15)
	end
	Farm.Sprinkle(name, zone, goal and goal.pos)
	Now(label or ("Farming " .. name))
	Farm.digging = true
	local stop, corner, spotTurn = os.clock() + seconds, 0, false
	local corners = { V3(-1, 0, -1), V3(1, 0, -1), V3(1, 0, 1), V3(-1, 0, 1), V3() }
	while os.clock() < stop and not Farm.HiveDue() and (not goal or goal.alive()) and (goal and goal.hold or not App.TurnInDue()) do
		_, hum, root = Move.Need()
		if not Farm.Inside(zone, root.Position, 6) then
			Move.GoTo(center, 15)
		end
		if hum.Health < hum.MaxHealth * 0.45 then Farm.Heal(hum) break end
		if Farm.Dodge(function(pos) return Farm.Inside(zone, pos, -2) end) then continue end
		Gui.ClosePopups()
		local token, rank = Farm.NextToken(Near)
		local spot = nil
		if not token or rank > 3 then -- Token Link, Haste and Tabby Love come before everything
			spot = Farm.Lob and Farm.Lob(root, Near) or Farm.Meteor(root, Near)
			if not spot and (spotTurn or not token or Farm.Popping()) then spot = special and special(zone, root) or Farm.Extra(zone, root, Near) end
			spotTurn = not spot
		end
		if spot then
			Move.Walk(spot, 2.5, 3)
		elseif token then
			Farm.Take(token, Near, rank)
		else
			corner = corner % #corners + 1
			local reach = goal and 7 or math.min(zone.Size.X, zone.Size.Z) * 0.25
			local target = center + corners[corner] * reach
			hum:MoveTo(target)
			WaitUntil(1.5, function()
				return Move.Flat(root.Position, target) < 4 or #Farm.Threats() > 0 or Farm.NextToken(Near)
			end)
		end
		Wait()
	end
	Farm.digging = false
	if Farm.HiveDue() then Farm.Convert() end
end
-- Flower parts that currently show a leaf or sparkle burst, which some quests ask to collect.
Farm.bursts = {}
do
	local flowers = workspace:FindFirstChild("Flowers")
	local function Track(d, on)
		if (d.Name == "LeafBurst" or d.Name == "Sparkles") and d.Parent and d.Parent:IsA("BasePart") then Farm.bursts[d.Parent] = on and d.Name or nil end
	end
	if flowers then
		Root:Add(flowers.DescendantAdded:Connect(function(d) Track(d, true) end))
		Root:Add(flowers.DescendantRemoving:Connect(function(d) Track(d, false) end))
		for _, d in flowers:GetDescendants() do Track(d, true) Breathe() end
	end
end
Root:Add(task.spawn(function()
	while App.alive do
		task.wait(0.1)
		if Farm.digging and Move.Char() and M.Collect then Secure(M.Collect.Run) end
	end
end))

--============================== PLANTERS ==============================
Wait()
local PLANTER_FIELDS = {
	["Pesticide"] = { "Strawberry Field", "Spider Field", "Bamboo Field" },
	["Blue Clay"] = { "Pine Tree Forest", "Bamboo Field", "Blue Flower Field", "Stump Field" },
	["Red Clay"] = { "Strawberry Field", "Rose Field", "Mushroom Field", "Pepper Patch" },
	["Candy"] = { "Pineapple Patch", "Strawberry Field", "Coconut Field" },
	["Plastic"] = { "Sunflower Field", "Dandelion Field", "Bamboo Field" },
}
local PLANTER_ORDER = { "Pesticide", "Blue Clay", "Red Clay", "Candy", "Plastic" }
local NECTAR_FIELDS = {
	ComfortingVial = { "Pine Tree Forest", "Bamboo Field", "Dandelion Field" },
	RefreshingVial = { "Strawberry Field", "Blue Flower Field", "Coconut Field" },
	InvigoratingVial = { "Clover Field", "Cactus Field", "Mountain Top Field", "Pepper Patch" },
	MotivatingVial = { "Mushroom Field", "Spider Field", "Stump Field", "Rose Field" },
	SatisfyingVial = { "Sunflower Field", "Pineapple Patch", "Pumpkin Patch" },
}
local MAX_PLANTERS = 3
local planterTypes
local plantedAt = {}
function Planters.List()
	local list = {}
	planterTypes = planterTypes or Value(M.PlanterTypes and M.PlanterTypes.GetTypes) or {}
	local ok, entries = pcall(debug.getupvalue, M.Planters and M.Planters.CheckForNearbyHarvestablePlanters, 1)
	if not ok or type(entries) ~= "table" then return list end
	for _, entry in entries do
		if type(entry) == "table" and entry.IsMine then
			local pos = entry.Pos
			if typeof(pos) == "CFrame" then pos = pos.Position end
			table.insert(list, {
				type = entry.Type, id = entry.ActorID, growth = tonumber(entry.GrowthPercent) or 0, pos = pos,
				name = planterTypes[entry.Type] and planterTypes[entry.Type].DisplayName or tostring(entry.Type),
			})
		end
	end
	return list
end
function Planters.Placed(itemKey)
	for _, planter in Planters.List() do if planter.type .. "Planter" == itemKey then return true end end
	return false
end
function Planters.Plan(missing)
	local list = Planters.List()
	for _, planter in list do
		-- The client is not told when a planter was placed, so one from an earlier session is dated by its growth.
		if not plantedAt[planter.id] then
			local info = planterTypes[planter.type]
			plantedAt[planter.id] = os.clock() - math.max(planter.growth, 0) * (info and tonumber(info.MaxGrowth) or 0)
		end
		if os.clock() - plantedAt[planter.id] >= CFG.PlanterHours * 3600 and typeof(planter.pos) == "Vector3" then return { harvest = planter } end
	end
	if #list >= MAX_PLANTERS then return nil end
	local busy = {}
	for _, planter in list do
		for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do
			if typeof(planter.pos) == "Vector3" and Farm.Inside(zone, planter.pos, 5) then busy[zone.Name] = true end
		end
	end
	local wanted = {}
	for key in Mats.Raw(missing or {}) do
		for _, field in RAW_FIELDS[key] or NECTAR_FIELDS[key] or {} do wanted[field] = true end
	end
	for _, kind in PLANTER_ORDER do
		if Data.Item(kind .. "Planter") > 0 then
			local pick
			for _, field in PLANTER_FIELDS[kind] do
				if Mats.FieldOpen(field) and not busy[field] and (not pick or (wanted[field] and not wanted[pick])) then pick = field end
			end
			if pick then return { plant = kind, field = pick } end
		end
	end
	return nil
end
function Planters.Run(plan)
	if plan.harvest then
		local planter = plan.harvest
		Now("Harvesting " .. planter.name)
		Net.At(Place.At(planter.name, planter.pos, 6), "PlanterModelCollect", planter.id)
		local gone = WaitUntil(4, function()
			for _, p in Planters.List() do if p.id == planter.id then return false end end
			return true
		end)
		if not gone then error("planter was not collected: " .. planter.name, 0) end
		plantedAt[planter.id] = nil
		Farm.Loot(planter.pos, 45, 30)
	else
		local display = planterTypes[plan.plant] and planterTypes[plan.plant].DisplayName or plan.plant .. " Planter"
		local before = #Planters.List()
		Now(("Planting %s in %s"):format(display, plan.field))
		Net.At(Place.Field(plan.field), "PlayerActivesCommand", { Name = display })
		if not WaitUntil(4, function() return #Planters.List() > before end) then error("planter was not placed: " .. display, 0) end
	end
	Data.Refresh()
end

-- Each vial takes 12 hours of its own nectar. The condenser only answers after its button is pressed and turns blue again.
local VIAL_NECTAR = 12 * 3600
local vialAt = 0
function Mats.VialNeeded(missing)
	if os.clock() < vialAt or (Data.bees or 0) < 35 or not next(missing) then return nil end
	local raw = Mats.Raw(missing)
	for key in NECTAR_FIELDS do
		local kind = key:gsub("Vial", "")
		local tile = raw[key] and Data.Item(key) < 10 and Mats.Buff(kind .. " Nectar")
		if tile and (tonumber(tile.TimerStart) or 0) + (tonumber(tile.TimerDur) or 0) - workspace:GetServerTimeNow() >= VIAL_NECTAR then return kind end
	end
	return nil
end
function Mats.Condense(kind)
	vialAt = os.clock() + 1800
	local place = Place.Toy("Nectar Condenser")
	Net.Go(place)
	Now(("Condensing %s nectar"):format(kind))
	local toy = GameRefs.Workspace.Toys["Nectar Condenser"]
	if M.Toys then Secure(M.Toys.ButtonEffect, LP, toy) end
	WaitUntil(8, function() return GameRefs.Gui.ActivateButton.BackgroundColor3 == Color3.fromRGB(50, 131, 255) end)
	local before = Data.Item(kind .. "Vial")
	Net.At(place, "NectarCondenser", kind)
	Wait(1)
	Data.Refresh()
	if Data.Item(kind .. "Vial") <= before then error("no " .. kind .. " Vial received", 0) end
	vialAt = 0
	Log("condensed", kind, "Vial")
end

--============================== BOSSES + MOBS ==============================
Wait()
local Combat = { retry = {} }
-- losses: boss name to { gear, deaths }. Other gear starts a new count.
function Logic.BossLoss(loss, gear) return { gear = gear, deaths = (loss and loss.gear == gear and loss.deaths or 0) + 1 } end
function Logic.BossSkipped(loss, gear) return loss ~= nil and loss.gear == gear and loss.deaths >= CFG.BossDeaths end
do
	local loss
	for _ = 1, CFG.BossDeaths do assert(not Logic.BossSkipped(loss, "a")) loss = Logic.BossLoss(loss, "a") end
	assert(Logic.BossSkipped(loss, "a") and not Logic.BossSkipped(loss, "b") and Logic.BossLoss(loss, "b").deaths == 1, "new gear retries the boss")
end
function Combat.Gear()
	local worn = { tostring(Data.Get().EquippedCollector) }
	for _, name in Data.Get().EquippedAccessories or {} do table.insert(worn, tostring(name)) end
	table.sort(worn)
	return table.concat(worn, ",")
end
function Combat.Skipped(name) return Logic.BossSkipped(App.saved.losses[name], Combat.Gear()) end
local BOSSES = {
	{ name = "King Beetle", spawner = "King Beetle Cave", stand = V3(182, 9, 150), loot = V3(178, 5, 188),
		path = { V3(132, 5, 160), V3(122, 5, 180), V3(132, 5, 220), V3(182, 5, 240), V3(232, 5, 220), V3(242, 5, 180), V3(232, 5, 160), V3(182, 5, 150) } },
	{ name = "Tunnel Bear", spawner = "TunnelBear", stand = V3(403, 7, -37), kite = 25,
		path = { V3(403, 7, -37), V3(453, 7, -37), V3(503, 7, -37), V3(553, 7, -37), V3(553, 7, -59), V3(503, 7, -59), V3(453, 7, -59), V3(403, 7, -59) } },
	{ name = "Mondo Chick", field = "Mountain Top Field" },
	{ name = "Coconut Crab", spawner = "CoconutCrab", field = "Coconut Field", platform = V3(-258, 106, 483),
		eligible = function() return Hive.Has("Vicious") ~= nil and (Data.average or 0) >= 10 end },
}
local RESPAWN_DELAY = {
	Spider = 150, Mantis = 150, Scorpion = 150, Werewolf = 240, ["Commando Chick"] = 240,
	["King Beetle"] = 960, ["Tunnel Bear"] = 960, ["Stump Snail"] = 960,
}
function Combat.SpawnerReady(spawner)
	local last = (Data.Get().MonsterTimes or {})[spawner.Name]
	if not last then return true end
	local kind = spawner:FindFirstChild("MonsterType")
	local cooldown = tonumber(Value(M.MonsterTools and M.MonsterTools.GetSpawnerCooldown, spawner.Name))
		or (spawner:FindFirstChild("Cooldown") and spawner.Cooldown.Value) or 300
	return workspace:GetServerTimeNow() - last > cooldown + (RESPAWN_DELAY[kind and kind.Value or ""] or 20)
end
function Combat.Find(name, mine)
	for _, monster in GameRefs.Workspace.Monsters:GetChildren() do
		if monster.Name:find(name, 1, true) and monster:FindFirstChild("HumanoidRootPart") then
			local target = monster:FindFirstChild("Target")
			if not mine or (target and target.Value and target.Value.Name == LP.Name) then return monster end
		end
	end
	return nil
end
function Combat.NextBoss()
	if (Data.bees or 0) < CFG.BossMinBees then return nil end
	for _, boss in BOSSES do
		if (Combat.retry[boss.name] or 0) < os.clock() and (not boss.eligible or boss.eligible()) and not Combat.Skipped(boss.name) then
			if boss.name == "Mondo Chick" then
				if Combat.Find("Mondo Chick") then return boss end
			else
				local spawner = GameRefs.Workspace.Spawners:FindFirstChild(boss.spawner)
				if spawner and Combat.SpawnerReady(spawner) then return boss end
			end
		end
	end
	return nil
end
-- Picks the closest standing spot outside every hazard circle, staying near the monster and inside the field.
function Logic.SafeSpot(from, center, hazards, radius, allowed)
	local function Clear(pos)
		for _, hazard in hazards do if Move.Flat(pos, hazard) < radius then return false end end
		return true
	end
	if Clear(from) and Move.Flat(from, center) <= 26 then return nil end
	local best, bestCost
	for _, reach in { 8, 13, 18, 24 } do
		for i = 0, 15 do
			local angle = i * math.pi / 8
			local pos = from + V3(math.cos(angle) * reach, 0, math.sin(angle) * reach)
			if Clear(pos) and (not allowed or allowed(pos)) then
				local cost = reach + math.max(Move.Flat(pos, center) - 22, 0) * 3
				if not bestCost or cost < bestCost then best, bestCost = pos, cost end
			end
		end
	end
	return best or center
end
-- Returns why a fight should be abandoned, or nil to keep going.
function Logic.GiveUp(startHealth, health, elapsed, myHealth, maxSeconds)
	if myHealth < 0.35 then return "retreated on low health" end
	if elapsed < 30 then return nil end
	local dps = (startHealth - health) / elapsed
	if dps * maxSeconds < startHealth then return ("too slow to kill (%d damage/s)"):format(dps) end
	return nil
end
do
	assert(Logic.GiveUp(27000, 26000, 10, 1, 240) == nil, "no verdict in the first 30 s")
	assert(Logic.GiveUp(27000, 25740, 30, 1, 240), "42 damage/s cannot kill 27000 health in 240 s")
	assert(Logic.GiveUp(27000, 22000, 30, 1, 240) == nil, "a fast kill continues")
	assert(Logic.GiveUp(27000, 100, 100, 0.2, 240), "low health retreats")
end
function Combat.Spikes()
	local spots = {}
	local particles = workspace:FindFirstChild("Particles")
	for _, part in particles and particles:GetChildren() or {} do
		if part.Name == "WarningDisk" and part:IsA("BasePart") and math.abs(part.Size.X - 10) < 0.5 then table.insert(spots, part.Position) end
	end
	return spots
end
do
	local here = V3(0, 0, 0)
	assert(Logic.SafeSpot(here, V3(10, 0, 0), {}, 10) == nil, "stays put when safe")
	local spot = Logic.SafeSpot(here, V3(10, 0, 0), { here, V3(8, 0, 0) }, 10)
	assert(Move.Flat(spot, here) >= 10 and Move.Flat(spot, V3(8, 0, 0)) >= 10, "leaves every spike circle")
end

function Combat.Fight(boss)
	Combat.retry[boss.name] = os.clock() + 900 -- a death or timeout moves on instead of looping on one boss
	Now("Fighting " .. boss.name)
	App.status.field = boss.field or boss.name
	local rig = Janitor.new()
	local ok, err = pcall(function()
		if boss.platform then
			local zone = Farm.Zone(boss.field)
			local floor = rig:Add(Instance.new("Part"))
			floor.Anchored, floor.Transparency = true, 1
			floor.Size = V3(zone.Size.X + 10, 1, zone.Size.Z + 10)
			floor.Position = boss.platform
			floor.Parent = workspace
			Move.GoTo(boss.platform + V3(0, 3, 0), 15)
		else
			Move.GoTo(boss.stand or Farm.Zone(boss.field).Position, 15)
		end
		local monster = WaitUntil(6, function() return Combat.Find(boss.name, boss.spawner ~= nil) end)
		if not monster then error(boss.name .. " did not appear", 0) end
		local rootPart, step, stop = monster:FindFirstChild("HumanoidRootPart"), 0, os.clock() + 600
		local last = rootPart.Position
		if boss.name == "Vicious Bee" then
			-- A rogue Vicious Bee sleeps until someone walks up to its thorn.
			local thorn = Path(workspace, "Particles", "WTs", "WaitingThorn")
			if thorn then Move.Walk(thorn.Position + V3(0, 0, 5), 8) end
		end
		local foe = monster:FindFirstChildOfClass("Humanoid")
		local began, startHealth = os.clock(), foe and foe.Health
		while monster.Parent and os.clock() < stop do
			Move.Need()
			if rootPart.Parent then last = rootPart.Position end
			if boss.rogue then
				local _, hum, root = Move.Need()
				local reason = foe and foe.Health > 0
					and Logic.GiveUp(startHealth, foe.Health, os.clock() - began, hum.Health / hum.MaxHealth, CFG.ViciousMaxSeconds)
				if reason then error(boss.name .. ": " .. reason, 0) end
				local zone = Farm.Zone(boss.field)
				local spot = Logic.SafeSpot(root.Position, last, Combat.Spikes(), 10, function(pos) return Farm.Inside(zone, pos, -2) end)
				if spot then hum:MoveTo(spot) end
			elseif boss.path then
				local _, _, root = Move.Need()
				if not boss.kite or Move.Flat(root.Position, last) < boss.kite then
					step = step % #boss.path + 1
					Move.Walk(boss.path[step], 4)
					if not boss.kite and step % 2 == 0 then Wait(1) end
				end
			else
				local center = boss.platform and boss.platform + V3(0, 3, 0) or Farm.Zone(boss.field).Position
				local _, _, root = Move.Need()
				if math.abs(root.Position.Y - center.Y) > 14 then Move.GoTo(center, 15) end
				step += 1
				local angle = step * math.pi / 4
				Move.Walk(center + V3(math.cos(angle) * 25, 0, math.sin(angle) * 25), 3)
			end
			Wait()
		end
		if monster.Parent then error(boss.name .. " timed out", 0) end
		Log("killed", boss.name)
		App.saved.losses[boss.name] = nil
		rig:Clean()
		Farm.Loot(boss.loot or last, 60, 30)
		Combat.retry[boss.name] = os.clock() + 60
	end)
	rig:Clean()
	if not ok and App.alive and not Move.Char() then
		local loss = Logic.BossLoss(App.saved.losses[boss.name], Combat.Gear())
		App.saved.losses[boss.name] = loss
		Log(("died to %s (%d of %d)%s"):format(boss.name, loss.deaths, CFG.BossDeaths, loss.deaths >= CFG.BossDeaths and ", skipping it until new gear is worn" or ""))
	end
	Data.Refresh()
	if not ok then error(err, 0) end
end

-- Monsters appear once their territory is entered, which is often far from the spawner itself.
function Combat.Ground(spawner)
	local territory = spawner:FindFirstChild("Territory")
	territory = territory and territory:IsA("ObjectValue") and territory.Value
	if not territory then return spawner.Position end
	if territory:IsA("BasePart") then return territory.Position end
	local best
	for _, part in territory:GetDescendants() do
		if part:IsA("BasePart") and (not best or Move.Flat(part.Position, spawner.Position) < Move.Flat(best, spawner.Position)) then best = part.Position end
	end
	return best or spawner.Position
end
function Combat.Hunt(kind)
	for _, boss in BOSSES do if boss.name == kind then return false end end -- the boss job fights these
	if kind:find(" Bee", 1, true) then
		local rogue = Combat.Rogue(kind)
		if rogue then Combat.Fight(rogue) end
		return rogue ~= nil
	end
	for _, spawner in GameRefs.Workspace.Spawners:GetChildren() do
		local monsterType = spawner:FindFirstChild("MonsterType")
		if monsterType and monsterType.Value == kind and spawner:IsA("BasePart") and Combat.SpawnerReady(spawner)
			and (Combat.retry[spawner.Name] or 0) < os.clock() then
			Combat.retry[spawner.Name] = os.clock() + 300
			Now("Hunting " .. kind)
			local home = Combat.Ground(spawner)
			Move.GoTo(home, 15)
			local monster = WaitUntil(8, function() return Combat.Find(kind, true) end)
			if not monster then return false end
			local stop = os.clock() + 150
			while monster.Parent and os.clock() < stop do
				local _, hum = Move.Need()
				if hum.Health < hum.MaxHealth * 0.45 then Farm.Heal(hum) return false end
				if not Farm.Dodge(function(pos) return Move.Flat(pos, home) < 35 end) then Move.Walk(home, 0.5) Wait() end
			end
			Farm.Loot(home, 45, 12)
			Data.Refresh()
			return true
		end
	end
	return false
end

-- Without a name: rogue Vicious Bees, the only steady source of the Stingers its claimer wants.
function Combat.Rogue(name)
	if not name and Hive.Has("Vicious") then return nil end
	name = name or "Vicious Bee"
	if (Data.bees or 0) < 25 or (Combat.retry[name] or 0) > os.clock() or Combat.Skipped(name) then return nil end
	local monster = Combat.Find(name)
	local level = monster and tonumber(monster.Name:match("%d+"))
	if not level or level > (Data.average or 0) + CFG.ViciousLevelMargin then return nil end
	for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do
		if Mats.FieldOpen(zone.Name) and Farm.Inside(zone, monster.HumanoidRootPart.Position, 10) then
			return { name = name, field = zone.Name, rogue = true }
		end
	end
	return nil
end

function Combat.Ants()
	if Data.Item("AntPass") < 1 then
		if not Mats.ToyReady("Free Ant Pass Dispenser") then return false end
		Mats.UseToy("Free Ant Pass Dispenser")
		return true
	end
	local toy, zone = GameRefs.Workspace.Toys["Ant Challenge"], Farm.Zone("Ant Field")
	if not zone or not M.Toys or not Mats.ToyReady("Ant Challenge", true) or toy.Busy.Value then return false end
	toyBlocked["Ant Challenge"] = os.clock() + 600
	Net.Go(Place.Toy("Ant Challenge"))
	Now("Ant Challenge")
	Wait(2)
	if toy.Busy.Value then return false end
	Secure(M.Toys.ButtonEffect, LP, toy)
	local entered = WaitUntil(6, function()
		local _, _, root = Move.Char()
		return root and toy.Busy.Value and Farm.Inside(zone, root.Position)
	end)
	if not entered then error("the Ant Challenge did not start", 0) end
	App.status.field = "Ant Field"
	Farm.digging = true
	local stop, lane = os.clock() + 300, nil
	while toy.Busy.Value and os.clock() < stop do
		local _, hum, root = Move.Need()
		-- A red door shows which lane the mower takes next.
		for _, side in { "WallLeft", "WallRight" } do
			for _, door in { "Door1", "Door2", "Door3" } do
				local part = Path(toy, "Walls", side, door)
				if part and part.BrickColor.Name == "Really red" then lane = part.Position.Z end
			end
		end
		local hazards = {}
		for _, monster in GameRefs.Workspace.Monsters:GetChildren() do
			local body = monster.Name:find("Ant", 1, true) and monster:FindFirstChild("HumanoidRootPart")
			if body then table.insert(hazards, body.Position) end
		end
		if lane then for x = 20, 160, 20 do table.insert(hazards, V3(x, 0, lane)) end end
		local spot = Logic.SafeSpot(root.Position, zone.Position, hazards, 15, function(pos) return Farm.Inside(zone, pos, -2) end)
		if spot then hum:MoveTo(spot) end
		Wait(0.1)
	end
	Farm.digging = false
	Data.Refresh()
	return true
end

--============================== FIELD EVENTS ==============================
Wait()
-- Fireflies, sprouts and puffshrooms: found anywhere on the map, farmed until they are gone, then looted.
local Events = { skip = setmetatable({}, { __mode = "k" }) }
function Events.FieldAt(pos)
	for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do
		if Farm.Inside(zone, pos, 4) then
			local crab = zone.Name == "Coconut Field" and GameRefs.Workspace.Spawners:FindFirstChild("CoconutCrab")
			if not Mats.FieldOpen(zone.Name) or crab and Combat.SpawnerReady(crab) then return nil end
			if zone.Name == "Mountain Top Field" and Combat.Find("Mondo Chick") then return nil end
			return zone.Name
		end
	end
	return nil
end
function Events.Usable(object, pos)
	return (Events.skip[object] or 0) < os.clock() and Events.FieldAt(pos)
end
function Events.Firefly(seen)
	local _, _, root = Move.Char()
	local folder = workspace:FindFirstChild("NPCBees")
	local best, distance
	for _, fly in root and folder and folder:GetChildren() or {} do
		local body = fly.Name == "Firefly" and fly:IsA("BasePart") and fly:FindFirstChild("BodyVelocity")
		-- Only a firefly that has landed can be caught.
		if body and body.Velocity.Magnitude == 0 and (not seen or (seen[fly] or 0) < os.clock()) and Events.Usable(fly, fly.Position) then
			local d = Move.Flat(root.Position, fly.Position)
			if not best or d < distance then best, distance = fly, d end
		end
	end
	return best
end
-- Text on a puffshroom's sign: "Rare Puffshroom (Lvl 3)" style.
function Logic.PuffSign(text)
	return text:match("(%a*)%s+Puffshroom") or "Common", tonumber(text:match("Lvl%s*(%d+)")) or 1
end
do
	local rarity, level = Logic.PuffSign("Epic Puffshroom (Lvl 12)")
	assert(rarity == "Epic" and level == 12, "puffshroom sign")
end
function Events.Puffshroom()
	local _, _, root = Move.Char()
	local folder = Path(workspace, "Happenings", "Puffshrooms")
	if not root or not folder then return nil end
	local left, tile = Mats.BuffLeft("Puffshroom Blessing")
	local capped = CFG.MaintainBlessing and tile ~= nil and (tonumber(tile.Combo) or 0) >= 100 and left > (tonumber(tile.TimerDur) or 0) * 0.3
	local rows = {}
	for _, model in folder:GetChildren() do
		local stem, sign = model:FindFirstChild("Puffball Stem"), Path(model, "Puffball Top", "Attachment", "Gui", "NameRow", "TextLabel")
		local field = stem and sign and Events.Usable(model, stem.Position)
		if field then
			local rarity, level = Logic.PuffSign(sign.Text)
			table.insert(rows, { rarity = rarity, level = level, distance = Move.Flat(root.Position, stem.Position), object = model, pos = stem.Position, field = field })
		end
	end
	return Logic.PickPuff(rows, capped)
end
local SPROUT_RANK = { ["Sage green"] = 1, ["Light grey metallic"] = 2, ["Medium blue"] = 3, Alder = 4 } -- anything else is Epic or better
function Events.Sprout()
	local folder = workspace:FindFirstChild("Sprouts")
	local best, rank
	for _, part in folder and folder:GetChildren() or {} do
		local field = part.Name == "Sprout" and part:IsA("BasePart") and Events.Usable(part, part.Position)
		local value = field and (SPROUT_RANK[part.BrickColor.Name] or 5)
		if field and (not best or value > rank) then best, rank = { object = part, pos = part.Position, field = field }, value end
	end
	return best
end
-- The field with the most meteors on the way down.
function Events.Meteors()
	local counts, best = {}, nil
	for _, part in Children(workspace:FindFirstChild("Particles")) do
		local field = Farm.IsMeteor(part) and Events.FieldAt(part.Position)
		if field then
			counts[field] = (counts[field] or 0) + 1
			if not best or counts[field] > counts[best] then best = field end
		end
	end
	return best
end
function Events.Shower(field)
	local last = os.clock()
	Farm.Slice(field, 120, "Catching meteors in " .. field, nil, { pos = Farm.Zone(field).Position, radius = math.huge, hold = true, alive = function()
		if Events.Meteors() == field then last = os.clock() end
		return os.clock() - last < 8
	end })
end
function Events.Next()
	local shower = Events.Meteors()
	if shower then return { name = "meteor shower", shower = true, field = shower } end
	local sprout = Events.Sprout()
	if sprout then sprout.name, sprout.radius = "sprout", 60 return sprout end
	local puff = Events.Puffshroom()
	if puff then puff.name, puff.radius = puff.rarity .. " puffshroom", 25 return puff end
	local fly = Events.Firefly()
	return fly and { name = "fireflies", firefly = true, field = Events.FieldAt(fly.Position) } or nil
end
function Events.Fireflies(field)
	local seen, idle, stop, caught = {}, os.clock(), os.clock() + 240, 0
	while os.clock() < stop and os.clock() - idle < 10 and not App.TurnInDue() do
		if Farm.HiveDue() then Farm.Convert() end
		local fly = Events.Firefly(seen)
		if fly then
			field = Events.FieldAt(fly.Position)
			App.status.field = field
			Now("Catching fireflies in " .. field)
			local _, _, root = Move.Need()
			if not Farm.Inside(Farm.Zone(field), root.Position) then Move.GoTo(fly.Position, 15) end
			Farm.digging = true
			local reached = fly.Parent and Move.Walk(fly.Position, 5, 3)
			seen[fly] = os.clock() + (reached and 2 or 20)
			if reached then caught += 1 idle = os.clock() end
		else
			Farm.Slice(field, 3, "Collecting firefly loot in " .. field)
		end
		Wait()
	end
	Farm.digging = false
	Log("fireflies touched:", caught)
end
function Events.Run()
	local event = Events.Next()
	if not event then return end
	if event.firefly then Events.Fireflies(event.field) return end
	if event.shower then Events.Shower(event.field) return end
	local object, stop = event.object, os.clock() + 300
	local function Alive() return object.Parent ~= nil and os.clock() < stop end
	Log("found", event.name, "in", event.field)
	local ok, err = pcall(function()
		while Alive() do
			Farm.Slice(event.field, CFG.FarmSlice, ("Farming the %s in %s"):format(event.name, event.field), nil,
				{ pos = event.pos, radius = event.radius, alive = Alive })
			if App.Preempt("Field events") then return end
		end
		if object.Parent then Events.skip[object] = os.clock() + 600 Log(event.name, "not finished in time") return end
		Now("Looting the " .. event.name)
		Farm.Slice(event.field, 15, "Looting the " .. event.name, nil, { pos = event.pos, radius = 45, hold = true, alive = function() return true end })
		Log("finished", event.name, "in", event.field)
	end)
	if not ok then Events.skip[object] = os.clock() + 60 error(err, 0) end
end

--============================== HIVE BUILDER + BLUE HQ + LEVELING ==============================
Wait()
local Builder = { attempts = {}, nextRun = 0, stocked = false }
local Discover = { nextRun = 0, slot = nil }
local BLUE_HQ_TYPES = 4
function Builder.Roll(cell)
	Net.Go(Place.Hive())
	Now(("Rolling slot %d, %s Bee, roll %d"):format(cell.index, cell.name, (Builder.attempts[cell.index] or 0) + 1))
	local ok, bee
	for _ = 1, 4 do -- a refusal is the server's rate limit, so the same slot is tried again
		ok, bee = pcall(Hive.Apply, cell, "RoyalJelly", 1)
		if ok or Data.Item("RoyalJelly") < 1 then break end
		Wait(1)
	end
	if not ok then error(bee, 0) end
	Builder.attempts[cell.index] = (Builder.attempts[cell.index] or 0) + 1
	Wait(CFG.RollDelay)
	return bee and bee.Type
end
function Builder.From() return math.min(CFG.HiveBuilderBees, Blueprint.Bees) end
function Builder.Pick()
	if not Config["Build Hive"] or (Data.bees or 0) < Builder.From() then return nil end
	local locked = Hive.Protected()
	if Discover.slot then table.insert(locked, Discover.slot) end
	local missing, victims, total = Logic.HivePlan(Hive.Snapshot(), locked)
	if total == 0 or #victims == 0 then return nil end
	for _, cell in victims do
		if (Builder.attempts[cell.index] or 0) < CFG.MaxRJPerSlotAttempt then return cell, missing end
	end
	Builder.attempts = {}
	return victims[1], missing
end
-- The first full stock is bought as soon as the honey is there; later ones respect the honey reserve.
function Builder.Floor()
	local used = ((Data.Get().Totals or {}).EggUses or {}).RoyalJelly or 0
	return used < CFG.HiveRJTarget and 0 or Eco.Reserve()
end
function Builder.Ready()
	if os.clock() < Builder.nextRun or not Builder.Pick() then return false end
	return Builder.stocked and Data.Item("RoyalJelly") > Eco.KeptRJ() or Eco.CanGetRJ(Eco.KeptRJ() + CFG.HiveRJTarget, Builder.Floor())
end
function Builder.Run()
	if not Builder.stocked or Data.Item("RoyalJelly") <= Eco.KeptRJ() then
		Builder.stocked = Eco.EnsureRJ(Eco.KeptRJ() + CFG.HiveRJTarget, Builder.Floor())
		if not Builder.stocked then return end
	end
	Hive.filter = nil -- the player may have changed the switches by hand
	local used = 0
	while used < CFG.MaxRJPerRun and Data.Item("RoyalJelly") > Eco.KeptRJ() do
		local cell, missing = Builder.Pick()
		if not cell then Log("Hive Builder: nothing left to roll") break end
		local rolled = Builder.Roll(cell)
		used += 1
		if missing[rolled] then
			Log("Hive Builder kept", rolled, "in slot", cell.index)
			Builder.attempts[cell.index] = nil
		end
		if used % 25 == 0 and App.Preempt("Hive Builder") then return end
	end
	if Data.Item("RoyalJelly") <= Eco.KeptRJ() then Builder.stocked = false end
	if used >= CFG.MaxRJPerRun then Builder.nextRun = os.clock() + 600 end
end

-- A gifted Basic Bee: buys Basic Eggs for the whole budget, then swaps one slot between Royal Jelly and Basic Egg.
local GiftedBasic = { active = false }
function GiftedBasic.Ready()
	if (Data.bees or 0) < math.min(CFG.GiftedBasicBees, Blueprint.Bees) or (GiftedBasic.retry or 0) > os.clock() then return false end
	for _, cell in Hive.Snapshot() do if cell.name == "Basic" and cell.gifted then return false end end
	return GiftedBasic.active or Data.Honey() >= CFG.GiftedBasicBudget
end
function GiftedBasic.Stock()
	local package, spent = { Type = "Basic", Category = "Eggs", Amount = 1 }, GiftedBasic.spent or 0
	while true do
		local honey = Eco.Cost(package)
		if not honey or honey <= 0 or spent + honey > CFG.GiftedBasicBudget or Data.Honey() < honey then break end
		local before = Data.Item("Basic")
		Eco.Buy(package, "EggDispenser")
		if Data.Item("Basic") <= before then error("Basic Egg purchase was refused", 0) end
		spent += honey
		GiftedBasic.spent = spent
		Now(("Buying Basic Eggs (%d)"):format(Data.Item("Basic")))
		Wait(0.05) -- Eco.Buy already waits 0.3 s
	end
	pcall(Eco.EnsureRJ, Data.Item("Basic") + Eco.KeptRJ(), 0)
	Check()
end
function GiftedBasic.Run()
	if not GiftedBasic.active then
		GiftedBasic.active, GiftedBasic.spent = true, 0
		Log("rolling for a gifted Basic Bee")
	end
	if not GiftedBasic.stocked then GiftedBasic.Stock() GiftedBasic.stocked = true end
	Hive.filter = nil -- the player may have changed the switches by hand
	local cell, used = nil, 0
	while Data.Item("RoyalJelly") > Eco.KeptRJ() and Data.Item("Basic") > 0 do
		local now
		for _, other in Hive.Snapshot() do if cell and other.index == cell.index then now = other end end
		-- A gifted, mythic or event roll is kept, so the next expendable slot takes over.
		if not now or now.gifted or now.rarity == "Mythic" or now.rarity == "Event" then
			now = Logic.Sacrifice(Hive.Snapshot(), Hive.Protected())
			if not now then error("no hive slot may be used for the gifted Basic Bee", 0) end
		end
		cell = now
		local key = cell.name == "Basic" and "RoyalJelly" or "Basic"
		Now(("Gifted Basic Bee: %d eggs, %d jellies left"):format(Data.Item("Basic"), Data.Item("RoyalJelly")))
		Hive.Apply(cell, key, 1)
		used += 1
		for _, other in Hive.Snapshot() do
			if other.name == "Basic" and other.gifted then
				GiftedBasic.active = false
				Log("got the gifted Basic Bee in slot", other.index)
				return
			end
		end
		if used % 50 == 0 and App.Preempt("Gifted Basic Bee") then return end
	end
	GiftedBasic.active, GiftedBasic.stocked = false, false
	GiftedBasic.retry = os.clock() + 60
	Log("gifted Basic Bee: out of eggs or jellies")
end

local BlueHQ = {}
function BlueHQ.Pick()
	if not Config["Blue HQ"] or (Data.bees or 0) >= Builder.From() or Data.Item("RoyalJelly") <= Eco.KeptRJ() then return nil end
	local blues, victims = Logic.BluePlan(Hive.Snapshot(), Hive.Protected())
	return blues < BLUE_HQ_TYPES and victims[1] or nil, blues
end
function BlueHQ.Run()
	Hive.filter = nil -- the player may have changed the switches by hand
	local used = 0
	while true do
		local cell, blues = BlueHQ.Pick()
		if not cell then break end
		App.status.field = ("Blue HQ %d/%d"):format(blues, BLUE_HQ_TYPES)
		Builder.Roll(cell)
		used += 1
		if used % 25 == 0 and App.Preempt("Blue HQ") then return end
	end
	Log("Blue HQ: rolled", used, "Royal Jelly")
end

--============================== GIFTED TYPES + STAR TREATS ==============================
Wait()
local beesByRarity
function Eco.CanGetStarTreat() return Data.Item("StarTreat") > 0 or table.find(Config["Use Tickets"], "Ticket Tent") ~= nil end
function Discover.Found()
	return M.StatTools and Value(M.StatTools.GetDiscoveredGiftedTypesMap, Data.Get()) or {}
end
function Discover.State()
	if not Config["Auto SSA"] then return "done", 0 end
	if not beesByRarity then
		BeeInfo("Basic") -- loads beeTypes
		beesByRarity = {}
		for name, info in beeTypes do
			beesByRarity[info.Rarity or "?"] = beesByRarity[info.Rarity or "?"] or {}
			table.insert(beesByRarity[info.Rarity or "?"], name)
		end
	end
	if not M.StatTools or not beesByRarity.Rare then return "done", 0 end
	local state, count = Logic.DiscoveryState(Discover.Found(), beesByRarity, CFG.GiftedTypesTarget, Data.Item("Star"))
	-- A mythic bee only counts once a Star Treat gifts it.
	if state == "mythic" and not Eco.CanGetStarTreat() then state = "done" end
	return state, count
end
-- Honey this job must leave: the reserve plus the gear item being saved for.
function Discover.Floor()
	local gear = App.plan and (App.plan.buyable or App.plan.blocked)
	return CFG.MinHoneyReserve + (gear and gear.honey or 0)
end
function Discover.Ready()
	if os.clock() < Discover.nextRun or (Data.bees or 0) < Builder.From() then return false end
	local state = Discover.State()
	if state ~= "types" and state ~= "mythic" then Discover.slot = nil end -- back to the Hive Builder
	if state == "star" then return Logic.DiscoverySlot(Hive.Snapshot(), Hive.Protected()) ~= nil end
	-- A mythic bee is rolled only for a full hive, one at a time: the last one gets its Star Treat first.
	if state ~= "types" and (state ~= "mythic" or (Data.bees or 0) < Blueprint.Bees or Eco.TreatTarget()) then return false end
	if Builder.Pick() then return false end
	local missing, victims = Logic.HivePlan(Hive.Snapshot(), Hive.Protected())
	for _, name in HIVE_CORE do
		if Config["Build Hive"] and missing[name] and victims[1] then Discover.slot = nil return false end -- the Hive Builder needs the slot back first
	end
	return Data.Item("RoyalJelly") > Eco.KeptRJ() or Eco.CanGetRJ(Eco.KeptRJ() + CFG.RJBuyBatchSize, Discover.Floor())
end
function Discover.StarEgg()
	local cell = Logic.DiscoverySlot(Hive.Snapshot(), Hive.Protected())
	Net.Go(Place.Hive())
	Now(("Hatching the Star Egg in slot %d"):format(cell.index))
	local bee = Hive.Apply(cell, "Star", 1)
	Data.Refresh()
	Log("Star Egg ->", bee and bee.Type or "?", "in slot", cell.index, "- Auto Roll Gifted Types is finished")
end
function Discover.Run()
	if Discover.State() == "star" then return Discover.StarEgg() end
	Hive.filter = nil -- the player may have changed the switches by hand
	local used, checked, fails = 0, 0, 0
	while used < CFG.MaxRJPerRun do
		local state, count = Discover.State()
		if state ~= "types" and (state ~= "mythic" or Eco.TreatTarget()) then break end
		local cells, cell = Hive.Snapshot(), nil
		for _, other in cells do if other.index == Discover.slot then cell = other end end
		if not cell or Logic.DiscoveryKeep(cell, cells, Hive.Protected()) then
			if cell then Log("gifted types: kept", cell.gifted and "gifted" or "", cell.name, "in slot", cell.index) end
			cell = Logic.DiscoverySlot(cells, Hive.Protected())
			Discover.slot = cell and cell.index
			if not cell then
				Discover.nextRun = os.clock() + 600
				Log("gifted types: no expendable hive slot")
				return
			end
		end
		local hold = Eco.KeptRJ()
		if Data.Item("RoyalJelly") <= hold then
			Eco.EnsureRJ(hold + CFG.HiveRJTarget, Discover.Floor())
			if Data.Item("RoyalJelly") <= hold then break end
		end
		Net.Go(Place.Hive())
		App.status.field = ("Gifted types %d/%d"):format(count, CFG.GiftedTypesTarget)
		Now(("%s: rolling slot %d, %s Bee"):format(state == "mythic" and "Mythic Bee" or App.status.field, cell.index, cell.name))
		-- Auto-Jelly may use every jelly in one go, so it stays off while a quest or a craft needs some of them.
		local filter = hold > 0 and "off" or state == "mythic" and "RollToMythic" or "RollToGifted"
		local before, known = Data.Item("RoyalJelly"), Discover.Found()
		local ok, err = pcall(Hive.Apply, cell, "RoyalJelly", 1, nil, filter)
		Check()
		if ok then
			fails = 0
			Wait(CFG.RollDelay)
		else -- the slot is read again before the next roll, so a late answer never costs a new bee
			fails += 1
			Wait(1)
			Data.Refresh()
			if fails >= 4 then error(err, 0) end
		end
		used += math.max(before - Data.Item("RoyalJelly"), 1)
		for _, now in Hive.Snapshot() do
			if now.index == cell.index and now.gifted and not known[now.name] then
				Wait(1) -- lets the game record the discovery
				Data.Refresh()
				local _, total = Discover.State()
				Log(("discovered gifted %s (%d/%d)"):format(now.name, total, CFG.GiftedTypesTarget))
			end
		end
		if used - checked >= 25 then
			checked = used
			if App.Preempt("Gifted types") then return end
		end
	end
	if used >= CFG.MaxRJPerRun then Discover.nextRun = os.clock() + 600 end
end

local STAR_TREAT = { Type = "StarTreat", Category = "Eggs", Amount = 1 }
function Eco.CoreDone()
	for _, name in FINAL_ITEMS do if not Eco.Owned(name) then return false end end
	return true
end
function Eco.TreatTarget()
	if not Eco.CanGetStarTreat() then return nil end
	local cells = Hive.Snapshot()
	local bulk = #cells >= Blueprint.Bees or Logic.Stage(Eco.CoreDone(), cells, false) == "level" -- when Level.Next buys Treats
	return Logic.TreatTarget(cells, Discover.State() == "mythic" and Discover.Found() or nil, bulk)
end
function Eco.Stage()
	if not Eco.CoreDone() then return nil end
	local event = Eco.NextEventBee()
	return Logic.Stage(true, Hive.Snapshot(), Eco.TreatTarget() ~= nil or (event ~= nil and event.key == "Ticket"))
end
function Eco.TicketPrice(package)
	local _, mats = Eco.Cost(package)
	return mats and mats.Ticket or math.huge
end
-- Tickets not promised to a quest, a gear item or the Blender's Gumdrop orders.
function Eco.FreeTickets(plan, gummy)
	local kept = 0
	for _, entry in plan.waiting do kept = math.max(kept, entry.mats.Ticket or 0) end
	if gummy then kept += math.ceil(select(2, next(gummy.missing)) / 10) end
	return Data.Item("Ticket") - (App.hold.Ticket or 0) - kept
end
function Eco.BuyWithTickets(package)
	local before = Data.Item(package.Type)
	Eco.Buy(package, "TicketShop")
	if Data.Item(package.Type) <= before then error("no " .. package.Type .. " received", 0) end
	Log("bought", Plural(package.Type), "with tickets")
end
function Eco.UseStarTreat(cell)
	Net.Go(Place.Hive())
	Now(("Giving a Star Treat to %s Bee"):format(cell.name))
	Hive.Apply(cell, "StarTreat", 1)
	Data.Refresh()
	for _, other in Hive.Snapshot() do
		if other.index == cell.index and other.gifted then Log("gifted", cell.name, "Bee with a Star Treat") return end
	end
	error(cell.name .. " Bee is not gifted after a Star Treat", 0)
end
-- The ticket price rises with every ticket ever bought, so only what is short gets bought.
function Eco.TicketStep(short)
	local amount = short >= 100 and 100 or short >= 10 and 10 or 1
	local package = { Type = "Ticket", Category = "Eggs", Amount = amount }
	local honey = Eco.Cost(package)
	return honey and Data.Honey() - honey >= Eco.Reserve() and package or nil
end
function Eco.BuyTickets(package)
	local before = Data.Item("Ticket")
	Eco.Buy(package, "TicketDispenser")
	if Data.Item("Ticket") <= before then error("ticket purchase was refused", 0) end
end

-- Bond one Treat gives, before multipliers.
local TREAT_BOND = 10
local Level = {}
function Level.Next()
	if (Data.bees or 0) < Blueprint.Bees and Eco.Stage() ~= "level" then return nil end
	return Logic.FeedPick(Hive.Snapshot(), Config["Hive Level"])
end
function Level.Amount(cell)
	local need = tonumber(Value(M.BeeStats and M.BeeStats.LvlToTotalBond, cell.level + 1))
	if not need then return nil end
	local honeyPerTreat = Eco.Cost({ Type = "Treat", Category = "Eggs", Amount = 1000 })
	if not honeyPerTreat or honeyPerTreat <= 0 then return nil end
	honeyPerTreat /= 1000
	local want = math.max(1, math.ceil((need - cell.bond) / TREAT_BOND))
	local afford = Data.Item("Treat") + math.max(0, math.floor((Data.Honey() - Eco.Reserve()) / honeyPerTreat))
	return math.min(want, afford), want
end
function Level.Ready()
	local cell = Level.Next()
	if not cell then return false end
	local amount, want = Level.Amount(cell)
	return amount ~= nil and amount >= math.min(want, 1000)
end
function Level.Run()
	local cell = Level.Next()
	local amount = Level.Amount(cell)
	local short = amount - Data.Item("Treat")
	if short > 0 then Eco.Buy({ Type = "Treat", Category = "Eggs", Amount = short }, "TreatShop") end
	amount = math.min(amount, Data.Item("Treat"))
	if amount < 1 then error("no treats received", 0) end
	Now(("Feeding %d treats to %s Bee"):format(amount, cell.name))
	Hive.Apply(cell, "Treat", amount)
	Data.Refresh()
end

--============================== QUESTS ==============================
Wait()
local Quest = { talkAt = {}, turnInAt = {}, retry = {}, fails = {}, spendAt = 0 }
function Quest.Completed(name)
	local completed = (Data.Get().Quests or {}).Completed or {}
	if completed[name] or table.find(completed, name) then return true end
	for _, entry in completed do if type(entry) == "table" and entry.Name == name then return true end end
	return false
end
function Quest.Def(name)
	local def = M.Quests and Value(M.Quests.Get, M.Quests, name)
	return type(def) == "table" and def or nil
end
function Quest.Done(giver)
	if giver.repeatable then return false end
	if giver.buff then
		local tile = Mats.Buff(giver.buff)
		if tile and (tonumber(tile.Combo) or 0) >= giver.stacks then return true end
	end
	if not Quest.Completed(giver.last) then return false end
	if not giver.event or Quest.Completed(giver.event) then return true end
	local def = Quest.Def(giver.event)
	return not def or (def.Expiration or 0) < workspace:GetServerTimeNow()
end
-- Everything the scheduler asks about quests comes from this snapshot.
function Quest.Read()
	if Quest.view and os.clock() - Quest.view.at < 2 then return Quest.view end
	local view = { open = {}, ready = {}, busy = {}, givers = {} }
	local hold = {}
	for _, giver in GIVERS do
		if (Data.bees or 0) >= giver.bees and not Quest.Done(giver) then table.insert(view.givers, giver) end
	end
	for _, active in (Data.Get().Quests or {}).Active or {} do
		local def = active.Name and Quest.Def(active.Name)
		for _, giver in view.givers do
			if def and Logic.QuestAllowed(giver, def) then
				view.busy[giver.npc] = true
				local progress = Value(M.Quests.Progress, M.Quests, def.Name, Data.Get())
				progress = type(progress) == "table" and progress or {}
				local finished = true
				for i, task in def.Tasks or {} do
					local p = progress[i]
					if not p or (tonumber(p[1]) or 0) < 1 then
						finished = false
						local left = p and p[3] and p[2] and math.max(p[3] - p[2], 0) or task.Amount or 1
						table.insert(view.open, { task = task, left = left, key = def.Name .. i, npc = giver.npc, quest = def.DisplayName or def.Name })
						if task.Type == "Donate To Wind Shrine" and task.Item then hold[task.Item] = (hold[task.Item] or 0) + left end
					end
				end
				if finished then view.ready[giver.npc] = true end
			end
		end
	end
	App.hold = hold
	view.at = os.clock()
	Quest.view = view
	return view
end
function Quest.Alert(npc)
	local icon = Path(GameRefs.Workspace.NPCs, npc, "Platform", "AlertPos", "AlertGui", "ImageLabel")
	return icon == nil or icon.ImageTransparency == 0
end
-- A finished quest never waits for the long pause after a talk that led to nothing.
function Quest.NextTurnIn(view)
	for _, giver in view.givers do
		if view.ready[giver.npc] and (Quest.turnInAt[giver.npc] or 0) < os.clock() then return giver.npc end
	end
	return nil
end
-- npc: asks about this giver only.
function Quest.NextTalk(view, npc)
	for _, giver in view.givers do
		if (not npc or giver.npc == npc) and (Quest.talkAt[giver.npc] or 0) < os.clock() and (not view.busy[giver.npc] or giver.event)
			and Quest.Alert(giver.npc) then return giver.npc end
	end
	return nil
end
local function QuestSignature()
	local quests, names = Data.Get().Quests or {}, {}
	for _, active in quests.Active or {} do table.insert(names, tostring(active.Name)) end
	table.sort(names)
	local completed = 0
	for _ in quests.Completed or {} do completed += 1 end
	return table.concat(names, "|") .. completed
end
function Quest.Talk(npc)
	local model = GameRefs.Workspace.NPCs:FindFirstChild(npc)
	if not model or not model:FindFirstChild("Platform") then error("NPC missing: " .. npc, 0) end
	if not M.NPCs then error("NPC module missing", 0) end
	Quest.talkAt[npc], Quest.turnInAt[npc] = os.clock() + 900, os.clock() + 60
	local before = QuestSignature()
	Net.Go(Place.At(npc, model.Platform.Position, 8))
	Now("Talking to " .. npc)
	Secure(M.NPCs.ButtonEffect, LP, model)
	WaitUntil(3, function() return GameRefs.Gui.NPC and GameRefs.Gui.NPC.Visible end)
	Gui.SkipDialog(true)
	Wait(1)
	Data.Refresh()
	-- Turning in and accepting are separate talks, so a talk that changed something allows the next one at once.
	if QuestSignature() ~= before then
		Quest.talkAt[npc], Quest.turnInAt[npc] = os.clock() + 3, os.clock() + 3
		Log("talked to", npc)
		return true
	end
	return false
end

-- Quests may spend a tenth of the held honey every ten minutes, so gear saving still moves.
function Quest.Budget() return os.clock() >= Quest.spendAt and Data.Honey() * 0.1 or 0 end
function Quest.Buy(key, amount, shop, least)
	local price = Eco.Cost({ Type = key, Category = "Eggs", Amount = 1000 })
	local count = price and price > 0 and math.min(amount, math.floor(Quest.Budget() / (price / 1000))) or 0
	if count < math.min(amount, least) then return false end
	Quest.spendAt = os.clock() + 600
	Eco.Buy({ Type = key, Category = "Eggs", Amount = count }, shop)
	return true
end
function Quest.Craft(key, amount)
	if Mats.BlenderDone() ~= nil then return false end
	-- A quest order runs up to 50 minutes, so the Blender stays free when the next gear craft only waits for a few jellies.
	if App.plan and App.plan.craftable and App.plan.jellyShort <= 100 then return false end
	local honey = Data.Honey()
	local floor = honey - Quest.Budget()
	local craft, count, recipe = Mats.NextCraft({ [key] = amount }, nil, floor)
	if not craft then return false end
	Mats.Craft(craft, math.min(count, amount), recipe, floor)
	if Data.Honey() < honey then Quest.spendAt = os.clock() + 600 end
	return true
end
function Quest.FieldHere()
	local _, _, root = Move.Need()
	for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do
		if Mats.FieldOpen(zone.Name) and Farm.Inside(zone, root.Position) then return zone.Name end
	end
	return Logic.PhaseField(Data.bees or 0)
end
function Quest.Use(key, field)
	if not Logic.SpendAllowed(key, "quest", Eco.Owned("Diamond Mask"), Eco.Owned("Petal Belt")) then return false end
	local before = Data.Item(key)
	if before <= (App.hold[key] or 0) then return false end
	local name = EggInfo(key).DisplayName or key
	Now("Using " .. name)
	Net.At(Place.Field(field or Quest.FieldHere()), "PlayerActivesCommand", { Name = name })
	Wait(1.5)
	Data.Refresh()
	if Data.Item(key) >= before then error(name .. " was not used", 0) end
	return true
end
function Quest.Donate(key, amount)
	local last = (Data.Get().SystemTimes or {}).WindShrine or 0
	local model = GameRefs.Workspace.NPCs:FindFirstChild("Wind Shrine")
	if not model or workspace:GetServerTimeNow() - last < 3610 then return false end
	local place = Place.At("Wind Shrine", model.Platform.Position, 8)
	Now(("Donating %d %s"):format(amount, Plural(key)))
	Net.At(place, "WindShrineDonation", key, amount)
	Spend(key, amount, "Wind Shrine")
	Wait(0.5)
	Net.At(place, "WindShrineTrigger")
	Wait(0.5)
	Farm.Loot(place.pos, 50, 20)
	Data.Refresh()
	return true
end
function Quest.NextMatch()
	local hour = Service("Lighting").ClockTime
	for _, toy in { "Memory Match", "Mega Memory Match", "Night Memory Match", "Extreme Memory Match" } do
		if (toy ~= "Night Memory Match" or hour >= 19 or hour <= 5) and Mats.ToyReady(toy, true) then return toy end
	end
	return nil
end
function Quest.MemoryMatch()
	local name = Quest.NextMatch()
	if not name or not M.MatchManager or not M.MemoryMatch then return false end
	local function Active()
		local ok, match = pcall(debug.getupvalue, M.MatchManager.SetActiveGame, 2)
		return ok and type(match) == "table" and match.Alive ~= false and match.Grid and match or nil
	end
	Mats.UseToy(name)
	local match = WaitUntil(8, Active)
	if not match then error(name .. " did not open", 0) end
	Now("Playing " .. name)
	local place, stop = Place.Toy(name), os.clock() + 150
	while not match.Finished and os.clock() < stop do
		if match.Grid.InputActive and not match.WaitingForResponse then
			local pick = Logic.PickTile(match.NumTiles, match.RevealedTiles, match.MatchedTiles, match.LastSelectedIndex)
			if not pick then break end
			Net.Go(place)
			Secure(function() M.MemoryMatch.RegisterTileSelected(match, match.Grid:GetTileAtIndex(pick)) end)
		end
		Wait(0.3)
	end
	Wait(6)
	Data.Refresh()
	Log("played", name)
	return true
end
function Quest.ShareBeans()
	if Data.Item("JellyBeans") < 1 then return false end
	for _, player in Players:GetPlayers() do
		local root = player ~= LP and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		for _, zone in root and GameRefs.Workspace.FlowerZones:GetChildren() or {} do
			if Mats.FieldOpen(zone.Name) and Farm.Inside(zone, root.Position) then return Quest.Use("JellyBeans", zone.Name) end
		end
	end
	return false
end
function Quest.Discover()
	local victims
	if (Data.bees or 0) >= Builder.From() then _, victims = Logic.HivePlan(Hive.Snapshot(), Hive.Protected())
	else _, victims = Logic.BluePlan(Hive.Snapshot(), Hive.Protected()) end
	if not victims[1] then return false end
	if Data.Item("RoyalJelly") <= Eco.KeptRJ() and not Quest.Buy("RoyalJelly", 10, "JellyDispenser", 1) then return false end
	Hive.filter = nil -- the player may have changed the switches by hand
	for _ = 1, math.min(Data.Item("RoyalJelly") - Eco.KeptRJ(), 10) do Builder.Roll(victims[1]) end
	return true
end
function Quest.FeedItem(key, amount)
	if key == "Treat" and Data.Item(key) < math.min(amount, 25) then Quest.Buy(key, amount, "TreatShop", 25) end
	local left = math.min(amount, Data.Item(key) - (App.hold[key] or 0))
	if left < 1 then return false end
	for _ = 1, 40 do
		local used = left > 0 and Feed.Give(key, left, Place.Hive()) or 0
		if used == 0 then break end
		left -= used
	end
	Data.Refresh()
	return true
end
function Quest.Amulet()
	local popup = ScreenGui:FindFirstChild("RewardsPopUp")
	if not popup or not WaitUntil(4, function() return popup.Visible end) then return end
	local worn = (Data.Get().Amulets or {}).Moon ~= nil
	Press(popup[worn and "NoButton" or "YesButton"])
	Wait(1)
	Gui.Confirm()
end

-- Seconds before the same task may act again; items with a use cooldown need it.
local USE_GAP = { MagicBean = 24, FieldDice = 3, CloudVial = 30, JellyBeans = 30, Coconut = 10, Gumdrops = 5 }
local ACTIONS = {
	["Defeat Monsters"] = function(task)
		for _, kind in task.MonsterTypes or { task.MonsterType } do
			if kind:find("Ant", 1, true) == 1 then
				if Combat.Ants() then return true end
			elseif Combat.Hunt(kind) then
				return true
			end
		end
		return false
	end,
	["Use Toy"] = function(task)
		if Mats.ToyReady(task.Toy, true) then
			Mats.UseToy(task.Toy)
			if task.Toy == "Moon Amulet Generator" then Quest.Amulet() end
			return true
		end
		return task.Toy == "Moon Amulet Generator" and Data.Item("MoonCharm") < 100 and Quest.Craft("MoonCharm", 100 - Data.Item("MoonCharm"))
	end,
	["Craft Ingredients"] = function(task, left) return Quest.Craft(task.Item or "Gumdrops", left) end,
	["Use Items"] = function(task, left, entry)
		local key = task.Item
		if key == "RoyalJelly" then return Quest.Discover() end
		if EggInfo(key).TreatValue then return Quest.FeedItem(key, left) end
		if Data.Item(key) <= (App.hold[key] or 0) then return Quest.Craft(key, left) end
		Quest.retry[entry.key] = os.clock() + (USE_GAP[key] or 5)
		return Quest.Use(key)
	end,
	["Donate To Wind Shrine"] = function(task, left)
		if Data.Item(task.Item) >= left then return Quest.Donate(task.Item, left) end
		if task.Item == "Treat" then return Quest.Buy("Treat", left - Data.Item("Treat"), "TreatShop", 1) end
		return Quest.Craft(task.Item, left - Data.Item(task.Item))
	end,
	["Have Items"] = function(task, left) return Quest.Craft(task.Item, left) end,
	["Discover Bees"] = function() return Quest.Discover() end,
	["Have Bees"] = function() return Quest.FeedItem("Treat", 1000) end,
	["Match Pairs"] = function() return Quest.MemoryMatch() end,
	["Share Jelly Beans"] = function(_, _, entry)
		Quest.retry[entry.key] = os.clock() + USE_GAP.JellyBeans
		return Quest.ShareBeans()
	end,
	["Catch Falling Coconuts"] = function(_, _, entry)
		local blocked = App.plan and App.plan.blocked
		if not Mats.FieldOpen("Coconut Field") or Data.Item("Coconut") <= (blocked and blocked.mats.Coconut or 0) then return false end
		Quest.retry[entry.key] = os.clock() + USE_GAP.Coconut
		return Quest.Use("Coconut", "Coconut Field")
	end,
	["Collect Tokens"] = function(task, _, entry)
		if task.Tag == "Sprout" and #workspace.Sprouts:GetChildren() == 0 then
			if Mats.ToyReady("Sprout Summoner") then Mats.UseToy("Sprout Summoner") return true end
			Quest.retry[entry.key] = os.clock() + 120
			return Data.Item("MagicBean") > 0 and Quest.Use("MagicBean")
		elseif task.Tag == "Windy Bee" then
			local windy = Combat.Rogue("Windy Bee")
			if windy then Combat.Fight(windy) return true end
		end
		return false
	end,
}

local TAG_ITEM = { ["Sunflower Seed"] = "SunflowerSeed", Blueberry = "Blueberry", Strawberry = "Strawberry", Pineapple = "Pineapple" }
-- Best field first. Petal colours are where each bloom colour grows.
local COLOR_FIELDS = {
	Blue = { "Pine Tree Forest", "Bamboo Field", "Blue Flower Field" }, Red = { "Rose Field", "Strawberry Field", "Mushroom Field" },
	White = { "Pineapple Patch", "Pumpkin Patch", "Spider Field", "Dandelion Field" },
}
local PETAL_FIELDS = {
	White = { "Dandelion Field", "Spider Field", "Coconut Field" }, Red = { "Pepper Patch", "Mushroom Field", "Strawberry Field", "Rose Field" },
	Blue = { "Pine Tree Forest", "Bamboo Field", "Blue Flower Field", "Stump Field" }, Green = { "Cactus Field", "Clover Field" },
	Pink = { "Strawberry Field" }, Black = { "Cactus Field" }, Yellow = { "Sunflower Field", "Pineapple Patch" },
	Grey = { "Dandelion Field", "Rose Field", "Pumpkin Patch" }, Cyan = { "Stump Field", "Pumpkin Patch", "Pineapple Patch", "Blue Flower Field" },
	Scarlet = { "Pepper Patch", "Mountain Top Field", "Rose Field" }, Violet = { "Rose Field", "Clover Field" }, Merigold = { "Mountain Top Field" },
}
local BADGE_FIELD = {
	Sunflower = "Sunflower Field", Dandelion = "Dandelion Field", Mushroom = "Mushroom Field", ["Blue Flower"] = "Blue Flower Field", Clover = "Clover Field",
	Strawberry = "Strawberry Field", Spider = "Spider Field", Bamboo = "Bamboo Field", Pineapple = "Pineapple Patch", Stump = "Stump Field",
	Cactus = "Cactus Field", Pumpkin = "Pumpkin Patch", ["Pine Tree"] = "Pine Tree Forest", Rose = "Rose Field",
	["Mountain Top"] = "Mountain Top Field", Coconut = "Coconut Field", Pepper = "Pepper Patch",
}
-- rows: { field, tier, left }. The field badge that needs the least pollen to reach the tier.
function Logic.PickBadge(rows, tier)
	local best
	for _, row in rows do if row.tier < tier and (not best or row.left < best.left) then best = row end end
	return best and best.field
end
assert(Logic.PickBadge({ { field = "a", tier = 1, left = 9 }, { field = "b", tier = 1, left = 5 }, { field = "c", tier = 2, left = 1 } }, 2) == "b" and Logic.PickBadge({}, 1) == nil)
function Quest.BadgeField(tier)
	local rows, crab = {}, GameRefs.Workspace.Spawners:FindFirstChild("CoconutCrab")
	for set, field in BADGE_FIELD do
		-- The Coconut Field only counts while its crab is dead.
		if Mats.FieldOpen(field) and not (field == "Coconut Field" and (not crab or Combat.SpawnerReady(crab))) then
			local info = Value(M.Badges and M.Badges.GetSetData, set, Data.Get())
			local task = info and Value(M.Badges.GetTask, set, tier)
			if task and task.Amount then table.insert(rows, { field = field, tier = info.LastTier or 0, left = task.Amount - (info.CurrentAmount or 0) }) end
		end
	end
	return Logic.PickBadge(rows, tier)
end
function Quest.Snowflakes()
	local folder = workspace.Particles:FindFirstChild("Snowflakes")
	return folder and folder:GetChildren() or {}
end
-- Every open task votes for the fields that advance it, so one field can serve several quests.
function Quest.Votes(open)
	local votes, short, want = {}, {}, {}
	local function Vote(field, weight)
		if field and Farm.Zone(field) and Mats.FieldOpen(field) then votes[field] = (votes[field] or 0) + weight end
	end
	local function VoteWhere(parts, weight)
		for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do
			for _, part in parts do if Farm.Inside(zone, part:GetPivot().Position) then Vote(zone.Name, weight) break end end
		end
	end
	for _, entry in open do
		local task, kind = entry.task, entry.task.Type
		if kind == "Collect Pollen" or kind == "Collect Goo" then
			for _, field in type(task.Zone) == "table" and task.Zone or { task.Zone } do Vote(field, 1) end
			if not task.Zone then for rank, field in COLOR_FIELDS[task.Color] or {} do Vote(field, 1 - rank * 0.1) end end
			want.goo = want.goo or kind == "Collect Goo"
		elseif kind == "Collect Tokens" or kind == "Collect Items" then
			for rank, field in RAW_FIELDS[TAG_ITEM[task.Tag] or task.Item] or {} do Vote(field, 1 - rank * 0.1) end
			if task.Tag == "Leaves" or task.Tag == "Sparkles" then
				want.bursts = true
				local parts = {}
				for part, burst in Farm.bursts do if (burst == "LeafBurst") == (task.Tag == "Leaves") then table.insert(parts, part) end end
				VoteWhere(parts, 0.9)
			elseif task.Tag == "Sprout" then
				VoteWhere(workspace.Sprouts:GetChildren(), 3)
			elseif task.Item == "Snowflake" then
				want.snow = true
				VoteWhere(Quest.Snowflakes(), 0.5)
			end
		elseif kind == "Craft Ingredients" then
			short[task.Item or "Gumdrops"] = (short[task.Item or "Gumdrops"] or 0) + entry.left
		elseif (kind == "Use Items" or kind == "Donate To Wind Shrine") and task.Item and Data.Item(task.Item) < entry.left then
			short[task.Item] = (short[task.Item] or 0) + entry.left - Data.Item(task.Item)
		elseif kind == "Have Total" and type(task.Tag) == "table" and task.Tag[1] == "Petals" then
			want.petals = true
			for _, field in PETAL_FIELDS[task.Tag[3]] or {} do Vote(field, 0.7) end
			VoteWhere(Path(workspace, "Happenings", "PoppablePlants"):GetChildren(), 0.2)
		elseif kind == "Earn Badges" then
			if task.Set then Vote(BADGE_FIELD[task.Set], 0.6) else Vote(Quest.BadgeField(task.Tier or 1), 0.6) end
		elseif kind == "Catch Falling Coconuts" then
			want.coconuts = true
			Vote("Coconut Field", 1)
		end
	end
	local boosted = Mats.BoostedField()
	if boosted and votes[boosted] then votes[boosted] += 1 end
	for key in Mats.Raw(short) do for rank, field in RAW_FIELDS[key] or {} do Vote(field, 0.9 - rank * 0.1) end end
	return votes, want
end
-- Extra spots to stand on besides tokens: falling coconuts, petals, blooms, snowflakes, and leaf or sparkle flowers.
function Quest.Special(want)
	if not next(want) then return nil end
	local tried = {}
	return function(zone, root)
		local best, bestDistance
		local function Offer(object, repeatAfter)
			local pos = object:GetPivot().Position
			if Farm.Inside(zone, pos) and (tried[object] or 0) < os.clock() then
				local distance = Move.Flat(pos, root.Position)
				if not bestDistance or distance < bestDistance then best, bestDistance = { object, pos, repeatAfter }, distance end
			end
		end
		for _, part in workspace.Particles:GetChildren() do
			if want.petals and part.Name == "PetalPart" and part:IsA("BasePart") then Offer(part, 1)
			elseif want.coconuts and part.Name == "WarningDisk" and part:IsA("BasePart") and part.Size.X > 20 and part.Size.X < 40 then Offer(part, 0) end
		end
		if not best and want.petals then for _, bloom in workspace.Happenings.PoppablePlants:GetChildren() do Offer(bloom, 0) end end
		if not best and want.snow then for _, flake in Quest.Snowflakes() do Offer(flake, 1) end end
		if not best and want.bursts then for part in Farm.bursts do Offer(part, 8) end end
		if not best then return nil end
		if bestDistance < 4 then tried[best[1]] = os.clock() + best[3] end
		return best[2]
	end
end

function Quest.Run()
	local view = Quest.Read()
	Quest.view = nil
	for _, entry in view.open do
		local act = ACTIONS[entry.task.Type]
		if act and (Quest.retry[entry.key] or 0) < os.clock() then
			local ok, acted = pcall(act, entry.task, entry.left, entry)
			if not ok then
				-- Only the failing task backs off; the other quests keep moving.
				Check()
				Quest.fails[entry.key] = (Quest.fails[entry.key] or 0) + 1
				Quest.retry[entry.key] = os.clock() + Logic.Backoff(Quest.fails[entry.key] + 4)
				Log(entry.quest, entry.task.Type, "failed:", acted)
				return
			elseif acted then
				Quest.fails[entry.key] = nil
				return
			end
		end
	end
	local votes, want = Quest.Votes(view.open)
	local field = Logic.PickField(votes, Quest.field) or Logic.PhaseField(Data.bees or 0)
	Quest.field = field
	if want.goo and Data.Item("Gumdrops") > 0 and (Quest.gooAt or 0) < os.clock() then
		Quest.gooAt = os.clock() + 15
		pcall(Quest.Use, "Gumdrops", field)
		Check()
	end
	local label = "Quests in " .. field
	Farm.Slice(field, CFG.FarmSlice, label, Quest.Special(want))
end

--============================== STICKERS ==============================
Wait()
-- Kept forever, on top of skins, vouchers, limited and Beesmas stickers. What quests ask for is added in Stickers.Read.
local KEEP_STICKERS = {}
for _, name in {
	"Dapper From Above", "Shining Star", "Black Star", "Cyan Star", "Walking Stick Nymph",
	"Shocked Hive Slot", "Tabby Scratch", "Tabby From Behind", "Diamond Cluster",
	"Scooper", "Rake", "Clippers", "Magnet", "Vacuum", "Super-Scooper", "Pulsar", "Electro-Magnet", "Scissors", "Honey Dipper", "Bubble Wand", "Scythe",
	"Golden Rake", "Spark Staff", "Porcelain Dipper", "Petal Wand", "Tide Popper", "Dark Scythe", "Gummyballer",
} do KEEP_STICKERS[name] = true end
function Logic.KeepSticker(def)
	if def.CosmeticType ~= "Sticker" or def.Limited or def.Beesmas or def.System or def.Test or KEEP_STICKERS[def.Name] then return true end
	for _, pattern in { " Star Sign$", " Painting$", " Fleuron$", " Stamp$", "%f[%a]Bee%f[%A]" } do if def.Name:find(pattern) then return true end end
	for _, source in def.DescSources or {} do if source:find("Beesmas", 1, true) then return true end end
	return false
end
-- One of each type the stack lacks is donated; every further copy is discarded. Placed stickers are left alone.
function Logic.StickerPlan(rows, inStack)
	local donate, discard, planned = nil, {}, {}
	for _, row in rows do
		if not row.placed and not row.keep then
			if inStack[row.name] or planned[row.name] then table.insert(discard, row)
			else planned[row.name], donate = true, donate or row end
		end
	end
	return donate, discard
end
do
	local function Keep(name, extra)
		local def = { Name = name, CosmeticType = "Sticker" }
		for key, value in extra or {} do def[key] = value end
		return Logic.KeepSticker(def)
	end
	assert(Keep("Leo Star Sign") and Keep("Flying Rad Bee") and Keep("Prism Painting") and Keep("Purple Fleuron") and Keep("Petal Wand"), "keep list")
	assert(Keep("Blowing Leaf", { CosmeticType = "Cub Skin" }) and Keep("Blowing Leaf", { Limited = true }) and Keep("Pea", { DescSources = { "Beesmas Feast" } }))
	assert(not Keep("Blowing Leaf") and not Keep("Standing Beekeeper"))
	local rows = { { name = "A" }, { name = "A" }, { name = "B" }, { name = "C", keep = true }, { name = "B", placed = true } }
	local donate, discard = Logic.StickerPlan(rows, { B = true })
	assert(donate == rows[1] and #discard == 2 and discard[1] == rows[2] and discard[2] == rows[3], "sticker plan")
end
local Stickers = { retry = setmetatable({}, { __mode = "k" }) }
function Stickers.Wants(name) return table.find(Config["Stickers"], name) ~= nil end
function Stickers.Hidden()
	local folder, _, _, root = workspace:FindFirstChild("HiddenStickers"), Move.Char()
	local best, distance
	for _, part in root and folder and folder:GetChildren() or {} do
		local click = part:FindFirstChildOfClass("ClickDetector")
		-- Distance 0 marks the ones that only show while the Sticker-Seeker is held.
		if click and click.MaxActivationDistance > 0 and (Stickers.retry[part] or 0) < os.clock() then
			local d = Move.Flat(part.Position, root.Position)
			if not best or d < distance then best, distance = part, d end
		end
	end
	return best
end
function Stickers.Read()
	if Stickers.view and os.clock() - Stickers.view.at < 10 then return Stickers.view end
	local data = Data.Get()
	local view = data.Stickers and M.Quests and M.StickerFile and M.StickerTypes and M.StickerStack and Value(function()
		local wanted, inStack, rows = {}, {}, {}
		-- Active quests and every event quest that can still be done, with the number of copies each one asks for.
		local active = {}
		for _, quest in data.Quests.Active do active[quest.Name] = true end
		for _, def in M.Quests:GetAllQuests() do
			if active[def.Name] or (def.Expiration or 0) > workspace:GetServerTimeNow() and not Quest.Completed(def.Name) then
				for _, task in def.Tasks or {} do
					local pack = task.Type == "Obtain To Give" and task.Pack
					if pack and pack.Category == "Sticker" then
						for i, name in type(pack.Type) == "table" and pack.Type or { pack.Type } do
							wanted[name] = math.max(wanted[name] or 0, tonumber(type(pack.Amount) == "table" and pack.Amount[i] or pack.Amount) or 1)
						end
					end
				end
			end
		end
		for _, id in M.StickerStack.GetStackData(data).IDs do
			local def = M.StickerTypes.GetByID(id)
			if def then inStack[def.Name] = true end
		end
		for _, list in { "Book", "Inbox" } do
			for _, raw in data.Stickers[list] do
				local file = M.StickerFile.FromData(raw)
				local def = file:GetTypeDef()
				if def then
					local needed = (wanted[def.Name] or 0) > 0
					if needed then wanted[def.Name] -= 1 end
					table.insert(rows, { name = def.Name, file = raw, inbox = list == "Inbox", placed = file:IsPlaced() or file:IsOnHive() or not def.StackBuffDesc,
						keep = needed or Logic.KeepSticker(def) })
				end
			end
		end
		return { rows = rows, inStack = inStack, offCooldown = M.StickerStack.IsOffCooldown(data), empty = M.Stickers and M.Stickers.PlayerStatsToFirstEmptyBookIndex(data) }
	end)
	Stickers.view = view or { rows = {}, inStack = {} } -- unreadable data means nothing is touched
	Stickers.view.at = os.clock()
	return Stickers.view
end
function Stickers.Next()
	local hidden = Stickers.Wants("Collect") and Stickers.Hidden()
	if hidden then return "collect", hidden end
	if (Stickers.offAt or 0) > os.clock() then return nil end
	local view = Stickers.Read()
	local donate, discard = Logic.StickerPlan(view.rows, view.inStack)
	if Stickers.Wants("Discard") and discard[1] then return "discard", discard end
	-- The inbox drops stickers after two days, so the ones worth having move into the book.
	if view.empty then for _, row in view.rows do if row.inbox and (row.keep or row == donate) then return "claim", row end end end
	if Stickers.Wants("Stack") and donate and not donate.inbox and view.offCooldown and (Stickers.stackAt or 0) < os.clock() and Mats.ToyReady("Sticker Stack", true) then return "stack", donate end
	return nil
end
function Stickers.Count()
	Stickers.view = nil
	local stickers = Data.Refresh().Stickers
	return #stickers.Book, #stickers.Inbox, #stickers.Stack.IDs
end
function Stickers.Run()
	local kind, what = Stickers.Next()
	if kind == "collect" then
		Stickers.retry[what] = os.clock() + 600
		Now("Collecting a hidden sticker")
		Net.Go(Place.At("a hidden sticker", what.Position, 15))
		for _ = 1, 3 do
			local click = what:FindFirstChildOfClass("ClickDetector")
			if click then fireclickdetector(click) end
			if WaitUntil(2, function() return not what.Parent end) then
				Stickers.view = nil
				Log("collected a hidden sticker")
				return
			end
		end
		error("a hidden sticker was not taken", 0)
	elseif not kind then
		return
	end
	Stickers.offAt = os.clock() + 600 -- a failure pauses the sticker book, success clears it
	local book, inbox, stack = Stickers.Count()
	if kind == "discard" then
		Now(("Discarding %d stickers already in the Sticker Stack"):format(#what))
		for _, row in what do
			Net.At(Place.Anywhere, "StickerDiscard", row.file, false)
			Log("discarded sticker", row.name)
		end
		Wait(1)
		local nowBook, nowInbox = Stickers.Count()
		if nowBook + nowInbox >= book + inbox then error("stickers were not discarded", 0) end
	elseif kind == "claim" then
		Now("Claiming sticker " .. what.name)
		local moved = Value(function()
			local stats = Data.Get()
			local book = stats.Stickers.Book
			-- The moved copy carries its slot number, and the server files the sticker under slot 0 without it.
			return M.Stickers.MoveStickerFromInboxToBook(stats, M.StickerFile.FromData(what.file), M.Stickers.PlayerStatsToFirstEmptyBookIndex(stats)) and book[#book]
		end)
		if not moved then error("sticker inbox changed", 0) end
		Net.At(Place.Anywhere, "StickerClaimFromInbox", moved)
		Wait(1)
		if Stickers.Count() <= book then error("the sticker was not claimed", 0) end
	else
		Now("Adding " .. what.name .. " to the Sticker Stack")
		Net.At(Place.Toy("Sticker Stack"), "StickerStackActivate", what.file)
		Wait(2)
		if select(3, Stickers.Count()) <= stack then error("the Sticker Stack did not take " .. what.name, 0) end
		Stickers.stackAt = os.clock() + 900 -- the stack takes one sticker per boost, and the boost shows up late in the player data
		Log("added sticker", what.name, "to the Sticker Stack")
	end
	Stickers.offAt = nil
end

--============================== PLAN ==============================
Wait()
local function Short(n)
	n = tonumber(n) or 0
	for _, unit in { { 1e15, "Qd" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		if math.abs(n) >= unit[1] then
			local text = ("%.1f"):format(math.floor(n / unit[1] * 10) / 10)
			return (text:gsub("%.0$", "")) .. unit[2]
		end
	end
	return tostring(math.floor(n))
end
App.Short = Short

local function EntryProgress(entry)
	local parts, sum, count = {}, 0, 0
	if entry.honey and entry.honey > 0 then
		sum += math.min(Data.Honey() / entry.honey, 1)
		count += 1
	end
	for key, need in entry.mats or {} do
		local have = Data.Item(key)
		sum += math.min(have / need, 1)
		count += 1
		if have < need then table.insert(parts, { ratio = have / need, text = ("%s (%s / %s)"):format(Plural(key), Short(have), Short(need)) }) end
	end
	table.sort(parts, function(a, b) return a.ratio > b.ratio end)
	return count > 0 and sum / count or 0, parts
end

function Eco.Plan()
	local cells = Hive.Snapshot()
	local buyable, blocked, waiting, badge = Eco.Scan()
	local slot, event = Eco.SlotStep(), Eco.NextEventBee()
	local plan = { buyable = buyable, blocked = blocked, slot = slot, event = event, missing = blocked and blocked.missing or {}, waiting = waiting, badge = badge }
	local gummy = Eco.GumdropGap(event)
	local speedUp = gummy and table.find(Config["Use Tickets"], "Blender") ~= nil
	if gummy then
		-- With all the fruit in hand it goes first, since tickets finish each order at once; else after the gear item that has the turn.
		table.insert(waiting, blocked and (next(gummy.fruit) or not speedUp) and 2 or 1, gummy)
		if not blocked then plan.missing = gummy.missing end
	end
	App.plan = plan
	plan.stage = Eco.Stage()
	local gift, tickets = Eco.TreatTarget(), Eco.FreeTickets(plan, speedUp and gummy)
	plan.jellyShort, plan.jellies = 0, 0
	if blocked then
		plan.jellyShort, plan.jellies = Mats.Jellies(blocked.missing)
		if not Mats.BlenderOpen() then plan.jellyShort = blocked.missing.RoyalJelly or 0 end -- no jellies for crafts that cannot start yet
		plan.craftable = Mats.BlenderDone() == nil and Mats.NextCraft(blocked.missing, nil, -math.huge) ~= nil
	end
	local ticketEvent = plan.stage == "gift" and event and event.key == "Ticket" and not event.ready and event or nil
	local pick, affordable = Logic.Decide(buyable and buyable.honey, slot and slot.honey, Data.Honey(), Eco.turn)
	plan.pick = pick

	-- Gear has the turn but waits for materials: honey goes into its crafts, and a slot is bought only if honey piles up anyway.
	local gathering = pick == "slot" and Eco.turn == "item" and blocked ~= nil
	local target = gathering and blocked or pick == "slot" and slot or buyable or blocked
	plan.nextName = target and target.name or "-"
	if pick and not gathering then
		App.status.goal = ("Saving Honey (%s / %s) for %s"):format(Short(Data.Honey()), Short(target.honey), target.name or "the next bee")
		App.status.goalPct = target.honey > 0 and math.min(Data.Honey() / target.honey, 1) or 1
	elseif blocked and plan.jellyShort > 0 and (plan.craftable or not next(blocked.missing, (next(blocked.missing))) and blocked.missing.RoyalJelly) then
		local honey = Eco.Cost({ Type = "RoyalJelly", Category = "Eggs", Amount = plan.jellyShort }) or 0
		App.status.goal = ("Saving Honey (%s / %s) for %d Royal Jelly: %s"):format(Short(Data.Honey()), Short(honey), plan.jellyShort, blocked.name)
		App.status.goalPct = honey > 0 and math.min(Data.Honey() / honey, 1) or 1
	elseif blocked or gummy then
		blocked = blocked or gummy
		local pct, parts = EntryProgress(blocked)
		local names = {}
		for i = 1, math.min(#parts, 2) do names[i] = parts[i].text end
		App.status.goal = ("Farming %s for %s"):format(#names > 0 and table.concat(names, " & ") or "Honey", blocked.name)
		App.status.goalPct = pct
	elseif ticketEvent then
		App.status.goal = ("Saving Tickets (%s / %s) for %s Bee"):format(Short(Data.Item("Ticket")), Short(ticketEvent.need), ticketEvent.name)
		App.status.goalPct = math.clamp(Data.Item("Ticket") / ticketEvent.need, 0, 1)
	elseif plan.stage == "gift" and gift and Data.Item("StarTreat") < 1 then
		local price = Eco.TicketPrice(STAR_TREAT)
		App.status.goal = ("Saving Tickets (%s / %s) for a Star Treat on %s Bee"):format(Short(math.max(tickets, 0)), Short(price), gift.name)
		App.status.goalPct = math.clamp(tickets / price, 0, 1)
	else
		local sum = 0
		for _, cell in cells do sum += math.min(cell.level, Config["Hive Level"]) end
		local pct = sum / (Blueprint.Bees * Config["Hive Level"])
		App.status.goal = pct >= 1 and plan.stage and not gift and not event and "Everything owned: farming honey and quests"
			or ("Levelling bees to %d (average %.1f)"):format(Config["Hive Level"], Data.average or 0)
		App.status.goalPct = pct
	end

	local function Action(name, fn) if not plan.action then plan.action, plan.actionName = fn, name end end
	local ownKey = (Eco.blocked.event or 0) < os.clock()
	local basic = (Eco.blocked.jelly or 0) < os.clock() and Eco.PlainBasic()
	if basic then Action("jelly", function() Eco.JellyBasic(basic) end) end
	if slot and slot.kind == "hatch" and (Eco.blocked.slot or 0) < os.clock() then
		Action("slot", function() Eco.PlaceBee(slot.egg) end)
	end
	if event and event.ready and ownKey then Action("event", function() Eco.GetEventBee(event) end) end
	local ticketBees = Hive.Has("Tabby") and Hive.Has("Photon")
	local maskNeedsEggs = false
	for _, entry in waiting do if entry.name == "Diamond Mask" and entry.missing.Diamond then maskNeedsEggs = true end end
	if ticketBees and maskNeedsEggs and table.find(Config["Use Tickets"], "Ticket Tent") and (Eco.blocked["diamond egg"] or 0) < os.clock() then
		local egg = { Type = "Diamond", Category = "Eggs", Amount = 1 }
		if tickets >= Eco.TicketPrice(egg) then Action("diamond egg", function() Eco.BuyWithTickets(egg) end) end
	end
	if gift and (Eco.blocked["star treat"] or 0) < os.clock() then
		local price = Eco.TicketPrice(STAR_TREAT)
		if Data.Item("StarTreat") > 0 then
			Action("star treat", function() Eco.UseStarTreat(gift) end)
		elseif ticketBees and not maskNeedsEggs and tickets >= price then
			Action("star treat", function() Eco.BuyWithTickets(STAR_TREAT) end)
		end
	end
	if plan.stage == "gift" and (Eco.blocked.tickets or 0) < os.clock() then
		local short = ticketEvent and ticketEvent.need - Data.Item("Ticket") or gift and Data.Item("StarTreat") < 1 and Eco.TicketPrice(STAR_TREAT) - tickets or 0
		local package = short > 0 and short < math.huge and Eco.TicketStep(short)
		if package then Action("tickets", function() Eco.BuyTickets(package) end) end
	end
	if affordable and pick == "item" then
		Action(buyable.name, function()
			Eco.Buy(buyable.package, buyable.shop)
			if not Eco.Owned(buyable.name) then error("purchase refused: " .. buyable.name, 0) end
			Log("bought", buyable.name)
			Eco.turn = "slot"
			local equipped = Data.Get().EquippedAccessories or {}
			local isWorn = false
			for _, worn in equipped do if worn == buyable.name then isWorn = true end end
			if (buyable.package.Category == "Accessory" and not isWorn)
				or (buyable.package.Category == "Collector" and Data.Get().EquippedCollector ~= buyable.name) then
				Net.At(Place.Shop(buyable.shop), "ItemPackageEvent", "Equip", { Type = buyable.name, Category = buyable.package.Category })
				Data.Refresh()
			end
		end)
	elseif affordable and pick == "slot" and (Eco.blocked.slot or 0) < os.clock() then
		Action("slot", function()
			local before = slot.kind == "egg" and Data.Item("Basic") or Data.slots
			Eco.Buy(slot.package, slot.shop)
			Hive.Snapshot()
			local after = slot.kind == "egg" and Data.Item("Basic") or Data.slots
			if after <= before then error("purchase refused: " .. slot.name, 0) end
			Log("bought", slot.name)
			if slot.kind == "egg" then Eco.PlaceBee("Basic") Eco.turn = "item" end
		end)
	end
	-- The jellies the next gear item needs, directly or inside its materials. A big order waits until cheaper purchases are done.
	if plan.jellyShort > 0 and (Eco.blocked["royal jelly"] or 0) < os.clock() then
		local floor = Mats.RJFloor()
		if plan.jellyShort > 100 then floor = math.max(floor, buyable and buyable.honey or 0, slot and slot.honey or 0) end
		local have, amount = Data.Item("RoyalJelly"), math.min(plan.jellyShort, 1000)
		while amount > 0 and not Eco.CanGetRJ(have + amount, floor) do amount //= 2 end
		if amount >= math.min(plan.jellyShort, 10) then
			Action("royal jelly", function()
				Now(("Buying %d Royal Jelly for %s"):format(amount, plan.blocked.name))
				if not Eco.EnsureRJ(have + amount, floor) then error("not enough honey for Royal Jelly", 0) end
				Log("bought", amount, "Royal Jelly for", plan.blocked.name)
			end)
		end
	end
	if (Eco.blocked.blender or 0) < os.clock() then
		local done = Mats.BlenderDone()
		if done then
			Action("blender", Mats.Collect)
		elseif done == false and speedUp and Data.Get().BlenderState.Recipe == event.key and Data.Item("Ticket") > 0 then
			Action("blender", Mats.SpeedUp)
		elseif done == nil and next(plan.missing) then
			local key, count, recipe, forGummy, kept
			local reserved = plan.blocked and table.clone(plan.blocked.mats)
			if reserved then reserved.RoyalJelly = plan.jellies end
			local laterFloor = math.max(Mats.RJFloor(), plan.blocked and plan.blocked.honey or 0, buyable and buyable.honey or 0)
			for _, entry in waiting do
				-- Items further down the list buy jellies only with honey beyond the price of the first one.
				local later = entry ~= blocked
				kept = later and plan.jellies or nil
				-- Gumdrops for the Gummy Bee are blended only once there is fruit for all of them.
				if entry ~= gummy or not next(gummy.fruit) then
					key, count, recipe = Mats.NextCraft(entry.missing, later and reserved or nil, later and laterFloor or nil)
				end
				if key then forGummy = entry == gummy break end
			end
			if key then
				Action("blender", function()
					Mats.Craft(key, count, recipe, nil, kept)
					if forGummy then Wait(1) Mats.SpeedUp() end
				end)
			end
		end
	end
	local toy = Mats.NextToy()
	if toy then Action("toy", function() Mats.UseToy(toy) end) end
	if (Eco.blocked["memory match"] or 0) < os.clock() and Quest.NextMatch() then Action("memory match", Quest.MemoryMatch) end
	local vial = Mats.VialNeeded(plan.missing)
	if vial then Action("vial", function() Mats.Condense(vial) end) end
	if (Eco.blocked.level or 0) < os.clock() and Level.Ready() then Action("level", Level.Run) end
	return plan
end

--============================== HIVE COMBOS ==============================
Wait()
-- The combos, their shapes and their placements all come from the game's own HiveCombos module.
local Combo = { roster = nil, retry = 0, pending = {}, rolls = {}, used = 0 }
function Combo.Roster()
	if not Combo.roster then
		local module = ReplicatedStorage:FindFirstChild("HiveCombos")
		local ok, result = Secure(require, module)
		if ok and type(result) == "table" then Combo.roster = result end
	end
	return Combo.roster
end
-- The listed combos as the game defines them, in config order.
function Combo.Listed()
	local game_, list = Combo.Roster(), {}
	if not game_ or #Config["Hive Combo"] == 0 then return list end
	for _, wanted in Config["Hive Combo"] do
		local found
		for _, def in Value(game_.GetAll) or {} do
			if def.Name:lower() == wanted:lower() or tostring(def.PlainName):lower() == wanted:lower() then found = def break end
		end
		if found then table.insert(list, found)
		elseif not Combo.pending[wanted] then Combo.pending[wanted] = true Log("hive combo not known:", wanted) end
	end
	return list
end
-- Slot indexes of listed combos the server reports as active.
function Combo.Locked()
	local locked = {}
	local listed = Combo.Listed()
	for _, entry in (Data.Get().HiveCombos or {}).Active or {} do
		for _, def in listed do
			for _, place in def.Name == entry.Name and def.Placements or {} do
				if place.X == entry.X and place.Y == entry.Y then
					for _, slot in place.Slots do locked[(slot[2] - 1) * 5 + slot[1]] = def.Name end
				end
			end
		end
	end
	return locked
end
function Combo.IsActive(name)
	for _, entry in (Data.Get().HiveCombos or {}).Active or {} do
		if entry.Name == name then return true end
	end
	return false
end
-- wanted: { {column, row, type, Gifted} }. placements: { {Slots = { {column, row} }} } in the same order.
-- Returns the cheapest placement on unlocked, free slots, and the swaps that fill it.
function Logic.ComboPlan(cells, wanted, placements, unlocked, locked)
	local at = {}
	for _, cell in cells do at[cell.index] = cell end
	local function Fits(cell, want) return cell ~= nil and cell.name == want[3] and (not want.Gifted or cell.gifted == true) end
	local best
	for _, place in placements do
		local used, keep, open, swaps = {}, {}, true, {}
		for i, slot in place.Slots do
			local index = (slot[2] - 1) * 5 + slot[1]
			if index > unlocked or locked[index] then open = false break end
			if Fits(at[index], wanted[i]) then keep[index] = true end
		end
		for i, slot in open and place.Slots or {} do
			local index = (slot[2] - 1) * 5 + slot[1]
			if not keep[index] then
				local source
				for _, cell in cells do
					if not used[cell.index] and not keep[cell.index] and not locked[cell.index] and Fits(cell, wanted[i]) then source = cell break end
				end
				if not source then open = false break end
				used[source.index] = true
				table.insert(swaps, { from = source.index, to = index })
			end
		end
		if open and (not best or #swaps < #best.swaps) then best = { place = place, swaps = swaps } end
	end
	return best
end
do
	local cells = { { index = 1, name = "A" }, { index = 2, name = "B" }, { index = 3, name = "C" }, { index = 7, name = "A", gifted = true } }
	local wanted = { { 1, 1, "A" }, { 2, 1, "B" } }
	local places = { { Slots = { { 3, 1 }, { 2, 1 } } }, { Slots = { { 1, 1 }, { 2, 1 } } } }
	local plan = Logic.ComboPlan(cells, wanted, places, 10, {})
	assert(plan.place == places[2] and #plan.swaps == 0, "a finished placement costs nothing")
	plan = Logic.ComboPlan(cells, wanted, places, 10, { [1] = true })
	assert(plan.place == places[1] and plan.swaps[1].from == 7 and plan.swaps[1].to == 3, "locked slots stay untouched")
	assert(Logic.ComboPlan(cells, { { 1, 1, "D" }, { 2, 1, "B" } }, places, 10, {}) == nil)
end
-- How many of each type a combo still lacks, outside the slots other combos hold.
function Combo.Missing(cells, def, locked)
	local need = {}
	for _, want in def.Slots do need[want[3]] = (need[want[3]] or 0) + 1 end
	for _, cell in cells do
		if not locked[cell.index] and (need[cell.name] or 0) > 0 then need[cell.name] -= 1 end
	end
	for name, count in need do if count <= 0 then need[name] = nil end end
	return need
end
-- Slots nothing may reroll: the configured ones, active combos, and bees a listed combo is collecting.
function Hive.Protected()
	local list = table.clone(CFG.ProtectedSlots)
	if #Config["Hive Combo"] == 0 then return list end
	local locked = Combo.Locked()
	local cells = Hive.Snapshot()
	for _, def in Combo.Listed() do
		if not Combo.IsActive(def.Name) then
			local need = {}
			for _, want in def.Slots do need[want[3]] = (need[want[3]] or 0) + 1 end
			for _, cell in cells do
				if not locked[cell.index] and (need[cell.name] or 0) > 0 then need[cell.name] -= 1 locked[cell.index] = def.Name end
			end
		end
	end
	for index in locked do table.insert(list, index) end
	return list
end
local SWAPPER = { Category = "Eggs", Type = "Slot-Swapper", Amount = 1 }
function Combo.Swapper()
	if Data.Item("Slot-Swapper") > 0 then return true end
	local _, mats = Eco.Cost(SWAPPER)
	local price = mats and mats.Ticket
	if not price or price > CFG.MaxSlotSwapperTicketPrice or Data.Item("Ticket") - price < CFG.SlotSwapperReserve + (App.hold.Ticket or 0) then return false end
	Eco.Buy(SWAPPER, "Mountaintop")
	return Data.Item("Slot-Swapper") > 0
end
-- False when the combo waits on something rolling Royal Jelly cannot give: an event bee, or a gifted copy.
function Combo.Possible(cells, def)
	local missing, gifted = Combo.Missing(cells, def, Combo.Locked()), {}
	for name in missing do if BeeInfo(name).Rarity == "Event" then return false end end
	for _, want in def.Slots do if want.Gifted then gifted[want[3]] = (gifted[want[3]] or 0) + 1 end end
	for _, cell in cells do if cell.gifted and gifted[cell.name] then gifted[cell.name] -= 1 end end
	for _, count in gifted do if count > 0 then return false end end
	return true
end
-- The first listed combo that can be worked on now: "swap" with a plan, or "roll" with a victim.
function Combo.Next()
	local cells = Hive.Snapshot()
	if (Data.slots or 0) < 35 or (Data.average or 0) < 8 then return nil end
	local locked = Combo.Locked()
	for _, index in CFG.ProtectedSlots do locked[index] = locked[index] or true end
	for _, def in Combo.Listed() do
		if not Combo.IsActive(def.Name) and Combo.Possible(cells, def) then
			local missing = Combo.Missing(cells, def, Combo.Locked())
			if not next(missing) then
				-- Protected slots may be swapped, since a swap keeps the bee, but active combos may not.
				local plan = Config["Auto Slot Swap"] and Logic.ComboPlan(cells, def.Slots, def.Placements, Data.slots, Combo.Locked())
				if plan and #plan.swaps > 0 then
					local _, mats = Eco.Cost(SWAPPER)
					local price = mats and mats.Ticket
					if Data.Item("Slot-Swapper") > 0 or price and price <= CFG.MaxSlotSwapperTicketPrice
						and Data.Item("Ticket") - price >= CFG.SlotSwapperReserve + (App.hold.Ticket or 0) then
						return "swap", def, plan
					end
				end
			elseif Config["Build Hive"] and Data.Item("RoyalJelly") > Eco.KeptRJ() and Combo.used < CFG.MaxRJPerRun then
				local protected = Hive.Protected()
				for _, cell in cells do
					if not cell.gifted and cell.rarity ~= "Event" and cell.rarity ~= "Mythic" and not table.find(protected, cell.index)
						and (Combo.rolls[cell.index] or 0) < CFG.MaxRJPerSlotAttempt then
						return "roll", def, cell
					end
				end
			end
		end
	end
	return nil
end
function Combo.Run()
	local kind, def, target = Combo.Next()
	Combo.retry = os.clock() + 5
	if kind == "roll" then
		Builder.Roll(target)
		Combo.rolls[target.index] = (Combo.rolls[target.index] or 0) + 1
		Combo.used += 1
		Data.Refresh()
		Combo.retry = 0
	elseif kind == "swap" then
		local swap = target.swaps[1]
		if not Combo.Swapper() then Combo.retry = os.clock() + 300 return end
		Now(("Swapping slots for %s"):format(tostring(def.PlainName)))
		local function At(index) return (index - 1) % 5 + 1, (index - 1) // 5 + 1 end
		local x1, y1 = At(swap.from)
		local x2, y2 = At(swap.to)
		local ok, why = Net.At(Place.Hive(), "SwapHiveSlots", x1, y1, x2, y2)
		Wait(1)
		Data.Refresh()
		if ok ~= true then Combo.retry = os.clock() + 300 error("slot swap refused: " .. tostring(why), 0) end
		Combo.retry = 0
		if Combo.IsActive(def.Name) then Log("hive combo active:", def.PlainName) end
	end
end

--============================== BEESMAS 2026 ==============================
Wait()
local Season = { runeAt = 0, lobs = {} }
local ANOMALIES = { BambooMinigame = "Bamboo Field", SunflowerBeamsAnomaly = "Sunflower Field", BrambleAnomaly = "Rose Field" }
local ANOMALY_SWITCH = { BambooMinigame = "AutoBambooShoots", SunflowerBeamsAnomaly = "AutoSunflowerBeams", BrambleAnomaly = "AutoRosebudBrambles" }
function Season.Anomaly()
	local happenings = workspace:FindFirstChild("Happenings")
	for name, field in ANOMALIES do
		local folder = happenings and happenings:FindFirstChild(name)
		if folder and #folder:GetChildren() > 0 then return name, folder, field end
	end
	return nil
end
function Season.Shards()
	if not Season.actives then
		local ok, module = Secure(require, ReplicatedStorage:FindFirstChild("PlayerActives"))
		Season.actives = ok and module or nil
	end
	local item = Season.actives and Value(Season.actives.Get, "Rune Shards")
	return item and tonumber(Value(item.CountFetch, Data.Get())) or 0
end
function Season.Ready()
	local name = Season.Anomaly()
	if name then return CFG[ANOMALY_SWITCH[name]] end
	return CFG.AutoUseRuneShards and os.clock() > Season.runeAt and Mats.FieldOpen(CFG.RuneShardField) and Season.Shards() > 0
end
function Season.Summon()
	local remote = EventsFolder:FindFirstChild("RuneShardsEvent")
	-- The game may ask before spending; this answers the question for this one use.
	local heard = remote and remote.OnClientEvent:Connect(function(action, id)
		if action == "Ask" and type(id) == "string" then remote:FireServer("Confirm", id) end
	end)
	Season.runeAt = os.clock() + 250
	Now("Using Rune Shards in " .. CFG.RuneShardField)
	local ok, err = pcall(function()
		Net.At(Place.Field(CFG.RuneShardField), "PlayerActivesCommand", { Name = "Rune Shards" })
		WaitUntil(8, Season.Anomaly)
	end)
	if heard then heard:Disconnect() end
	Gui.ClosePopups()
	if not ok then error(err, 0) end
end
local function Spot(object)
	return object:GetAttribute("Pos") or (object:IsA("PVInstance") and object:GetPivot().Position) or nil
end
-- One step of each anomaly. The game's own listener reports landings and scores to the server.
local STEP = {
	BambooMinigame = function(folder)
		for _, shoot in folder:GetChildren() do
			local platform = shoot:FindFirstChild("Platform")
			if platform and shoot:GetAttribute("Solid") == true and shoot:GetAttribute("Locked") ~= true then
				Move.Walk(platform.Position, 3, 3)
				local _, hum = Move.Need()
				hum.Jump = true
				Wait(0.6)
				return
			end
		end
		Wait(0.3)
	end,
	SunflowerBeamsAnomaly = function(folder)
		local _, hum, root = Move.Need()
		local good, best, bad = nil, math.huge, {}
		for _, beam in folder:GetChildren() do
			local pos = beam:GetAttribute("Pos")
			if pos then
				if (beam:GetAttribute("Good") or 1) >= 0.5 then
					local distance = Move.Flat(root.Position, pos)
					if distance < best then good, best = pos, distance end
				else table.insert(bad, { pos = pos, radius = beam:GetAttribute("Radius") or 13.5 }) end
			end
		end
		for _, beam in bad do
			if Move.Flat(root.Position, beam.pos) < beam.radius + 3 then
				local away = (root.Position - beam.pos) * V3(1, 0, 1)
				hum:MoveTo(beam.pos + (away.Magnitude > 0.1 and away.Unit or V3(1, 0, 0)) * (beam.radius + 6))
				Wait(0.2)
				return
			end
		end
		if good then hum:MoveTo(V3(good.X, root.Position.Y, good.Z)) end
		Wait(0.2)
	end,
	BrambleAnomaly = function(folder)
		local _, _, root = Move.Need()
		local pick, score
		for _, object in folder:GetDescendants() do
			if object:GetAttribute("BrambleID") then
				local pos = Spot(object)
				if pos then
					local value = Move.Flat(root.Position, pos) - (object:GetAttribute("Writhing") and 2000 or object:GetAttribute("Tenacious") and 1000 or 0)
					if not score or value < score then pick, score = pos, value end
				end
			end
		end
		if pick then Move.Walk(pick, 2, 5) end
		Wait(0.4)
	end,
}
function Season.Run()
	local name, folder, field = Season.Anomaly()
	if not name then Season.Summon() return end
	local zone = Farm.Zone(field)
	App.status.field, Farm.field = field, field
	local _, _, root = Move.Need()
	if not Farm.Inside(zone, root.Position) then Move.GoTo(zone.Position, 15) end
	Now("Playing the " .. field .. " anomaly")
	local stop = os.clock() + 120
	Farm.digging = true
	while folder.Parent and #folder:GetChildren() > 0 and os.clock() < stop do
		local _, hum = Move.Need()
		if hum.Health < hum.MaxHealth * 0.45 then Farm.Heal(hum) break end
		STEP[name](folder)
	end
	Farm.digging = false
	Farm.Loot(zone.Position, zone.Size.Magnitude / 2, 10)
end
-- Gift Boxes open once their decoration requirement is met, and cost nothing.
function Season.GiftBox()
	for _, toy in GameRefs.Workspace.Toys:GetChildren() do
		local placeType = toy:FindFirstChild("PlaceType")
		if toy.Name:find("Gift Box", 1, true) and toy:FindFirstChild("Requirements") and not toy:FindFirstChild("CostAmount")
			and (not placeType or placeType.Value == "Main") and Mats.ToyReady(toy.Name, true) then
			return toy.Name
		end
	end
	return nil
end
-- Lobbed ability spheres: the client is told where each one will land.
do
	local remote = EventsFolder:FindFirstChild("LocalFX")
	if remote and CFG.AutoCatchLobs then
		Root:Add(remote.OnClientEvent:Connect(function(name, lob)
			if name ~= "Lob" or type(lob) ~= "table" then return end
			if lob.Caught then Season.lobs[lob.Caught] = nil
			elseif lob.ID and typeof(lob.Goal) == "Vector3" then Season.lobs[lob.ID] = { pos = lob.Goal, untilAt = os.clock() + 3 } end
		end))
	end
end
function Season.Lob(root, near)
	local best, distance
	for id, lob in Season.lobs do
		if os.clock() > lob.untilAt or Move.Flat(root.Position, lob.pos) < 3 then Season.lobs[id] = nil
		elseif near(lob.pos) then
			local d = Move.Flat(root.Position, lob.pos)
			if d < 40 and (not best or d < distance) then best, distance = lob.pos, d end
		end
	end
	return best
end
Farm.Lob = Season.Lob

--============================== SCHEDULER ==============================
Wait()

local codeTried = {}
local function NextCode()
	local redeemed = Data.Get().Codes or {}
	for _, code in Blueprint.Codes do
		local lower = code:lower()
		if not codeTried[code] and not table.find(redeemed, lower) and not table.find(redeemed, code) and not redeemed[lower] and not redeemed[code] then
			return code
		end
	end
	return nil
end

local planterPlan
local Jobs = {
	{
		name = "Safety", priority = -1, duringPopStar = true,
		Ready = function()
			local loading = GameRefs.Gui.Loading
			return not Move.Char() or (loading ~= nil and loading.Visible) or App.stuck == true
		end,
		Run = function()
			Farm.digging = false
			if App.stuck then
				App.stuck = false
				local _, _, root = Move.Char()
				if root then Now("Unsticking") Move.Tween(root.Position + V3(0, 25, 0)) return end
			end
			Now("Waiting for the character")
			Farm.sprinklerField = nil
			WaitUntil(30, function()
				local loading = GameRefs.Gui.Loading
				return Move.Char() and not (loading and loading.Visible)
			end)
			Wait(1)
		end,
	},
	{ name = "Hive claim", priority = 0, Ready = function() return LP:FindFirstChild("Honeycomb") == nil end, Run = Hive.Claim },
	{
		name = "Codes", Ready = function() return NextCode() ~= nil end,
		Run = function()
			local code = NextCode()
			codeTried[code] = true
			Now("Redeeming code " .. code)
			Net.At(Place.Anywhere, "PromoCodeEvent", code)
			Wait(1.5)
			Data.Refresh()
		end,
	},
	{
		name = "Bosses", Ready = function() return Combat.Rogue() ~= nil or Combat.NextBoss() ~= nil end,
		Run = function() Combat.Fight(Combat.Rogue() or Combat.NextBoss()) end,
	},
	{
		name = "Planters",
		Ready = function() planterPlan = Planters.Plan(App.plan and App.plan.missing) return planterPlan ~= nil end,
		Run = function() Planters.Run(planterPlan) end,
	},
	{ name = "Stickers", Ready = function() return Stickers.Next() ~= nil end, Run = Stickers.Run },
	{ name = "Gifted Basic Bee", Ready = GiftedBasic.Ready, Run = GiftedBasic.Run },
	{ name = "Field events", Ready = function() return not (App.plan and App.plan.stage == "push") and Events.Next() ~= nil end, Run = Events.Run },
	{
		name = "Economy", Ready = function() return Eco.Plan().action ~= nil end,
		Run = function()
			local plan = App.plan
			local ok, err = pcall(plan.action)
			if not ok then
				-- Only the failing step backs off; the rest of the economy keeps running.
				Eco.fails = Eco.fails or {}
				Eco.fails[plan.actionName] = (Eco.fails[plan.actionName] or 0) + 1
				Eco.blocked[plan.actionName] = os.clock() + math.max(30, Logic.Backoff(Eco.fails[plan.actionName] + 3))
				Data.Refresh()
				error(("%s: %s"):format(plan.actionName, tostring(err)), 0)
			elseif Eco.fails then
				Eco.fails[plan.actionName] = nil
			end
		end,
		stepBackoff = true,
	},
	{ name = "Hive Builder", Ready = Builder.Ready, Run = Builder.Run },
	{ name = "Gifted types", Ready = Discover.Ready, Run = Discover.Run },
	{ name = "Blue HQ", Ready = function() return BlueHQ.Pick() ~= nil end, Run = BlueHQ.Run },
	{
		name = "Quest turn-in", Ready = function() return Quest.NextTurnIn(Quest.Read()) ~= nil end,
		Run = function()
			local npc = Quest.NextTurnIn(Quest.Read())
			Quest.view = nil
			if not npc or not Quest.Talk(npc) then return end
			-- The next quest of the same giver is taken on the same visit.
			Wait(3)
			Quest.view = nil
			if Quest.NextTalk(Quest.Read(), npc) then Quest.Talk(npc) end
			Quest.view = nil
		end,
	},
	{ name = "Anomalies", Ready = Season.Ready, Run = Season.Run },
	{ name = "Hive Combo", Ready = function() return os.clock() > Combo.retry and #Config["Hive Combo"] > 0 and Combo.Next() ~= nil end, Run = Combo.Run },
	{
		name = "Gift boxes", Ready = function() return CFG.AutoOpenGiftBoxes and Season.GiftBox() ~= nil end,
		Run = function()
			local name = Season.GiftBox()
			if name then Mats.UseToy(name) end
		end,
	},
	-- Taking a quest is one short trip, so by default it goes before shopping, field events and the quest work itself.
	{
		name = "Quest givers", Ready = function() return Quest.NextTalk(Quest.Read()) ~= nil end,
		Run = function()
			local npc = Quest.NextTalk(Quest.Read())
			Quest.view = nil
			if npc then Quest.Talk(npc) end
		end,
	},
	{
		name = "Quests",
		-- Quest fields and gear materials take turns of two minutes.
		Ready = function() return not (os.clock() % 240 >= 120 and App.plan and next(App.plan.missing)) and #Quest.Read().open > 0 end,
		Run = Quest.Run,
	},
	{
		name = "Farm", priority = math.huge, duringPopStar = true, Ready = function() return true end,
		Run = function()
			if Farm.Popping() and Farm.field then Farm.Slice(Farm.field, CFG.FarmSlice, "Popping bubbles in " .. Farm.field) return end
			local plan, field = App.plan, Logic.PhaseField(Data.bees or 0)
			local push = plan and plan.stage == "push" -- only honey counts, so the listed field and nothing else
			if not push and plan and next(plan.missing) then
				-- The first waiting item with something to gather decides the field.
				local best, bestShort
				for _, entry in plan.waiting do
					for key, short in Mats.Raw(entry.missing) do
						for _, candidate in RAW_FIELDS[key] or {} do
							if Mats.FieldOpen(candidate) then
								if not bestShort or short > bestShort then best, bestShort = candidate, short end
								break
							end
						end
					end
					if best then break end
				end
				-- Materials and the badge a shop item asks for take turns of four minutes.
				field = plan.badge and (not best or os.clock() % 480 < 240) and Quest.BadgeField(plan.badge) or best or Mats.BoostedField() or field
			elseif not push then
				field = plan and plan.badge and Quest.BadgeField(plan.badge) or Mats.BoostedField() or field
			end
			Farm.Slice(field, CFG.FarmSlice)
		end,
	},
}
-- Safety, the hive claim and farming carry their own priority. The rest follows PRIORITIES.
for _, job in Jobs do
	job.priority = job.priority or table.find(PRIORITIES, job.name)
	assert(job.priority, "no priority for " .. job.name)
end
table.sort(Jobs, function(a, b) return a.priority < b.priority end)

local function JobReady(job)
	if (job.retryAt or 0) > os.clock() or Farm.Popping() and not job.duringPopStar then return false end
	local ok, ready = pcall(job.Ready)
	if not ok then
		Log(job.name, "check failed:", ready)
		job.retryAt = os.clock() + 30
	end
	return ok and ready
end
function App.Preempt(name)
	for _, job in Jobs do
		if job.name == name then return false end
		if JobReady(job) then return true end
	end
	return false
end
-- True when a finished quest should interrupt the running job. The stats are fetched anew every 10 seconds for it.
function App.TurnInDue()
	for _, job in Jobs do
		if job == App.running then return false end
		if job.name == "Quest turn-in" then
			if os.clock() - (Quest.freshAt or 0) > 10 then
				Quest.freshAt = os.clock()
				Data.Refresh()
				Quest.view = nil
			end
			return JobReady(job)
		end
	end
	return false
end

local function Scheduler()
	Data.Refresh()
	Hive.Snapshot()
	if CFG.OnlyUI then return end
	while App.alive do
		if not CFG.Enabled then
			Now("Paused")
			task.wait(0.5)
		else
			local ran = false
			for _, job in Jobs do
				if JobReady(job) then
					App.status.job, App.running = job.name, job
					local ok, err = pcall(job.Run)
					Farm.digging = false
					Move.Release()
					if ok then
						job.fails = 0
					elseif App.alive then
						Log(job.name, "failed:", err)
						job.fails = (job.fails or 0) + 1
						job.retryAt = os.clock() + (job.stepBackoff and 1 or Logic.Backoff(job.fails))
					end
					ran = true
					break
				end
			end
			task.wait(ran and 0.05 or 0.5)
		end
	end
end

--============================== BACKGROUND ==============================
Wait()
local function Background(interval, fn)
	Root:Add(task.spawn(function()
		local fails = 0
		while App.alive do
			local ok = pcall(fn)
			fails = ok and 0 or fails + 1
			task.wait(math.max(interval, ok and 0 or Logic.Backoff(fails)))
		end
	end))
end

if CFG.AntiAFK then
	Root:Add(LP.Idled:Connect(function()
		pcall(function()
			local user = game:GetService("VirtualUser")
			user:CaptureController()
			user:ClickButton2(Vector2.new())
		end)
	end))
end
if CFG.FPSCap > 0 and setfpscap then
	pcall(setfpscap, CFG.FPSCap)
	Root:Add(function() setfpscap(60) end)
end
if Config["CPU Saver"] then
	-- Effects are only switched off, because game scripts still index them. Leaf and sparkle bursts are quest targets.
	local muted = setmetatable({}, { __mode = "k" })
	local function Mute(d)
		if (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
			or d:IsA("Light") or d:IsA("PostEffect") or d:IsA("Clouds") or d:IsA("Highlight")) and d.Enabled then
			muted[d] = true
			d.Enabled = false
		end
	end
	Root:Add(function() for d in muted do pcall(function() d.Enabled = true end) end end)

	-- Bees and drifting effects are taken out of the world instead of destroyed, because the game keeps moving them by reference.
	local DRIFTING = { ["Smoke Puff"] = true, Ripple = true, SporeCloud = true, TailSeg1 = true, TailSeg2 = true }
	local detached = setmetatable({}, { __mode = "k" })
	local function Detach(d)
		local parent = d.Parent
		if not parent then return end
		detached[d] = parent
		d.Parent = nil
	end
	Root:Add(function()
		for d, parent in detached do pcall(function() if parent.Parent then d.Parent = parent end end) end
	end)
	local function DetachIn(name, wanted)
		local folder = workspace:FindFirstChild(name)
		if not folder then return end
		local function Offer(d) if App.alive and (not wanted or wanted[d.Name]) then pcall(Detach, d) end end
		Root:Add(folder.ChildAdded:Connect(function(d) task.defer(Offer, d) end))
		for _, d in folder:GetChildren() do Offer(d) end
	end

	-- For things this script or the game still reads, such as a token's picture, its transparency or a mark's size.
	-- LocalTransparencyModifier stops the drawing and changes none of those.
	local function Hide(d, amount)
		if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = amount end
	end
	local function HideIn(folder, wanted)
		if not folder then return end
		local function Offer(d) if App.alive and (not wanted or wanted(d)) then pcall(Hide, d, 1) end end
		Root:Add(folder.DescendantAdded:Connect(Offer))
		for _, d in folder:GetDescendants() do Offer(d) Breathe() end
		Root:Add(function() for _, d in folder:GetDescendants() do pcall(Hide, d, 0) end end)
	end
	local function HidePlayer(player)
		if player == LP then return end
		local function Body(character)
			local function Offer(d)
				if not App.alive then return end
				pcall(Hide, d, 1)
				if d:IsA("Humanoid") then d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
			end
			character.DescendantAdded:Connect(Offer) -- ends with the character
			for _, d in character:GetDescendants() do Offer(d) end
		end
		Root:Add(player.CharacterAdded:Connect(Body))
		if player.Character then Body(player.Character) end
	end

	-- Pictures and materials of everything that stays: monsters, bears, toys, shops, ground. They return on rejoin.
	-- The hives and the cave are left alone, and tokens, marks and balloons have their own switches.
	local function Flatten(d)
		if not (d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("FileMesh") or d:IsA("BasePart")) or d:IsA("Terrain") then return end
		if d:FindFirstAncestor(LP.Name) then return end
		for _, name in { "Honeycombs", "Cave", "Collectibles", "Flowers", "Particles", "Balloons" } do
			local folder = workspace:FindFirstChild(name)
			if folder and d:IsDescendantOf(folder) then return end
		end
		if d:IsA("Decal") then Hide(d, 1)
		elseif d:IsA("SurfaceAppearance") then task.defer(d.Destroy, d) -- not while it is still being added
		elseif d:IsA("FileMesh") then d.TextureId = ""
		else
			d.Material = Enum.Material.SmoothPlastic
			if d:IsA("MeshPart") then d.TextureID = "" end
		end
	end

	-- Other players lose accessories, clothes, face and animations. Nobody but this player keeps animating.
	local function Stranger(d)
		local model = d:FindFirstAncestorOfClass("Model")
		return model ~= nil and model ~= LP.Character and Players:GetPlayerFromCharacter(model) ~= nil
	end
	local function Strip(d)
		if d:IsA("Animator") then
			if d:FindFirstAncestor(LP.Name) then return end
			for _, track in d:GetPlayingAnimationTracks() do track:Stop(0) end
			local played -- ends with the Animator or the script
			played = d.AnimationPlayed:Connect(function(track) if App.alive then track:Stop(0) else played:Disconnect() end end)
		elseif (d:IsA("Accessory") or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("CharacterMesh")) and Stranger(d) then
			d:Destroy()
		end
	end
	Root:Add(workspace.DescendantAdded:Connect(function(d)
		pcall(Mute, d)
		if App.alive then pcall(Flatten, d) end
		if d:IsA("Animator") or d:IsA("Accessory") or d:IsA("Clothing") then task.defer(function() if App.alive then pcall(Strip, d) end end) end
	end))

	local Lighting = Service("Lighting")
	local shadows, fog = Lighting.GlobalShadows, Lighting.FogEnd
	Lighting.GlobalShadows, Lighting.FogEnd = false, 1e9
	Root:Add(function() Lighting.GlobalShadows, Lighting.FogEnd = shadows, fog end)
	pcall(function()
		local rendering = settings().Rendering
		local quality = rendering.QualityLevel
		rendering.QualityLevel = Enum.QualityLevel.Level01
		Root:Add(function() rendering.QualityLevel = quality end)
	end)

	-- Scenery is deleted, except any part under or around a place the script stands, lands or fights.
	local SCENERY = {
		"Decorations", "FieldDecos", "Leaderboards", "ClassicMinigame", "RoboBearBooth", "RetroEvent",
		"Noob Bear", "Top Bear", "Pro Bear", "OnettNPC", "BearShop1", "Badge Guild", "Paths", "Faces", "Frogs",
		"Gadgets", "Wind Shrine Model", "Red Portal Destination Model", "Blue Portal Destination Model", "Frame", "LadderRBC", "Model",
	}
	local KEEP_NAMES = { MainGround = true, CloverFieldWallDoor = true, SpawnLocation = true } -- game scripts look these up
	Root:Add(task.spawn(function()
		local removed = 0
		local function Remove(d)
			d:Destroy()
			removed += 1
		end
		for _, d in Lighting:GetChildren() do pcall(Mute, d) end
		-- What moves and piles up goes first, because it costs the most.
		DetachIn("Bees")
		HideIn(workspace:FindFirstChild("NPCBees"))
		local particles = workspace:FindFirstChild("Particles")
		DetachIn("Particles", DRIFTING)
		HideIn(particles)
		HideIn(GameRefs.Workspace.Collectibles)
		HideIn(workspace:FindFirstChild("Balloons"))
		Root:Add(Players.PlayerAdded:Connect(HidePlayer))
		for _, player in Players:GetPlayers() do HidePlayer(player) end
		Root:Add(function()
			for _, player in Players:GetPlayers() do
				for _, d in player ~= LP and player.Character and player.Character:GetDescendants() or {} do pcall(Hide, d, 0) end
			end
		end)
		for _, d in workspace:GetDescendants() do
			pcall(Mute, d)
			pcall(Strip, d)
			pcall(Flatten, d)
			Breathe()
		end
		DetachIn("Amulets")
		-- Bears and toys stand still anyway, so physics and the walking logic can stop working on them.
		for _, name in { "NPCs", "Toys", "Shops", "GummyBox" } do
			local folder = workspace:FindFirstChild(name)
			for _, d in folder and folder:GetDescendants() or {} do
				if d:IsA("BasePart") and not d.Anchored then d.Anchored = true
				elseif d:IsA("Humanoid") then d.EvaluateStateMachine = false end
				Breathe()
			end
		end

		-- Every flower tile carries a picture and an id that nothing reads. The tile stays, because leaf bursts appear on it.
		local flowers = workspace:FindFirstChild("Flowers")
		for _, d in flowers and flowers:GetDescendants() or {} do
			if d.Name == "TopTexture" or d.Name == "FlowerID" then Remove(d) end
			Breathe()
		end

		local scenery, keep = {}, {}
		for _, name in SCENERY do table.insert(scenery, workspace:FindFirstChild(name)) end
		for _, name in { "Fences", "Buildings", "Walls", "Ground" } do table.insert(scenery, Path(workspace, "Map", name)) end
		for _, d in workspace:GetChildren() do
			-- Loose props: shop display copies and visible unnamed blocks. The invisible blocks are field borders.
			if d:IsA("Accessory") or d:IsA("Tool")
				or (d:IsA("BasePart") and d.Anchored and d.Transparency < 1 and table.find({ "Part", "Wedge", "Triangle", "Sign", "SpiderWeb", "Pole", "red" }, d.Name)) then
				table.insert(scenery, d)
			end
		end
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = scenery
		local function Keep(cf, size)
			for _, part in workspace:GetPartBoundsInBox(cf, size, params) do keep[part] = true end
			Breathe()
		end
		local function KeepSpot(pos) Keep(CFrame.new(pos - V3(0, 6, 0)), V3(36, 24, 36)) end
		for _, zone in GameRefs.Workspace.FlowerZones:GetChildren() do Keep(zone.CFrame, zone.Size + V3(16, 10, 16)) end
		for _, part in workspace.Territories:GetDescendants() do if part:IsA("BasePart") then Keep(part.CFrame, part.Size + V3(0, 12, 0)) end end
		for _, part in GameRefs.Workspace.Spawners:GetDescendants() do if part:IsA("BasePart") then KeepSpot(part.Position) end end
		for _, hive in GameRefs.Workspace.Honeycombs:GetChildren() do
			local spawn = hive:FindFirstChild("SpawnPos")
			if spawn then KeepSpot(spawn.Value.Position) end
		end
		for _, pos in LOCATIONS do KeepSpot(pos) end
		for _, shop in GameRefs.Workspace.Shops:GetChildren() do
			local ok, place = pcall(Place.Shop, shop.Name)
			if ok then KeepSpot(place.pos) end
		end
		for _, folder in { GameRefs.Workspace.Toys, GameRefs.Workspace.NPCs } do
			for _, model in folder:GetChildren() do
				local platform = model:FindFirstChild("Platform")
				if platform and platform:IsA("BasePart") then KeepSpot(platform.Position) end
			end
		end
		for _, boss in BOSSES do
			for _, pos in boss.path or {} do KeepSpot(pos) end
			for _, pos in { boss.stand, boss.loot } do KeepSpot(pos) end
		end
		-- Only visible surfaces carry pictures worth deleting; what stands under the player stays solid without them.
		for _, root in scenery do
			local parts = root:GetDescendants()
			table.insert(parts, root)
			for _, d in parts do
				if d:IsA("BasePart") and (not keep[d] or root.Name == "FieldDecos") and not KEEP_NAMES[d.Name] and not d.Name:find("^CloverFieldWallDoor") then
					Remove(d)
				elseif d:IsA("Decal") or d:IsA("SurfaceAppearance") then
					Remove(d)
				end
				Breathe()
			end
			if not root:IsA("BasePart") and root.Parent == workspace and not root:FindFirstChildWhichIsA("BasePart", true) then Remove(root) end
		end
		Log("CPU saver deleted", removed, "objects")
	end))
end
if not CFG.OnlyUI then
	Background(300, function()
		if not (M.Badges and CFG.Enabled) then return end
		for badge in Value(M.Badges.GetSets) or {} do
			local info = Value(M.Badges.GetSetData, badge, Data.Get())
			if type(info) == "table" and info.NextTier and info.PercentProgress == 1 then
				Net.At(Place.Anywhere, "BadgeEvent", "Collect", badge)
				Wait(0.5)
			end
		end
	end)
	do
		local spot, since = nil, os.clock()
		Background(5, function()
			local _, _, root = Move.Char()
			if not root or not Farm.digging then spot = nil return end
			if not spot or (root.Position - spot).Magnitude > 4 then spot, since = root.Position, os.clock() return end
			if os.clock() - since > 45 then App.stuck = true since = os.clock() Farm.digging = false end
		end)
	end
end

local Honey = { gained = 0, start = os.clock() }
do
	local honey = Path(LP, "CoreStats", "Honey")
	if honey then
		local last = honey.Value
		Root:Add(honey.Changed:Connect(function(v)
			if v > last then Honey.gained += v - last end
			last = v
		end))
	end
end

--============================== ACCOUNT REPORTS ==============================
Wait()
local Report = {}
function Report.Progress()
	local owned = 0
	for _, name in Blueprint.Queue do if Eco.Owned(name) or Logic.Superseded(name, Eco.Owned) then owned += 1 end end
	return owned, #Blueprint.Queue, os.clock() - Honey.start > 20 and Honey.gained / (os.clock() - Honey.start) * 3600 or 0
end
function Report.Row()
	local owned, total, rate = Report.Progress()
	return { name = LP.Name, at = os.time(), sends = Config["Webhook"] ~= "", honey = Data.Honey(), rate = rate, bees = Data.bees or 0, levels = Data.levels or "-",
		owned = owned, total = total, field = App.status.field, goal = App.status.goal, now = App.status.now, spent = App.saved.spent, losses = App.saved.losses }
end
-- "1.2B honey (Treat 800M, Helmet 400M)": the total and the two biggest uses.
function Logic.SpentText(spent)
	local parts = {}
	for _, kind in { { "Honey", "honey" }, { "Ticket", "tickets" }, { "RoyalJelly", "jellies" } } do
		local uses, sum = {}, 0
		for on, amount in type(spent) == "table" and spent[kind[1]] or {} do
			table.insert(uses, { on = on, amount = amount })
			sum += amount
		end
		table.sort(uses, function(a, b) return a.amount > b.amount end)
		for i, use in uses do uses[i] = ("%s %s"):format(use.on, Short(use.amount)) end
		if sum > 0 then table.insert(parts, ("%s %s (%s)"):format(Short(sum), kind[2], table.concat(uses, ", ", 1, math.min(#uses, 2)))) end
	end
	return #parts > 0 and table.concat(parts, ", ") or "nothing yet"
end
-- Every account in as few messages as Discord's text limit allows, which is one for about ten accounts.
function Logic.ReportPages(rows, now)
	local pages = {}
	table.sort(rows, function(a, b) return a.name < b.name end)
	for _, row in rows do
		local online = now - row.at < 180
		local text = ("%s **%s** %s\nHoney %s (+%s/h), %s bees, level %s, gear %s/%s\n%s\nNow: %s\nSpent: %s\n"):format(online and "\u{1F7E2}" or "\u{1F534}", row.name,
			online and "" or ("last seen <t:%d:R>"):format(row.at), Short(row.honey), Short(row.rate), tostring(row.bees), tostring(row.levels),
			tostring(row.owned), tostring(row.total), tostring(row.goal):sub(1, 90), tostring(row.now):sub(1, 90), Logic.SpentText(row.spent):sub(1, 200))
		if #pages == 0 or #pages[#pages] + #text > 4000 then table.insert(pages, text) else pages[#pages] ..= "\n" .. text end
	end
	return pages
end
-- The first online account that has a webhook speaks for all of them.
function Logic.ReportSender(rows, now)
	local first
	for _, row in rows do if row.sends and now - row.at < 180 and (not first or row.name < first) then first = row.name end end
	return first
end
do
	local rows = { { name = "b", at = 1000, sends = true, honey = 5e9, spent = { Honey = { Treat = 2e6, Helmet = 1e6, Rake = 1 } } }, { name = "a", at = 100, sends = true }, { name = "aa", at = 1000 } }
	assert(Logic.ReportSender(rows, 1010) == "b" and Logic.ReportSender({}, 0) == nil, "offline accounts and accounts without a webhook never send")
	assert(Logic.SpentText(rows[1].spent) == "3M honey (Treat 2M, Helmet 1M)" and Logic.SpentText(nil) == "nothing yet")
	local pages = Logic.ReportPages(rows, 1010)
	assert(#pages == 1 and pages[1]:find("**a** last seen <t:100:R>", 1, true) and pages[1]:find("**b**", 1, true), "one message for all accounts")
end
function Report.Read()
	local rows = {}
	for _, path in listfiles(STATS) do
		local ok, row = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
		if ok and type(row) == "table" and type(row.name) == "string" and type(row.at) == "number" then table.insert(rows, row) end
	end
	return rows
end
function Report.Send(rows)
	local post = request or http_request
	for _, page in Logic.ReportPages(rows, os.time()) do
		local ok, answer = pcall(post, { Url = Config["Webhook"], Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = HttpService:JSONEncode({
			username = "HakkaBSS", allowed_mentions = { parse = {} }, embeds = { { title = ("%d accounts"):format(#rows), description = page, color = 0xD97757 } } }) })
		-- The error text of the request may contain the link, so it is never logged.
		if not ok or type(answer) ~= "table" or (answer.StatusCode or 0) // 100 ~= 2 then Log("webhook failed, status", ok and type(answer) == "table" and answer.StatusCode or "none") return end
		task.wait(1)
	end
end
if writefile and readfile and listfiles and makefolder and not CFG.OnlyUI then
	local sent = os.time() // (60 * Config["Webhook Minutes"])
	Background(60, function()
		if not isfolder(STATS) then makefolder(STATS) end
		writefile(("%s/%s.json"):format(STATS, LP.Name), HttpService:JSONEncode(Report.Row()))
		local turn = os.time() // (60 * Config["Webhook Minutes"])
		if Config["Webhook"] == "" or turn == sent then return end
		sent = turn
		local rows = Report.Read()
		if Logic.ReportSender(rows, os.time()) == LP.Name then Report.Send(rows) end
	end)
end

--============================== UI ==============================
Wait()
do
	local C = {
		bg = Color3.fromHex("#140d0b"), card = Color3.fromHex("#1c120f"), raised = Color3.fromHex("#2b1812"), border = Color3.fromHex("#5a2d1f"),
		line = Color3.fromHex("#D97757"), accent = Color3.fromHex("#E0704C"), glow = Color3.fromHex("#FFB08F"), text = Color3.fromHex("#FBEFE6"),
		muted = Color3.fromHex("#C9A28F"), chip = Color3.fromHex("#3a1c13"), track = Color3.fromHex("#2a1712"),
	}
	local FONT = "rbxasset://fonts/families/Montserrat.json"
	local CIRCLE = "rbxasset://textures/whiteCircle.png"
	local function Font2(weight) return Font.new(FONT, weight) end
	local MEDIUM, BOLD, HEAVY = Font2(Enum.FontWeight.Medium), Font2(Enum.FontWeight.Bold), Font2(Enum.FontWeight.ExtraBold)
	local W, H = 1672, 941 -- the mock's canvas; every position below is in its pixels
	local PANEL = { x1 = 273, y1 = 66, x2 = 1399, y2 = 920 }

	local function New(class, props, parent)
		local object = Instance.new(class)
		for key, value in props do object[key] = value end
		if object:IsA("GuiObject") and props.BorderSizePixel == nil then object.BorderSizePixel = 0 end
		object.Parent = parent
		return object
	end
	local function Round(parent, radius) return New("UICorner", { CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0) }, parent) end
	local function Stroke(parent, color, thickness)
		return New("UIStroke", { Color = color, Thickness = thickness or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	end
	local function Box(x1, y1, x2, y2, props, parent)
		props.Position, props.Size = UDim2.fromOffset(x1, y1), UDim2.fromOffset(x2 - x1, y2 - y1)
		return New("Frame", props, parent)
	end
	local function Text(x, y, width, height, props, parent)
		props.Position, props.Size, props.BackgroundTransparency = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height), 1
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		props.TextColor3 = props.TextColor3 or C.text
		return New("TextLabel", props, parent)
	end
	local function Gradient(parent, rotation, ...)
		local keys, colors = {}, { ... }
		for i, color in colors do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color) end
		return New("UIGradient", { Rotation = rotation, Color = ColorSequence.new(keys) }, parent)
	end
	local function Lerp(a, b, t) return a + (b - a) * t end
	-- Roblox has no letter-spacing property; thin spaces give the same look.
	local function Spaced(text)
		local out = {}
		for _, code in utf8.codes(text) do table.insert(out, utf8.char(code)) end
		return table.concat(out, "\u{2009}")
	end

	local host = gethui and gethui() or Service("CoreGui")
	local gui = Root:Add(New("ScreenGui", { Name = HttpService:GenerateGUID(false), IgnoreGuiInset = true, ResetOnSpawn = false,
		DisplayOrder = 999990, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, host))
	local cover = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, Visible = false, Active = true }, gui)
	local group = New("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, Visible = false }, gui)
	local canvas = New("Frame", { AnchorPoint = Vector2.new(0.5, (PANEL.y1 + PANEL.y2) / 2 / H), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1 }, group)
	local scale = New("UIScale", {}, canvas)
	local panel = Box(PANEL.x1, PANEL.y1, PANEL.x2, PANEL.y2, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.04, ClipsDescendants = true }, canvas)
	Round(panel, 24)
	Gradient(panel, 65, Color3.fromHex("#241410"), C.bg, Color3.fromHex("#1b0f0c"))
	local panelGlow = Gradient(Stroke(panel, Color3.new(1, 1, 1), 2.5), 0, C.border, C.border, C.glow, C.border, C.border)

	-- Embers drift up behind the content.
	local embers = {}
	for i = 1, 14 do
		local size = math.random(3, 7)
		embers[i] = { x = math.random(), y = math.random(), speed = math.random(3, 8) / 100, sway = math.random() * 6,
			dot = New("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.line, BackgroundTransparency = 1 }, panel) }
		Round(embers[i].dot)
	end

	-- The mark is claude_logo.svg: four ellipses rx 34, ry 150 in a 400 box, turned 0/45/90/135 degrees.
	-- pose(melt, spin, t, splash): melt 0 is the logo, 1 is a wobbling drop; splash throws droplets out on a thinning strand.
	local DROPS = 5
	local function BuildMark(size, parent, liquid)
		local holder = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, parent)
		local function Blob(color)
			return New("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1,
				Image = CIRCLE, ScaleType = Enum.ScaleType.Stretch, ImageColor3 = color }, holder)
		end
		local beads, petals = {}, {}
		for i = 1, liquid and DROPS * 3 or 0 do beads[i] = Blob(C.line) beads[i].Visible = false end
		for i = 1, 4 do petals[i] = Blob(C.line) end
		local shine = liquid and Blob(C.glow)
		local function Pose(melt, spin, t, splash)
			for i, petal in petals do
				local wide = 0.60 + 0.07 * math.sin(t * 5 + i * 1.7)
				local long = 0.66 + 0.10 * math.sin(t * 4.1 + i * 2.3)
				petal.Size = UDim2.fromScale(Lerp(68 / 400, wide, melt), Lerp(300 / 400, long, melt))
				petal.Rotation = (i - 1) * 45 + spin + melt * 22 * math.sin(t * 2.6 + i * 1.9)
			end
			if not liquid then return end
			shine.ImageTransparency = 1 - 0.55 * melt
			shine.Size = UDim2.fromScale(0.13, 0.08)
			shine.Position = UDim2.fromScale(0.40 + 0.015 * math.sin(t * 4), 0.34)
			shine.Rotation = -35
			for d = 1, DROPS do
				local angle = math.rad(spin * 0.8 + d * 360 / DROPS) + math.sin(t * 2 + d) * 0.25
				local reach = splash * (0.52 + 0.10 * math.sin(d * 2.4))
				for k = 1, 3 do
					local bead = beads[(d - 1) * 3 + k]
					local along, width = reach * (0.4 + k * 0.2), k == 3 and 0.17 or 0.15 * (1 - splash * 0.75)
					bead.Visible = splash > 0.02
					bead.Size = UDim2.fromScale(width, width)
					bead.Position = UDim2.fromScale(0.5 + math.cos(angle) * along, 0.5 + math.sin(angle) * along)
				end
			end
		end
		Pose(0, 0, 0, 0)
		return holder, Pose
	end

	Wait()
	-- Header
	local headerMark, poseHeader = BuildMark(132, canvas)
	headerMark.Position = UDim2.fromOffset(640, 166)
	local title = Text(714, 113, 420, 80, { FontFace = HEAVY, TextSize = 72, Text = "HakkaBSS", TextColor3 = Color3.new(1, 1, 1) }, canvas)
	local titleShine = Gradient(title, 15, C.text, C.text, C.glow, C.text, C.text)
	Text(718, 196, 420, 28, { FontFace = MEDIUM, TextSize = 19, TextColor3 = C.muted, Text = Spaced("ZERO TO HERO KAITUN") }, canvas)
	Gradient(Box(305, 277, 682, 279, { BackgroundColor3 = Color3.new(1, 1, 1) }, canvas), 0, C.bg, C.line)
	Gradient(Box(990, 277, 1367, 279, { BackgroundColor3 = Color3.new(1, 1, 1) }, canvas), 0, C.line, C.bg)
	local pill = Box(696, 258, 976, 298, { BackgroundColor3 = C.chip }, canvas)
	Round(pill)
	local pillStroke = Stroke(pill, C.line)
	local phaseText = New("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = BOLD, TextSize = 18, TextColor3 = C.accent }, pill)

	-- Blocks slide in one after another when the panel opens, and lift under the mouse.
	local blocks = {}
	local function Block(frame, stroke, hover)
		local block = { frame = frame, home = frame.Position, order = #blocks, lift = 0 }
		table.insert(blocks, block)
		if hover then
			Root:Add(frame.MouseEnter:Connect(function()
				block.hot = true
				TweenService:Create(stroke, TweenInfo.new(0.2), { Color = C.line }):Play()
				TweenService:Create(frame, TweenInfo.new(0.2), { BackgroundColor3 = C.raised }):Play()
			end))
			Root:Add(frame.MouseLeave:Connect(function()
				block.hot = false
				TweenService:Create(stroke, TweenInfo.new(0.35), { Color = C.border }):Play()
				TweenService:Create(frame, TweenInfo.new(0.35), { BackgroundColor3 = C.card }):Play()
			end))
		end
	end

	Wait()
	-- Stat cards
	local stat = {}
	local function SetStat(key, value)
		if stat[key].Text == value then return end
		stat[key].Text = value
		if key == "field" or key == "next" or key == "level" then
			stat[key].TextColor3 = C.accent
			TweenService:Create(stat[key], TweenInfo.new(1.2), { TextColor3 = C.text }):Play()
		end
	end
	local function Card(key, name, x, y)
		local card = Box(x, y, x + 340, y + 105, { BackgroundColor3 = C.card, Active = true }, canvas)
		Round(card, 16)
		Block(card, Stroke(card, C.border), true)
		local tab = Box(0, 30, 4, 75, { BackgroundColor3 = C.line }, card)
		Round(tab)
		Text(24, 18, 292, 20, { FontFace = BOLD, TextSize = 15, TextColor3 = C.muted, Text = Spaced(name) }, card)
		stat[key] = Text(24, 44, 292, 44, { FontFace = BOLD, TextSize = 33, Text = "-", TextTruncate = Enum.TextTruncate.AtEnd }, card)
	end
	Card("time", "SESSION TIME", 305, 333)
	Card("rate", "HONEY / HR", 666, 333)
	Card("field", "FIELD", 1027, 333)
	Card("level", "HIVE LEVEL", 305, 460)
	Card("next", "NEXT ITEM", 666, 460)
	Card("honey", "HONEY", 1027, 460)

	Wait()
	-- Goal
	local goal = Box(305, 588, 1367, 717, { BackgroundColor3 = C.card, Active = true }, canvas)
	Round(goal, 16)
	Block(goal, Stroke(goal, C.border), true)
	Text(24, 15, 400, 20, { FontFace = BOLD, TextSize = 15, TextColor3 = C.muted, Text = Spaced("CURRENT GOAL") }, goal)
	local goalText = Text(24, 42, 1014, 36, { FontFace = BOLD, TextSize = 24, Text = "Starting", TextTruncate = Enum.TextTruncate.AtEnd }, goal)
	local track = Box(24, 90, 1038, 106, { BackgroundColor3 = C.track }, goal)
	Round(track)
	local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, track)
	Round(fill)
	local fillShine = Gradient(fill, 0, C.line, C.line, C.glow, C.line, C.line)
	local tip = New("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, Image = CIRCLE,
		ImageColor3 = C.glow, ImageTransparency = 0.75 }, fill)
	local percent = New("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(60, 16), FontFace = BOLD, TextSize = 13 }, track)

	Wait()
	-- Checklist
	local checkTitle = Text(305, 752, 600, 20, { FontFace = BOLD, TextSize = 15, TextColor3 = C.muted }, canvas)
	-- A conveyor: the gear still to get, in order. A bought item folds away and the rest slides up.
	local chips = Box(302, 780, 1370, 826, { BackgroundTransparency = 1, ClipsDescendants = true }, canvas)
	New("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 2) }, chips)
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, chips)
	Block(chips)
	local belt, drawn = {}, false
	for i, name in Blueprint.Queue do
		local slot = New("Frame", { LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 42), BackgroundTransparency = 1 }, chips)
		New("UIPadding", { PaddingRight = UDim.new(0, 12) }, slot)
		local chip = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40), BackgroundColor3 = C.card,
			FontFace = BOLD, TextSize = 17, TextColor3 = C.muted }, slot)
		New("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, chip)
		Round(chip, 12)
		belt[i] = { name = name, slot = slot, label = chip, stroke = Stroke(chip, C.border), title = (name:gsub("^The ", ""):gsub("(%l)Planter$", "%1 Planter")) }
	end
	local function FoldAway(chip)
		chip.gone = true
		if not drawn then chip.slot.Visible = false return end
		chip.label.Text = chip.title .. " \u{2713}"
		chip.label.TextColor3, chip.label.BackgroundColor3, chip.stroke.Color = C.accent, C.chip, C.line
		task.delay(0.8, function()
			if not chip.slot.Parent then return end
			local width = chip.slot.AbsoluteSize.X / scale.Scale
			chip.slot.AutomaticSize, chip.slot.ClipsDescendants, chip.slot.Size = Enum.AutomaticSize.None, true, UDim2.fromOffset(width, 42)
			local info = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
			TweenService:Create(chip.label, info, { Position = UDim2.fromOffset(-width, 0), TextTransparency = 1 }):Play()
			local fold = TweenService:Create(chip.slot, info, { Size = UDim2.fromOffset(0, 42) })
			fold.Completed:Once(function() chip.slot.Visible = false end)
			fold:Play()
		end)
	end

	Text(305, 846, 600, 20, { FontFace = BOLD, TextSize = 15, TextColor3 = C.muted, Text = Spaced("PLANTERS & NOW") }, canvas)
	local live = Box(307, 882, 317, 892, { BackgroundColor3 = C.accent }, canvas)
	Round(live)
	local nowText = Text(328, 873, 1040, 28, { FontFace = MEDIUM, TextSize = 19, Text = "-", TextTruncate = Enum.TextTruncate.AtEnd }, canvas)

	Wait()
	-- Logo button lives in its own gui so it stays while the panel is hidden.
	local logoGui = Root:Add(New("ScreenGui", { Name = HttpService:GenerateGUID(false), IgnoreGuiInset = true, ResetOnSpawn = false,
		DisplayOrder = 999991, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, host))
	local LOGO, REST = 280, 60
	local ring = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false }, logoGui)
	local ringCorner = New("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	local ringStroke = Stroke(ring, C.line, 3)
	local logo = New("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(LOGO, LOGO),
		BackgroundColor3 = C.bg, Text = "", AutoButtonColor = false, Active = true }, logoGui)
	local logoCorner = New("UICorner", { CornerRadius = UDim.new(0.28, 0) }, logo)
	local logoStroke = Stroke(logo, C.border, 2)
	local mark, poseLogo = BuildMark(10, logo, true)
	mark.Position, mark.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 0.96)
	local logoScale = New("UIScale", { Scale = 0 }, logo)

	Wait()
	-- Watchdog console: bottom right, next to the panel, and it stays when the panel is closed.
	local console = New("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(244, 560), BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.12, ClipsDescendants = true }, logoGui)
	local consoleScale = New("UIScale", {}, console)
	Round(console, 14)
	Stroke(console, C.border)
	Text(14, 12, 140, 18, { FontFace = BOLD, TextSize = 13, TextColor3 = C.accent, Text = Spaced("CONSOLE") }, console)
	local clockText = New("TextLabel", { Position = UDim2.new(1, -94, 0, 12), Size = UDim2.fromOffset(80, 18), BackgroundTransparency = 1, FontFace = BOLD, TextSize = 13,
		TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right }, console)
	local function Lines(y, bottom, size, props)
		props.Position, props.Size, props.BackgroundTransparency = UDim2.fromOffset(14, y), UDim2.new(1, -28, bottom, size), 1
		props.TextWrapped, props.TextXAlignment, props.TextColor3 = true, Enum.TextXAlignment.Left, props.TextColor3 or C.text
		return New("TextLabel", props, console)
	end
	local doing = Lines(36, 0, 50, { FontFace = BOLD, TextSize = 14, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
	local progress = Lines(90, 0, 32, { FontFace = MEDIUM, TextSize = 12, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.muted })
	New("Frame", { Position = UDim2.fromOffset(14, 128), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = C.border }, console)
	-- The text hangs from the bottom of a clipping frame, so old lines leave at the top.
	local feed = New("Frame", { Position = UDim2.fromOffset(14, 136), Size = UDim2.new(1, -28, 1, -148), BackgroundTransparency = 1, ClipsDescendants = true }, console)
	local logText = New("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, FontFace = MEDIUM, TextSize = 13, TextWrapped = true, RichText = true, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left }, feed)
	local ESCAPE = { ["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;" }
	Background(1, function()
		local owned, total, rate = Report.Progress()
		clockText.Text = os.date("%X")
		local spent = math.floor(os.clock() - App.status.since)
		doing.Text = ("%s (%d:%02d)"):format(App.status.now, spent // 60, spent % 60)
		progress.Text = ("%d/%d bees, level %s\ngear %d/%d, %s honey/h"):format(Data.bees or 0, Blueprint.Bees, Data.levels or "-", owned, total, Short(rate))
		local lines = {}
		for i = math.max(#App.log - 29, 1), #App.log do
			lines[#lines + 1] = ('<font color="#D97757">%s</font> %s'):format(App.log[i]:sub(1, 8), (App.log[i]:sub(10, 160):gsub("[<>&]", ESCAPE)))
		end
		local text = table.concat(lines, "\n")
		if logText.Text ~= text then logText.Text = text end
	end)

	local function Viewport() return gui.AbsoluteSize end
	local fit = 1
	local function Fit()
		local size = Viewport()
		fit = math.max(math.min(size.X / W, size.Y / H), 0.3)
		scale.Scale, consoleScale.Scale = fit, fit
		-- As wide as the free strip beside the panel.
		console.Size = UDim2.fromOffset(math.clamp((size.X / fit - (PANEL.x2 - PANEL.x1)) / 2 - 28 / fit, 200, 420), 560)
	end
	local function Corner() return Vector2.new(Viewport().X - REST / 2 - 18, REST / 2 + 18) end
	Fit()

	local state = { open = false, settled = false, openedAt = 0 }
	App.UI = { gui = gui, logo = logo, state = state }

	-- One liquid cycle: melt, throw droplets, pull them back, then swirl into the logo again.
	-- Pure in p (0 to 1). Returns melt, spin in degrees, splash, squash.
	local MELT, REFORM = 0.24, 0.52
	local function Liquid(p)
		local melt
		if p < MELT then melt = 1 - (1 - p / MELT) ^ 3
		elseif p < REFORM then melt = 1
		else
			local back = (p - REFORM) / (1 - REFORM)
			melt = 2 ^ (-9 * back) * math.cos(back * math.pi * 3.2) * (1 - back) -- springs past the logo once, then settles
		end
		local swirl = 1 - (1 - p) ^ 2.6
		local splash = p > 0.12 and p < 0.66 and math.sin((p - 0.12) / 0.54 * math.pi) or 0
		return math.max(melt, -0.12), swirl * 720, splash, 1 + 0.16 * math.sin(math.min(p / 0.5, 1) * math.pi * 2) * (1 - p)
	end
	do
		local melt, spin, splash, squash = Liquid(0)
		assert(melt == 0 and spin == 0 and splash == 0 and squash == 1, "liquid starts as the logo")
		melt, spin, splash, squash = Liquid(1)
		assert(math.abs(melt) < 1e-6 and spin % 45 == 0 and splash == 0 and math.abs(squash - 1) < 1e-6, "and ends as the logo")
		assert(Liquid(0.4) == 1, "fully melted in between")
	end
	local hover = 0
	local function DrawLogo(p, t)
		local melt, spin, splash, squash = Liquid(p)
		poseLogo(math.max(melt, hover * 0.3), spin + hover * 12 * math.sin(t * 2), t, splash)
		logoCorner.CornerRadius = UDim.new(Lerp(0.28, 0.5, math.clamp(melt, 0, 1)), 0)
		logoScale.Scale = squash * (1 + hover * 0.08)
	end
	local function Ripple(at, size)
		ring.Position = UDim2.fromOffset(at.X, at.Y)
		ring.Size, ringStroke.Transparency, ringCorner.CornerRadius, ring.Visible = UDim2.fromOffset(size, size), 0.1, UDim.new(0.5, 0), true
		local info = TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(ring, info, { Size = UDim2.fromOffset(size * 2.4, size * 2.4) }):Play()
		TweenService:Create(ringStroke, info, { Transparency = 1 }):Play()
	end

	local SPLASH = 1.25 -- seconds one toggle animation takes
	local tweens = Janitor.new()
	Root:Add(function() tweens:Clean() end)
	Wait()
	-- Nothing behind the black screen is visible, so the world and the game's own menus are not drawn while it is up.
	local hidGame = false
	local function DrawGame(on)
		if not Config["CPU Saver"] then return end
		pcall(RunService.Set3dRenderingEnabled, RunService, on)
		if on and hidGame then ScreenGui.Enabled, hidGame = true, false
		elseif not on and ScreenGui.Enabled then ScreenGui.Enabled, hidGame = false, true end
	end
	Root:Add(function() DrawGame(true) end)
	local function SetOpen(open, seconds)
		tweens:Clean()
		state.open = open
		if open then
			state.openedAt = os.clock()
			group.Visible, cover.Visible = true, true
		else
			DrawGame(true)
		end
		local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		for object, goal in { [group] = { GroupTransparency = open and 0 or 1 }, [cover] = { BackgroundTransparency = open and 0 or 1 } } do
			local fade = TweenService:Create(object, info, goal)
			tweens:Add(function() fade:Cancel() end)
			fade:Play()
		end
		local token = {}
		state.openToken = token
		task.delay(seconds + 0.05, function()
			if state.openToken ~= token or not App.alive then return end
			group.Visible, cover.Visible = open, open
			if open then DrawGame(false) end
		end)
	end
	App.UI.SetOpen = SetOpen

	Root:Add(logo.Activated:Connect(function()
		if not state.settled then return end
		state.splashAt = os.clock()
		Ripple(Corner(), REST)
		SetOpen(not state.open, 0.5)
	end))
	Root:Add(logo.MouseEnter:Connect(function() state.hot = true logoStroke.Color = C.line end))
	Root:Add(logo.MouseLeave:Connect(function() state.hot = false logoStroke.Color = C.border end))
	Root:Add(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		Fit()
		if state.settled then local at = Corner() logo.Position = UDim2.fromOffset(at.X, at.Y) end
	end))

	-- Intro: a drop lands, swirls into the logo, melts again, runs to the corner and reforms there.
	Root:Add(task.spawn(function()
		local function Play(seconds, step)
			local start = os.clock()
			while App.alive do
				local p = math.min((os.clock() - start) / seconds, 1)
				step(p, os.clock())
				if p >= 1 then return end
				RunService.RenderStepped:Wait()
			end
		end
		Play(1.5, function(p, t)
			DrawLogo(Lerp(0.3, 1, p), t)
			logoScale.Scale = 1 - 2 ^ (-10 * p) * math.cos(p * math.pi * 5) * (1 - p)
		end)
		Ripple(Viewport() / 2, LOGO)
		Wait(0.45)
		Play(2.6, function(p, t)
			DrawLogo(p, t)
			local ease = p * p * (3 - 2 * p)
			local center = Viewport() / 2
			local size, angle = Lerp(LOGO, REST, ease), ease * math.pi * 3
			local orbit = math.sin(math.pi * ease) ^ 2 * math.min(center.X, center.Y) * 0.35
			local at = center:Lerp(Corner(), ease * ease) + Vector2.new(math.cos(angle), math.sin(angle)) * orbit
			logo.Position, logo.Size = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(size, size)
		end)
		state.settled = true
		Ripple(Corner(), REST)
		SetOpen(true, 2)
	end))

	local function Clock(seconds)
		seconds = math.floor(seconds)
		return ("%02d:%02d:%02d"):format(seconds // 3600, seconds // 60 % 60, seconds % 60)
	end
	local shown = { honey = Data.Honey(), rate = 0, pct = 0 }
	local target = { honey = shown.honey, rate = 0, pct = 0 }

	-- The only per-frame work. It does nothing while the panel is closed and the logo is at rest.
	Root:Add(RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		if state.settled then
			local was = hover
			hover = Lerp(hover, state.hot and 1 or 0, 1 - math.exp(-dt * 9))
			if hover < 0.004 then hover = 0 end
			local p = state.splashAt and (t - state.splashAt) / SPLASH or 1
			if p < 1 or hover > 0 or was > 0 or state.splashAt then DrawLogo(math.min(p, 1), t) end
			if p >= 1 then state.splashAt = nil end
		end
		if not group.Visible then return end
		local age = t - state.openedAt
		scale.Scale = fit * (state.open and 1 - 0.06 * math.exp(-age * 6) * math.cos(age * 7) or Lerp(0.95, 1, 1 - group.GroupTransparency))
		panelGlow.Rotation = t * 45 % 360
		poseHeader(0.05 + 0.05 * math.sin(t * 1.6), t * 14 % 360, t * 0.4, 0)
		titleShine.Offset = Vector2.new(t * 0.45 % 3 - 1.5, 0)
		fillShine.Offset = Vector2.new(t * 0.8 % 2.4 - 1.2, 0)
		local pulse = 0.5 + 0.5 * math.sin(t * 3)
		pillStroke.Color = C.border:Lerp(C.glow, pulse)
		live.BackgroundTransparency = 0.7 * pulse
		for _, ember in embers do
			ember.y -= ember.speed * dt
			if ember.y < -0.02 then ember.x, ember.y = math.random(), 1.02 end
			ember.dot.Position = UDim2.fromScale(ember.x + math.sin(t * 0.7 + ember.sway) * 0.012, ember.y)
			ember.dot.BackgroundTransparency = 1 - 0.45 * math.sin(math.clamp(ember.y, 0, 1) * math.pi)
		end
		for _, block in blocks do
			local late = math.clamp((age - 0.12 - block.order * 0.07) / 0.6, 0, 1)
			block.lift = Lerp(block.lift, block.hot and -5 or 0, 1 - math.exp(-dt * 14))
			block.frame.Position = block.home + UDim2.fromOffset(0, 46 * (1 - late) ^ 3 + block.lift)
		end
		local ease = 1 - math.exp(-dt * 5)
		for key, value in target do shown[key] = Lerp(shown[key], value, ease) end
		stat.honey.Text = Short(shown.honey)
		stat.rate.Text = target.rate > 0 and Short(shown.rate) or "-"
		local pct = shown.pct
		fill.Visible = pct > 0.005
		fill.Size = UDim2.new(math.max(pct, 0.016), 0, 1, 0)
		tip.Size = UDim2.fromOffset(26 + 10 * pulse, 26 + 10 * pulse)
		percent.Text = ("%d%%"):format(math.floor(pct * 100 + 0.01))
		local inside = pct > 0.08
		percent.AnchorPoint = Vector2.new(inside and 1 or 0, 0)
		percent.Position = UDim2.new(pct, inside and -4 or 16, 0, 0)
		percent.TextColor3 = inside and C.bg or C.muted
	end))

	local function Refresh()
		local bees, status, plan = Data.bees or 0, App.status, App.plan
		phaseText.Text = ("PHASE %d - %d / %d BEES"):format(Logic.Phase(bees), bees, Blueprint.Bees)
		local owned, total, rate = Report.Progress()
		SetStat("time", Clock(os.clock() - Honey.start))
		SetStat("field", status.field)
		SetStat("level", Data.levels or "-")
		SetStat("next", plan and plan.nextName or "-")
		target.honey, target.rate = Data.Honey(), rate
		target.pct = math.clamp(status.goalPct or 0, 0, 1)
		goalText.Text = status.goal
		for i, chip in belt do
			local done = Eco.Owned(chip.name) or Logic.Superseded(chip.name, Eco.Owned)
			if done and not chip.gone then
				FoldAway(chip)
			elseif not chip.gone then
				local active, suffix = plan ~= nil and plan.nextName == chip.name, ""
				if active then
					local honey, mats = Eco.Cost(Eco.Package(chip.name))
					suffix = honey and (" (%d%%)"):format(math.floor(EntryProgress({ honey = honey, mats = mats }) * 100)) or ""
				end
				chip.slot.LayoutOrder = active and 0 or i -- what it saves for now always leads
				chip.label.Text = chip.title .. suffix
				chip.label.TextColor3 = active and C.accent or C.muted
				chip.label.BackgroundColor3 = active and C.chip or C.card
				chip.stroke.Color = active and C.line or C.border
			end
		end
		drawn = true
		checkTitle.Text = Spaced(("PROGRESSION CHECKLIST  %d / %d"):format(owned, total))
		local names = {}
		for _, planter in Planters.List() do
			table.insert(names, ("%s %d%%"):format(planter.name:gsub(" Planter", ""), math.clamp(planter.growth, 0, 1) * 100))
		end
		nowText.Text = (#names > 0 and table.concat(names, " \u{00B7} ") or "No planters") .. "  |  " .. status.now
	end
	App.UI.Refresh = Refresh
	Background(0.5, function()
		if state.open then Refresh() end
	end)
end

--============================== START / STOP ==============================
Wait()
Root:Add(task.spawn(function()
	local ok, err = pcall(Scheduler)
	if not ok and App.alive then Log("scheduler stopped:", err) end
end))
Log("started; CFG is getgenv().CFG, stop with getgenv().HakkaBSS.Stop()")
]======]
local chunk, why = loadstring(source, "=hakka")
if not chunk then return show(("COMPILE ERROR (%d bytes)\n%s"):format(#source, tostring(why))) end
show("compiled, starting")
local ran, trace = xpcall(chunk, function(err) return tostring(err) .. "\n" .. debug.traceback() end)
if not ran then return show("START ERROR\n" .. trace) end
task.wait(30)
local app = getgenv().HakkaBSS
if not app then return show("started, then stopped itself") end
local log = app.log or {}
show("running: " .. tostring(app.status and app.status.now) .. "\n" .. table.concat(log, "\n", math.max(1, #log - 14)))
