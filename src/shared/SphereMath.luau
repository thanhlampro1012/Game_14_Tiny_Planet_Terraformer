--!strict
-- src/shared/SphereMath.luau
-- Toán THUẦN cho hành tinh cầu (không dùng API Roblox → unit test được bằng `luau tests/run.luau`):
-- pháp tuyến, khung tiếp tuyến, trọng lực hướng tâm (Pha 1.2), khung đặt công trình (Pha 1.1),
-- spline Catmull-Rom khép kín cho tàu con thoi (Pha 2.2).

export type V3 = { x: number, y: number, z: number }
export type Body = { center: V3, radius: number }
export type WalkState = { pos: V3, vel: V3, grounded: boolean }
export type WalkParams = { gravity: number, speed: number, hip: number }

local SphereMath = {}

function SphereMath.v(x: number, y: number, z: number): V3
	return { x = x, y = y, z = z }
end

local v = SphereMath.v

function SphereMath.add(a: V3, b: V3): V3
	return v(a.x + b.x, a.y + b.y, a.z + b.z)
end

function SphereMath.sub(a: V3, b: V3): V3
	return v(a.x - b.x, a.y - b.y, a.z - b.z)
end

function SphereMath.scale(a: V3, k: number): V3
	return v(a.x * k, a.y * k, a.z * k)
end

function SphereMath.dot(a: V3, b: V3): number
	return a.x * b.x + a.y * b.y + a.z * b.z
end

