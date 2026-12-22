--!strict
-- tests/run.luau · Unit test + fuzz test cho logic thuần của Game 14 (chạy: cd tests && luau run.luau)
-- Pha 1.2: SphereMath (đi vòng quanh hành tinh), Pha 2.2: spline tàu con thoi, Pha 4.1: HudLayout 320–1920px,
-- Pha 5.1: fuzz Economy (BuildStructure / TradeAction / thu nhập drone) chống âm tài nguyên & nhân bản.

local Economy = require("../src/shared/Economy")
local GameConfig = require("../src/shared/GameConfig")
local HudLayout = require("../src/client/HudLayout")
local SecurityGuard = require("../src/server/SecurityGuard")
local SphereMath = require("../src/shared/SphereMath")
local WorldData = require("../src/shared/WorldData")

type V3 = SphereMath.V3

local passed, failed = 0, 0
local failures: { string } = {}

local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		table.insert(failures, name .. " → " .. tostring(err))
	end
end

local function expect(cond: boolean, msg: string)
	if not cond then
		error(msg, 2)
	end
end

local function near(a: number, b: number, eps: number, msg: string)
	if math.abs(a - b) > eps then
		error(string.format("%s: %.4f ≠ %.4f (±%.4f)", msg, a, b, eps), 2)
	end
end

