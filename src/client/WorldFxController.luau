--!strict
-- src/client/WorldFxController.luau
-- Hiệu ứng thế giới chạy hoàn toàn ở CLIENT (không tốn băng thông, không ảnh hưởng gameplay):
--  · Pha 2.2: tàu con thoi bay vòng spline Catmull-Rom qua các hành tinh, đồng bộ theo giờ server
--  · Pha 2.1: mưa sao băng rơi vào hành tinh, vòng cực quang quay (khối có tag GameConfig.SPIN_TAG)
--  · Tia đào quặng, bụi xây dựng, trái tim Like, chữ nổi "+6 Quặng".

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local SphereMath = require(Shared:WaitForChild("SphereMath"))
local WorldData = require(Shared:WaitForChild("WorldData"))
local Effects = require(script.Parent:WaitForChild("EffectsAndAudioController"))

local WorldFxController = {}

type SpinItem = { base: CFrame, axis: Vector3, speed: number, pivot: Vector3 }

local spins: { [BasePart]: SpinItem } = {}
local fxFolder: Folder? = nil
local SPIN_RANGE = 520

local function folder(): Folder
	local f = fxFolder
	if f and f.Parent then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "ClientFx"
	nf.Parent = Workspace
	fxFolder = nf
	return nf
end

local function fxPart(name: string, size: Vector3, color: Color3, shape: Enum.PartType): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Shape = shape
	p.Size = size
	p.Color = color
	return p
end

----------------------------------------------------------------- quay / quỹ đạo
local function addSpin(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	local axisAttr = inst:GetAttribute("SpinAxis")
	local speedAttr = inst:GetAttribute("SpinSpeed")
	local centerAttr = inst:GetAttribute("OrbitCenter")
	local axis = Vector3.yAxis
	if typeof(axisAttr) == "Vector3" and axisAttr.Magnitude > 1e-3 then
		axis = axisAttr.Unit
	end
	local speed = if type(speedAttr) == "number" then math.clamp(speedAttr, -20, 20) else 1
	local pivot = if typeof(centerAttr) == "Vector3" then centerAttr else inst.Position
	spins[inst] = { base = inst.CFrame, axis = axis, speed = speed, pivot = pivot }
end

local function removeSpin(inst: Instance)
	if inst:IsA("BasePart") then
		spins[inst] = nil
	end
end

----------------------------------------------------------------- hiệu ứng tức thời
function WorldFxController.floatText(pos: Vector3, text: string, color: Color3)
	local anchor = fxPart("FloatText", Vector3.new(0.2, 0.2, 0.2), color, Enum.PartType.Block)
	anchor.Transparency = 1
	anchor.CFrame = CFrame.new(pos)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 44)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 160
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.3
	lbl.Text = text
	lbl.Parent = bb
	bb.Parent = anchor
	anchor.Parent = folder()
	TweenService:Create(bb, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
	TweenService:Create(lbl, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.3)
end

-- Tia laser từ người chơi tới tinh thể quặng
function WorldFxController.beam(from: Vector3, to: Vector3, color: Color3)
	local d = to - from
	local len = d.Magnitude
	if len < 0.5 or len > 120 then
		return
	end
	local p = fxPart("MineBeam", Vector3.new(0.35, 0.35, len), color, Enum.PartType.Block)
	p.CFrame = CFrame.lookAt(from + d / 2, to)
	p.Transparency = 0.1
	p.Parent = folder()
	TweenService:Create(p, TweenInfo.new(0.28), { Transparency = 1, Size = Vector3.new(0.05, 0.05, len) }):Play()
	Debris:AddItem(p, 0.35)
	WorldFxController.puff(to, color, 2.2)
end

function WorldFxController.puff(pos: Vector3, color: Color3, size: number)
	local b = fxPart("Puff", Vector3.new(0.5, 0.5, 0.5), color, Enum.PartType.Ball)
	b.CFrame = CFrame.new(pos)
	b.Transparency = 0.2
	b.Parent = folder()
	TweenService:Create(b, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(size, size, size), Transparency = 1 }):Play()
	Debris:AddItem(b, 0.5)
end

function WorldFxController.heart(pos: Vector3)
	WorldFxController.floatText(pos, "♥", Color3.fromRGB(244, 114, 182))
	WorldFxController.puff(pos, Color3.fromRGB(244, 114, 182), 6)
end

