--!strict
-- The server only says "walk from A to B starting at T". Everyone then works out the exact
-- position with the same maths, so animals glide smoothly without spamming the network.
local Motion = {}

function Motion.set(inst: Instance, from: Vector3, to: Vector3, start: number, duration: number)
	inst:SetAttribute("From", from)
	inst:SetAttribute("To", to)
	inst:SetAttribute("T0", start)
	inst:SetAttribute("Dur", duration)
end

function Motion.position(inst: Instance, now: number): Vector3
	local from = inst:GetAttribute("From") :: Vector3
	local to = inst:GetAttribute("To") :: Vector3
	local dur = inst:GetAttribute("Dur") :: number
	if dur <= 0 then
		return to
	end
	return from:Lerp(to, math.clamp((now - (inst:GetAttribute("T0") :: number)) / dur, 0, 1))
end

return Motion