-- RNG cố định để fuzz lặp lại được
local seed = 1414
local function rnd(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local function rr(a: number, b: number): number
	return a + (b - a) * rnd()
end
local function ri(a: number, b: number): number
	return math.floor(rr(a, b + 1))
end
local function rvec(): V3
	return SphereMath.v(rr(-1, 1), rr(-1, 1), rr(-1, 1))
end

local S = SphereMath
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
local SPECS: { Economy.BuildingSpec } = {}
local VIP_SPECS: { Economy.BuildingSpec } = {}
local IDS: { string } = {}
for _, b in ipairs(GameConfig.BUILDINGS) do
	table.insert(SPECS, { id = b.id, ore = b.ore, crystal = b.crystal, o2 = b.o2, water = b.water, green = b.green, energy = b.energy })
	table.insert(VIP_SPECS, { id = b.id, ore = math.floor(b.ore * (1 - GameConfig.VIP_BUILD_DISCOUNT)), crystal = b.crystal, o2 = b.o2, water = b.water, green = b.green, energy = b.energy })
	table.insert(IDS, b.id)
end

---------------------------------------------------------------- SecurityGuard (Pha 5.1: tham số remote)
test("SecurityGuard: fuzz 5000 tham số remote chỉ nhận chuỗi ngắn sạch", function()
	local samples: { unknown } = { nil, true, false, 0, -1, 1e308, {}, { "a" }, "", string.rep("A", 33), "ok\0x", "tab\tx", "line\nx", "\27[31m" }
	for _, v in ipairs(samples) do
		expect(not SecurityGuard.isSafeShortString(v, 32), "nhận nhầm giá trị xấu: " .. tostring(v))
	end
	expect(SecurityGuard.isSafeShortString("PLANET14", 32), "từ chối mã hợp lệ")
	expect(SecurityGuard.isSafeShortString("Băng Giá", 32), "từ chối chữ có dấu")
	for _ = 1, 5000 do
		local n = ri(0, 48)
		local bytes: { string } = {}
		local bad = false
		for _ = 1, n do
			local b = ri(0, 255)
			if b < 32 or b == 127 then
				bad = true
			end
			table.insert(bytes, string.char(b))
		end
		local s = table.concat(bytes)
		if SecurityGuard.isSafeShortString(s, 32) then
			expect(#s > 0 and #s <= 32 and not bad, "lọt chuỗi bẩn dài " .. tostring(#s))
		end
	end
end)

test("SecurityGuard: rate limit trượt không vượt giới hạn (spam FlyTo 20s)", function()
	local now = 0
	SecurityGuard.setClockForTests(function(): number
		return now
	end)
	local plr = ({ UserId = 1414 } :: unknown) :: Player
	local allowedAt: { number } = {}
	for _ = 1, 2000 do
		now += rr(0.002, 0.03)
		if SecurityGuard.checkRateLimit(plr, "fly", 0.5, 2) then
			table.insert(allowedAt, now)
		end
	end
	expect(#allowedAt > 10, "chặn cả người chơi bình thường")
	for i = 2, #allowedAt do
		expect(allowedAt[i] - allowedAt[i - 1] >= 0.5 - 1e-9, "vượt minCd")
	end
	for i = 3, #allowedAt do
		expect(allowedAt[i] - allowedAt[i - 2] >= 1.0 - 1e-9, "quá 2 lần trong 1 giây")
	end
	SecurityGuard.cleanupPlayer(1414)
	expect(SecurityGuard.checkRateLimit(plr, "fly", 0.5, 2), "cleanup không xoá trạng thái")
	SecurityGuard.setClockForTests(os.clock)
end)

---------------------------------------------------------------- SphereMath (Pha 1.1 + 1.2)
test("SphereMath: khung tiếp tuyến luôn trực chuẩn (2000 hướng, kể cả gợi ý song song)", function()
	for i = 1, 2000 do
		local up = S.unit(rvec())
		local hint = if i % 10 == 0 then S.scale(up, rr(-3, 3)) else rvec()
		local f, r = S.tangentFrame(up, hint)
		near(S.len(f), 1, 1e-6, "fwd không đơn vị")
		near(S.len(r), 1, 1e-6, "right không đơn vị")
		near(S.dot(f, up), 0, 1e-6, "fwd không vuông góc up")
		near(S.dot(r, up), 0, 1e-6, "right không vuông góc up")
		near(S.dot(f, r), 0, 1e-6, "fwd không vuông góc right")
	end
end)

test("SphereMath: buildingFrame đặt công trình đúng pháp tuyến (Pha 1.1)", function()
	local c = WorldData.PLANET_CENTERS[1]
	for _, d in ipairs(WorldData.NODE_DIRS) do
		local pos, right, up, back = S.buildingFrame(c, d, WorldData.PLANET_RADIUS, 0.3)
		near(S.len(S.sub(pos, c)), WorldData.PLANET_RADIUS + 0.3, 1e-6, "không nằm trên mặt cầu")
		near(S.dot(up, S.unit(d)), 1, 1e-4, "up lệch pháp tuyến")
		near(S.dot(right, up), 0, 1e-6, "right ⟂ up")
		near(S.dot(back, up), 0, 1e-6, "back ⟂ up")
		near(S.dot(right, back), 0, 1e-6, "right ⟂ back")
	end
end)

local WALK: SphereMath.WalkParams = { gravity = GameConfig.PLANET_GRAVITY, speed = GameConfig.SPHERE_WALK_SPEED, hip = 3 }

test("SphereMath: fuzz 6000 bước đi bộ — luôn bám mặt cầu, không xuyên lõi", function()
	local body: SphereMath.Body = { center = WorldData.PLANET_CENTERS[2], radius = WorldData.PLANET_RADIUS }
	local ground = body.radius + WALK.hip
	local st: SphereMath.WalkState = { pos = S.add(body.center, S.v(0, ground, 0)), vel = S.v(0, 0, 0), grounded = true }
	for i = 1, 6000 do
		local dt = rr(1 / 240, 1 / 20)
		local input = S.scale(rvec(), rr(0, 1.5))
		st = S.walkStep(st, body, input, WALK, dt)
		local d = S.len(S.sub(st.pos, body.center))
		expect(d >= ground - 1e-6, string.format("bước %d chui vào lõi (%.3f < %.3f)", i, d, ground))
		expect(d <= ground + 0.6 + 1e-6, string.format("bước %d bay khỏi mặt đất khi không nhảy (%.3f)", i, d))
		local tangentSpeed = S.len(S.projectOnPlane(st.vel, S.up(st.pos, body.center)))
		expect(tangentSpeed <= WALK.speed + 1e-6, "vượt tốc độ đi bộ")
	end
end)

test("SphereMath: đi thẳng một hướng sẽ vòng qua mặt dưới và trở về (đi vòng quanh hành tinh)", function()
	local body: SphereMath.Body = { center = WorldData.PLANET_CENTERS[3], radius = WorldData.PLANET_RADIUS }
	local ground = body.radius + WALK.hip
	local start = S.add(body.center, S.v(0, ground, 0))
	local st: SphereMath.WalkState = { pos = start, vel = S.v(0, 0, 0), grounded = true }
	local heading = S.v(0, 0, -1)
	local lowestY = math.huge
	local circumference = 2 * math.pi * ground
	local steps = math.ceil(circumference / WALK.speed / (1 / 60))
	for _ = 1, steps do
		local up = S.up(st.pos, body.center)
		heading = S.transport(heading, up)
		st = S.walkStep(st, body, heading, WALK, 1 / 60)
		lowestY = math.min(lowestY, st.pos.y)
	end
	expect(lowestY < body.center.y - body.radius, "không đi tới mặt dưới hành tinh")
	expect(S.len(S.sub(st.pos, start)) < ground * 0.6, string.format("đi hết 1 vòng nhưng cách điểm xuất phát %.1f", S.len(S.sub(st.pos, start))))
end)

test("SphereMath: nhảy rồi rơi lại đúng mặt đất (trọng lực hướng tâm ở mặt dưới)", function()
	local body: SphereMath.Body = { center = WorldData.PLANET_CENTERS[1], radius = WorldData.PLANET_RADIUS }
	local ground = body.radius + WALK.hip
	-- đứng ở "đáy" hành tinh (đầu chúc xuống theo trục Y thế giới)
	local up = S.v(0, -1, 0)
	local st: SphereMath.WalkState = { pos = S.add(body.center, S.scale(up, ground)), vel = S.scale(up, GameConfig.SPHERE_JUMP_SPEED), grounded = false }
	local peak = 0
	local landed = false
	for _ = 1, 600 do
		st = S.walkStep(st, body, S.v(0, 0, 0), WALK, 1 / 60)
		local h = S.len(S.sub(st.pos, body.center)) - ground
		peak = math.max(peak, h)
		if st.grounded and peak > 1 then
			landed = true
			break
		end
	end
	expect(peak > 4 and peak < 14, string.format("độ cao nhảy bất thường %.1f", peak))
	expect(landed, "không rơi lại mặt đất")
	expect(st.pos.y < body.center.y, "rơi sai phía (trọng lực thế giới thay vì hướng tâm)")
end)

test("SphereMath: nearestBody chọn mặt đất gần nhất, ngoài vùng hút trả nil", function()
	local bodies: { SphereMath.Body } = {}
	for _, c in ipairs(WorldData.PLANET_CENTERS) do
		table.insert(bodies, { center = c, radius = WorldData.PLANET_RADIUS })
	end
	table.insert(bodies, { center = WorldData.SOLARIA_CENTER, radius = WorldData.SOLARIA_RADIUS })
	for i, b in ipairs(bodies) do
		local p = S.add(b.center, S.v(0, b.radius + 2, 0))
		local idx = S.nearestBody(p, bodies, GameConfig.GRAVITY_INFLUENCE)
		expect(idx == i, "đứng trên thân " .. tostring(i) .. " nhưng chọn " .. tostring(idx))
	end
	local hubIdx = S.nearestBody(S.v(0, 3, 12), bodies, GameConfig.GRAVITY_INFLUENCE)
	expect(hubIdx == nil, "Trạm Chợ bị kéo vào trọng lực hành tinh")
end)

---------------------------------------------------------------- WorldData + spline (Pha 2.2)
test("WorldData: 12 node phân bố đều, chừa bệ đáp cực Bắc", function()
	expect(#WorldData.NODE_DIRS == GameConfig.MAX_BUILD_NODES, "số node ≠ MAX_BUILD_NODES")
	expect(#WorldData.PLANET_CENTERS == GameConfig.MAX_PLAYERS, "số hành tinh ≠ MAX_PLAYERS")
	local minDot = -1
	for i, a in ipairs(WorldData.NODE_DIRS) do
		near(S.len(a), 1, 1e-3, "hướng node không đơn vị")
		expect(S.dot(S.unit(a), S.v(0, 1, 0)) < math.cos(math.rad(30)), "node " .. tostring(i) .. " quá sát cực Bắc")
		for j = i + 1, #WorldData.NODE_DIRS do
			minDot = math.max(minDot, S.dot(S.unit(a), S.unit(WorldData.NODE_DIRS[j])))
		end
	end
	expect(minDot < math.cos(math.rad(60)), "2 node quá gần nhau")
end)

test("Spline tàu con thoi: đi qua 12 điểm, tiếp tuyến đơn vị, luôn ngoài khí quyển", function()
	local pts = WorldData.SHUTTLE_PATH
	for i, p in ipairs(pts) do
		local q = S.splinePoint(pts, (i - 1) / #pts)
		near(S.len(S.sub(p, q)), 0, 1e-6, "không qua điểm " .. tostring(i))
	end
	local atmo = WorldData.PLANET_RADIUS * WorldData.ATMO_SCALE
	for k = 0, 1199 do
		local t = k / 1200
		local p = S.splinePoint(pts, t)
		near(S.len(S.splineTangent(pts, t)), 1, 1e-6, "tiếp tuyến không đơn vị")
		for _, c in ipairs(WorldData.PLANET_CENTERS) do
			expect(S.len(S.sub(p, c)) > atmo + 6, string.format("tàu xuyên khí quyển tại t=%.3f", t))
		end
		expect(S.len(S.sub(p, WorldData.SOLARIA_CENTER)) > WorldData.SOLARIA_RADIUS * WorldData.ATMO_SCALE + 6, "tàu xuyên Solaria")
	end
end)

---------------------------------------------------------------- Economy (Pha 5.1)
test("Economy: đào quặng — cấp khoan, x2, Tinh Thể mỗi lần thứ 8", function()
	local base, per = GameConfig.MINE_BASE, GameConfig.MINE_PER_DRILL
	local o, c = Economy.mineYield(RULES, 0, 0, false)
	expect(o == base and c == 0, "đào cơ bản")
	o = Economy.mineYield(RULES, 5, 0, false)
	expect(o == base + 5 * per, "khoan lv5")
	o = Economy.mineYield(RULES, 99, 0, true)
	expect(o == 2 * (base + 5 * per), "khoan bị kẹp ở lv5 + x2")
	local crystals = 0
	for n = 0, 79 do
		local _, cc = Economy.mineYield(RULES, 0, n, false)
		crystals += cc
	end
	expect(crystals == 10, "80 lần đào phải ra đúng 10 Tinh Thể")
end)

test("Economy: build trả lý do đúng và không bao giờ trừ âm", function()
	local w: Economy.Wallet = { ore = 10, crystal = 0, credits = 0 }
	local list: { string } = {}
	local ok, why = Economy.build(RULES, SPECS, w, list, "hack")
	expect(not ok and why == "invalid", "id lạ")
	ok, why = Economy.build(RULES, SPECS, w, list, "solar")
	expect(not ok and why == "poor" and w.ore == 10, "thiếu quặng vẫn trừ")
	w.ore = 10000
	w.crystal = 1000
	for _ = 1, GameConfig.MAX_BUILD_NODES do
		ok = Economy.build(RULES, SPECS, w, list, "solar")
		expect(ok, "xây hợp lệ bị từ chối")
	end
	ok, why = Economy.build(RULES, SPECS, w, list, "solar")
	expect(not ok and why == "full" and #list == GameConfig.MAX_BUILD_NODES, "vượt 12 ô")
end)

test("Economy: fuzz 30000 thao tác (Build/Recycle/Trade/Mine/Drone) — ví luôn hợp lệ, ≤ 12 ô", function()
	for round = 1, 30 do
		local w: Economy.Wallet = { ore = ri(0, 400), crystal = ri(0, 30), credits = ri(0, 5000) }
		local list: { string } = {}
		local specs = if round % 2 == 0 then VIP_SPECS else SPECS
		local mines = 0
		for _ = 1, 1000 do
			local op = ri(1, 6)
			if op == 1 or op == 2 then
				local id = if rnd() < 0.1 then "beacon'; drop" else IDS[ri(1, #IDS)]
				Economy.build(RULES, specs, w, list, id)
			elseif op == 3 then
				Economy.recycleLast(RULES, specs, w, list)
			elseif op == 4 then
				Economy.trade(RULES, w, list, ri(0, 7), rnd() < 0.5)
			elseif op == 5 then
				local o, c = Economy.mineYield(RULES, ri(-2, 9), mines, rnd() < 0.5)
				mines += 1
				w.ore += o
				w.crystal += c
			else
				local o, cr = Economy.droneIncome(RULES, list, ri(-1, 9), rnd() < 0.5)
				w.ore += o
				w.credits += cr
			end
			expect(Economy.validWallet(w), string.format("ví sai: %s/%s/%s", tostring(w.ore), tostring(w.crystal), tostring(w.credits)))
			expect(#list <= GameConfig.MAX_BUILD_NODES, "vượt số ô")
			for _, id in ipairs(list) do
				expect(Economy.specOf(SPECS, id) ~= nil, "lọt công trình lạ vào danh sách")
			end
		end
	end
end)

test("Economy: chống nhân bản — xây rồi tái chế lặp lại luôn lỗ (cả giá VIP)", function()
	for _, specs in ipairs({ SPECS, VIP_SPECS }) do
		for _, id in ipairs(IDS) do
			local w: Economy.Wallet = { ore = 5000, crystal = 500, credits = 0 }
			local list: { string } = {}
			local lastOre, lastCrystal = w.ore, w.crystal
			for _ = 1, 200 do
				if not Economy.build(RULES, specs, w, list, id) then
					break
				end
				Economy.recycleLast(RULES, specs, w, list)
				expect(w.ore <= lastOre and w.crystal <= lastCrystal, "xây+tái chế sinh lời: " .. id)
				expect(w.ore < lastOre or w.crystal < lastCrystal, "xây+tái chế hoà vốn (farm vô hạn): " .. id)
				lastOre, lastCrystal = w.ore, w.crystal
			end
		end
	end
end)

test("Economy: bán quặng — cần đủ lô, thưởng Đèn & cực quang, x2", function()
	local w: Economy.Wallet = { ore = 9, crystal = 0, credits = 0 }
	local ok = Economy.trade(RULES, w, {}, 0, false)
	expect(not ok and w.ore == 9 and w.credits == 0, "bán khi thiếu quặng")
	w.ore = 10
	local gain: number
	local batchValue = GameConfig.TRADE_BATCH * GameConfig.ORE_SELL_RATE
	ok, gain = Economy.trade(RULES, w, {}, 0, false)
	expect(ok and gain == batchValue and w.ore == 0 and w.credits == batchValue, "giá cơ bản")
	w.ore = 10
	ok, gain = Economy.trade(RULES, w, { "beacon", "beacon" }, 5, true)
	local mult = 1 + 5 * GameConfig.TRADE_AURORA_PER_LEVEL
	expect(ok and gain == math.floor((batchValue + 2 * GameConfig.TRADE_BEACON_BONUS) * mult) * 2, "Đèn + cực quang lv5 + x2")
end)

test("Economy: thu nhập drone & thưởng Solaria theo hồi chiêu", function()
	local perMiner, perBeacon = GameConfig.DRONE_ORE_PER_MINER, GameConfig.DRONE_CREDITS_PER_BEACON
	local o, c = Economy.droneIncome(RULES, { "miner", "miner", "beacon" }, 0, false)
	expect(o == 2 * perMiner and c == perBeacon, "drone cơ bản")
	o, c = Economy.droneIncome(RULES, { "miner" }, 4, true)
	expect(o == math.floor(perMiner * (1 + 4 * GameConfig.DRONE_SPEED_PER_LEVEL)) * 2 and c == 0, "drone lv4 x2")
	o, c = Economy.droneIncome(RULES, { "solar", "water" }, 5, true)
	expect(o == 0 and c == 0, "không có drone thì không có thu nhập")
	expect(Economy.solariaBonus(1000, 0, 60), "lần đầu luôn được")
	expect(not Economy.solariaBonus(1059, 1000, 60), "chưa hết hồi chiêu")
	expect(Economy.solariaBonus(1060, 1000, 60), "hết hồi chiêu")
end)

test("Cân bằng: Terraform 100% đạt được trong 12 ô và cần đủ 4 loại chỉ số", function()
	local plan = { "solar", "solar", "solar", "beacon", "water", "water", "water", "biodome", "biodome", "biodome" }
	expect(Economy.terraform(SPECS, plan).pct == 100, "kế hoạch mẫu 10 công trình phải đạt 100%")
	-- duyệt mọi tổ hợp lặp ≤ 12 công trình của 5 loại → tìm số ô ít nhất đạt 100%
	local best = math.huge
	local counts = { 0, 0, 0, 0, 0 }
	local function rec(i: number, left: number)
		if i > #IDS then
			local list: { string } = {}
			for k, n in ipairs(counts) do
				for _ = 1, n do
					table.insert(list, IDS[k])
				end
			end
			if #list > 0 and Economy.terraform(SPECS, list).pct >= 100 then
				best = math.min(best, #list)
			end
			return
		end
		for n = 0, left do
			counts[i] = n
			rec(i + 1, left - n)
		end
		counts[i] = 0
	end
	rec(1, GameConfig.MAX_BUILD_NODES)
	expect(best <= GameConfig.MAX_BUILD_NODES, "không có cách nào đạt 100% trong 12 ô")
	expect(best >= 8, "đạt 100% quá dễ (" .. tostring(best) .. " ô)")
	for _, id in ipairs(IDS) do
		local spam: { string } = {}
		for _ = 1, GameConfig.MAX_BUILD_NODES do
			table.insert(spam, id)
		end
		expect(Economy.terraform(SPECS, spam).pct < 100, "spam 1 loại " .. id .. " vẫn đạt 100%")
	end
end)

test("Economy: nâng cấp, điểm danh, thành tựu, nhiệm vụ", function()
	expect(Economy.upgradeCost(160, 130, 0) == 160 and Economy.upgradeCost(160, 130, 4) == 680, "giá nâng cấp")
	expect(Economy.nextStreak(99, 100, 3, 7) == 4, "liên tiếp +1")
	expect(Economy.nextStreak(99, 100, 7, 7) == 1, "vòng lại ngày 1")
	expect(Economy.nextStreak(90, 100, 5, 7) == 1, "đứt chuỗi")
	local goals: { Economy.StatGoal } = {}
	for _, a in ipairs(GameConfig.ACHIEVEMENTS) do
		table.insert(goals, { id = a.id, stat = a.stat, goal = a.goal })
	end
	local fresh = Economy.newAchievements({ builds = 1, bestTerraform = 100 }, goals, { terraform_50 = true })
	expect(table.find(fresh, "first_build") ~= nil and table.find(fresh, "terraform_100") ~= nil, "thiếu thành tựu mới")
	expect(table.find(fresh, "terraform_50") == nil, "trao lại thành tựu đã có")
	expect(Economy.questProgress({ builds = 9 }, "builds", 3) == 3, "tiến độ nhiệm vụ bị kẹp ở goal")
end)

test("GameConfig: 4 skin hành tinh (Băng Giá, Pha Lê, Hoàng Kim, Ngân Hà) + id duy nhất", function()
	local want = { frost = false, crystal = false, golden = false, galaxy = false }
	for _, s in ipairs(GameConfig.SKINS) do
		if want[s.id] ~= nil then
			want[s.id] = true
		end
	end
	for id, ok in pairs(want) do
		expect(ok, "thiếu skin " .. id)
	end
	for _, list in ipairs({ GameConfig.ACHIEVEMENTS :: { { id: string } }, GameConfig.SKINS :: { { id: string } }, GameConfig.BUILDINGS :: { { id: string } } }) do
		local seen: { [string]: boolean } = {}
		for _, e in ipairs(list) do
			expect(not seen[e.id], "trùng id " .. e.id)
			seen[e.id] = true
		end
	end
	expect(#GameConfig.DAILY_REWARDS == 7, "quà 7 ngày")
end)

test("Cân bằng nhịp chơi: người mới cần 1.5–6 phút đào tay để đạt 100%, drone không vượt đào tay", function()
	local plan = { "solar", "solar", "solar", "beacon", "water", "water", "water", "biodome", "biodome", "biodome" }
	local oreNeed, crystalNeed = -GameConfig.STARTING_ORE, -GameConfig.STARTING_CRYSTAL
	for _, id in ipairs(plan) do
		local s = Economy.specOf(SPECS, id) :: Economy.BuildingSpec
		oreNeed += s.ore
		crystalNeed += s.crystal
	end
	local minesForOre = math.ceil(oreNeed / GameConfig.MINE_BASE)
	local minesForCrystal = math.max(0, crystalNeed) * GameConfig.CRYSTAL_EVERY
	local seconds = math.max(minesForOre, minesForCrystal) * GameConfig.MINE_COOLDOWN
	expect(seconds >= 90 and seconds <= 360, string.format("thời gian tới 100%% = %.0fs (ngoài 90–360s)", seconds))
	local manualOrePerSec = GameConfig.MINE_BASE / GameConfig.MINE_COOLDOWN
	local droneOrePerSec = GameConfig.DRONE_ORE_PER_MINER / GameConfig.DRONE_TICK
	expect(droneOrePerSec < manualOrePerSec, "1 drone đào nhanh hơn người chơi")
	local galaxy = GameConfig.SKINS[#GameConfig.SKINS]
	local creditsPerSec = manualOrePerSec * GameConfig.ORE_SELL_RATE
	expect(galaxy.cost / creditsPerSec >= 300, "skin đắt nhất mua được trong < 5 phút đào")
end)

---------------------------------------------------------------- HudLayout (Pha 4.1)
local function inside(r: HudLayout.Rect, w: number, h: number): boolean
	return r.x >= 0 and r.y >= 0 and r.x + r.w <= w and r.y + r.h <= h
end

test("HudLayout: 2 hàng nút vừa khít 320–1920px, ≥ 44px, không đè vùng điều khiển", function()
	local sizes = {
		{ 320, 568 }, { 360, 640 }, { 375, 667 }, { 390, 844 }, { 392, 850 }, { 414, 896 },
		{ 568, 320 }, { 640, 360 }, { 667, 375 }, { 844, 390 }, { 896, 414 }, { 932, 430 },
		{ 768, 1024 }, { 1024, 768 }, { 1280, 720 }, { 1366, 768 }, { 1920, 1080 },
	}
	for _, sz in ipairs(sizes) do
		local w, h = sz[1], sz[2]
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs({ 0, 36 }) do
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				expect(#L.rowA == 3 and #L.rowB == 4, tag .. " sai số nút")
				expect(L.topBar.y >= inset, tag .. " thanh trên đè thanh Roblox")
				for _, r in ipairs({ L.topBar, L.terraRect, L.banner, L.toast, L.modal }) do
					expect(inside(r, w, h), tag .. " tràn màn hình")
				end
				expect(L.modal.h >= 200, tag .. " modal quá thấp (" .. tostring(L.modal.h) .. ")")
				local all: { HudLayout.Rect } = {}
				for _, r in ipairs(L.rowA) do
					table.insert(all, r)
				end
				for _, r in ipairs(L.rowB) do
					table.insert(all, r)
				end
				for i, a in ipairs(all) do
					expect(inside(a, w, h), tag .. " nút tràn (ngang/dọc)")
					expect(a.w >= L.minTap and a.h >= L.minTap, string.format("%s nút %d nhỏ hơn 44px (%dx%d)", tag, i, a.w, a.h))
					expect(a.y >= L.hudBottom, tag .. " nút đè HUD phía trên")
					for j = i + 1, #all do
						expect(not HudLayout.overlaps(a, all[j]), tag .. " 2 nút đè nhau")
					end
					for _, z in ipairs(L.reserved) do
						expect(not HudLayout.overlaps(a, z), tag .. " nút đè cần điều khiển / nút nhảy")
					end
				end
			end
		end
	end
end)

test("HudLayout: ≤ 392px dọc → thanh trên 2 hàng, nút xếp trên vùng điều khiển", function()
	local L = HudLayout.compute(392, 850, true, 36)
	expect(L.narrow and L.topRows == 2, "phải 2 hàng thanh trên")
	expect(L.placement == "above", "màn dọc hẹp phải xếp nút phía trên vùng điều khiển")
	local W = HudLayout.compute(844, 390, true, 0)
	expect(W.placement == "middle", "màn ngang xếp nút giữa cần ảo và nút nhảy")
	local D = HudLayout.compute(1366, 768, false, 0)
	expect(not D.narrow and D.topRows == 1 and D.placement == "dock", "máy tính 1 hàng + dock đáy")
end)

print(string.format("Luau tests: %d passed, %d failed", passed, failed))
for _, f in ipairs(failures) do
	print("  ✗ " .. f)
end
if failed > 0 then
	error(string.format("%d test thất bại", failed))
end
