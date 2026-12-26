--!strict
-- src/server/init.server.luau
-- Khởi chạy Server cho Game 14: Tiny Planet Terraformer
-- Mọi RemoteEvent: kiểm tra kiểu + whitelist + rate limit trước khi chạm tới logic (Pha 5.1).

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
local likeR = mkR(RemoteNames.LIKE_PLANET)
local shopR = mkR(RemoteNames.SHOP_ACTION)
local monR = mkR(RemoteNames.MONETIZE_REQUEST)
local langR = mkR(RemoteNames.SET_LANGUAGE)
local syncR = mkR(RemoteNames.STATE_SYNC)
local toastR = mkR(RemoteNames.TOAST_NOTIFY)
local fxR = mkR(RemoteNames.FX_CUE)

local mapFolder = MapBuilder.ensureMapBuilt()
DataProfileService.init()
DataProfileService.startAutosave(60)

MonetizationService.init({
	grantProduct = PlanetSandboxService.grantProduct,
	notify = PlanetSandboxService.notify,
	hasPurchase = DataProfileService.hasPurchase,
	recordPurchase = DataProfileService.recordPurchase,
	isLoaded = DataProfileService.isLoaded,
	refresh = PlanetSandboxService.refresh,
	onPassUnlocked = PlanetSandboxService.onPassUnlocked,
	langOf = PlanetSandboxService.langOf,
})
PlanetSandboxService.init(mapFolder, { stateSync = syncR, toastNotify = toastR, fxCue = fxR })

local playerConns: { [number]: { RBXScriptConnection } } = {}

local function clearConns(userId: number)
	local list = playerConns[userId]
	if list then
		for _, c in ipairs(list) do
			c:Disconnect()
		end
		playerConns[userId] = nil
	end
end

local function onJoin(plr: Player)
	clearConns(plr.UserId)
	DataProfileService.loadPlayer(plr)
	if plr.Parent == nil then
		DataProfileService.cleanupPlayer(plr.UserId)
		return
	end
	MonetizationService.preloadPlayerPasses(plr)
	PlanetSandboxService.onPlayerAdded(plr)
	-- Gắn CharacterAdded SAU khi loadPlayer & onPlayerAdded hoàn tất để tránh race pstate == nil
	local conns: { RBXScriptConnection } = {}
	playerConns[plr.UserId] = conns
	table.insert(
		conns,
		plr.CharacterAdded:Connect(function()
			task.wait(0.2)
			if plr.Parent ~= nil then
				PlanetSandboxService.onCharacterAdded(plr)
			end
		end)
	)
end

for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, p)
end
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(plr: Player)
	clearConns(plr.UserId)
	PlanetSandboxService.onPlayerRemoving(plr.UserId)
	MonetizationService.cleanupPlayer(plr.UserId)
	DataProfileService.cleanupPlayer(plr.UserId)
	SecurityGuard.cleanupPlayer(plr.UserId)
end)

mineR.OnServerEvent:Connect(function(plr: Player)
	if SecurityGuard.checkRateLimit(plr, "mine", 0.2, 6) then
		PlanetSandboxService.handleMine(plr)
	end
end)

local BUILD_IDS: { [string]: boolean } = { solar = true, water = true, biodome = true, miner = true, beacon = true, recycle = true }
buildR.OnServerEvent:Connect(function(plr: Player, idRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "build", 0.25, 4) then
		return
	end
	if SecurityGuard.isSafeShortString(idRaw, 16) and BUILD_IDS[idRaw :: string] then
		PlanetSandboxService.handleBuild(plr, idRaw :: string)
	end
end)

tradeR.OnServerEvent:Connect(function(plr: Player)
	if SecurityGuard.checkRateLimit(plr, "trade", 0.25, 4) then
		PlanetSandboxService.handleTrade(plr)
	end
end)

-- Bán ngay tại quầy (ProximityPrompt dùng chung rate limit với nút [R])
local sellPrompt = MapBuilder.sellPrompt(mapFolder)
if sellPrompt then
	sellPrompt.Triggered:Connect(function(plr: Player)
		if SecurityGuard.checkRateLimit(plr, "trade", 0.25, 4) then
			PlanetSandboxService.handleTrade(plr)
		end
	end)
end

local FLY_DESTS: { [string]: boolean } = { home = true, hub = true, solaria = true, p1 = true, p2 = true, p3 = true, p4 = true }
flyR.OnServerEvent:Connect(function(plr: Player, destRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "fly", 0.5, 2) then
		return
	end
	if SecurityGuard.isSafeShortString(destRaw, 8) and FLY_DESTS[destRaw :: string] then
		PlanetSandboxService.handleFly(plr, destRaw :: string)
	end
end)

likeR.OnServerEvent:Connect(function(plr: Player, userIdRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "like", 0.5, 2) then
		return
	end
	if type(userIdRaw) == "number" and userIdRaw == userIdRaw and userIdRaw > 0 and userIdRaw < 2 ^ 53 and math.floor(userIdRaw) == userIdRaw then
		PlanetSandboxService.handleLike(plr, userIdRaw)
	end
end)

shopR.OnServerEvent:Connect(function(plr: Player, actRaw: unknown, argRaw: unknown)
	if not SecurityGuard.checkRateLimit(plr, "shop", 0.25, 5) then
		return
	end
	if not SecurityGuard.isSafeShortString(actRaw, 24) or not DataProfileService.isLoaded(plr) then
		return
	end
	local act = actRaw :: string
	local arg = if SecurityGuard.isSafeShortString(argRaw, 32) then argRaw :: string else ""
	local res: DataProfileService.ActionResult? = nil
	if act == "upgrade" and arg ~= "" then
		res = DataProfileService.buyUpgrade(plr, arg)
	elseif act == "daily" then
		res = DataProfileService.claimDaily(plr)
	elseif act == "quest" and arg ~= "" then
		res = DataProfileService.claimQuest(plr, arg)
	elseif act == "code" and arg ~= "" then
		res = DataProfileService.redeemCode(plr, arg)
	elseif act == "skin" and arg ~= "" then
		res = DataProfileService.buyOrEquipSkin(plr, arg)
		if res and res.ok then
			PlanetSandboxService.onSkinChanged(plr)
		end
	end
	if res then
		PlanetSandboxService.notifyResult(plr, res.key, res.args, res.nameEn, res.nameVi)
		PlanetSandboxService.refresh(plr)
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
	PlanetSandboxService.heartbeat(math.min(dt, 0.1))
end)

game:BindToClose(function()
	DataProfileService.saveAllActive()
	DataProfileService.waitForSaves(25)
end)
