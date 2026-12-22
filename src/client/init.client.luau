--!strict
-- src/client/init.client.luau
-- Khởi chạy Client cho Game 14: Tiny Planet Terraformer

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local HudController = require(script:WaitForChild("HudController"))

local rf = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME)
local function wr(name: string): RemoteEvent
	return rf:WaitForChild(name) :: RemoteEvent
end

HudController.init({
	mineResource = wr(RemoteNames.MINE_RESOURCE),
	buildStructure = wr(RemoteNames.BUILD_STRUCTURE),
	tradeAction = wr(RemoteNames.TRADE_ACTION),
	flyTo = wr(RemoteNames.FLY_TO),
	shopAction = wr(RemoteNames.SHOP_ACTION),
	monetizeRequest = wr(RemoteNames.MONETIZE_REQUEST),
	setLanguage = wr(RemoteNames.SET_LANGUAGE),
	stateSync = wr(RemoteNames.STATE_SYNC),
	toastNotify = wr(RemoteNames.TOAST_NOTIFY),
})
