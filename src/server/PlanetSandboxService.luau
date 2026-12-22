--!strict
-- src/server/PlanetSandboxService.luau
-- Cozy Sandbox & Automation: Đào quặng, xây 5 công trình định hướng pháp tuyến cầu, biến đổi màu khí quyển 0->100%, bay tàu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))

local DataProfileService = require(script.Parent:WaitForChild("DataProfileService"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))

type PlanetStats = GameTypes.PlanetStats
type StatePayload = GameTypes.StatePayload

export type RemotesBundle = {
	stateSync: RemoteEvent,
	toastNotify: RemoteEvent,
}

local PlanetSandboxService = {}

local mapRef: Folder? = nil
local remotesRef: RemotesBundle? = nil

local playerPlanet: { [number]: PlanetStats } = {}
local playerLocation: { [number]: string } = {}
local playerLang: { [number]: "en" | "vi" } = {}
local playerVisitBonusAt: { [number]: number } = {}
local droneAccum = 0.0
local syncAccum = 0.0

local function assignSlot(userId: number): number
	local used: { [number]: boolean } = {}
	for uid, st in pairs(playerPlanet) do
		if uid ~= userId then
			used[st.planetSlot] = true
		end
	end
	for slot = 1, #GameConfig.PLANET_CENTERS do
		if not used[slot] then
			return slot
		end
	end
	return 1
end

local function recalcTerraform(plr: Player)
	local p = playerPlanet[plr.UserId]
	if not p then
		return
	end
	local o2, wa, gr, en = 0, 0, 0, 0
	for _, bId in ipairs(p.buildings) do
		for _, spec in ipairs(GameConfig.BUILDINGS) do
			if spec.id == bId then
				o2 += spec.o2
				wa += spec.water
				gr += spec.green
				en += spec.energy
				break
			end
		end
	end
	p.oxygen = math.min(100, o2)
	p.water = math.min(100, wa)
	p.greenery = math.min(100, gr)
	p.energy = math.min(100, en)
	p.terraformPct = math.min(100, math.floor((p.oxygen + p.water + p.greenery + p.energy) / 4))
	DataProfileService.setTerraform(plr, p.terraformPct)
	if mapRef then
		MapBuilder.updatePlanetAtmosphere(mapRef, p.planetSlot, p.terraformPct)
	end
end

local function findBuildingSpec(bId: string)
	for _, spec in ipairs(GameConfig.BUILDINGS) do
		if spec.id == bId then
			return spec
		end
	end
	return nil
end

local function notify(plr: Player, enMsg: string, viMsg: string)
	if not remotesRef then
		return
	end
	local msg = if (playerLang[plr.UserId] or "en") == "vi" then viMsg else enMsg
	remotesRef.toastNotify:FireClient(plr, msg)
end

local function syncPlayer(plr: Player)
	if not remotesRef then
		return
	end
	local prof = DataProfileService.get(plr)
	local st = playerPlanet[plr.UserId]
	if not st then
		return
	end
	local payload: StatePayload = {
		playerData = {
			ore = prof.ore,
			crystal = prof.crystal,
			credits = prof.credits,
			currentLocation = playerLocation[plr.UserId] or "HOME",
			planet = st,
			upgrades = prof.upgrades,
			dailyQuestProgress = prof.dailyQuestProgress,
			dailyQuestGoal = GameConfig.DAILY_QUEST_GOAL,
			dailyQuestClaimed = prof.dailyQuestClaimed,
		},
		solariaRateOreToCrystal = GameConfig.ORE_SELL_RATE,
		bannerEn = "Terraform " .. tostring(st.terraformPct) .. "% — Build structures on your spherical planet!",
		bannerVi = "Địa cầu hóa " .. tostring(st.terraformPct) .. "% — Xây công trình lên tiểu hành tinh cầu 3D!",
	}
	remotesRef.stateSync:FireClient(plr, payload)
end

local function teleportPlayer(plr: Player, pos: Vector3)
	local ch = plr.Character
	local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.new(pos)
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end
end

local function applyBuildingVisualOnNode(slot: number, nodeIdx: number, buildingId: string)
	if not mapRef then
		return
	end
	local spec = findBuildingSpec(buildingId)
	local nodePart = mapRef:FindFirstChild("PlanetNode_" .. tostring(slot) .. "_" .. tostring(nodeIdx))
	if not (spec and nodePart and nodePart:IsA("BasePart")) then
		return
	end
	local center = GameConfig.PLANET_CENTERS[slot]
	local dirRaw = GameConfig.NODE_DIRECTIONS[nodeIdx]
	if center and dirRaw then
		local dir = dirRaw.Unit
		local nodePos = center + dir * (GameConfig.PLANET_RADIUS + 1.0)
		-- Định hướng công trình hướng tâm pháp tuyến mặt cầu
		nodePart.CFrame = CFrame.lookAt(nodePos, nodePos + dir)
	end
	nodePart.Color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
	nodePart.Material = Enum.Material.Neon
	nodePart.Transparency = 0
	nodePart.Size = Vector3.new(4.2, 4.2, 5.0)
