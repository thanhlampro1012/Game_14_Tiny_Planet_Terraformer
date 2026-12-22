--!strict
-- src/client/init.client.luau
-- Khởi chạy Client cho Game 14: Tiny Planet Terraformer

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local HudController = require(script:WaitForChild("HudController"))
local SphereWalkController = require(script:WaitForChild("SphereWalkController"))
local WorldFxController = require(script:WaitForChild("WorldFxController"))

local rf = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME)
local function wr(name: string): RemoteEvent
	return rf:WaitForChild(name) :: RemoteEvent
end

HudController.init({
	mineResource = wr(RemoteNames.MINE_RESOURCE),
	buildStructure = wr(RemoteNames.BUILD_STRUCTURE),
	tradeAction = wr(RemoteNames.TRADE_ACTION),
	flyTo = wr(RemoteNames.FLY_TO),
	likePlanet = wr(RemoteNames.LIKE_PLANET),
	shopAction = wr(RemoteNames.SHOP_ACTION),
	monetizeRequest = wr(RemoteNames.MONETIZE_REQUEST),
	setLanguage = wr(RemoteNames.SET_LANGUAGE),
	stateSync = wr(RemoteNames.STATE_SYNC),
	toastNotify = wr(RemoteNames.TOAST_NOTIFY),
	fxCue = wr(RemoteNames.FX_CUE),
})

SphereWalkController.start()

task.spawn(function()
	local map = Workspace:WaitForChild(WorldData.MAP_FOLDER, 30)
	if map then
		WorldFxController.init(map)
	end
end)
