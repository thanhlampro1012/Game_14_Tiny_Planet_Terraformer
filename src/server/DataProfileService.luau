--!strict
-- src/server/DataProfileService.luau
-- Lưu trữ DataStoreService:UpdateAsync (fallback RAM trong Studio) cho Tiny Planet Terraformer

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

export type StoredProfile = {
	ore: number,
	crystal: number,
	credits: number,
	terraformPct: number,
	buildings: { string },
	streak: number,
	lastDailyDay: number,
	dailyQuestDay: number,
	dailyQuestProgress: number,
	dailyQuestClaimed: boolean,
	upgrades: { [string]: number },
	redeemedCodes: { [string]: boolean },
}

local DataProfileService = {}
local DS_NAME = "TinyPlanetTerraformer_LIVE_v1"
local profiles: { [number]: StoredProfile } = {}
local dirty: { [number]: boolean } = {}
local store: DataStore? = nil

local function defaultProf(): StoredProfile
	return {
		ore = GameConfig.STARTING_ORE,
		crystal = GameConfig.STARTING_CRYSTAL,
		credits = GameConfig.STARTING_CREDITS,
		terraformPct = 0,
		buildings = {},
		streak = 0,
		lastDailyDay = 0,
		dailyQuestDay = 0,
		dailyQuestProgress = 0,
		dailyQuestClaimed = false,
		upgrades = { laser_drill = 0, drone_speed = 0, aurora_ring = 0, rocket_boost = 0 },
		redeemedCodes = {},
	}
end

local function utcDay(): number
	return math.floor(os.time() / 86400)
end

local function syncStats(plr: Player, p: StoredProfile)
	local ls = plr:FindFirstChild("leaderstats")
	if not ls then
		local f = Instance.new("Folder")
		f.Name = "leaderstats"
		f.Parent = plr
		ls = f
	end
	local cObj = ls:FindFirstChild("Credits")
	if not cObj then
		local iv = Instance.new("IntValue")
		iv.Name = "Credits"
		iv.Parent = ls
		cObj = iv
	end
	local tObj = ls:FindFirstChild("Terraform%")
	if not tObj then
		local iv = Instance.new("IntValue")
		iv.Name = "Terraform%"
		iv.Parent = ls
		tObj = iv
	end
	local cIv = cObj :: IntValue
	cIv.Value = math.floor(p.credits)
	local tIv = tObj :: IntValue
	tIv.Value = math.floor(p.terraformPct)
end

function DataProfileService.init()
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(DS_NAME)
	end)
	if ok then
		store = ds :: DataStore
	end
end

function DataProfileService.loadPlayer(plr: Player): StoredProfile
	local p = defaultProf()
	if store then
		local ok, raw = pcall(function()
			return (store :: DataStore):GetAsync("u_" .. tostring(plr.UserId))
		end)
		if ok and type(raw) == "table" then
			local tbl = raw :: { [string]: unknown }
			if type(tbl.ore) == "number" then
				p.ore = math.max(0, math.floor(tbl.ore :: number))
			end
			if type(tbl.crystal) == "number" then
				p.crystal = math.max(0, math.floor(tbl.crystal :: number))
			end
			if type(tbl.credits) == "number" then
				p.credits = math.max(0, math.floor(tbl.credits :: number))
			end
			if type(tbl.terraformPct) == "number" then
				p.terraformPct = math.clamp(math.floor(tbl.terraformPct :: number), 0, 100)
			end
			if type(tbl.buildings) == "table" then
				local restored: { string } = {}
				for _, bVal in ipairs(tbl.buildings :: { unknown }) do
					if type(bVal) == "string" and #restored < GameConfig.MAX_BUILD_NODES then
						table.insert(restored, bVal :: string)
					end
				end
				p.buildings = restored
			end
			if type(tbl.upgrades) == "table" then
				for uKey, uVal in pairs(tbl.upgrades :: { [string]: unknown }) do
					if type(uVal) == "number" then
						p.upgrades[uKey] = math.clamp(math.floor(uVal :: number), 0, 5)
					end
				end
			end
			if type(tbl.streak) == "number" then
				p.streak = math.max(0, math.floor(tbl.streak :: number))
			end
			if type(tbl.lastDailyDay) == "number" then
				p.lastDailyDay = math.floor(tbl.lastDailyDay :: number)
			end
			if type(tbl.dailyQuestDay) == "number" then
				p.dailyQuestDay = math.floor(tbl.dailyQuestDay :: number)
			end
			if type(tbl.dailyQuestProgress) == "number" then
				p.dailyQuestProgress = math.max(0, math.floor(tbl.dailyQuestProgress :: number))
			end
			if type(tbl.dailyQuestClaimed) == "boolean" then
				p.dailyQuestClaimed = tbl.dailyQuestClaimed :: boolean
			end
			if type(tbl.redeemedCodes) == "table" then
				for cKey, cFlag in pairs(tbl.redeemedCodes :: { [string]: unknown }) do
					if cFlag == true then
						p.redeemedCodes[cKey] = true
					end
				end
			end
		end
	end
	local today = utcDay()
	if p.dailyQuestDay ~= today then
		p.dailyQuestDay = today
		p.dailyQuestProgress = 0
		p.dailyQuestClaimed = false
	end
	profiles[plr.UserId] = p
	dirty[plr.UserId] = false
	syncStats(plr, p)
	return p
