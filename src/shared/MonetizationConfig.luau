--!strict
-- src/shared/MonetizationConfig.luau
-- GamePass & DevProduct F2P cho Game 14: Tiny Planet Terraformer

local RunService = game:GetService("RunService")

local MonetizationConfig = {
	DEV_FREE_TEST_IN_STUDIO = true,
	GAMEPASSES = {
		vip_architect = { key = "vip_architect", assetId = 0, nameEn = "VIP Planet Architect", priceRobux = 149 },
		double_ore = { key = "double_ore", assetId = 0, nameEn = "2x Star Ore & Credits", priceRobux = 199 },
		aurora_sky = { key = "aurora_sky", assetId = 0, nameEn = "Aurora Atmosphere Pack", priceRobux = 99 },
	},
	DEV_PRODUCTS = {
		credits_s = { key = "credits_s", assetId = 0, nameEn = "+600 Credits", credits = 600, priceRobux = 49 },
		credits_l = { key = "credits_l", assetId = 0, nameEn = "+2,500 Credits", credits = 2500, priceRobux = 149 },
		ore_bundle = { key = "ore_bundle", assetId = 0, nameEn = "+100 Star Ore", credits = 0, priceRobux = 39 },
	},
}

function MonetizationConfig.canUseStudioFreeTest(): boolean
	return MonetizationConfig.DEV_FREE_TEST_IN_STUDIO and RunService:IsStudio()
end

return MonetizationConfig
