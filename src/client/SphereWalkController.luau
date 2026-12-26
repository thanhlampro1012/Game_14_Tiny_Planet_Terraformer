--!strict
-- src/client/SphereWalkController.luau
-- Pha 1.2 · Trọng lực hướng tâm: đi bộ được vòng quanh tiểu hành tinh (kể cả mặt dưới) và Solaria-7.
-- Cách làm (chạy ở client vì nhân vật thuộc quyền vật lý của client):
--  · Trong vùng hút (cao ≤ GRAVITY_INFLUENCE): Humanoid.PlatformStand = true, VectorForce triệt tiêu trọng lực
--    thế giới và kéo về tâm; AlignOrientation giữ thân người song song pháp tuyến.
--  · Vận tốc tiếp tuyến theo input (PlayerModule → WASD/cần ảo/tay cầm), nhảy dọc pháp tuyến, giữ độ cao hông
--    bằng tia raycast xuống "đất" (cùng luật với SphereMath.walkStep đã được fuzz test).
--  · Camera Scriptable bám sau lưng, trục "lên" = pháp tuyến; kéo chuột phải / vuốt nửa phải màn hình để xoay.
--  · Rời vùng hút (Trạm Chợ, không gian) → trả lại Humanoid + camera mặc định.
-- GHI CHÚ: chưa xác minh trong Roblox Studio (máy làm việc không có Studio) — xem AUDIT_5_VONG.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local SphereMath = require(Shared:WaitForChild("SphereMath"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local Effects = require(script.Parent:WaitForChild("EffectsAndAudioController"))

local SphereWalkController = {}

type Controls = { GetMoveVector: (self: Controls) -> Vector3 }

local BODIES: { SphereMath.Body } = {}
for _, c in ipairs(WorldData.PLANET_CENTERS) do
	table.insert(BODIES, { center = c, radius = WorldData.PLANET_RADIUS })
end
table.insert(BODIES, { center = WorldData.SOLARIA_CENTER, radius = WorldData.SOLARIA_RADIUS })

local WALK_ANIM_R15 = "rbxassetid://507777826"
local WALK_ANIM_R6 = "rbxassetid://180426354"

local active = false
local cameraOverride = false
local heading = -Vector3.zAxis
local camFwd = -Vector3.zAxis
local camUp = Vector3.yAxis
local camPitch = math.rad(24)
local camDist = 18
local yawInput = 0
local pitchInput = 0
local jumpQueuedAt = -1
local lastJumpAt = -1
local controls: Controls? = nil
local att: Attachment? = nil
local force: VectorForce? = nil
local align: AlignOrientation? = nil
local walkTrack: AnimationTrack? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function toV(p: Vector3): SphereMath.V3
	return { x = p.X, y = p.Y, z = p.Z }
end

local function toVec(p: SphereMath.V3): Vector3
	return Vector3.new(p.x, p.y, p.z)
end

local function loadControls()
	local ps = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local mod = if ps then ps:FindFirstChild("PlayerModule") else nil
	if not (mod and mod:IsA("ModuleScript")) then
		return
	end
	local ok, pm = pcall(function(): unknown
		return require(mod) :: unknown
	end)
	if not ok or type(pm) ~= "table" then
		return
	end
	local getControls = (pm :: { [string]: unknown }).GetControls
	if type(getControls) ~= "function" then
		return
	end
	local ok2, c = pcall(function(): unknown
		return (getControls :: (unknown) -> unknown)(pm)
	end)
	if ok2 and type(c) == "table" and type((c :: { [string]: unknown }).GetMoveVector) == "function" then
		controls = (c :: unknown) :: Controls
	end
end

-- x = phải, z = lùi (quy ước của PlayerModule)
local function moveVector(): Vector3
	local c = controls
	if c then
		local ok, mv = pcall(function(): Vector3
			return c:GetMoveVector()
		end)
		if ok then
			return mv
		end
	end
	local x, z = 0, 0
	if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
		z -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
		z += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		x -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		x += 1
	end
	return Vector3.new(x, 0, z)
end

local function parts(): (Model?, Humanoid?, BasePart?)
	local ch = Players.LocalPlayer.Character
	if not ch then
		return nil, nil, nil
	end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hrp:IsA("BasePart") then
		return ch, hum, hrp
	end
	return ch, nil, nil
end

local function hipOf(hum: Humanoid, hrp: BasePart): number
	if hum.RigType == Enum.HumanoidRigType.R6 then
		return 3
	end
	return hum.HipHeight + hrp.Size.Y / 2
end

local function project(v: Vector3, n: Vector3, fallback: Vector3): Vector3
	local p = v - n * v:Dot(n)
	if p.Magnitude < 1e-4 then
		local alt = if math.abs(n.Y) < 0.9 then Vector3.yAxis else -Vector3.zAxis
		p = alt - n * alt:Dot(n)
		if p.Magnitude < 1e-4 then
			return fallback
		end
	end
	return p.Unit
end

local function clearConstraints()
	for _, inst in ipairs({ force :: Instance?, align :: Instance?, att :: Instance? }) do
		if inst then
			inst:Destroy()
		end
	end
	force, align, att = nil, nil, nil
	local wt = walkTrack
	if wt then
		wt:Stop(0.2)
	end
	walkTrack = nil
end

local function enable(hum: Humanoid, hrp: BasePart, up: Vector3)
	clearConstraints()
	local a = Instance.new("Attachment")
	a.Name = "SphereWalkAtt"
	a.Parent = hrp
	local vf = Instance.new("VectorForce")
	vf.Name = "SphereGravity"
	vf.Attachment0 = a
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.zero
	vf.Parent = hrp
	local ao = Instance.new("AlignOrientation")
	ao.Name = "SphereUpright"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a
	ao.RigidityEnabled = false
	ao.Responsiveness = 30
	ao.MaxTorque = 1e7
	ao.MaxAngularVelocity = 25
	ao.CFrame = hrp.CFrame.Rotation
	ao.Parent = hrp
	att, force, align = a, vf, ao
	hum.PlatformStand = true
	hum.AutoRotate = false
	heading = project(hrp.CFrame.LookVector, up, -Vector3.zAxis)
	local cam = Workspace.CurrentCamera
	if cam then
		camFwd = project(cam.CFrame.LookVector, up, heading)
		cam.CameraType = Enum.CameraType.Scriptable
	end
	camUp = up
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = if hum.RigType == Enum.HumanoidRigType.R6 then WALK_ANIM_R6 else WALK_ANIM_R15
		local ok, track = pcall(function(): AnimationTrack
			return animator:LoadAnimation(anim)
		end)
		if ok then
			track.Looped = true
			walkTrack = track
		end
	end
	active = true
end

local function disable(hum: Humanoid?, hrp: BasePart?)
	clearConstraints()
	active = false
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
	end
	if hrp then
		-- dựng thẳng người theo trục Y thế giới, giữ hướng nhìn ngang
		local flat = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
		if flat.Magnitude < 1e-3 then
			flat = -Vector3.zAxis
		end
		hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit)
	end
	local cam = Workspace.CurrentCamera
	if cam and not cameraOverride then
		cam.CameraType = Enum.CameraType.Custom
		if hum then
			cam.CameraSubject = hum
		end
	end
end

local function step(dt: number)
	local ch, hum, hrp = parts()
	if not (ch and hum and hrp) or hum.Health <= 0 then
		if active then
			disable(hum, hrp)
		end
		return
	end
	local pos = hrp.Position
	local idx = SphereMath.nearestBody(toV(pos), BODIES, GameConfig.GRAVITY_INFLUENCE)
	if not idx then
		if active then
			disable(hum, hrp)
		end
		return
	end
	local center = toVec(BODIES[idx].center)
	local radialVec = pos - center
	-- Chống NaN physics khi nhân vật rơi trùng tâm hành tinh (Vector3.zero.Unit -> NaN)
	local up = if radialVec.Magnitude > 1e-3 then radialVec.Unit else Vector3.yAxis
	if not active then
		enable(hum, hrp, up)
	end
	local vf, ao = force, align
	if not (vf and ao) then
		return
	end

	-- trọng lực: triệt tiêu Workspace.Gravity rồi kéo về tâm hành tinh
	local mass = hrp.AssemblyMass
	vf.Force = Vector3.new(0, mass * Workspace.Gravity, 0) - up * (mass * GameConfig.PLANET_GRAVITY)

	-- chạm đất?
	rayParams.FilterDescendantsInstances = { ch }
	local hip = hipOf(hum, hrp)
	local hit = Workspace:Raycast(pos, -up * (hip + 3), rayParams)
	local groundDist = if hit then (pos - hit.Position).Magnitude else math.huge
	local grounded = groundDist <= hip + 0.6

	-- input theo hướng camera (đã chiếu lên mặt phẳng tiếp tuyến)
	camFwd = project(camFwd, up, heading)
	if math.abs(yawInput) > 1e-4 then
		camFwd = project(CFrame.fromAxisAngle(up, -yawInput) * camFwd, up, heading)
		yawInput = 0
	end
	if math.abs(pitchInput) > 1e-4 then
		camPitch = math.clamp(camPitch + pitchInput, math.rad(6), math.rad(70))
		pitchInput = 0
	end
	local camRight = camFwd:Cross(up)
	local mv = moveVector()
	local wish = camRight * mv.X - camFwd * mv.Z
	if wish.Magnitude > 1 then
		wish = wish.Unit
	end

	local vel = hrp.AssemblyLinearVelocity
	local radial = vel:Dot(up)
	local tangent = vel - up * radial
	local speed = GameConfig.SPHERE_WALK_SPEED * (hum.WalkSpeed / 16)
	tangent = tangent:Lerp(wish * speed, math.clamp(dt * (if grounded then 12 else 3), 0, 1))
	local now = os.clock()
	if grounded and now - jumpQueuedAt < 0.2 then
		radial = GameConfig.SPHERE_JUMP_SPEED
		lastJumpAt = now
		jumpQueuedAt = -1
	elseif grounded and now - lastJumpAt > 0.3 then
		-- giữ hông ở đúng độ cao (giống lò xo hông của Humanoid)
		radial = math.clamp((hip - groundDist) * 12, -40, 40)
	end
	hrp.AssemblyLinearVelocity = tangent + up * radial

	-- quay mặt theo hướng đi
	heading = project(heading, up, camFwd)
	if wish.Magnitude > 0.1 then
		heading = project(heading:Lerp(wish.Unit, math.clamp(dt * 10, 0, 1)), up, camFwd)
	end
	ao.CFrame = CFrame.lookAt(Vector3.zero, heading, up)

	local wt = walkTrack
	if wt then
		local tSpeed = tangent.Magnitude
		if grounded and tSpeed > 1.5 then
			if not wt.IsPlaying then
				wt:Play(0.15)
			end
			wt:AdjustSpeed(math.clamp(tSpeed / 14, 0.5, 1.6))
		elseif wt.IsPlaying then
			wt:Stop(0.2)
		end
	end

	-- camera sau lưng, trục lên = pháp tuyến (làm mượt để không giật khi đổi hành tinh)
	local cam = Workspace.CurrentCamera
	if cam and not cameraOverride then
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local blendedUp = camUp:Lerp(up, math.clamp(dt * 6, 0, 1))
		camUp = if blendedUp.Magnitude > 1e-4 then blendedUp.Unit else up
		local look = (camFwd * math.cos(camPitch) - camUp * math.sin(camPitch)).Unit
		local target = pos + up * 2
		local dist = camDist
		local block = Workspace:Raycast(target, -look * camDist, rayParams)
		if block then
			dist = math.max(4, (block.Position - target).Magnitude - 0.8)
		end
		local camPos = target - look * dist
		cam.CFrame = CFrame.lookAt(camPos, target, camUp) * CFrame.new(Effects.shakeOffset())
	end
end

function SphereWalkController.isActive(): boolean
	return active
end

function SphereWalkController.setCameraOverride(enabled: boolean)
	cameraOverride = enabled
	if not enabled and not active then
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local _, hum, _ = parts()
			if hum then
				cam.CameraSubject = hum
			end
		end
	end
end

function SphereWalkController.start()
	task.spawn(loadControls)

	UserInputService.JumpRequest:Connect(function()
		if active then
			jumpQueuedAt = os.clock()
		end
	end)

	UserInputService.InputChanged:Connect(function(inp: InputObject, processed: boolean)
		if not active then
			return
		end
		local t = inp.UserInputType
		if t == Enum.UserInputType.MouseMovement then
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
				yawInput += inp.Delta.X * 0.008
				pitchInput += inp.Delta.Y * 0.006
			end
		elseif t == Enum.UserInputType.MouseWheel then
			camDist = math.clamp(camDist - inp.Position.Z * 2, 8, 42)
		elseif t == Enum.UserInputType.Touch and not processed then
			local cam = Workspace.CurrentCamera
			local w = if cam then cam.ViewportSize.X else 800
			if inp.Position.X > w * 0.45 then
				yawInput += inp.Delta.X * 0.01
				pitchInput += inp.Delta.Y * 0.006
			end
		elseif inp.KeyCode == Enum.KeyCode.Thumbstick2 then
			local p = inp.Position
			if math.abs(p.X) > 0.15 then
				yawInput += p.X * 0.06
			end
			if math.abs(p.Y) > 0.15 then
				pitchInput -= p.Y * 0.03
			end
		end
	end)

	Players.LocalPlayer.CharacterAdded:Connect(function()
		clearConstraints()
		active = false
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
		end
	end)

	RunService:BindToRenderStep("TinyPlanetSphereWalk", Enum.RenderPriority.Camera.Value + 1, step)
end

return SphereWalkController
