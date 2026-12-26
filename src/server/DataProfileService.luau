--!strict
-- src/server/DataProfileService.luau
-- Hồ sơ người chơi v2: UpdateAsync, KHÔNG ghi đè khi tải thất bại, migrate bản v1, chỉ số trọn đời + trong ngày,
-- skin hành tinh, thành tựu + BadgeService, Like theo ngày, lịch sử giao dịch Robux (chống cộng đôi).

local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))

type QuestState = GameTypes.QuestState

export type SessionLock = {
	jobId: string,
	lockedAt: number,
}

export type StoredProfile = {
	v: number,
	sessionLock: SessionLock?,
	ore: number,
	crystal: number,
	credits: number,
	terraformPct: number,
	buildings: { string },
	skin: string,
	ownedSkins: { [string]: boolean },
	streak: number,
	lastDailyDay: number,
	upgrades: { [string]: number },
	redeemedCodes: { [string]: boolean },
	stats: { [string]: number },
	day: number,
	dayStats: { [string]: number },
	questsClaimed: { [string]: boolean },
	likedToday: { [string]: boolean },
	visitedToday: { [string]: boolean },
	achievements: { [string]: boolean },
	purchases: { string },
	lastSolariaAt: number,
}

-- nameEn/nameVi (nếu có) được chèn làm tham số {1} theo ngôn ngữ người chơi khi hiện toast
export type ActionResult = {
	ok: boolean,
	key: string,
	args: { string | number },
	nameEn: string?,
	nameVi: string?,
}

local DataProfileService = {}
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local DS_NAME = "TinyPlanetTerraformer_LIVE_v1"
local EFFECTIVE_DS_NAME = if IS_STUDIO then "TinyPlanetTerraformer_STUDIO_v1" else DS_NAME
local STAT_KEYS = { "builds", "trades", "visits", "likesGiven", "likesReceived", "bestTerraform", "mines" }
local MAX_PURCHASE_LOG = 60
local SESSION_LOCK_TTL_SEC = 300
local CURRENT_JOB_ID = if #game.JobId > 0 then game.JobId else HttpService:GenerateGUID(false)

local profiles: { [number]: StoredProfile } = {}
local savesInFlight = 0
local dirty: { [number]: boolean } = {}
local loadOk: { [number]: boolean } = {}
local writing: { [number]: boolean } = {}
local closing: { [number]: boolean } = {}
local store: DataStore? = nil

local ACH_GOALS: { Economy.StatGoal } = {}
for _, a in ipairs(GameConfig.ACHIEVEMENTS) do
	table.insert(ACH_GOALS, { id = a.id, stat = a.stat, goal = a.goal })
end

local VALID_BUILDINGS: { [string]: boolean } = {}
for _, b in ipairs(GameConfig.BUILDINGS) do
	VALID_BUILDINGS[b.id] = true
end

local function utcDay(): number
	return math.floor(os.time() / 86400)
end

local function defaultProf(): StoredProfile
	local stats: { [string]: number } = {}
	for _, k in ipairs(STAT_KEYS) do
		stats[k] = 0
	end
	local upgrades: { [string]: number } = {}
	for _, u in ipairs(GameConfig.F2P_UPGRADES) do
		upgrades[u.id] = 0
	end
	return {
		v = 2,
		sessionLock = nil,
		ore = GameConfig.STARTING_ORE,
		crystal = GameConfig.STARTING_CRYSTAL,
		credits = GameConfig.STARTING_CREDITS,
		terraformPct = 0,
		buildings = {},
		skin = "default",
		ownedSkins = { default = true },
		streak = 0,
		lastDailyDay = 0,
		upgrades = upgrades,
		redeemedCodes = {},
		stats = stats,
		day = utcDay(),
		dayStats = {},
		questsClaimed = {},
		likedToday = {},
		visitedToday = {},
		achievements = {},
		purchases = {},
		lastSolariaAt = 0,
	}