function SphereMath.cross(a: V3, b: V3): V3
	return v(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

function SphereMath.len(a: V3): number
	return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
end

function SphereMath.unit(a: V3, fallback: V3?): V3
	local l = SphereMath.len(a)
	if l < 1e-6 then
		return fallback or v(0, 1, 0)
	end
	return v(a.x / l, a.y / l, a.z / l)
end

local add, sub, scale, dot, cross, len, unit = SphereMath.add, SphereMath.sub, SphereMath.scale, SphereMath.dot, SphereMath.cross, SphereMath.len, SphereMath.unit

-- Pháp tuyến mặt cầu tại `pos` (hướng "lên" của người đứng trên hành tinh)
function SphereMath.up(pos: V3, center: V3): V3
	return unit(sub(pos, center))
end

function SphereMath.projectOnPlane(vec: V3, n: V3): V3
	return sub(vec, scale(n, dot(vec, n)))
end

-- Khung tiếp tuyến trực chuẩn (forward, right) vuông góc với `up`, bám theo hướng gợi ý `hint`
function SphereMath.tangentFrame(up: V3, hint: V3): (V3, V3)
	local f = SphereMath.projectOnPlane(hint, up)
	if len(f) < 1e-4 then
		-- gợi ý song song với up: lấy trục ít song song nhất
		local alt = if math.abs(up.y) < 0.9 then v(0, 1, 0) else v(0, 0, -1)
		f = SphereMath.projectOnPlane(alt, up)
	end
	local fwd = unit(f)
	local right = unit(cross(fwd, up))
	return fwd, right
end

-- Hành tinh gần nhất mà `pos` đang nằm trong vùng hút (cao hơn mặt đất ≤ influence)
function SphereMath.nearestBody(pos: V3, bodies: { Body }, influence: number): (number?, number)
	local best: number? = nil
	local bestAlt = math.huge
	for i, b in ipairs(bodies) do
		local alt = len(sub(pos, b.center)) - b.radius
		if alt <= influence and alt < bestAlt then
			best = i
			bestAlt = alt
		end
	end
	return best, bestAlt
end

-- Điểm trên mặt cầu theo hướng `dir`, nâng thêm `lift`
function SphereMath.surfacePoint(center: V3, dir: V3, radius: number, lift: number): V3
	return add(center, scale(unit(dir), radius + lift))
end

-- Khung đặt công trình: vị trí + 3 trục (right, up, back) — up luôn trùng pháp tuyến (Pha 1.1)
function SphereMath.buildingFrame(center: V3, dir: V3, radius: number, lift: number): (V3, V3, V3, V3)
	local up = unit(dir)
	local fwd, right = SphereMath.tangentFrame(up, v(0, 0, -1))
	local pos = SphereMath.surfacePoint(center, up, radius, lift)
	return pos, right, up, scale(fwd, -1)
end

-- Giữ hướng nhìn camera khi đi quanh cầu (vận chuyển song song đơn giản)
function SphereMath.transport(heading: V3, newUp: V3): V3
	local fwd = SphereMath.tangentFrame(newUp, heading)
	return fwd
end

-- Một bước mô phỏng nhân vật (mirror luật điều khiển của SphereWalkController phía client):
-- vận tốc tiếp tuyến = input * speed, vận tốc pháp tuyến chịu trọng lực hướng tâm, chạm đất thì dừng rơi.
function SphereMath.walkStep(s: WalkState, body: Body, input: V3, params: WalkParams, dt: number): WalkState
	local up = SphereMath.up(s.pos, body.center)
	local tangentIn = SphereMath.projectOnPlane(input, up)
	local inLen = len(tangentIn)
	local tangentVel = if inLen > 1 then scale(tangentIn, params.speed / inLen) else scale(tangentIn, params.speed)
	local radial = dot(s.vel, up) - params.gravity * dt
	local vel = add(tangentVel, scale(up, radial))
	local pos = add(s.pos, scale(vel, dt))
	-- đi theo dây cung sẽ lệch khỏi mặt cầu → chiếu lại về cao độ hiện tại khi đang chạm đất
	local ground = body.radius + params.hip
	local newUp = SphereMath.up(pos, body.center)
	local dist = len(sub(pos, body.center))
	local grounded = false
	if dist <= ground then
		pos = add(body.center, scale(newUp, ground))
		-- chạm đất: bỏ thành phần rơi theo pháp tuyến MỚI và giữ tốc độ tiếp tuyến ≤ speed
		-- (không bỏ thì một phần trọng lực "rò" vào hướng đi → đi nhanh dần)
		local vr = dot(vel, newUp)
		local tv = SphereMath.projectOnPlane(vel, newUp)
		local tl = len(tv)
		if tl > params.speed then
			tv = scale(tv, params.speed / tl)
		end
		vel = if vr > 0 then add(tv, scale(newUp, vr)) else tv
		grounded = true
	elseif s.grounded and radial <= 0 and dist - ground < 0.6 then
		pos = add(body.center, scale(newUp, ground))
		grounded = true
	end
	return { pos = pos, vel = vel, grounded = grounded }
end

-- Spline Catmull-Rom khép kín, t ∈ [0, 1)
function SphereMath.splinePoint(points: { V3 }, t: number): V3
	local n = #points
	local f = (t % 1) * n
	local i = math.floor(f)
	local u = f - i
	local p0 = points[((i - 1) % n) + 1]
	local p1 = points[(i % n) + 1]
	local p2 = points[((i + 1) % n) + 1]
	local p3 = points[((i + 2) % n) + 1]
	local u2, u3 = u * u, u * u * u
	local function c(a: number, b: number, cc: number, d: number): number
		return 0.5 * (2 * b + (-a + cc) * u + (2 * a - 5 * b + 4 * cc - d) * u2 + (-a + 3 * b - 3 * cc + d) * u3)
	end
	return v(c(p0.x, p1.x, p2.x, p3.x), c(p0.y, p1.y, p2.y, p3.y), c(p0.z, p1.z, p2.z, p3.z))
end

function SphereMath.splineTangent(points: { V3 }, t: number): V3
	local e = 1e-3
	return unit(sub(SphereMath.splinePoint(points, t + e), SphereMath.splinePoint(points, t - e)), v(0, 0, -1))
end

return SphereMath