end

function DataProfileService.get(plr: Player): StoredProfile
	return profiles[plr.UserId] or DataProfileService.loadPlayer(plr)
end

function DataProfileService.addResources(plr: Player, oreDelta: number, creditDelta: number, doublePass: boolean)
	local p = DataProfileService.get(plr)
	local addOre = math.floor(oreDelta)
	local addCred = math.floor(creditDelta)
	if doublePass and addOre > 0 then
		addOre *= 2
	end
	if doublePass and addCred > 0 then
		addCred *= 2
	end
	p.ore = math.max(0, p.ore + addOre)
	p.credits = math.max(0, p.credits + addCred)
	dirty[plr.UserId] = true
	syncStats(plr, p)
end

function DataProfileService.setTerraform(plr: Player, pct: number)
	local p = DataProfileService.get(plr)
	p.terraformPct = math.clamp(math.floor(pct), 0, 100)
	dirty[plr.UserId] = true
	syncStats(plr, p)
end

function DataProfileService.saveBuildings(plr: Player, list: { string })
	local p = DataProfileService.get(plr)
	local copy: { string } = {}
	for _, bId in ipairs(list) do
		table.insert(copy, bId)
	end
	p.buildings = copy
	dirty[plr.UserId] = true
end

function DataProfileService.recordBuild(plr: Player)
	local p = DataProfileService.get(plr)
	p.dailyQuestProgress = math.min(GameConfig.DAILY_QUEST_GOAL, p.dailyQuestProgress + 1)
	dirty[plr.UserId] = true
end

function DataProfileService.buyUpgrade(plr: Player, upgId: string): (boolean, string)
	local p = DataProfileService.get(plr)
	local found: { id: string, baseCost: number, stepCost: number, maxLevel: number }? = nil
	for _, spec in ipairs(GameConfig.F2P_UPGRADES) do
		if spec.id == upgId then
			found = spec
			break
		end
	end
	if not found then
		return false, "Invalid upgrade"
	end
	local lvl = p.upgrades[upgId] or 0
	if lvl >= found.maxLevel then
		return false, "Max level"
	end
	local cost = found.baseCost + lvl * found.stepCost
	if p.credits < cost then
		return false, "Not enough Credits"
	end
	p.credits -= cost
	p.upgrades[upgId] = lvl + 1
	dirty[plr.UserId] = true
	syncStats(plr, p)
	return true, "Upgraded " .. upgId .. " Lv." .. tostring(lvl + 1)
end

function DataProfileService.claimDaily(plr: Player): (boolean, number)
	local p = DataProfileService.get(plr)
	local today = utcDay()
	if p.lastDailyDay == today then
		return false, 0
	end
	p.streak = if p.lastDailyDay == today - 1 then ((p.streak % #GameConfig.DAILY_REWARDS) + 1) else 1
	p.lastDailyDay = today
	local rew = GameConfig.DAILY_REWARDS[p.streak] or 100
	DataProfileService.addResources(plr, 0, rew, false)
	return true, rew
end

function DataProfileService.claimQuest(plr: Player): (boolean, number)
	local p = DataProfileService.get(plr)
	if p.dailyQuestClaimed or p.dailyQuestProgress < GameConfig.DAILY_QUEST_GOAL then
		return false, 0
	end
	p.dailyQuestClaimed = true
	DataProfileService.addResources(plr, 0, GameConfig.DAILY_QUEST_REWARD, false)
	return true, GameConfig.DAILY_QUEST_REWARD
end

function DataProfileService.redeemCode(plr: Player, rawCode: string): (boolean, number)
	local code = string.upper(string.gsub(rawCode, "%s+", ""))
	local rew = GameConfig.GIFTCODES[code]
	if not rew then
		return false, 0
	end
	local p = DataProfileService.get(plr)
	if p.redeemedCodes[code] then
		return false, 0
	end
	p.redeemedCodes[code] = true
	DataProfileService.addResources(plr, 0, rew, false)
	return true, rew
end

function DataProfileService.savePlayer(userId: number)
	if not store or not dirty[userId] then
		return
	end
	local snap = profiles[userId]
	if not snap then
		return
	end
	dirty[userId] = false
	local ok = pcall(function()
		(store :: DataStore):UpdateAsync("u_" .. tostring(userId), function(_old: unknown)
			return snap
		end)
	end)
	if not ok then
		dirty[userId] = true
	end
end

function DataProfileService.cleanupPlayer(userId: number)
	DataProfileService.savePlayer(userId)
	profiles[userId] = nil
	dirty[userId] = nil
end

function DataProfileService.saveAllActive()
	for _, plr in ipairs(Players:GetPlayers()) do
		DataProfileService.savePlayer(plr.UserId)
	end
end

return DataProfileService
