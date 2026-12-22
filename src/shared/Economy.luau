--!strict
-- src/shared/Economy.luau
-- Kinh tế THUẦN (Pha 5.1): đào, xây, tái chế, bán, thưởng Solaria, drone, Terraform, nhiệm vụ, thành tựu.
-- Mọi hàm kiểm tra trước rồi mới trừ/cộng → không âm tài nguyên, không nhân bản; fuzz test trong tests/run.luau.

export type Wallet = { ore: number, crystal: number, credits: number }

export type BuildingSpec = {
	id: string,
	ore: number,
	crystal: number,
	o2: number,
	water: number,
	green: number,
	energy: number,
}

export type Terraform = { oxygen: number, water: number, greenery: number, energy: number, pct: number }

export type StatGoal = { id: string, stat: string, goal: number }

export type Rules = {
	maxNodes: number,
	mineBase: number,
	minePerDrill: number,
	crystalEvery: number,
	recycleRefund: number,
	tradeBatch: number,
	sellRate: number,
	beaconBonus: number,
	auroraPerLevel: number,
	dronePerMiner: number,
	droneSpeedPerLevel: number,
	creditsPerBeacon: number,
}

local Economy = {}

local function isWhole(n: number): boolean
	return n == n and n >= 0 and n < math.huge and math.floor(n) == n
end

function Economy.validWallet(w: Wallet): boolean
	return isWhole(w.ore) and isWhole(w.crystal) and isWhole(w.credits)
end

function Economy.specOf(specs: { BuildingSpec }, id: string): BuildingSpec?
	for _, s in ipairs(specs) do
		if s.id == id then
			return s
		end
	end
	return nil
end

function Economy.count(buildings: { string }, id: string): number
	local n = 0
	for _, b in ipairs(buildings) do
		if b == id then
			n += 1
		end
	end
	return n
end

-- Đào: trả (quặng, tinh thể); `mineCount` là số lần đào TRƯỚC lần này
function Economy.mineYield(rules: Rules, drillLevel: number, mineCount: number, double: boolean): (number, number)
	local lvl = math.clamp(math.floor(drillLevel), 0, 5)
	local ore = rules.mineBase + lvl * rules.minePerDrill
	if double then
		ore *= 2
	end
	local crystal = if (mineCount + 1) % rules.crystalEvery == 0 then 1 else 0
	return ore, crystal
end

function Economy.canAfford(w: Wallet, spec: BuildingSpec): boolean
	return w.ore >= spec.ore and w.crystal >= spec.crystal
end

-- Xây: kiểm tra id, số ô, đủ tài nguyên → trừ & thêm. Trả (ok, lý do)
function Economy.build(rules: Rules, specs: { BuildingSpec }, w: Wallet, buildings: { string }, id: string): (boolean, string)
	local spec = Economy.specOf(specs, id)
	if not spec then
		return false, "invalid"
	end
	if #buildings >= rules.maxNodes then
		return false, "full"
	end
	if not Economy.canAfford(w, spec) then
		return false, "poor"
	end
	w.ore -= spec.ore
	w.crystal -= spec.crystal
	table.insert(buildings, spec.id)
	return true, "ok"
end

-- Tái chế công trình cuối cùng, hoàn lại một phần (làm tròn xuống) → không bao giờ lời
function Economy.recycleLast(rules: Rules, specs: { BuildingSpec }, w: Wallet, buildings: { string }): (boolean, number, number)
	local n = #buildings
	if n == 0 then
		return false, 0, 0
	end
	local spec = Economy.specOf(specs, buildings[n])
	table.remove(buildings, n)
	if not spec then
		return true, 0, 0
	end
	local ore = math.floor(spec.ore * rules.recycleRefund)
	local crystal = math.floor(spec.crystal * rules.recycleRefund)
	w.ore += ore
	w.crystal += crystal
	return true, ore, crystal
end

-- Bán 1 lô quặng
function Economy.trade(rules: Rules, w: Wallet, buildings: { string }, auroraLevel: number, double: boolean): (boolean, number)
	if w.ore < rules.tradeBatch then
		return false, 0
	end
	local beacons = Economy.count(buildings, "beacon")
	local mult = 1 + math.clamp(math.floor(auroraLevel), 0, 5) * rules.auroraPerLevel
	local gain = math.floor((rules.tradeBatch * rules.sellRate + beacons * rules.beaconBonus) * mult)
	if double then
		gain *= 2
	end
	w.ore -= rules.tradeBatch
	w.credits += gain
	return true, gain
end

-- Thưởng thám hiểm Solaria-7 theo hồi chiêu
function Economy.solariaBonus(now: number, lastAt: number, cooldown: number): boolean
	return lastAt <= 0 or now - lastAt >= cooldown
end

-- Thu nhập drone mỗi nhịp
function Economy.droneIncome(rules: Rules, buildings: { string }, droneLevel: number, double: boolean): (number, number)
	local miners = Economy.count(buildings, "miner")
	local beacons = Economy.count(buildings, "beacon")
	local speed = 1 + math.clamp(math.floor(droneLevel), 0, 5) * rules.droneSpeedPerLevel
	local ore = math.floor(miners * rules.dronePerMiner * speed)
	local credits = beacons * rules.creditsPerBeacon
	if double then
		ore *= 2
		credits *= 2
	end
	return ore, credits
end

function Economy.terraform(specs: { BuildingSpec }, buildings: { string }): Terraform
	local o2, wa, gr, en = 0, 0, 0, 0
	for _, id in ipairs(buildings) do
		local s = Economy.specOf(specs, id)
		if s then
			o2 += s.o2
			wa += s.water
			gr += s.green
			en += s.energy
		end
	end
	local t: Terraform = {
		oxygen = math.min(100, o2),
		water = math.min(100, wa),
		greenery = math.min(100, gr),
		energy = math.min(100, en),
		pct = 0,
	}
	t.pct = math.floor((t.oxygen + t.water + t.greenery + t.energy) / 4)
	return t
end

-- Giai đoạn hiển thị (0..4) theo mốc 25/50/75/100
function Economy.stage(pct: number): number
	return math.clamp(math.floor(pct / 25), 0, 4)
end

function Economy.upgradeCost(baseCost: number, stepCost: number, level: number): number
	return baseCost + math.max(0, level) * stepCost
end

-- Chuỗi điểm danh 1..maxDays
function Economy.nextStreak(lastDay: number, today: number, streak: number, maxDays: number): number
	if lastDay == today - 1 then
		return (streak % maxDays) + 1
	end
	return 1
end

function Economy.newAchievements(stats: { [string]: number }, list: { StatGoal }, owned: { [string]: boolean }): { string }
	local out: { string } = {}
	for _, a in ipairs(list) do
		if not owned[a.id] and (stats[a.stat] or 0) >= a.goal then
			table.insert(out, a.id)
		end
	end
	return out
end

function Economy.questProgress(dayStats: { [string]: number }, stat: string, goal: number): number
	return math.min(goal, dayStats[stat] or 0)
end

return Economy
