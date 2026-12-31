--!strict
-- A tiny block-rig system. A rig is a tree of bones plus blocks glued to bones.
-- Animations only produce numbers per bone; Rig.solve turns them into CFrames.
-- The dinos, the basketballs and the first-person hands all use it.
local Rig = {}

-- copy = the animated bone this one follows, share = how much of it, still = ignore its movement,
-- rest = extra tilt that is always there (jaws are sculpted open so they can close)
export type Bone = { name: string, parent: number, offset: Vector3, copy: string?, share: number?, still: boolean?, rest: number? }
export type Block = {
	name: string, bone: number, size: Vector3, offset: CFrame, color: Color3,
	material: Enum.Material, shape: Enum.PartType, tag: string?, transparency: number, index: number,
}
-- hip, knee, ankle and ball of the foot in the standing pose
export type Leg = { name: string, bones: { string }, joints: { Vector3 }, side: number, front: boolean }
-- top = how high the ball bounces, spinY = where it sits when spun on a claw
export type Dribble = { top: number, radius: number, kind: string, x: number, spinY: number }
export type Rig = {
	bones: { Bone }, index: { [string]: number }, pivots: { [string]: Vector3 },
	blocks: { Block }, height: number, headPos: Vector3, headRadius: number,
	dribble: Dribble?,
	-- sculpted dinos only
	legs: { Leg }, meshRight: { number }, meshLeft: { number }, snout: Vector3, size: number, low: Vector3, high: Vector3,
	tint: Color3, dark: Color3,
}
-- rx, ry, rz (radians), px, py, pz (studs)
export type Channel = { number }
export type Pose = { [string]: Channel }

function Rig.new(): Rig
	return {
		bones = {}, index = {}, pivots = {}, blocks = {},
		height = 1, headPos = Vector3.zero, headRadius = 1, dribble = nil,
		legs = {}, meshRight = {}, meshLeft = {}, snout = Vector3.zero, size = 1, low = Vector3.zero, high = Vector3.zero,
		tint = Color3.new(1, 1, 1), dark = Color3.new(1, 1, 1),
	}
end

-- Pivots and block positions are written in model space: feet at y = 0, facing -Z.
function Rig.bone(rig: Rig, name: string, parent: string?, pivot: Vector3)
	local parentIndex = 0
	local offset = pivot
	if parent then
		parentIndex = rig.index[parent]
		offset = pivot - rig.pivots[parent]
	end
	table.insert(rig.bones, { name = name, parent = parentIndex, offset = offset })
	rig.index[name] = #rig.bones
	rig.pivots[name] = pivot
end

function Rig.block(rig: Rig, bone: string, size: Vector3, pos: Vector3, color: Color3, extra: any?): Block
	local e = extra or {}
	local block: Block = {
		name = e.name or bone,
		bone = rig.index[bone],
		size = size,
		offset = CFrame.new(pos - rig.pivots[bone]) * (e.rot or CFrame.identity),
		color = color,
		material = e.material or Enum.Material.SmoothPlastic,
		shape = e.shape or Enum.PartType.Block,
		tag = e.tag,
		transparency = e.transparency or 0,
		index = #rig.blocks + 1,
	}
	table.insert(rig.blocks, block)
	return block
end

function Rig.scaled(rig: Rig, s: number): Rig
	local out = Rig.new()
	for i, b in rig.bones do
		out.bones[i] = { name = b.name, parent = b.parent, offset = b.offset * s, copy = b.copy }
		out.index[b.name] = i
		out.pivots[b.name] = rig.pivots[b.name] * s
	end
	for i, b in rig.blocks do
		local c = table.clone(b)
		c.size = b.size * s
		c.offset = CFrame.new(b.offset.Position * (s - 1)) * b.offset
		out.blocks[i] = c
	end
	local d = rig.dribble
	if d then
		out.dribble = { top = d.top * s, radius = d.radius * s, kind = d.kind, x = d.x * s, spinY = d.spinY * s }
	end
	out.height = rig.height * s
	out.headPos = rig.headPos * s
	out.headRadius = rig.headRadius * s
	return out
end

-- Writes one world CFrame per block into `out`. `moves` gets each bone's own change, for skinned meshes.
function Rig.solve(rig: Rig, root: CFrame, pose: Pose, out: { CFrame }, boneOut: { CFrame }?, moves: { CFrame }?)
	local world: { CFrame } = boneOut or {}
	for i, bone in rig.bones do
		local ch = pose[bone.copy or bone.name]
		local rest = bone.rest or 0
		local cf: CFrame
		if ch then
			local k = bone.share or 1
			cf = CFrame.fromEulerAnglesYXZ(ch[1] * k + rest, ch[2] * k, ch[3] * k)
			if not bone.still then
				cf = CFrame.new(ch[4], ch[5], ch[6]) * cf
			end
		else
			cf = CFrame.fromEulerAnglesYXZ(rest, 0, 0)
		end
		if moves then
			moves[i] = cf
		end
		cf = CFrame.new(bone.offset) * cf
		world[i] = if bone.parent > 0 then world[bone.parent] * cf else cf
	end
	-- balancing act: the ball leaves the ground and sits on the tip of the snout
	local ball = pose.Ball
	if ball and (ball[7] or 0) > 0.001 then
		local at = rig.index.Ball
		local nose = (world[rig.index.Head] * CFrame.new(rig.snout - rig.pivots.Head)).Position + Vector3.new(0, (rig.dribble :: Dribble).radius * 0.95, 0)
		local now = world[at]
		world[at] = now.Rotation + now.Position:Lerp(nose, ball[7])
	end
	for i, block in rig.blocks do
		out[i] = root * world[block.bone] * block.offset
	end
end

function Rig.makePart(block: Block): Part
	local p = Instance.new("Part")
	p.Name = block.name
	p.Shape = block.shape
	p.Size = block.size
	p.Color = block.color
	p.Material = block.material
	p.Transparency = block.transparency
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

return Rig