-- Mưa sao băng: `count` thiên thạch rơi từ xa vào các điểm ngẫu nhiên trên mặt cầu
function WorldFxController.meteorShower(center: Vector3, radius: number, count: number)
	if Effects.isReduceMotion() then
		return
	end
	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - center).Magnitude > 700 then
		return -- ở quá xa: không tốn khung hình
	end
	local n = math.clamp(math.floor(count), 1, 16)
	local rng = Random.new()
	for i = 1, n do
		task.delay((i - 1) * 0.16 + rng:NextNumber(0, 0.12), function()
			local dir = rng:NextUnitVector()
			if dir.Y < -0.2 then
				dir = Vector3.new(dir.X, -dir.Y, dir.Z) -- ưu tiên nửa trên để người chơi thấy
			end
			local hit = center + dir * (radius + 0.6)
			local side = dir:Cross(Vector3.yAxis)
			if side.Magnitude < 1e-3 then
				side = Vector3.xAxis
			end
			local start = hit + dir * (radius * 2.4) + side.Unit * rng:NextNumber(-radius, radius)
			local m = fxPart("Meteor", Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(251, 146, 60), Enum.PartType.Ball)
			m.CFrame = CFrame.new(start)
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, 0.6, 0)
			a0.Parent = m
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -0.6, 0)
			a1.Parent = m
			local tr = Instance.new("Trail")
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Lifetime = 0.45
			tr.LightEmission = 1
			tr.Color = ColorSequence.new(Color3.fromRGB(254, 240, 138), Color3.fromRGB(249, 115, 22))
			tr.Transparency = NumberSequence.new(0.1, 1)
			tr.Parent = m
			m.Parent = folder()
			local t = rng:NextNumber(0.9, 1.4)
			local tw = TweenService:Create(m, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(hit) })
			tw.Completed:Once(function()
				WorldFxController.puff(hit, Color3.fromRGB(253, 186, 116), 5)
				m:Destroy()
			end)
			tw:Play()
			Debris:AddItem(m, t + 1)
		end)
	end
end

----------------------------------------------------------------- tàu con thoi (Pha 2.2)
local function shuttlePivot(t: number): CFrame
	local pts = WorldData.SHUTTLE_PATH
	local p = SphereMath.splinePoint(pts, t)
	local d = SphereMath.splineTangent(pts, t)
	local pos = Vector3.new(p.x, p.y, p.z)
	local dir = Vector3.new(d.x, d.y, d.z)
	if dir.Magnitude < 1e-3 then
		dir = -Vector3.zAxis
	end
	-- nghiêng cánh nhẹ theo độ cong của đường bay
	local ahead = SphereMath.splineTangent(pts, t + 0.01)
	local turn = dir.Unit:Cross(Vector3.new(ahead.x, ahead.y, ahead.z).Unit).Y
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.clamp(turn * 8, -0.6, 0.6))
end

function WorldFxController.init(map: Instance)
	for _, inst in ipairs(CollectionService:GetTagged(GameConfig.SPIN_TAG)) do
		addSpin(inst)
	end
	CollectionService:GetInstanceAddedSignal(GameConfig.SPIN_TAG):Connect(addSpin)
	CollectionService:GetInstanceRemovedSignal(GameConfig.SPIN_TAG):Connect(removeSpin)

	local shuttle: Model? = nil
	local function findShuttle()
		local s = map:FindFirstChild("Shuttle")
		if s and s:IsA("Model") then
			shuttle = s
		end
	end
	findShuttle()
	map.ChildAdded:Connect(findShuttle)

	RunService.RenderStepped:Connect(function()
		if Effects.isReduceMotion() then
			return
		end
		local cam = Workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		local now = os.clock()
		for part, it in pairs(spins) do
			if part.Parent == nil then
				spins[part] = nil
			elseif (it.pivot - camPos).Magnitude < SPIN_RANGE then
				local rot = CFrame.fromAxisAngle(it.axis, (now * it.speed) % (math.pi * 2))
				part.CFrame = CFrame.new(it.pivot) * rot * (CFrame.new(-it.pivot) * it.base)
			end
		end
		local sh = shuttle
		if sh and sh.Parent then
			local t = (Workspace:GetServerTimeNow() % GameConfig.SHUTTLE_LOOP_SEC) / GameConfig.SHUTTLE_LOOP_SEC
			sh:PivotTo(shuttlePivot(t))
		end
	end)
end

return WorldFxController
