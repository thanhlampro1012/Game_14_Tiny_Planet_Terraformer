--!strict
-- src/server/PlanetSandboxService.luau
-- Lõi gameplay server-authoritative của Game 14: chia 4 hành tinh, đào/xây/tái chế/bán, bay giữa các điểm,
-- ghé thăm + Like (Pha 3.1), bảng xếp hạng 3D (Pha 3.2), cực quang + mưa sao băng (Pha 2.1), skin (Pha 4.2).
-- Mọi phép tính tài nguyên đi qua Economy (thuần, có fuzz test) → không âm, không nhân bản.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local SphereMath = require(Shared:WaitForChild("SphereMath"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local DataProfileService = require(script.Parent:WaitForChild("DataProfileService"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))
local SpaceFxService = require(script.Parent:WaitForChild("SpaceFxService"))

type Lang = Localization.Lang
type Location = GameTypes.Location
type FxCue = GameTypes.FxCue
type FxKind = GameTypes.FxKind
type StatePayload = GameTypes.StatePayload

export type Remotes = { stateSync: RemoteEvent, toastNotify: RemoteEvent, fxCue: RemoteEvent }

type PState = {
	slot: number?,
	lang: Lang,
	location: Location,
	visiting: number,
	lastMineAt: number,
	lastFlyAt: number,
	droneAcc: number,
	locAcc: number,
	syncAcc: number,
	syncDirty: boolean,
	lastWaitMsgAt: number,
}

type SlotState = {
	owner: number?,
	center: Vector3,
	folder: Instance?,
	buildings: Folder?,
	crystals: { BasePart },
	meteorAcc: number,
}

local PlanetSandboxService = {}

local R = WorldData.PLANET_RADIUS
local SOLARIA_IDX = #WorldData.PLANET_CENTERS + 1

local function v3(t: WorldData.V3): Vector3
	return Vector3.new(t.x, t.y, t.z)
end

local BODIES: { SphereMath.Body } = {}
for _, c in ipairs(WorldData.PLANET_CENTERS) do
	table.insert(BODIES, { center = c, radius = R })
end
table.insert(BODIES, { center = WorldData.SOLARIA_CENTER, radius = WorldData.SOLARIA_RADIUS })

local RULES: Economy.Rules = {
	maxNodes = GameConfig.MAX_BUILD_NODES,
	mineBase = GameConfig.MINE_BASE,
	minePerDrill = GameConfig.MINE_PER_DRILL,
	crystalEvery = GameConfig.CRYSTAL_EVERY,
	recycleRefund = GameConfig.RECYCLE_REFUND,
	tradeBatch = GameConfig.TRADE_BATCH,
	sellRate = GameConfig.ORE_SELL_RATE,
	beaconBonus = GameConfig.TRADE_BEACON_BONUS,
	auroraPerLevel = GameConfig.TRADE_AURORA_PER_LEVEL,
	dronePerMiner = GameConfig.DRONE_ORE_PER_MINER,
	droneSpeedPerLevel = GameConfig.DRONE_SPEED_PER_LEVEL,
	creditsPerBeacon = GameConfig.DRONE_CREDITS_PER_BEACON,
}

local BASE_SPECS: { Economy.BuildingSpec } = {}
local VIP_SPECS: { Economy.BuildingSpec } = {}
for _, b in ipairs(GameConfig.BUILDINGS) do
	table.insert(BASE_SPECS, { id = b.id, ore = b.ore, crystal = b.crystal, o2 = b.o2, water = b.water, green = b.green, energy = b.energy })
	local vipOre = math.floor(b.ore * (1 - GameConfig.VIP_BUILD_DISCOUNT))
	table.insert(VIP_SPECS, { id = b.id, ore = vipOre, crystal = b.crystal, o2 = b.o2, water = b.water, green = b.green, energy = b.energy })
end

local pstate: { [number]: PState } = {}
local recycledCreditDebt: { [number]: number } = {}
local lastTerraform100FxAt: { [number]: number } = {}
local slots: { SlotState } = {}
local remotesRef: Remotes? = nil
local mapRef: Folder? = nil
local boardAcc = 0

----------------------------------------------------------------- tiện ích
local function langOf(plr: Player): Lang
	local st = pstate[plr.UserId]
	if st then
		return st.lang
	end
	return Localization.detectLang(plr.LocaleId)
end

local function buildingSpec(id: string): GameConfig.BuildingSpec?
	for _, b in ipairs(GameConfig.BUILDINGS) do
		if b.id == id then
			return b
		end
	end
	return nil
end

local function achievementSpec(id: string): GameConfig.AchievementSpec?
	for _, a in ipairs(GameConfig.ACHIEVEMENTS) do
		if a.id == id then
			return a
		end
	end
	return nil
end

local function hrpOf(plr: Player): BasePart?
	local ch = plr.Character
	if not ch then
		return nil
	end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

local function toV(p: Vector3): SphereMath.V3
	return { x = p.X, y = p.Y, z = p.Z }
end

local function isDouble(plr: Player): boolean
	return MonetizationService.hasGamepass(plr, "double_ore")
end

local function isVip(plr: Player): boolean
	return MonetizationService.hasGamepass(plr, "vip_architect")
end

local function specsFor(plr: Player): { Economy.BuildingSpec }
	return if isVip(plr) then VIP_SPECS else BASE_SPECS
end

local function terraformOf(buildings: { string }): Economy.Terraform
	return Economy.terraform(BASE_SPECS, buildings)
end

local function solariaCooldown(p: DataProfileService.StoredProfile): number
	local boost = p.upgrades.rocket_boost or 0
	return math.max(15, GameConfig.SOLARIA_COOLDOWN - boost * GameConfig.SOLARIA_COOLDOWN_PER_BOOST)
end

----------------------------------------------------------------- thông báo & hiệu ứng
function PlanetSandboxService.langOf(plr: Player): Lang
	return langOf(plr)
end

function PlanetSandboxService.notify(plr: Player, key: string, args: { string | number })
	local r = remotesRef
	if r then
		r.toastNotify:FireClient(plr, Localization.fmt(langOf(plr), key, args))
	end
end

-- Toast cho kết quả hành động: chèn tên (EN/VI) làm tham số {1}
function PlanetSandboxService.notifyResult(plr: Player, key: string, args: { string | number }, nameEn: string?, nameVi: string?)
	local lang = langOf(plr)
	local full: { string | number } = {}
	if nameEn then
		local nm: string | number = if lang == "vi" then (nameVi or nameEn) else nameEn
		table.insert(full, nm)
	end
	for _, a in ipairs(args) do
		table.insert(full, a)
	end
	PlanetSandboxService.notify(plr, key, full)
end

local function notifyAll(key: string, args: { string | number })
	local r = remotesRef
	if not r then
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		r.toastNotify:FireClient(plr, Localization.fmt(langOf(plr), key, args))
	end
end

local function sendFx(target: Player?, kind: FxKind, strength: number, textEn: string, textVi: string, pos: Vector3?, radius: number?)
	local r = remotesRef
	if not r then
		return
	end
	local p = pos or Vector3.zero
	local cue: FxCue = { kind = kind, strength = strength, textEn = textEn, textVi = textVi, x = p.X, y = p.Y, z = p.Z, radius = radius or 0 }
	if target then
		r.fxCue:FireClient(target, cue)
	else
		r.fxCue:FireAllClients(cue)
	end
end

local function markSync(plr: Player)
	local st = pstate[plr.UserId]
	if st then
		st.syncDirty = true
	end
end

local function announceAchievements(plr: Player, ids: { string })
	for _, id in ipairs(ids) do
		local a = achievementSpec(id)
		if a then
			PlanetSandboxService.notifyResult(plr, "msg_achievement", {}, a.nameEn, a.nameVi)
			sendFx(plr, "achievement", 1, a.nameEn, a.nameVi, nil, nil)
		end
	end
end

----------------------------------------------------------------- vị trí
-- Trả (loại, chỉ số thân, độ cao so với mặt đất): "planet" | "solaria" | "hub" | "space"
local function locate(pos: Vector3): (string, number, number)
	local idx, alt = SphereMath.nearestBody(toV(pos), BODIES, GameConfig.GRAVITY_INFLUENCE)
	if idx then
		if idx == SOLARIA_IDX then
			return "solaria", idx, alt
		end
		return "planet", idx, alt
	end
	local hub = WorldData.HUB_CENTER
	local flat = math.sqrt((pos.X - hub.x) ^ 2 + (pos.Z - hub.z) ^ 2)
	if flat <= GameConfig.HUB_RANGE and math.abs(pos.Y - hub.y) <= 30 then
		return "hub", 0, pos.Y - WorldData.HUB_TOP_Y
	end
	return "space", 0, math.huge
end

local function ownerOfSlot(slot: number): Player?
	local s = slots[slot]
	if s and s.owner then
		return Players:GetPlayerByUserId(s.owner)
	end
	return nil
end

----------------------------------------------------------------- hành tinh: dựng hình
local function planetFolder(slot: number): Instance?
	local map = mapRef
	if not map then
		return nil
	end
	local planets = map:FindFirstChild("Planets")
	return if planets then planets:FindFirstChild("Planet_" .. tostring(slot)) else nil
end

local function setNameplate(slot: number, text: string, gold: boolean)
	local folder = slots[slot].folder
	if not folder then
		return
	end
	local pad = folder:FindFirstChild("PlanetPad_" .. tostring(slot))
	if not (pad and pad:IsA("BasePart")) then
		return
	end
	local gui = pad:FindFirstChild("OwnerTag")
	if not gui then
		local bb = Instance.new("BillboardGui")
		bb.Name = "OwnerTag"
		bb.Size = UDim2.fromOffset(260, 56)
		bb.StudsOffset = Vector3.new(0, 9, 0)
		bb.MaxDistance = 420
		bb.LightInfluence = 0
		local lbl = Instance.new("TextLabel")
		lbl.Name = "Label"
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.TextStrokeTransparency = 0.35
		lbl.Parent = bb
		bb.Parent = pad
		gui = bb
	end
	local lbl = (gui :: Instance):FindFirstChild("Label")
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = text
		lbl.TextColor3 = if gold then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(226, 232, 240)
	end
end

local function highlightNextNode(slot: number, count: number, active: boolean)
	local folder = slots[slot].folder
	if not folder then
		return
	end
	for n = 1, GameConfig.MAX_BUILD_NODES do
		local node = folder:FindFirstChild("PlanetNode_" .. tostring(slot) .. "_" .. tostring(n))
		if node and node:IsA("BasePart") then
			local isNext = active and n == count + 1
			node.Material = if isNext then Enum.Material.Neon else Enum.Material.SmoothPlastic
			node.Color = if isNext then Color3.fromRGB(74, 222, 128) else Color3.fromRGB(100, 116, 139)
			node.Transparency = if n <= count then 1 else 0.2
		end
	end
end

local function refreshPlanet(slot: number)
	local s = slots[slot]
	local folder = s.folder
	if not folder then
		return
	end
	local owner = ownerOfSlot(slot)
	local holder = s.buildings
	if holder then
		holder:ClearAllChildren()
	end
	if not owner then
		MapBuilder.applyPlanetLook(folder :: Folder, slot, 0, DataProfileService.skinSpec("default"))
		SpaceFxService.setAurora(folder, s.center, R, false, slot)
		highlightNextNode(slot, 0, false)
		setNameplate(slot, string.format("Planet #%d · FREE / TRỐNG", slot), false)
		return
	end
	local p = DataProfileService.get(owner)
	local tf = terraformOf(p.buildings)
	if holder then
		for i, id in ipairs(p.buildings) do
			if i > GameConfig.MAX_BUILD_NODES then
				break
			end
			MapBuilder.buildModel(id, MapBuilder.nodeCFrame(s.center, i, R), holder, "Building_" .. tostring(i))
		end
	end
	MapBuilder.applyPlanetLook(folder :: Folder, slot, tf.pct, DataProfileService.skinSpec(p.skin))
	local auroraOn = tf.pct >= 100 or (tf.pct >= GameConfig.AURORA_PASS_MIN_PCT and MonetizationService.hasGamepass(owner, "aurora_sky"))
	SpaceFxService.setAurora(folder, s.center, R, auroraOn, slot)
	highlightNextNode(slot, #p.buildings, #p.buildings < GameConfig.MAX_BUILD_NODES)
	setNameplate(slot, string.format("%s · %d%%", owner.DisplayName, tf.pct), isVip(owner))
end

local function updateLeaderboard()
	local rows: { MapBuilder.BoardRow } = {}
	for slot = 1, #slots do
		local owner = ownerOfSlot(slot)
		if owner and DataProfileService.isLoaded(owner) then
			local p = DataProfileService.get(owner)
			table.insert(rows, { name = owner.DisplayName, pct = p.terraformPct, likes = p.stats.likesReceived or 0 })
		end
	end
	table.sort(rows, function(a: MapBuilder.BoardRow, b: MapBuilder.BoardRow): boolean
		if a.pct ~= b.pct then
			return a.pct > b.pct
		end
		if a.likes ~= b.likes then
			return a.likes > b.likes
		end
		return a.name < b.name
	end)
	MapBuilder.updateLeaderboard(rows)
end

----------------------------------------------------------------- đồng bộ trạng thái
local STAT_KEYS = { { key = "stat_o2", field = "oxygen", build = "biodome" }, { key = "stat_water", field = "water", build = "water" }, { key = "stat_green", field = "greenery", build = "biodome" }, { key = "stat_energy", field = "energy", build = "solar" } }

local function statValue(tf: Economy.Terraform, field: string): number
	if field == "oxygen" then
		return tf.oxygen
	elseif field == "water" then
		return tf.water
	elseif field == "greenery" then
		return tf.greenery
	end
	return tf.energy
end

local function banner(plr: Player, st: PState, lang: Lang): string
	if not DataProfileService.isLoaded(plr) then
		return Localization.t(lang, "banner_loading")
	end
	if not st.slot then
		return Localization.t(lang, "banner_guest")
	end
	local p = DataProfileService.get(plr)
	local tf = terraformOf(p.buildings)
	if tf.pct >= 100 then
		return Localization.t(lang, "banner_alive")
	end
	if st.location ~= "HOME" then
		return Localization.fmt(lang, "banner_go_home", { tf.pct })
	end
	if #p.buildings >= GameConfig.MAX_BUILD_NODES then
		return Localization.fmt(lang, "banner_full", { tf.pct })
	end
	local lowest = STAT_KEYS[1]
	for _, s in ipairs(STAT_KEYS) do
		if statValue(tf, s.field) < statValue(tf, lowest.field) then
			lowest = s
		end
	end
	local spec = buildingSpec(lowest.build)
	if not spec then
		return Localization.fmt(lang, "hud_terraform", { tf.pct })
	end
	local nm = if lang == "vi" then spec.nameVi else spec.nameEn
	local cost = Economy.specOf(specsFor(plr), spec.id)
	if cost and not Economy.canAfford(p, cost) then
		return Localization.fmt(lang, "banner_mine", { tf.pct, nm, cost.ore, cost.crystal })
	end
	return Localization.fmt(lang, "banner_need", { tf.pct, Localization.t(lang, lowest.key), nm })
end

local function neighbors(plr: Player): { GameTypes.NeighborInfo }
	local out: { GameTypes.NeighborInfo } = {}
	for slot = 1, #slots do
		local owner = ownerOfSlot(slot)
		if owner and owner ~= plr and DataProfileService.isLoaded(owner) then
			local p = DataProfileService.get(owner)
			table.insert(out, {
				userId = owner.UserId,
				name = owner.DisplayName,
				slot = slot,
				terraformPct = p.terraformPct,
				likes = p.stats.likesReceived or 0,
				likedByMe = DataProfileService.hasLiked(plr, owner.UserId),
			})
		end
	end
	return out
end

local function snapshot(plr: Player, st: PState): GameTypes.PlayerSnapshot
	local p = DataProfileService.get(plr)
	local tf = terraformOf(p.buildings)
	local readyIn = 0
	if p.lastSolariaAt > 0 then
		readyIn = math.max(0, math.ceil(solariaCooldown(p) - (os.time() - p.lastSolariaAt)))
	end
	local passes: { [string]: boolean } = {}
	for _, key in ipairs(MonetizationConfig.PASS_ORDER) do
		passes[key] = MonetizationService.hasGamepass(plr, key)
	end
	return {
		ore = p.ore,
		crystal = p.crystal,
		credits = p.credits,
		location = st.location,
		visitingUserId = st.visiting,
		planet = {
			slot = st.slot or 0,
			oxygen = tf.oxygen,
			water = tf.water,
			greenery = tf.greenery,
			energy = tf.energy,
			terraformPct = tf.pct,
			buildings = table.clone(p.buildings),
			skin = p.skin,
			likes = p.stats.likesReceived or 0,
		},
		upgrades = table.clone(p.upgrades),
		quests = DataProfileService.quests(plr),
		ownedSkins = table.clone(p.ownedSkins),
		equippedSkin = p.skin,
		achievements = table.clone(p.achievements),
		dailyReady = DataProfileService.dailyReady(plr),
		streak = p.streak,
		minesToCrystal = GameConfig.CRYSTAL_EVERY - ((p.stats.mines or 0) % GameConfig.CRYSTAL_EVERY),
		solariaReadyIn = readyIn,
		passes = passes,
		loaded = DataProfileService.isLoaded(plr),
	}
end

local function syncPlayer(plr: Player)
	local r = remotesRef
	local st = pstate[plr.UserId]
	if not r or not st then
		return
	end
	st.syncDirty = false
	st.syncAcc = 0
	local payload: StatePayload = {
		playerData = snapshot(plr, st),
		neighbors = neighbors(plr),
		bannerEn = banner(plr, st, "en"),
		bannerVi = banner(plr, st, "vi"),
	}
	r.stateSync:FireClient(plr, payload)
end

local function syncAllSoon()
	for _, st in pairs(pstate) do
		st.syncDirty = true
	end
end

function PlanetSandboxService.refresh(plr: Player)
	syncPlayer(plr)
end

function PlanetSandboxService.setLanguage(plr: Player, lang: Lang)
	local st = pstate[plr.UserId]
	if st then
		st.lang = lang
	end
	syncPlayer(plr)
end

----------------------------------------------------------------- di chuyển
local function teleport(plr: Player, dest: Vector3)
	local ch = plr.Character
	local hrp = hrpOf(plr)
	if not ch or not hrp then
		return
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	ch:PivotTo(CFrame.new(dest))
end

local function padTop(center: Vector3, radius: number): Vector3
	return center + Vector3.new(0, radius + 4.2, 0)
end

local function homePoint(st: PState): Vector3
	local slot = st.slot
	if slot then
		return padTop(slots[slot].center, R)
	end
	local hub = WorldData.HUB_CENTER
	return Vector3.new(hub.x, WorldData.HUB_TOP_Y + 3.5, hub.z + 12)
end

-- Cập nhật vị trí logic + thưởng khi tới nơi (Solaria, ghé thăm). Gọi định kỳ & trước mỗi hành động.
local function updateLocation(plr: Player, st: PState): (string, number, number)
	local hrp = hrpOf(plr)
	if not hrp then
		return "space", 0, math.huge
	end
	local kind, idx, alt = locate(hrp.Position)
	local newLoc: Location = "SPACE"
	local visiting = 0
	if kind == "planet" then
		if st.slot == idx then
			newLoc = "HOME"
		else
			newLoc = "VISIT"
			local owner = ownerOfSlot(idx)
			visiting = if owner then owner.UserId else 0
		end
	elseif kind == "solaria" then
		newLoc = "SOLARIA"
	elseif kind == "hub" then
		newLoc = "HUB"
	end
	local changed = newLoc ~= st.location or visiting ~= st.visiting
	st.location = newLoc
	st.visiting = visiting
	if changed and DataProfileService.isLoaded(plr) then
		if newLoc == "SOLARIA" then
			local p = DataProfileService.get(plr)
			local now = os.time()
			if Economy.solariaBonus(now, p.lastSolariaAt, solariaCooldown(p)) then
				local boost = p.upgrades.rocket_boost or 0
				local ore = GameConfig.SOLARIA_ORE + boost * GameConfig.SOLARIA_ORE_PER_BOOST
				DataProfileService.setSolariaAt(plr, now)
				DataProfileService.addResources(plr, ore, GameConfig.SOLARIA_CRYSTAL, 0)
				PlanetSandboxService.notify(plr, "msg_solaria_bonus", { ore, GameConfig.SOLARIA_CRYSTAL })
				sendFx(plr, "flash", 0.5, "", "", nil, nil)
			elseif os.clock() - st.lastWaitMsgAt > 8 then
				-- lơ lửng ở rìa vùng hút làm vị trí đổi qua lại → không spam toast
				st.lastWaitMsgAt = os.clock()
				local wait = math.ceil(solariaCooldown(p) - (now - p.lastSolariaAt))
				PlanetSandboxService.notify(plr, "msg_solaria_wait", { math.max(1, wait) })
			end
			if DataProfileService.markVisited(plr, "solaria") then
				announceAchievements(plr, DataProfileService.bumpStat(plr, "visits", 1))
			end
		elseif newLoc == "VISIT" and visiting ~= 0 then
			local owner = Players:GetPlayerByUserId(visiting)
			if owner then
				local op = DataProfileService.get(owner)
				PlanetSandboxService.notify(plr, "msg_visit", { owner.DisplayName, op.terraformPct })
				if DataProfileService.markVisited(plr, "u" .. tostring(visiting)) then
					announceAchievements(plr, DataProfileService.bumpStat(plr, "visits", 1))
				end
			end
		end
		markSync(plr)
	end
	return kind, idx, alt
end

function PlanetSandboxService.handleFly(plr: Player, dest: string)
	local st = pstate[plr.UserId]
	if not st or not hrpOf(plr) then
		return
	end
	local now = os.clock()
	if now - st.lastFlyAt < GameConfig.FLY_COOLDOWN then
		PlanetSandboxService.notify(plr, "msg_fly_wait", {})
		return
	end
	local target: Vector3? = nil
	local key = ""
	if dest == "home" then
		if not st.slot then
			PlanetSandboxService.notify(plr, "msg_no_slot", {})
			return
		end
		target, key = homePoint(st), "msg_fly_home"
	elseif dest == "hub" then
		local hub = WorldData.HUB_CENTER
		target, key = Vector3.new(hub.x, WorldData.HUB_TOP_Y + 3.5, hub.z + 12), "msg_fly_hub"
	elseif dest == "solaria" then
		target, key = padTop(v3(WorldData.SOLARIA_CENTER), WorldData.SOLARIA_RADIUS), "msg_fly_solaria"
	else
		local n = tonumber(string.match(dest, "^p([1-4])$"))
		if n and slots[n] then
			target = padTop(slots[n].center, R)
			key = if st.slot == n then "msg_fly_home" else "msg_fly_planet"
		end
	end
	if not target then
		return
	end
	st.lastFlyAt = now
	teleport(plr, target)
	sendFx(plr, "warp", 1, "", "", target, nil)
	if key == "msg_fly_planet" then
		PlanetSandboxService.notify(plr, key, { string.sub(dest, 2) })
	else
		PlanetSandboxService.notify(plr, key, {})
	end
	-- toast tới nơi (thưởng Solaria, "Đang thăm…") xếp hàng sau toast bay ở client
	updateLocation(plr, st)
	markSync(plr)
end

----------------------------------------------------------------- hành động kinh tế
local function nearestCrystal(slot: number, from: Vector3): Vector3?
	local best: Vector3? = nil
	local bestD = math.huge
	for _, c in ipairs(slots[slot].crystals) do
		local d = (c.Position - from).Magnitude
		if d < bestD then
			best, bestD = c.Position, d
		end
	end
	return best
end

local function requireHome(plr: Player, st: PState, maxAlt: number): boolean
	if not st.slot then
		PlanetSandboxService.notify(plr, "msg_guest_action", {})
		return false
	end
	local kind, idx, alt = updateLocation(plr, st)
	if kind ~= "planet" or idx ~= st.slot or alt > maxAlt then
		PlanetSandboxService.notify(plr, "msg_need_home", {})
		return false
	end
	return true
end

function PlanetSandboxService.handleMine(plr: Player)
	local st = pstate[plr.UserId]
	if not st or not DataProfileService.isLoaded(plr) then
		return
	end
	local now = os.clock()
	if now - st.lastMineAt < GameConfig.MINE_COOLDOWN then
		return
	end
	if not requireHome(plr, st, GameConfig.MINE_RANGE) then
		return
	end
	st.lastMineAt = now
	local p = DataProfileService.get(plr)
	local ore, crystal = Economy.mineYield(RULES, p.upgrades.laser_drill or 0, p.stats.mines or 0, isDouble(plr))
	DataProfileService.addResources(plr, ore, crystal, 0)
	local fresh = DataProfileService.bumpStat(plr, "mines", 1)
	local hrp = hrpOf(plr)
	local slot = st.slot :: number
	local target = if hrp then nearestCrystal(slot, hrp.Position) else nil
	local en = Localization.fmt("en", if crystal > 0 then "msg_mine_crystal" else "msg_mine", { ore })
	local vi = Localization.fmt("vi", if crystal > 0 then "msg_mine_crystal" else "msg_mine", { ore })
	sendFx(plr, "mine", if crystal > 0 then 1 else 0.4, en, vi, target, nil)
	announceAchievements(plr, fresh)
	markSync(plr)
end

local function afterPlanetChange(plr: Player, st: PState, oldPct: number)
	local p = DataProfileService.get(plr)
	local tf = terraformOf(p.buildings)
	DataProfileService.setBuildings(plr, p.buildings, tf.pct)
	announceAchievements(plr, DataProfileService.setStatMax(plr, "bestTerraform", tf.pct))
	local slot = st.slot
	if slot then
		refreshPlanet(slot)
		local s = slots[slot]
		if tf.pct >= 100 and oldPct < 100 then
			local now = os.clock()
			local lastFx = lastTerraform100FxAt[plr.UserId]
			if not lastFx or (now - lastFx) >= 120 then
				lastTerraform100FxAt[plr.UserId] = now
				notifyAll("msg_terraform_100", { plr.DisplayName })
				sendFx(nil, "meteor", GameConfig.METEOR_BURST, "", "", s.center, R)
				sendFx(plr, "terraform", 1, "", "", s.center, R)
				s.meteorAcc = 0
			end
		elseif oldPct < GameConfig.AURORA_PASS_MIN_PCT and tf.pct >= GameConfig.AURORA_PASS_MIN_PCT and MonetizationService.hasGamepass(plr, "aurora_sky") then
			notifyAll("msg_aurora", { plr.DisplayName })
		end
	end
	updateLeaderboard()
	syncAllSoon()
end

function PlanetSandboxService.handleBuild(plr: Player, id: string)
	local st = pstate[plr.UserId]
	if not st or not DataProfileService.isLoaded(plr) then
		return
	end
	if id ~= "recycle" and buildingSpec(id) == nil then
		PlanetSandboxService.notify(plr, "msg_invalid", {})
		return
	end
	if not requireHome(plr, st, GameConfig.MINE_RANGE + 10) then
		return
	end
	local p = DataProfileService.get(plr)
	local oldPct = terraformOf(p.buildings).pct
	local specs = specsFor(plr)
	if id == "recycle" then
		local last = p.buildings[#p.buildings]
		local ok, ore, crystal = Economy.recycleLast(RULES, specs, p, p.buildings)
		if not ok then
			PlanetSandboxService.notify(plr, "msg_recycle_none", {})
			return
		end
		-- Ghi nợ công trình đã tái chế để chặn vòng lặp Build -> Recycle farm nhiệm vụ & thành tựu vô hạn
		recycledCreditDebt[plr.UserId] = (recycledCreditDebt[plr.UserId] or 0) + 1
		local spec = buildingSpec(last or "")
		DataProfileService.markDirty(plr)
		PlanetSandboxService.notifyResult(plr, "msg_recycled", { ore, crystal }, if spec then spec.nameEn else last, if spec then spec.nameVi else last)
		afterPlanetChange(plr, st, oldPct)
		return
	end
	local ok, reason = Economy.build(RULES, specs, p, p.buildings, id)
	if not ok then
		if reason == "full" then
			PlanetSandboxService.notify(plr, "msg_build_full", {})
		elseif reason == "poor" then
			local cost = Economy.specOf(specs, id)
			PlanetSandboxService.notify(plr, "msg_build_poor", { if cost then cost.ore else 0, if cost then cost.crystal else 0 })
		else
			PlanetSandboxService.notify(plr, "msg_invalid", {})
		end
		return
	end
	DataProfileService.markDirty(plr)
	local spec = buildingSpec(id) :: GameConfig.BuildingSpec
	local newPct = terraformOf(p.buildings).pct
	PlanetSandboxService.notifyResult(plr, "msg_built", { newPct }, spec.nameEn, spec.nameVi)
	local slot = st.slot :: number
	local cf = MapBuilder.nodeCFrame(slots[slot].center, #p.buildings, R)
	sendFx(plr, "build", 1, spec.nameEn, spec.nameVi, cf.Position, nil)
	local debt = recycledCreditDebt[plr.UserId] or 0
	if debt > 0 then
		recycledCreditDebt[plr.UserId] = debt - 1
	else
		announceAchievements(plr, DataProfileService.bumpStat(plr, "builds", 1))
	end
	afterPlanetChange(plr, st, oldPct)
end

function PlanetSandboxService.handleTrade(plr: Player)
	local st = pstate[plr.UserId]
	if not st or not DataProfileService.isLoaded(plr) then
		return
	end
	local p = DataProfileService.get(plr)
	local kind = updateLocation(plr, st)
	local hasBeacon = Economy.count(p.buildings, "beacon") > 0
	if kind ~= "hub" and not hasBeacon then
		PlanetSandboxService.notify(plr, "msg_trade_far", {})
		return
	end
	local ok, gain = Economy.trade(RULES, p, p.buildings, p.upgrades.aurora_ring or 0, isDouble(plr))
	if not ok then
		PlanetSandboxService.notify(plr, "msg_trade_poor", { GameConfig.TRADE_BATCH })
		return
	end
	DataProfileService.markDirty(plr)
	PlanetSandboxService.notify(plr, "msg_traded", { GameConfig.TRADE_BATCH, gain })
	announceAchievements(plr, DataProfileService.bumpStat(plr, "trades", 1))
	markSync(plr)
end

function PlanetSandboxService.handleLike(plr: Player, targetUserId: number)
	local st = pstate[plr.UserId]
	if not st or not DataProfileService.isLoaded(plr) then
		return
	end
	if targetUserId == plr.UserId then
		PlanetSandboxService.notify(plr, "msg_like_self", {})
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	local tst = pstate[targetUserId]
	if not target or not tst or not tst.slot or not DataProfileService.isLoaded(target) then
		PlanetSandboxService.notify(plr, "msg_invalid", {})
		return
	end
	local hrp = hrpOf(plr)
	local center = slots[tst.slot :: number].center
	if not hrp or (hrp.Position - center).Magnitude > R + GameConfig.LIKE_RANGE then
		PlanetSandboxService.notify(plr, "msg_like_far", {})
		return
	end
	if DataProfileService.hasLiked(plr, targetUserId) then
		PlanetSandboxService.notify(plr, "msg_like_again", {})
		return
	end
	DataProfileService.markLiked(plr, targetUserId)
	DataProfileService.addResources(plr, 0, 0, GameConfig.LIKE_REWARD_GIVER)
	DataProfileService.addResources(target, 0, 0, GameConfig.LIKE_REWARD_TARGET)
	announceAchievements(plr, DataProfileService.bumpStat(plr, "likesGiven", 1))
	announceAchievements(target, DataProfileService.bumpStat(target, "likesReceived", 1))
	PlanetSandboxService.notify(plr, "msg_liked", { target.DisplayName, GameConfig.LIKE_REWARD_GIVER })
	PlanetSandboxService.notify(target, "msg_got_like", { plr.DisplayName, GameConfig.LIKE_REWARD_TARGET })
	sendFx(nil, "like", 1, "", "", center + Vector3.new(0, R + 8, 0), nil)
	updateLeaderboard()
	syncAllSoon()
end

-- Đổi skin xong (ShopAction) → đổi ngay ngoại hình hành tinh
function PlanetSandboxService.onSkinChanged(plr: Player)
	local st = pstate[plr.UserId]
	if st and st.slot then
		refreshPlanet(st.slot :: number)
	end
	markSync(plr)
end

-- GamePass vừa mở (Aurora → bật vòng ở 50%, VIP → bảng tên vàng)
function PlanetSandboxService.onPassUnlocked(plr: Player, _passKey: string)
	local st = pstate[plr.UserId]
	if st and st.slot then
		refreshPlanet(st.slot :: number)
	end
	syncPlayer(plr)
end

function PlanetSandboxService.grantProduct(plr: Player, credits: number, ore: number)
	DataProfileService.addResources(plr, ore, 0, credits)
	syncPlayer(plr)
end

----------------------------------------------------------------- vòng đời người chơi
local function freeSlot(): number?
	for i, s in ipairs(slots) do
		if s.owner == nil then
			return i
		end
	end
	return nil
end

function PlanetSandboxService.onPlayerAdded(plr: Player)
	local st: PState = {
		slot = nil,
		lang = Localization.detectLang(plr.LocaleId),
		location = "HUB",
		visiting = 0,
		lastMineAt = 0,
		lastFlyAt = 0,
		droneAcc = 0,
		locAcc = 0,
		syncAcc = 0,
		syncDirty = true,
		lastWaitMsgAt = -100,
	}
	pstate[plr.UserId] = st
	local slot = freeSlot()
	if slot then
		slots[slot].owner = plr.UserId
		st.slot = slot
		-- Hồ sơ cũ (trước khi cân bằng lại) → tính lại % từ danh sách công trình hợp lệ
		local p = DataProfileService.get(plr)
		local clean: { string } = {}
		for _, id in ipairs(p.buildings) do
			if buildingSpec(id) and #clean < GameConfig.MAX_BUILD_NODES then
				table.insert(clean, id)
			end
		end
		local tf = terraformOf(clean)
		if #clean ~= #p.buildings or tf.pct ~= p.terraformPct then
			DataProfileService.setBuildings(plr, clean, tf.pct)
		end
		refreshPlanet(slot)
		PlanetSandboxService.notify(plr, "msg_welcome", { slot })
		if plr.Character then
			teleport(plr, homePoint(st))
		end
	else
		PlanetSandboxService.notify(plr, "msg_no_slot", {})
	end
	if DataProfileService.hasStore() and not DataProfileService.isPersistent(plr) then
		PlanetSandboxService.notify(plr, "msg_save_off", {})
	end
	updateLeaderboard()
	syncAllSoon()
end

function PlanetSandboxService.onCharacterAdded(plr: Player)
	local st = pstate[plr.UserId]
	if st and st.slot then
		teleport(plr, homePoint(st))
	end
	if st then
		updateLocation(plr, st)
		markSync(plr)
	end
end

function PlanetSandboxService.onPlayerRemoving(userId: number)
	local st = pstate[userId]
	pstate[userId] = nil
	recycledCreditDebt[userId] = nil
	lastTerraform100FxAt[userId] = nil
	if st and st.slot then
		local slot = st.slot :: number
		slots[slot].owner = nil
		refreshPlanet(slot)
	end
	updateLeaderboard()
	syncAllSoon()
end

----------------------------------------------------------------- nhịp server
function PlanetSandboxService.heartbeat(dt: number)
	for _, plr in ipairs(Players:GetPlayers()) do
		local st = pstate[plr.UserId]
		if st then
			-- drone tự đào (chỉ khi có Drone/Đèn), không phụ thuộc vị trí
			st.droneAcc += dt
			if st.droneAcc >= GameConfig.DRONE_TICK then
				st.droneAcc -= GameConfig.DRONE_TICK
				if DataProfileService.isLoaded(plr) and st.slot then
					local p = DataProfileService.get(plr)
					local ore, credits = Economy.droneIncome(RULES, p.buildings, p.upgrades.drone_speed or 0, isDouble(plr))
					if ore > 0 or credits > 0 then
						DataProfileService.addResources(plr, ore, 0, credits)
						st.syncDirty = true
					end
				end
			end
			-- vị trí + lưới an toàn khi rơi khỏi vũ trụ
			st.locAcc += dt
			if st.locAcc >= 0.4 then
				st.locAcc = 0
				local hrp = hrpOf(plr)
				if hrp and (hrp.Position.Y < GameConfig.SAFETY_Y or hrp.Position.Magnitude > 900) then
					teleport(plr, homePoint(st))
					PlanetSandboxService.notify(plr, "msg_rescued", {})
				end
				updateLocation(plr, st)
			end
			st.syncAcc += dt
			if (st.syncDirty and st.syncAcc >= 0.15) or st.syncAcc >= 2 then
				syncPlayer(plr)
			end
		end
	end
	-- mưa sao băng định kỳ trên hành tinh đã sống
	for slot, s in ipairs(slots) do
		local owner = ownerOfSlot(slot)
		if owner and DataProfileService.isLoaded(owner) and DataProfileService.get(owner).terraformPct >= 100 then
			s.meteorAcc += dt
			if s.meteorAcc >= GameConfig.METEOR_INTERVAL then
				s.meteorAcc = 0
				sendFx(nil, "meteor", GameConfig.METEOR_SMALL, "", "", s.center, R)
			end
		end
	end
	boardAcc += dt
	if boardAcc >= GameConfig.LEADERBOARD_REFRESH then
		boardAcc = 0
		updateLeaderboard()
	end
end

function PlanetSandboxService.init(mapFolder: Folder, remotes: Remotes)
	mapRef = mapFolder
	remotesRef = remotes
	for i, c in ipairs(WorldData.PLANET_CENTERS) do
		local folder = planetFolder(i)
		local s: SlotState = { owner = nil, center = v3(c), folder = folder, buildings = nil, crystals = {}, meteorAcc = 0 }
		if folder then
			local holder = folder:FindFirstChild("Buildings")
			if not (holder and holder:IsA("Folder")) then
				local f = Instance.new("Folder")
				f.Name = "Buildings"
				f.Parent = folder
				holder = f
			end
			s.buildings = holder :: Folder
			for _, d in ipairs(folder:GetChildren()) do
				if d:IsA("BasePart") and string.sub(d.Name, 1, 11) == "OreCrystal_" then
					table.insert(s.crystals, d)
				end
			end
		end
		slots[i] = s
	end
	for i = 1, #slots do
		refreshPlanet(i)
	end
	updateLeaderboard()
end

-- Dùng cho test/kiểm tra: số slot đang có chủ
function PlanetSandboxService.ownedSlots(): number
	local n = 0
	for _, s in ipairs(slots) do
		if s.owner then
			n += 1
		end
	end
	return n
end

return PlanetSandboxService
