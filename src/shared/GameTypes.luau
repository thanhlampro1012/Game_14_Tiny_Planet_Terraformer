--!strict
-- src/shared/GameTypes.luau
-- Kiểu dữ liệu nghiêm ngặt cho Game 14: Tiny Planet Terraformer

export type LangCode = "en" | "vi"
export type BuildingId = "solar" | "water" | "biodome" | "miner" | "beacon"

export type PlanetStats = {
	planetSlot: number,
	oxygen: number,
	water: number,
	greenery: number,
	energy: number,
	terraformPct: number,
	nodeCount: number,
	buildings: { string },
}

export type PlayerSnapshot = {
	ore: number,
	crystal: number,
	credits: number,
	currentLocation: string,
	planet: PlanetStats,
	upgrades: { [string]: number },
	dailyQuestProgress: number,
	dailyQuestGoal: number,
	dailyQuestClaimed: boolean,
}

export type StatePayload = {
	playerData: PlayerSnapshot,
	solariaRateOreToCrystal: number,
	bannerEn: string,
	bannerVi: string,
}

return {}
