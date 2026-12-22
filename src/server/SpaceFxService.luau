--!strict
-- src/server/SpaceFxService.luau
-- Pha 2.1 · Vòng cực quang quay quanh hành tinh đạt 100% (hoặc ≥50% với GamePass Aurora).
-- Server chỉ tạo khối 1 lần; CLIENT tự quay (tag GameConfig.SPIN_TAG + OrbitCenter) → không tốn băng thông.
-- Mưa sao băng là hiệu ứng client (FxCue "meteor"), server chỉ hẹn giờ trong PlanetSandboxService.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local SpaceFxService = {}

local RING_NAME = "AuroraRing"

-- Toạ độ đoạn thứ i của vòng (thuần, để test/tái dùng): trả vị trí, hướng tiếp tuyến, trục vòng
function SpaceFxService.ringSegment(center: Vector3, ringRadius: number, axis: Vector3, i: number, n: number): (Vector3, Vector3)
	local e1 = axis:Cross(Vector3.zAxis)
	if e1.Magnitude < 1e-3 then
		e1 = axis:Cross(Vector3.xAxis)
	end
	e1 = e1.Unit
	local e2 = axis:Cross(e1).Unit
	local a = (i / n) * math.pi * 2
	local pos = center + (e1 * math.cos(a) + e2 * math.sin(a)) * ringRadius
	local tangent = (e2 * math.cos(a) - e1 * math.sin(a)).Unit
	return pos, tangent
end

function SpaceFxService.hasAurora(parent: Instance): boolean
	return parent:FindFirstChild(RING_NAME) ~= nil
end

function SpaceFxService.setAurora(parent: Instance, center: Vector3, radius: number, on: boolean, seed: number)
	local existing = parent:FindFirstChild(RING_NAME)
	if not on then
		if existing then
			existing:Destroy()
		end
		return
	end
	if existing then
		return
	end
	local model = Instance.new("Model")
	model.Name = RING_NAME
	local n = GameConfig.AURORA_SEGMENTS
	local ringR = radius * 1.55
	local tilt = math.rad(16 + (seed % 4) * 6)
	local yaw = seed * 1.3
	local axis = Vector3.new(math.sin(tilt) * math.cos(yaw), math.cos(tilt), math.sin(tilt) * math.sin(yaw)).Unit
	local segLen = (2 * math.pi * ringR / n) * 1.08
	for i = 0, n - 1 do
		local pos, tangent = SpaceFxService.ringSegment(center, ringR, axis, i, n)
		local seg = Instance.new("Part")
		seg.Name = "Aurora_" .. tostring(i + 1)
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CanTouch = false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Transparency = 0.3
		seg.Size = Vector3.new(0.35, 3.4, segLen)
		seg.Color = Color3.fromHSV((0.33 + 0.42 * (i / n)) % 1, 0.65, 1)
		seg.CFrame = CFrame.lookAt(pos, pos + tangent, axis)
		seg:SetAttribute("SpinAxis", axis)
		seg:SetAttribute("SpinSpeed", 0.35)
		seg:SetAttribute("OrbitCenter", center)
		CollectionService:AddTag(seg, GameConfig.SPIN_TAG)
		seg.Parent = model
	end
	model.Parent = parent
end

return SpaceFxService
