--!strict
-- Effets repris du SoulShroud Ultimate VFX Pack V1.9 (BZ1 Studios, acheté par le propriétaire). Ses textures sont en
-- « Open Use » sur Roblox : utilisables dans nos jeux, même monétisés (guide du pack, 2026-12-11). On garde ici leurs
-- réglages, relevés dans la place du pack, pour reconstruire les émetteurs en jeu.
--   Portal : le portail violet et rose (« Portals/2 »), choisi par le propriétaire pour le trou noir (IMP-195).
--   Aura : l'aura d'énergie violette et rose (« Energy Auras/1 »), sur les créatures Secrètes (IMP-193).
--   Absorb (« VFX Objects/Absorb »), Burst (« Impact VFX #37 »), Spark (« Impact VFX #44 ») et Shock (« Impact VFX #6 ») :
--   aspiration, éclat, étincelles et onde de choc du trou noir (IMP-205), tirés en une fois avec PackFx.fire.
-- Champs : T texture, C couleurs (temps, hex), S taille et A transparence (temps, valeur, enveloppe), L durée de vie,
-- R débit, V vitesse, Sp angle d'ouverture, Rot et RS rotation et vitesse de rotation, LE/LI émission et influence de
-- la lumière, B luminosité, O orientation, Z décalage vers la caméra, Acc, D traînée, Lk collé à la pièce,
-- Dir direction, Sh/SS/SIO forme, Q écrasement.

local PackFx = {}

type Spec = {
	T: string, C: { any }, S: { number }, A: { number }, L: { number }, R: number, V: { number }, Sp: { number },
	Rot: { number }, RS: { number }, LE: number, LI: number, B: number, O: string, Z: number, Acc: { number }, D: number,
	Lk: boolean, Dir: string, Sh: string, SS: string, SIO: string, Q: { number },
}

PackFx.Presets = {
	Portal = {
		{T="rbxassetid://83758771665847",C={0,"b90444",1,"b90444"},S={0,0,0,0.6,1.37,0.605,1,0,0},A={0,0,0,1,0,0},L={0.4,0.7},R=86,V={31,48},Sp={-360,360},Rot={-360,360},RS={0,0},LE=1,LI=0,B=5,O="FacingCamera",Z=1.1,Acc={0,0,0},D=4.2,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://89359148368101",C={0,"86d00f",1,"86d00f"},S={0,15,0,1,15,0},A={0,1,0,0.501,0.947,0,1,1,0},L={1,1},R=25,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={100,200},LE=0,LI=0,B=5,O="FacingCamera",Z=-1.1,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://89785594668416",C={0,"001a4b",1,"001a4b"},S={0,5.25,1,1,8.31,1},A={0,1,0,0.0807,0,0,0.805,0,0,1,1,0},L={0.4,0.7},R=20,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={500,1000},LE=0,LI=0,B=5,O="VelocityPerpendicular",Z=0,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://97399985917430",C={0,"ff2adb",1,"ff2adb"},S={0,2.25,0,1,10,0},A={0,1,0,0.445,0,0,1,1,0},L={1,1},R=5,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={-800,-800},LE=0.2,LI=0,B=4,O="VelocityPerpendicular",Z=0,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Inward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://86465037336790",C={0,"000000",1,"000000"},S={0,4,0,1,10,0},A={0,1,0,0.511,0,0,1,1,0},L={1,1},R=15,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={100,200},LE=0,LI=0,B=1,O="VelocityPerpendicular",Z=0.9,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://123260179628171",C={0,"ff2679",1,"ff2679"},S={0,4.44,0.625,1,6.56,0.812},A={0,1,0,0.445,0,0,1,1,0},L={1,1},R=5,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={600,600},LE=0.2,LI=0,B=5,O="VelocityPerpendicular",Z=0.3,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0.1,0,1,0.1,0}},
		{T="rbxassetid://89507659549009",C={0,"000000",1,"000000"},S={0,1.56,0,1,6.75,0},A={0,1,0,0.474,0.532,0,1,1,0},L={1,1},R=10,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={100,100},LE=0,LI=0,B=1,O="VelocityPerpendicular",Z=0.8,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://83123136480910",C={0,"311075",1,"311075"},S={0,4.7,0,1,10,0},A={0,1,0,0.445,0,0,1,1,0},L={1,1},R=10,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={500,500},LE=0.3,LI=0,B=10,O="VelocityPerpendicular",Z=-0.2,Acc={0,0,0},D=0,Lk=true,Dir="Back",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://89359148368101",C={0,"b95107",1,"b95107"},S={0,7.56,0,1,10,0},A={0,1,0,0.501,0.947,0,1,1,0},L={1,1},R=25,V={0.1,0.1},Sp={3,3},Rot={0,360},RS={100,200},LE=0,LI=0,B=5,O="FacingCamera",Z=-1,Acc={0,0,0},D=0,Lk=true,Dir="Right",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://83758771665847",C={0,"b95107",1,"b95107"},S={0,0,0,0.4,0.5,0.5,1,0,0},A={0,1,0,0.321,0,0,0.606,0,0,1,1,0},L={0.5,1},R=100,V={5,10},Sp={360,360},Rot={0,360},RS={-400,400},LE=1,LI=0,B=10,O="FacingCamera",Z=1,Acc={0,0,0},D=0,Lk=false,Dir="Right",Sh="Sphere",SS="Surface",SIO="Outward",Q={0,0,0,1,0,0}},
	},
	Aura = {
		{T="rbxassetid://88579138764288",C={0,"f700ff",1,"f700ff"},S={0,1,0,1,1,0},A={0,0,0,0.475,0,0,1,1,0},L={0.1,0.1},R=100,V={0,0},Sp={50,20},Rot={-180,180},RS={0,0},LE=1,LI=0,B=1,O="FacingCamera",Z=1,Acc={0,0.3,0},D=0,Lk=true,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://88024483246430",C={0,"ff2ff5",1,"ff2ff5"},S={0,1,0,1,1,0},A={0,0,0,0.475,0,0,1,1,0},L={0.1,0.1},R=100,V={0,0},Sp={50,20},Rot={-180,180},RS={0,0},LE=1,LI=0,B=1,O="FacingCamera",Z=0,Acc={0,0.3,0},D=0,Lk=true,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
	},
	Absorb = {
		{T="rbxassetid://83896718430197",C={0,"586eff",1,"586eff"},S={0,14.2,0,1,1.1,0},A={0,0,0,1,1,0},L={0.43,0.43},R=100,V={0.175,0.175},Sp={180,180},Rot={360,360},RS={0,0},LE=1,LI=0,B=3,O="VelocityParallel",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Top",Sh="Box",SS="Volume",SIO="Inward",Q={0,1.31,0,1,-1.09,0}},
		{T="rbxassetid://131699376617603",C={0,"586eff",1,"586eff"},S={0,13.9,0,0.378,11.6,0,0.715,8.11,0,1,0,0},A={0,0.762,0,0.17,0.875,0,0.423,0.956,0,0.693,1,0,1,1,0},L={0.7,0.7},R=5,V={0.0175,0.0175},Sp={2,2},Rot={-360,360},RS={0,0},LE=1,LI=0,B=1,O="FacingCamera",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Front",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://108628881173810",C={0,"586eff",1,"586eff"},S={0,17.5,0,0.487,15.3,0,0.821,12.6,0,1,0,0},A={0,1,0,0.499,0.8,0,1,1,0},L={0.2,0.2},R=5,V={0.0175,0.0175},Sp={44,44},Rot={-360,360},RS={0,0},LE=1,LI=0,B=1,O="FacingCamera",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Front",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://116819499428668",C={0,"586eff",1,"586eff"},S={0,12.4,0,1,2.96,0},A={0,1,0,0.199,0.138,0,0.5,0,0,1,1,0},L={0.53,0.53},R=16,V={0.0175,0.0175},Sp={-360,360},Rot={-360,360},RS={-155,155},LE=1,LI=0,B=3,O="VelocityPerpendicular",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Front",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://116819499428668",C={0,"586eff",1,"586eff"},S={0,13,0,1,4.27,0},A={0,1,0,0.299,0.733,0,0.363,0.903,0,0.499,0.749,0,0.619,0.918,0,0.7,0.754,0,1,1,0},L={0.53,0.53},R=37,V={0.0175,0.0175},Sp={35,35},Rot={-360,360},RS={-155,155},LE=1,LI=0,B=3,O="VelocityPerpendicular",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://103472384082525",C={0,"586eff",1,"586eff"},S={0,17.5,0,1,3.4,0},A={0,1,0,0.499,0.472,0,1,1,0},L={0.3,0.3},R=8,V={0.0175,0.0175},Sp={1,1},Rot={0,0},RS={0,0},LE=1,LI=0,B=3,O="FacingCamera",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Front",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://107356695663416",C={0,"586eff",1,"586eff"},S={0,0,0,1,9.35,0},A={0,0,0,1,0,0},L={0.43,0.43},R=15,V={0.0175,0.0175},Sp={-360,360},Rot={-360,360},RS={0,0},LE=1,LI=0,B=3,O="FacingCamera",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://83758771665847",C={0,"586eff",1,"586eff"},S={0,0,0,0.15,1.17,0,1,0,0},A={0,0,0,1,0,0},L={1,1},R=155,V={21,38.6},Sp={-360,360},Rot={-360,360},RS={-77,77},LE=1,LI=0,B=3,O="VelocityParallel",Z=1,Acc={0,0,0},D=0,Lk=true,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
	},
	Burst = {
		{T="rbxassetid://112744205928111",C={0,"5500ff",1,"ffffff"},S={0,0,0,0.499,0.875,0.875,1,0,0},A={0,0,0,1,0,0},L={0.3,0.6},R=300,V={10,20},Sp={360,360},Rot={90,90},RS={0,0},LE=1,LI=1,B=1,O="VelocityParallel",Z=1,Acc={0,0,0},D=1,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://87514165608128",C={0,"5555ff",1,"5555ff"},S={0,0,0,1,10,0},A={0,1,0,0.197,0.259,0,0.396,0,0,0.603,0,0,0.8,0.265,0,1,1,0},L={0.3,0.3},R=30,V={0.001,0.001},Sp={360,360},Rot={-360,360},RS={0,0},LE=0,LI=1,B=1,O="VelocityPerpendicular",Z=1,Acc={0,0,0},D=1,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://128288655286244",C={0,"5555ff",1,"aaaaff"},S={0,8.54,0,1,12.1,0},A={0,1,0,0.198,0.265,0,0.402,0,0,0.603,0,0,0.803,0.241,0,1,1,0},L={0.3,0.3},R=30,V={0.006,0.006},Sp={5,5},Rot={45,45},RS={0,0},LE=1,LI=1,B=1,O="FacingCamera",Z=2,Acc={0,0,0},D=1,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://112744205928111",C={0,"000000",1,"000000"},S={0,0,0,0.499,0.875,0.875,1,0,0},A={0,0,0,1,0,0},L={0.3,0.6},R=300,V={10,20},Sp={360,360},Rot={90,90},RS={0,0},LE=0,LI=1,B=1,O="VelocityParallel",Z=1,Acc={0,0,0},D=1,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
	},
	Spark = {
		{T="rbxassetid://80029548236770",C={0,"ff00ff",1,"ff00ff"},S={0,0,0,0.1,0,0,0.391,4.81,0.625,0.9,0,0,1,0,0},A={0,1,0,0.2,0,0,0.5,0,0,1,1,0},L={0.25,0.25},R=25,V={25,30},Sp={50,50},Rot={-90,-90},RS={0,0},LE=1,LI=1,B=1,O="VelocityParallel",Z=-1,Acc={0,150,0},D=0,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://98884715108398",C={0,"ff00ff",1,"ff00ff"},S={0,3.8,3.8,0.5,3.8,3.8,1,0,0},A={0,1,0,0.199,1,0,0.502,0.481,0,0.6,0.494,0,0.801,1,0,1,1,0},L={0.35,0.35},R=75,V={35,35},Sp={125,125},Rot={-90,-90},RS={0,0},LE=1,LI=0.25,B=1,O="VelocityParallel",Z=0,Acc={0,350,0},D=12,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://80029548236770",C={0,"ff00ff",1,"ff64ff"},S={0,0,0,0.1,0,0,0.55,2.38,0.594,0.9,0,0,1,0,0},A={0,1,0,0.2,0,0,0.5,0,0,1,1,0},L={0.25,0.25},R=150,V={23.75,23.75},Sp={720,720},Rot={-90,-90},RS={0,0},LE=1,LI=1,B=1,O="VelocityParallel",Z=0.95,Acc={0,475,0},D=10,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://131735958953266",C={0,"4b66ff",1,"4b66ff"},S={0,5,0,1,5,0},A={0,0,0,1,0,0},L={0.075,0.075},R=20,V={0.001,0.001},Sp={720,720},Rot={-360,360},RS={-10,10},LE=1,LI=0,B=1,O="VelocityParallel",Z=1.25,Acc={0,0,0},D=0,Lk=false,Dir="Front",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
	},
	Shock = {
		{T="rbxassetid://103425775786682",C={0,"ffffff",1,"ffffff"},S={0,0,0,0.0258,1.44,0,0.0594,2.5,0,0.11,3.56,0,0.158,4.25,0,0.218,4.56,0,1,5.12,0},A={0,0,0,0.184,0,0,0.319,0.0312,0,0.564,0.175,0.006,0.653,0.244,0.006,0.756,0.394,0.005,1,1,0},L={0.45,0.45},R=2,V={0,0},Sp={0,0},Rot={0,0},RS={0,0},LE=1,LI=0.9,B=0.4,O="FacingCamera",Z=1.5,Acc={0,0,0},D=0,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://107333695574777",C={0,"ffffff",1,"ffffff"},S={0,0,0,0.0307,1.19,0,0.0874,2.44,0,0.156,3,0,0.25,3.62,0,1,4,0},A={0,0,0,0.184,0,0,0.394,0.125,0,1,1,0},L={0.45,0.45},R=2,V={0,0},Sp={0,0},Rot={-360,360},RS={0,0},LE=1,LI=0.9,B=0.4,O="FacingCamera",Z=1.5,Acc={0,0,0},D=0,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://87708900480587",C={0,"ffffff",1,"ffffff"},S={0,0,0,0.0307,1.19,0,0.0874,2.44,0,0.156,3,0,0.25,3.62,0,1,7.76,0},A={0,0,0,0.184,0,0,0.394,0.125,0,1,1,0},L={0.45,0.45},R=2,V={0,0},Sp={0,0},Rot={-360,360},RS={0,0},LE=1,LI=0.9,B=0.4,O="FacingCamera",Z=1.5,Acc={0,0,0},D=0,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://103425775786682",C={0,"ffffff",1,"ffffff"},S={0,0,0,0.0399,2.44,0,0.092,4.19,0,0.146,5.31,0,0.219,5.75,0,1,6.56,0},A={0,0,0,0.184,0,0,0.394,0.125,0,1,1,0},L={0.45,0.45},R=2,V={0,0},Sp={0,0},Rot={0,0},RS={0,0},LE=1,LI=0.9,B=0.4,O="FacingCamera",Z=1.5,Acc={0,0,0},D=0,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
		{T="rbxassetid://86014557380142",C={0,"ffffff",1,"ffffff"},S={0,0,0,0.0399,2.44,0,0.092,4.19,0,0.146,5.31,0,0.219,5.75,0,1,6.56,0},A={0,0,0,0.184,0,0,0.394,0.125,0,1,1,0},L={0.45,0.45},R=2,V={0,0},Sp={0,0},Rot={0,0},RS={0,0},LE=1,LI=0.9,B=0.4,O="FacingCamera",Z=1.5,Acc={0,0,0},D=0,Lk=false,Dir="Top",Sh="Box",SS="Volume",SIO="Outward",Q={0,0,0,1,0,0}},
	},
} :: { [string]: { Spec } }

-- Taille d'origine du support de chaque effet dans le pack (sert d'échelle 1).
PackFx.Basis = { Portal = 1, Aura = 2.75, Absorb = 14, Burst = 10, Spark = 5, Shock = 5 }

local function numbers(list: { number }, k: number): NumberSequence
	local points = {}
	for i = 1, #list, 3 do
		table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1] * k, list[i + 2] * k))
	end
	return NumberSequence.new(points)
end

local function alphas(list: { number }): NumberSequence
	local points = {}
	for i = 1, #list, 3 do
		table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1], list[i + 2]))
	end
	return NumberSequence.new(points)
end

local function colors(list: { any }, tint: Color3?): ColorSequence
	local points = {}
	for i = 1, #list, 2 do
		local c = Color3.fromHex(list[i + 1])
		if tint then -- garde la clarté d'origine, prend la teinte demandée (le noir reste noir)
			local _, _, v = c:ToHSV()
			local h, s = tint:ToHSV()
			c = Color3.fromHSV(h, s, v)
		end
		table.insert(points, ColorSequenceKeypoint.new(list[i], c))
	end
	return ColorSequence.new(points)
end

-- Émetteurs de l'effet `name` sous `parent` (pièce ou Attachment). `scale` : taille du support ; `rate` multiplie le
-- débit (téléphone, effets nombreux) ; `tint` recolore. Renvoie les émetteurs créés.
function PackFx.build(parent: Instance, name: string, scale: number, rate: number?, tint: Color3?): { ParticleEmitter }
	local k = scale / PackFx.Basis[name]
	local made = {}
	for i, s in PackFx.Presets[name] do
		local e = Instance.new("ParticleEmitter")
		e.Name = `{name}{i}`
		e.Texture = s.T
		e.Color = colors(s.C, tint)
		e.Size = numbers(s.S, k)
		e.Transparency = alphas(s.A)
		e.Squash = alphas(s.Q)
		e.Lifetime = NumberRange.new(s.L[1], s.L[2])
		e.Rate = s.R * (rate or 1)
		e.Speed = NumberRange.new(s.V[1] * k, s.V[2] * k)
		e.SpreadAngle = Vector2.new(s.Sp[1], s.Sp[2])
		e.Rotation = NumberRange.new(s.Rot[1], s.Rot[2])
		e.RotSpeed = NumberRange.new(s.RS[1], s.RS[2])
		e.LightEmission, e.LightInfluence, e.Brightness = s.LE, s.LI, s.B
		e.Orientation = (Enum.ParticleOrientation :: any)[s.O]
		e.ZOffset = s.Z * k
		e.Acceleration = Vector3.new(s.Acc[1], s.Acc[2], s.Acc[3]) * k
		e.Drag = s.D
		e.LockedToPart = s.Lk
		e.EmissionDirection = (Enum.NormalId :: any)[s.Dir]
		e.Shape = (Enum.ParticleEmitterShape :: any)[s.Sh]
		e.ShapeStyle = (Enum.ParticleEmitterShapeStyle :: any)[s.SS]
		e.ShapeInOut = (Enum.ParticleEmitterShapeInOut :: any)[s.SIO]
		e.Parent = parent
		table.insert(made, e)
	end
	return made
end

-- Tir unique d'émetteurs construits éteints (Enabled = false) : environ une durée de vie de particules, × `amount`.
function PackFx.fire(emitters: { ParticleEmitter }, amount: number?)
	for _, e in emitters do
		e:Emit(math.max(1, math.round(e.Rate * e.Lifetime.Max * (amount or 1))))
	end
end

return PackFx