end

local function num(v: unknown, lo: number, hi: number): number?
	if type(v) == "number" and v == v then
		return math.clamp(math.floor(v), lo, hi)
	end
	return nil
end

local function findSkin(id: string): GameConfig.SkinSpec?
	for _, s in ipairs(GameConfig.SKINS) do
		if s.id == id then
			return s
		end
	end
	return nil
end

local function flagMap(raw: unknown, into: { [string]: boolean }, accept: ((string) -> boolean)?)
	if type(raw) ~= "table" then
		return
	end
	for k, flag in pairs(raw :: { [string]: unknown }) do
		if type(k) == "string" and flag == true and (accept == nil or accept(k)) then
			into[k] = true
		end
	end
end

-- Đọc dữ liệu thô (kể cả bản v1 cũ) thành hồ sơ v2 hợp lệ
local function decode(raw: { [string]: unknown }): StoredProfile
	local p = defaultProf()
	p.ore = num(raw.ore, 0, 1e9) or p.ore
	p.crystal = num(raw.crystal, 0, 1e9) or p.crystal
	p.credits = num(raw.credits, 0, 1e9) or p.credits
	p.terraformPct = num(raw.terraformPct, 0, 100) or 0
	if type(raw.buildings) == "table" then
		local list: { string } = {}
		for _, b in ipairs(raw.buildings :: { unknown }) do
			if type(b) == "string" and VALID_BUILDINGS[b :: string] and #list < GameConfig.MAX_BUILD_NODES then
				table.insert(list, b :: string)
			end
		end
		p.buildings = list
	end
	flagMap(raw.ownedSkins, p.ownedSkins, function(k: string): boolean
		return findSkin(k) ~= nil
	end)
	if type(raw.skin) == "string" and p.ownedSkins[raw.skin :: string] then
		p.skin = raw.skin :: string
	end
	p.streak = num(raw.streak, 0, #GameConfig.DAILY_REWARDS) or 0
	p.lastDailyDay = num(raw.lastDailyDay, 0, 1e7) or 0
	if type(raw.upgrades) == "table" then
		for k, val in pairs(raw.upgrades :: { [string]: unknown }) do
			local lvl = num(val, 0, 5)
			if lvl and p.upgrades[k] ~= nil then
				p.upgrades[k] = lvl
			end
		end
	end
	flagMap(raw.redeemedCodes, p.redeemedCodes, nil)
	if type(raw.stats) == "table" then
		local st = raw.stats :: { [string]: unknown }
		for _, k in ipairs(STAT_KEYS) do
			p.stats[k] = num(st[k], 0, 1e9) or 0
		end
	end
	-- v1 không có stats: suy ra từ dữ liệu cũ để thành tựu không bị mất
	p.stats.builds = math.max(p.stats.builds or 0, #p.buildings)
	p.stats.bestTerraform = math.max(p.stats.bestTerraform or 0, p.terraformPct)
	p.day = num(raw.day, 0, 1e7) or num(raw.dailyQuestDay, 0, 1e7) or utcDay()
	if type(raw.dayStats) == "table" then
		for k, val in pairs(raw.dayStats :: { [string]: unknown }) do
			local n = num(val, 0, 1e6)
			if n and type(k) == "string" then
				p.dayStats[k] = n
			end
		end
	elseif num(raw.dailyQuestProgress, 0, 1e6) then
		p.dayStats.builds = num(raw.dailyQuestProgress, 0, 1e6) or 0
	end
	flagMap(raw.questsClaimed, p.questsClaimed, nil)
	if raw.dailyQuestClaimed == true then
		p.questsClaimed.build = true
	end
	flagMap(raw.likedToday, p.likedToday, nil)
	flagMap(raw.visitedToday, p.visitedToday, nil)
	flagMap(raw.achievements, p.achievements, nil)
	if type(raw.purchases) == "table" then
		for _, id in ipairs(raw.purchases :: { unknown }) do
			if type(id) == "string" and #p.purchases < MAX_PURCHASE_LOG then
				table.insert(p.purchases, id :: string)
			end
		end
	end
	p.lastSolariaAt = num(raw.lastSolariaAt, 0, 1e12) or 0
	return p
end

local function rollDay(p: StoredProfile)
	local today = utcDay()
	if p.day ~= today then
		p.day = today
		p.dayStats = {}
		p.questsClaimed = {}
		p.likedToday = {}
		p.visitedToday = {}
	end
end

local function syncStats(plr: Player, p: StoredProfile)
	local ls = plr:FindFirstChild("leaderstats")
	if not ls then
		local f = Instance.new("Folder")
		f.Name = "leaderstats"
		f.Parent = plr
		ls = f
	end
	local folder = ls :: Instance
	local function setInt(name: string, value: number)
		local obj = folder:FindFirstChild(name)
		if not obj then
			local iv = Instance.new("IntValue")
			iv.Name = name
			iv.Parent = folder
			obj = iv
		end
		if obj and obj:IsA("IntValue") then
			obj.Value = math.floor(value)
		end
	end
	setInt("Terraform%", p.terraformPct)
	setInt("Credits", p.credits)
end

function DataProfileService.init()
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(EFFECTIVE_DS_NAME)
	end)
	if ok then
		store = ds
	end
end

local function cloneProfile(p: StoredProfile): StoredProfile
	local copy = table.clone(p)
	copy.buildings = table.clone(p.buildings)
	copy.ownedSkins = table.clone(p.ownedSkins)
	copy.upgrades = table.clone(p.upgrades)
	copy.redeemedCodes = table.clone(p.redeemedCodes)
	copy.stats = table.clone(p.stats)
	copy.dayStats = table.clone(p.dayStats)
	copy.questsClaimed = table.clone(p.questsClaimed)
	copy.likedToday = table.clone(p.likedToday)
	copy.visitedToday = table.clone(p.visitedToday)
	copy.achievements = table.clone(p.achievements)
	copy.purchases = table.clone(p.purchases)
	return copy
end

local function hasForeignLock(raw: unknown, nowSec: number): boolean
	if type(raw) ~= "table" then
		return false
	end
	local lock = (raw :: { [string]: unknown }).sessionLock
	if type(lock) ~= "table" then
		return false
	end
	local lt = lock :: { [string]: unknown }
	local jobId = lt.jobId
	if type(jobId) ~= "string" or jobId == "" or jobId == CURRENT_JOB_ID then
		return false
	end
	local lockedAt = if type(lt.lockedAt) == "number" then lt.lockedAt else 0
	return (nowSec - lockedAt) < SESSION_LOCK_TTL_SEC
end

local function ownsLock(raw: unknown): boolean
	if type(raw) ~= "table" then
		return false
	end
	local lock = (raw :: { [string]: unknown }).sessionLock
	if type(lock) ~= "table" then
		return false
	end
	return (lock :: { [string]: unknown }).jobId == CURRENT_JOB_ID
end

function DataProfileService.loadPlayer(plr: Player): StoredProfile
	local p = defaultProf()
	local ok = false
	if store then
		local ds = store :: DataStore
		local key = "u_" .. tostring(plr.UserId)
		for attempt = 1, 3 do
			local acquired: StoredProfile? = nil
			local success = pcall(function()
				ds:UpdateAsync(key, function(raw: unknown)
					acquired = nil
					local nowSec = os.time()
					if hasForeignLock(raw, nowSec) then
						return nil -- server khác đang giữ khoá phiên: không ghi đè
					end
					local decoded = if type(raw) == "table" then decode(raw :: { [string]: unknown }) else defaultProf()
					decoded.sessionLock = { jobId = CURRENT_JOB_ID, lockedAt = nowSec }
					acquired = decoded
					return decoded
				end)
			end)
			if success and acquired ~= nil then
				ok = true
				p = acquired
				break
			end
			if attempt < 3 then
				task.wait(attempt)
			end
		end
	end
	if plr.Parent == nil then
		if ok and store then
			local dsRef = store :: DataStore
			local releaseKey = "u_" .. tostring(plr.UserId)
			savesInFlight += 1
			task.spawn(function()
				pcall(function()
					dsRef:UpdateAsync(releaseKey, function(raw: unknown)
						if not ownsLock(raw) then
							return nil
						end
						local nextTbl = table.clone(raw :: { [string]: unknown })
						nextTbl.sessionLock = nil
						return nextTbl
					end)
				end)
				savesInFlight = math.max(0, savesInFlight - 1)
			end)
		end
		return p
	end
	rollDay(p)
	profiles[plr.UserId] = p
	dirty[plr.UserId] = false
	loadOk[plr.UserId] = ok
	syncStats(plr, p)
	return p
end

function DataProfileService.isPersistent(plr: Player): boolean
	return loadOk[plr.UserId] == true
end

function DataProfileService.hasStore(): boolean
	return store ~= nil
end

function DataProfileService.isLoaded(plr: Player): boolean
	return profiles[plr.UserId] ~= nil and not closing[plr.UserId]
end

-- Không bao giờ gọi DataStore ở đây: hồ sơ chưa tải xong (hoặc người đã rời) → trả hồ sơ TẠM không lưu.
function DataProfileService.get(plr: Player): StoredProfile
	local p = profiles[plr.UserId]
	if p then
		rollDay(p)
		return p
	end
	local tmp = defaultProf()
	rollDay(tmp)
	return tmp
end

local function touch(plr: Player, p: StoredProfile)
	if profiles[plr.UserId] ~= p then
		return
	end
	dirty[plr.UserId] = true
	syncStats(plr, p)
end

function DataProfileService.markDirty(plr: Player)
	local p = profiles[plr.UserId]
	if p then
		touch(plr, p)
	end
end

-- Cộng/trừ tài nguyên (không bao giờ âm)
function DataProfileService.addResources(plr: Player, ore: number, crystal: number, credits: number)
	local p = DataProfileService.get(plr)
	p.ore = math.max(0, p.ore + math.floor(ore))
	p.crystal = math.max(0, p.crystal + math.floor(crystal))
	p.credits = math.max(0, p.credits + math.floor(credits))
	touch(plr, p)
end

local function awardBadges(plr: Player, ids: { string })
	for _, id in ipairs(ids) do
		for _, a in ipairs(GameConfig.ACHIEVEMENTS) do
			if a.id == id and a.badgeId > 0 then
				task.spawn(function()
					pcall(function()
						BadgeService:AwardBadgeAsync(plr.UserId, a.badgeId)
					end)
				end)
			end
		end
	end
end

local function checkAchievements(plr: Player, p: StoredProfile): { string }
	local fresh = Economy.newAchievements(p.stats, ACH_GOALS, p.achievements)
	for _, id in ipairs(fresh) do
		p.achievements[id] = true
	end
	if #fresh > 0 then
		awardBadges(plr, fresh)
	end
	return fresh
end

-- Tăng chỉ số (trọn đời + hôm nay); trả về thành tựu vừa mở
function DataProfileService.bumpStat(plr: Player, stat: string, n: number): { string }
	local p = DataProfileService.get(plr)
	p.stats[stat] = (p.stats[stat] or 0) + n
	p.dayStats[stat] = (p.dayStats[stat] or 0) + n
	touch(plr, p)
	return checkAchievements(plr, p)
end

-- Chỉ số dạng "cao nhất từng đạt" (Terraform)
function DataProfileService.setStatMax(plr: Player, stat: string, value: number): { string }
	local p = DataProfileService.get(plr)
	if value <= (p.stats[stat] or 0) then
		return {}
	end
	p.stats[stat] = value
	touch(plr, p)
	return checkAchievements(plr, p)
end

function DataProfileService.setBuildings(plr: Player, list: { string }, pct: number)
	local p = DataProfileService.get(plr)
	p.buildings = table.clone(list)
	p.terraformPct = math.clamp(math.floor(pct), 0, 100)
	touch(plr, p)
end

function DataProfileService.quests(plr: Player): { QuestState }
	local p = DataProfileService.get(plr)
	local out: { QuestState } = {}
	for _, q in ipairs(GameConfig.DAILY_QUESTS) do
		table.insert(out, {
			id = q.id,
			progress = Economy.questProgress(p.dayStats, q.stat, q.goal),
			goal = q.goal,
			reward = q.reward,
			claimed = p.questsClaimed[q.id] == true,
		})
	end
	return out
end

function DataProfileService.claimQuest(plr: Player, questId: string): ActionResult
	local p = DataProfileService.get(plr)
	for _, q in ipairs(GameConfig.DAILY_QUESTS) do
		if q.id == questId then
			if p.questsClaimed[q.id] or Economy.questProgress(p.dayStats, q.stat, q.goal) < q.goal then
				return { ok = false, key = "msg_quest_not", args = {} }
			end
			p.questsClaimed[q.id] = true
			DataProfileService.addResources(plr, 0, 0, q.reward)
			return { ok = true, key = "msg_quest", args = { q.reward } }
		end
	end
	return { ok = false, key = "msg_invalid", args = {} }
end

function DataProfileService.buyUpgrade(plr: Player, upgId: string): ActionResult
	local p = DataProfileService.get(plr)
	for _, spec in ipairs(GameConfig.F2P_UPGRADES) do
		if spec.id == upgId then
			local lvl = p.upgrades[upgId] or 0
			if lvl >= spec.maxLevel then
				return { ok = false, key = "msg_upgrade_max", args = {} }
			end
			local cost = Economy.upgradeCost(spec.baseCost, spec.stepCost, lvl)
			if p.credits < cost then
				return { ok = false, key = "msg_no_credits", args = {} }
			end
			p.credits -= cost
			p.upgrades[upgId] = lvl + 1
			touch(plr, p)
			return { ok = true, key = "msg_upgraded", args = { lvl + 1 }, nameEn = spec.nameEn, nameVi = spec.nameVi }
		end
	end
	return { ok = false, key = "msg_invalid", args = {} }
end

function DataProfileService.dailyReady(plr: Player): boolean
	return DataProfileService.get(plr).lastDailyDay ~= utcDay()
end

function DataProfileService.claimDaily(plr: Player): ActionResult
	local p = DataProfileService.get(plr)
	local today = utcDay()
	if p.lastDailyDay == today then
		return { ok = false, key = "msg_daily_done", args = {} }
	end
	p.streak = Economy.nextStreak(p.lastDailyDay, today, p.streak, #GameConfig.DAILY_REWARDS)
	p.lastDailyDay = today
	local rew = GameConfig.DAILY_REWARDS[p.streak] or GameConfig.DAILY_REWARDS[1]
	DataProfileService.addResources(plr, 0, 0, rew)
	return { ok = true, key = "msg_daily", args = { rew, p.streak } }
end

function DataProfileService.redeemCode(plr: Player, rawCode: string): ActionResult
	local cleaned = string.gsub(rawCode, "%s+", "")
	local code = string.upper(cleaned)
	local rew = GameConfig.GIFTCODES[code]
	if rew == nil then
		return { ok = false, key = "msg_code_bad", args = {} }
	end
	local p = DataProfileService.get(plr)
	if p.redeemedCodes[code] then
		return { ok = false, key = "msg_code_bad", args = {} }
	end
	p.redeemedCodes[code] = true
	DataProfileService.addResources(plr, 0, 0, rew)
	return { ok = true, key = "msg_code_ok", args = { rew } }
end

-- Mua bằng Credits hoặc mở miễn phí nhờ thành tựu, rồi dùng luôn
function DataProfileService.buyOrEquipSkin(plr: Player, skinId: string): ActionResult
	local p = DataProfileService.get(plr)
	local s = findSkin(skinId)
	if s == nil then
		return { ok = false, key = "msg_invalid", args = {} }
	end
	if not p.ownedSkins[s.id] then
		local freeUnlock = s.unlockAchievement ~= nil and p.achievements[s.unlockAchievement :: string] == true
		if freeUnlock then
			p.ownedSkins[s.id] = true
		elseif p.credits >= s.cost then
			p.credits -= s.cost
			p.ownedSkins[s.id] = true
		elseif s.unlockAchievement ~= nil then
			return { ok = false, key = "msg_skin_locked", args = { s.cost }, nameEn = s.nameEn, nameVi = s.nameVi }
		else
			return { ok = false, key = "msg_no_credits", args = {} }
		end
		p.skin = s.id
		touch(plr, p)
		return { ok = true, key = "msg_skin_bought", args = {}, nameEn = s.nameEn, nameVi = s.nameVi }
	end
	p.skin = s.id
	touch(plr, p)
	return { ok = true, key = "msg_skin_equipped", args = {}, nameEn = s.nameEn, nameVi = s.nameVi }
end

function DataProfileService.skinSpec(id: string): GameConfig.SkinSpec
	return findSkin(id) or GameConfig.SKINS[1]
end

-- Like: mỗi người chỉ thả 1 lần / hành tinh / ngày UTC
function DataProfileService.hasLiked(plr: Player, targetUserId: number): boolean
	return DataProfileService.get(plr).likedToday[tostring(targetUserId)] == true
end

function DataProfileService.markLiked(plr: Player, targetUserId: number)
	local p = DataProfileService.get(plr)
	p.likedToday[tostring(targetUserId)] = true
	touch(plr, p)
end

-- Ghé thăm: chỉ tính 1 lần / nơi / ngày cho nhiệm vụ & thành tựu
function DataProfileService.markVisited(plr: Player, placeKey: string): boolean
	local p = DataProfileService.get(plr)
	if p.visitedToday[placeKey] then
		return false
	end
	p.visitedToday[placeKey] = true
	touch(plr, p)
	return true
end

function DataProfileService.solariaLastAt(plr: Player): number
	return DataProfileService.get(plr).lastSolariaAt
end

function DataProfileService.setSolariaAt(plr: Player, t: number)
	local p = DataProfileService.get(plr)
	p.lastSolariaAt = t
	touch(plr, p)
end

-- Giao dịch Robux: chống cộng đôi kể cả sau khi server khởi động lại
function DataProfileService.hasPurchase(plr: Player, purchaseId: string): boolean
	return table.find(DataProfileService.get(plr).purchases, purchaseId) ~= nil
end

function DataProfileService.recordPurchase(plr: Player, purchaseId: string, credits: number, ore: number): (boolean, boolean)
	local uid = plr.UserId
	local p = profiles[uid]
	if not p or writing[uid] or closing[uid] then
		return false, false -- chưa tải hồ sơ hoặc đang lưu: để Roblox gọi lại sau
	end
	if table.find(p.purchases, purchaseId) then
		return true, true
	end
	local addCredits = math.max(0, math.floor(credits))
	local addOre = math.max(0, math.floor(ore))
	if store then
		if not loadOk[uid] then
			return false, false -- hồ sơ tạm không có lock: tuyệt đối không xác nhận Robux
		end
		local ds = store :: DataStore
		local snap = cloneProfile(p)
		snap.credits = math.max(0, snap.credits + addCredits)
		snap.ore = math.max(0, snap.ore + addOre)
		table.insert(snap.purchases, purchaseId)
		while #snap.purchases > MAX_PURCHASE_LOG do
			table.remove(snap.purchases, 1)
		end
		snap.sessionLock = { jobId = CURRENT_JOB_ID, lockedAt = os.time() }
		writing[uid] = true
		savesInFlight += 1
		local ok, result = pcall(function()
			return ds:UpdateAsync("u_" .. tostring(uid), function(oldRaw: unknown)
				if not ownsLock(oldRaw) then
					return nil
				end
				return snap
			end)
		end)
		savesInFlight -= 1
		writing[uid] = nil
		if not ok or result == nil then
			return false, false -- lưu lỗi: KHÔNG sửa RAM để lần retry sau không trả PurchaseGranted giả
		end
	end
	p.credits = math.max(0, p.credits + addCredits)
	p.ore = math.max(0, p.ore + addOre)
	table.insert(p.purchases, purchaseId)
	while #p.purchases > MAX_PURCHASE_LOG do
		table.remove(p.purchases, 1)
	end
	syncStats(plr, p)
	return true, false
end

function DataProfileService.savePlayer(userId: number, releaseLock: boolean?): boolean
	if not store or not loadOk[userId] then
		return not dirty[userId]
	end
	if not releaseLock and not dirty[userId] then
		return true
	end
	if releaseLock then
		closing[userId] = true
		while writing[userId] do
			task.wait(0.05)
		end
		if not loadOk[userId] or not profiles[userId] then
			return true
		end
	elseif writing[userId] or closing[userId] then
		return false
	end
	local prof = profiles[userId]
	if not prof then
		return true
	end
	local snap = cloneProfile(prof)
	snap.sessionLock = if releaseLock then nil else { jobId = CURRENT_JOB_ID, lockedAt = os.time() }
	dirty[userId] = false
	writing[userId] = true
	savesInFlight += 1
	local savedOk = false
	local lockLost = false
	for attempt = 1, 3 do
		lockLost = false
		local ok, result = pcall(function()
			return (store :: DataStore):UpdateAsync("u_" .. tostring(userId), function(oldRaw: unknown)
				if not ownsLock(oldRaw) then
					lockLost = true
					return nil
				end
				return snap
			end)
		end)
		if lockLost then
			loadOk[userId] = false
			break
		end
		if ok and result ~= nil then
			savedOk = true
			break
		end
		if attempt < 3 then
			task.wait(0.4 * attempt)
		end
	end
	savesInFlight = math.max(0, savesInFlight - 1)
	writing[userId] = nil
	if not savedOk then
		dirty[userId] = true
		return false
	end
	if releaseLock then
		loadOk[userId] = false
	end
	return true
end

function DataProfileService.cleanupPlayer(userId: number)
	DataProfileService.savePlayer(userId, true)
	closing[userId] = nil
	profiles[userId] = nil
	dirty[userId] = nil
	loadOk[userId] = nil
end

function DataProfileService.saveAllActive()
	local seen: { [number]: boolean } = {}
	local targetIds: { number } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		seen[plr.UserId] = true
		table.insert(targetIds, plr.UserId)
	end
	for uid in pairs(profiles) do
		if not seen[uid] and loadOk[uid] then
			seen[uid] = true
			table.insert(targetIds, uid)
		end
	end
	for _, uid in ipairs(targetIds) do
		savesInFlight += 1
		task.spawn(function()
			DataProfileService.savePlayer(uid, true)
			savesInFlight = math.max(0, savesInFlight - 1)
		end)
	end
end

-- BindToClose: chờ các lần lưu đang chạy (kể cả của người vừa rời) xong rồi mới cho server tắt
function DataProfileService.waitForSaves(timeoutSec: number)
	local deadline = os.clock() + timeoutSec
	while savesInFlight > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

function DataProfileService.startAutosave(intervalSec: number)
	task.spawn(function()
		while true do
			task.wait(intervalSec)
			for _, plr in ipairs(Players:GetPlayers()) do
				if dirty[plr.UserId] then
					DataProfileService.savePlayer(plr.UserId)
				end
			end
		end
	end)
end

return DataProfileService
