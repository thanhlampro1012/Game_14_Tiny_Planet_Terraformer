--!strict
-- src/shared/RemoteNames.luau
-- Hợp đồng RemoteEvents cho Game 14: Tiny Planet Terraformer

local RemoteNames = {
	FOLDER_NAME = "TinyPlanetRemotes",
	MINE_RESOURCE = "MineResource",
	BUILD_STRUCTURE = "BuildStructure", -- (buildingId | "recycle")
	TRADE_ACTION = "TradeAction",
	FLY_TO = "FlyTo", -- ("home" | "hub" | "solaria" | "p1".."p4")
	LIKE_PLANET = "LikePlanet", -- (targetUserId)
	SHOP_ACTION = "ShopAction",
	MONETIZE_REQUEST = "MonetizeRequest",
	SET_LANGUAGE = "SetLanguage",
	STATE_SYNC = "StateSync",
	TOAST_NOTIFY = "ToastNotify",
	FX_CUE = "FxCue",
}

return RemoteNames