end

local function resetPlanetNodes(slot: number)
	if not mapRef then
		return
	end
	local center = GameConfig.PLANET_CENTERS[slot]
	for nIdx = 1, GameConfig.MAX_BUILD_NODES do
		local nodePart = mapRef:FindFirstChild("PlanetNode_" .. tostring(slot) .. "_" .. tostring(nIdx))
		if nodePart and nodePart:IsA("BasePart") then
			local dirRaw = GameConfig.NODE_DIRECTIONS[nIdx]
			if center and dirRaw then
				local nodePos = center + dirRaw.Unit * (GameConfig.PLANET_RADIUS + 1.0)
				nodePart.CFrame = CFrame.new(nodePos)
			end
			nodePart.Color = Color3.fromRGB(100, 116, 139)
			nodePart.Material = Enum.Material.SmoothPlastic
			nodePart.Transparency = 0.25
			nodePart.Size = Vector3.new(3.2, 1.6, 3.2)
		end
	end
	MapBuilder.updatePlanetAtmosphere(mapRef, slot, 0)
end

function PlanetSandboxService.init(mapFolder: Folder, remotes: RemotesBundle)
	mapRef = mapFolder
	remotesRef = remotes
end

function PlanetSandboxService.onPlayerAdded(plr: Player)
	local slot = assignSlot(plr.UserId)
	local prof = DataProfileService.get(plr)
	local restoredBuildings: { string } = {}
	for _, bId in ipairs(prof.buildings) do
		if findBuildingSpec(bId) and #restoredBuildings < GameConfig.MAX_BUILD_NODES then
			table.insert(restoredBuildings, bId)
		end
	end
	playerPlanet[plr.UserId] = {
		planetSlot = slot,
		oxygen = 0,
		water = 0,
		greenery = 0,
		energy = 0,
		terraformPct = 0,
		nodeCount = GameConfig.MAX_BUILD_NODES,
		buildings = restoredBuildings,
	}
	playerLocation[plr.UserId] = "HOME"
	resetPlanetNodes(slot)
	for bIdx, bId in ipairs(restoredBuildings) do
		applyBuildingVisualOnNode(slot, bIdx, bId)
	end
	recalcTerraform(plr)
	task.delay(0.6, function()
		if plr.Parent ~= nil then
			local center = GameConfig.PLANET_CENTERS[slot]
			teleportPlayer(plr, center + Vector3.new(0, GameConfig.PLANET_RADIUS + 4, 0))
		end
	end)
	syncPlayer(plr)
end

function PlanetSandboxService.onPlayerRemoving(userId: number)
	local st = playerPlanet[userId]
	if st then
		resetPlanetNodes(st.planetSlot)
	end
	playerPlanet[userId] = nil
	playerLocation[userId] = nil
	playerVisitBonusAt[userId] = nil
	playerLang[userId] = nil
end

function PlanetSandboxService.setLanguage(plr: Player, lang: "en" | "vi")
	playerLang[plr.UserId] = lang
	syncPlayer(plr)
end

function PlanetSandboxService.handleMine(plr: Player)
	local drillLvl = DataProfileService.get(plr).upgrades.laser_drill or 0
	local gained = 6 + drillLvl * 3
	DataProfileService.addResources(plr, gained, 0, MonetizationService.hasGamepass(plr, "double_ore"))
	syncPlayer(plr)
end

function PlanetSandboxService.handleBuild(plr: Player, buildingId: string)
	local st = playerPlanet[plr.UserId]
	if not st then
		return
	end
	if #st.buildings >= GameConfig.MAX_BUILD_NODES then
		notify(plr, "All 12 planet nodes are built!", "Cả 12 vị trí trên hành tinh đã được xây kín!")
		return
	end
	local spec = findBuildingSpec(buildingId)
	if not spec then
		return
	end
	local prof = DataProfileService.get(plr)
	if prof.ore < spec.oreCost then
		notify(plr, "Need " .. tostring(spec.oreCost) .. " Star Ore!", "Cần " .. tostring(spec.oreCost) .. " Quặng Sao!")
		return
	end
	DataProfileService.addResources(plr, -spec.oreCost, 0, false)
	table.insert(st.buildings, buildingId)
	DataProfileService.saveBuildings(plr, st.buildings)
	DataProfileService.recordBuild(plr)

	local nodeIdx = #st.buildings
	applyBuildingVisualOnNode(st.planetSlot, nodeIdx, buildingId)

	recalcTerraform(plr)
	notify(plr, "Built " .. spec.nameEn .. "! Terraform: " .. tostring(st.terraformPct) .. "%", "Đã xây " .. spec.nameVi .. "! Địa cầu hóa: " .. tostring(st.terraformPct) .. "%")
	syncPlayer(plr)
