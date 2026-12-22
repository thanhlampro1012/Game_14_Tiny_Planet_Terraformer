--!strict
-- src/server/init.server.luau
-- Khởi chạy Server cho Game 14: Tiny Planet Terraformer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local DataProfileService = require(script:WaitForChild("DataProfileService"))
local MapBuilder = require(script:WaitForChild("MapBuilder"))
local MonetizationService = require(script:WaitForChild("MonetizationService"))
local PlanetSandboxService = require(script:WaitForChild("PlanetSandboxService"))
local SecurityGuard = require(script:WaitForChild("SecurityGuard"))

local oldFolder = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER_NAME)
if oldFolder then
	oldFolder:Destroy()
end
local rf = Instance.new("Folder")
rf.Name = RemoteNames.FOLDER_NAME
rf.Parent = ReplicatedStorage

local function mkR(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = rf
	return e
end

local mineR = mkR(RemoteNames.MINE_RESOURCE)
local buildR = mkR(RemoteNames.BUILD_STRUCTURE)
local tradeR = mkR(RemoteNames.TRADE_ACTION)
local flyR = mkR(RemoteNames.FLY_TO)
local shopR = mkR(RemoteNames.SHOP_ACTION)
local monR = mkR(RemoteNames.MONETIZE_REQUEST)
local langR = mkR(RemoteNames.SET_LANGUAGE)
local syncR = mkR(RemoteNames.STATE_SYNC)
local toastR = mkR(RemoteNames.TOAST_NOTIFY)

local mapFolder = MapBuilder.ensureMapBuilt()
DataProfileService.init()
MonetizationService.init({
	grantResources = function(plr: Player, ore: number, cred: number)
		DataProfileService.addResources(plr, ore, cred, false)
	end,
	notify = function(plr: Player, msg: string)
		toastR:FireClient(plr, msg)
	end,
})
PlanetSandboxService.init(mapFolder, { stateSync = syncR, toastNotify = toastR })

local function onJoin(plr: Player)
	DataProfileService.loadPlayer(plr)
	MonetizationService.preloadPlayerPasses(plr)
	PlanetSandboxService.onPlayerAdded(plr)
end

for _, p in ipairs(Players:GetPlayers()) do
	onJoin(p)
end
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(plr: Player)
	PlanetSandboxService.onPlayerRemoving(plr.UserId)
	MonetizationService.cleanupPlayer(plr.UserId)
	DataProfileService.cleanupPlayer(plr.UserId)
	SecurityGuard.cleanupPlayer(plr.UserId)
end)

mineR.OnServerEvent:Connect(function(plr: Player)
	if not SecurityGuard.checkRateLimit(plr, "mine", 0.2, 6) then
		return
	end
	PlanetSandboxService.handleMine(plr)
end)

buildR.OnServerEvent:Connect(function(plr: Player, bRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "build", 0.25, 5) then
		return
	end
	if SecurityGuard.isSafeShortString(bRaw, 20) then
		PlanetSandboxService.handleBuild(plr, bRaw :: string)
	end
end)

tradeR.OnServerEvent:Connect(function(plr: Player)
	if not SecurityGuard.checkRateLimit(plr, "trade", 0.25, 5) then
		return
	end
	PlanetSandboxService.handleTrade(plr)
end)

flyR.OnServerEvent:Connect(function(plr: Player, dRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "fly", 0.4, 3) then
		return
	end
	if dRaw == "home" or dRaw == "hub" or dRaw == "solaria" then
		PlanetSandboxService.handleFlyTo(plr, dRaw :: string)
	end
end)

shopR.OnServerEvent:Connect(function(plr: Player, actRaw: unknown, argRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "shop", 0.25, 5) then
		return
	end
	if not SecurityGuard.isSafeShortString(actRaw, 24) then
		return
	end
	local act = actRaw :: string
	if act == "upgrade" and SecurityGuard.isSafeShortString(argRaw, 32) then
		local _ok, msg = DataProfileService.buyUpgrade(plr, argRaw :: string)
		toastR:FireClient(plr, msg)
	elseif act == "daily" then
		local ok, rew = DataProfileService.claimDaily(plr)
		toastR:FireClient(plr, if ok then ("Daily: +" .. tostring(rew) .. " Credits") else "Already claimed.")
	elseif act == "quest" then
		local ok, rew = DataProfileService.claimQuest(plr)
		toastR:FireClient(plr, if ok then ("Quest: +" .. tostring(rew) .. " Credits") else "Quest incomplete.")
	elseif act == "code" and SecurityGuard.isSafeShortString(argRaw, 24) then
		local ok, rew = DataProfileService.redeemCode(plr, argRaw :: string)
		toastR:FireClient(plr, if ok then ("Code: +" .. tostring(rew) .. " Credits") else "Invalid/used code.")
	end
end)

monR.OnServerEvent:Connect(function(plr: Player, kindRaw: unknown, keyRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "mon", 0.5, 3) then
		return
	end
	if SecurityGuard.isSafeShortString(kindRaw, 16) and SecurityGuard.isSafeShortString(keyRaw, 32) then
		MonetizationService.handleRequest(plr, kindRaw :: string, keyRaw :: string)
	end
end)

langR.OnServerEvent:Connect(function(plr: Player, langRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "lang", 0.3, 4) then
		return
	end
	if langRaw == "en" or langRaw == "vi" then
		PlanetSandboxService.setLanguage(plr, langRaw :: "en" | "vi")
	end
end)

RunService.Heartbeat:Connect(function(dt: number)
	PlanetSandboxService.heartbeat(dt)
end)

game:BindToClose(function()
	DataProfileService.saveAllActive()
end)
