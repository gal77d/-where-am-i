--!strict
-- Blocky sniper rifles, built on the same rig system as the animals.
local Rig = require(script.Parent.Rig)
local Config = require(script.Parent.Config)

local GunModel = {}
local v3 = Vector3.new
local NEON = Enum.Material.Neon

GunModel.Muzzle = v3(0, 0.22, -3.7)

-- Grip is at the origin, barrel points down -Z.
function GunModel.build(rifle: Config.Rifle, skin: Color3?): Rig.Rig
	local rig = Rig.new()
	local body, accent = rifle.body, rifle.accent
	local glow = if rifle.neon then { material = NEON } else nil
	local dark = Color3.fromRGB(45, 46, 54)

	Rig.bone(rig, "Gun", nil, v3(0, 0, 0))
	Rig.block(rig, "Gun", v3(0.34, 0.42, 1.7), v3(0, 0.18, -0.6), body)
	Rig.block(rig, "Gun", v3(0.28, 0.55, 0.3), v3(0, -0.2, 0.08), body, { rot = CFrame.Angles(0.3, 0, 0) })
	Rig.block(rig, "Gun", v3(0.3, 0.36, 0.8), v3(0, 0.08, 0.55), body)
	Rig.block(rig, "Gun", v3(0.34, 0.62, 0.35), v3(0, -0.02, 1.05), accent)
	Rig.block(rig, "Gun", v3(0.36, 0.1, 1.2), v3(0, 0.02, -0.7), accent, glow)
	Rig.block(rig, "Gun", v3(0.18, 0.18, 1.9), v3(0, 0.22, -2.3), dark)
	Rig.block(rig, "Gun", v3(0.32, 0.32, 0.45), v3(0, 0.22, -3.4), accent, glow)
	Rig.block(rig, "Gun", v3(0.08, 0.2, 0.3), v3(0, -0.12, -0.22), dark)
	-- big chunky scope
	Rig.block(rig, "Gun", v3(0.12, 0.2, 0.14), v3(0, 0.46, -0.2), dark)
	Rig.block(rig, "Gun", v3(0.12, 0.2, 0.14), v3(0, 0.46, -0.9), dark)
	Rig.block(rig, "Gun", v3(0.26, 0.26, 1.1), v3(0, 0.64, -0.55), dark)
	Rig.block(rig, "Gun", v3(0.4, 0.4, 0.3), v3(0, 0.64, -1.15), accent)
	Rig.block(rig, "Gun", v3(0.34, 0.34, 0.2), v3(0, 0.64, 0.02), accent)
	Rig.block(rig, "Gun", v3(0.3, 0.3, 0.04), v3(0, 0.64, -1.31), Color3.fromRGB(120, 220, 255), { material = NEON })

	Rig.bone(rig, "Bolt", "Gun", v3(0.12, 0.3, 0.1))
	Rig.block(rig, "Bolt", v3(0.14, 0.14, 0.5), v3(0.1, 0.32, -0.05), Color3.fromRGB(200, 205, 215))
	Rig.block(rig, "Bolt", v3(0.36, 0.1, 0.1), v3(0.32, 0.32, 0.12), Color3.fromRGB(200, 205, 215))
	Rig.block(rig, "Bolt", v3(0.18, 0.18, 0.18), v3(0.52, 0.32, 0.12), accent, glow)

	Rig.bone(rig, "Mag", "Gun", v3(0, -0.05, -0.75))
	Rig.block(rig, "Mag", v3(0.26, 0.55, 0.42), v3(0, -0.28, -0.75), dark)
	Rig.block(rig, "Mag", v3(0.28, 0.12, 0.44), v3(0, -0.5, -0.75), accent, glow)

	if skin then
		local sleeve = Color3.fromRGB(70, 150, 90)
		-- classic square Roblox arms
		Rig.bone(rig, "HandR", nil, v3(0.05, -0.3, 0.12))
		Rig.block(rig, "HandR", v3(0.5, 0.5, 0.7), v3(0.12, -0.42, 0.2), skin, { rot = CFrame.Angles(0.25, 0.2, 0) })
		Rig.block(rig, "HandR", v3(0.56, 0.56, 1.7), v3(0.4, -0.76, 1.3), sleeve, { rot = CFrame.Angles(0.3, 0.22, 0) })
		Rig.bone(rig, "HandL", nil, v3(-0.05, -0.15, -1.35))
		Rig.block(rig, "HandL", v3(0.5, 0.5, 0.7), v3(-0.15, -0.3, -1.25), skin, { rot = CFrame.Angles(0.25, -0.35, 0) })
		Rig.block(rig, "HandL", v3(0.56, 0.56, 1.9), v3(-0.6, -0.68, -0.1), sleeve, { rot = CFrame.Angles(0.28, -0.38, 0) })
	end
	rig.height = 1.4
	return rig
end

return GunModel
