--!strict
-- src/shared/GameTypes.luau
-- Kiểu dữ liệu nghiêm ngặt cho Game 14: Tiny Planet Terraformer

export type LangCode = "en" | "vi"
export type BuildingId = "solar" | "water" | "biodome" | "miner" | "beacon"
export type Location = "HOME" | "HUB" | "SOLARIA" | "VISIT" | "SPACE"

export type PlanetStats = {
	slot: number,
	oxygen: number,
	water: number,
	greenery: number,
	energy: number,
	terraformPct: number,
	buildings: { string },
	skin: string,
	likes: number,
}

export type NeighborInfo = {
	userId: number,
	name: string,
	slot: number,
	terraformPct: number,
	likes: number,
	likedByMe: boolean,
}

export type QuestState = {
	id: string,
	progress: number,
	goal: number,
	reward: number,
	claimed: boolean,
}

export type PlayerSnapshot = {
	ore: number,
	crystal: number,
	credits: number,
	location: Location,
	visitingUserId: number,
	planet: PlanetStats,
	upgrades: { [string]: number },
	quests: { QuestState },
	ownedSkins: { [string]: boolean },
	equippedSkin: string,
	achievements: { [string]: boolean },
	dailyReady: boolean,
	streak: number,
	minesToCrystal: number,
	solariaReadyIn: number,
	passes: { [string]: boolean },
	loaded: boolean,
}

export type StatePayload = {
	playerData: PlayerSnapshot,
	neighbors: { NeighborInfo },
	bannerEn: string,
	bannerVi: string,
}

export type FxKind = "shake" | "flash" | "build" | "terraform" | "achievement" | "warp" | "mine" | "meteor" | "like"

export type FxCue = {
	kind: FxKind,
	strength: number,
	textEn: string,
	textVi: string,
	-- điểm thế giới (tia đào quặng, tâm hành tinh hứng mưa sao băng); 0,0,0 nếu không dùng
	x: number,
	y: number,
	z: number,
	radius: number,
}

return {}