end

function PlanetSandboxService.handleTrade(plr: Player)
	local prof = DataProfileService.get(plr)
	if prof.ore < 10 then
		notify(plr, "Need at least 10 Ore to sell!", "Cần tối thiểu 10 Quặng Sao để bán!")
		return
	end
	local beacons = 0
	local st = playerPlanet[plr.UserId]
	if st then
		for _, bId in ipairs(st.buildings) do
			if bId == "beacon" then
				beacons += 1
			end
		end
	end
	local auroraMult = 1.0 + (prof.upgrades.aurora_ring or 0) * 0.1
	local creditsGain = math.floor((10 * GameConfig.ORE_SELL_RATE + beacons * 2) * auroraMult)
	DataProfileService.addResources(plr, -10, creditsGain, MonetizationService.hasGamepass(plr, "double_ore"))
	notify(plr, "Sold 10 Ore for +" .. tostring(creditsGain) .. " Credits!", "Đã bán 10 Quặng Sao thu +" .. tostring(creditsGain) .. " Credits!")
	syncPlayer(plr)
end

function PlanetSandboxService.handleFlyTo(plr: Player, dest: string)
	local st = playerPlanet[plr.UserId]
	if not st then
		return
	end
	if dest == "home" then
		playerLocation[plr.UserId] = "HOME"
		local center = GameConfig.PLANET_CENTERS[st.planetSlot]
		teleportPlayer(plr, center + Vector3.new(0, GameConfig.PLANET_RADIUS + 4, 0))
		notify(plr, "Landed on your Tiny Planet!", "Đã hạ cánh về Tiểu Hành Tinh của bạn!")
	elseif dest == "hub" then
		playerLocation[plr.UserId] = "HUB"
		teleportPlayer(plr, GameConfig.HUB_POS + Vector3.new(0, 3, 8))
		notify(plr, "Arrived at Central Trade Hub!", "Đã tới Trạm Chợ Trung Tâm!")
	elseif dest == "solaria" then
		playerLocation[plr.UserId] = "SOLARIA-7"
		teleportPlayer(plr, GameConfig.SOLARIA_POS + Vector3.new(0, 19, 0))
		local now = os.clock()
		local lastBonus = playerVisitBonusAt[plr.UserId] or 0
		if now - lastBonus >= 15.0 then
			playerVisitBonusAt[plr.UserId] = now
			local boostLvl = DataProfileService.get(plr).upgrades.rocket_boost or 0
			local bonusOre = 5 + boostLvl * 2
			DataProfileService.addResources(plr, bonusOre, 0, false)
			notify(plr, "Solaria-7 survey bonus: +" .. tostring(bonusOre) .. " Star Ore!", "Thưởng thám hiểm Solaria-7: +" .. tostring(bonusOre) .. " Quặng Sao!")
		else
			notify(plr, "Visiting AI neighbor planet Solaria-7!", "Đang thăm hành tinh láng giềng Solaria-7!")
		end
	end
	syncPlayer(plr)
end

function PlanetSandboxService.heartbeat(dt: number)
	droneAccum += dt
	if droneAccum >= 2.0 then
		droneAccum -= 2.0
		for _, plr in ipairs(Players:GetPlayers()) do
			local st = playerPlanet[plr.UserId]
			if st then
				local miners = 0
				local beacons = 0
				for _, bId in ipairs(st.buildings) do
					if bId == "miner" then
						miners += 1
					elseif bId == "beacon" then
						beacons += 1
					end
				end
				if miners > 0 or beacons > 0 then
					local speedMult = 1 + (DataProfileService.get(plr).upgrades.drone_speed or 0) * 0.25
					DataProfileService.addResources(
						plr,
						math.floor(miners * 4 * speedMult),
						beacons * 12,
						MonetizationService.hasGamepass(plr, "double_ore")
					)
				end
			end
		end
	end

	syncAccum += dt
	if syncAccum >= 0.6 then
		syncAccum = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			syncPlayer(plr)
		end
	end
end

return PlanetSandboxService
