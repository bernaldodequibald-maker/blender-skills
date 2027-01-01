--!strict
-- Ghost (afterimage), Light y Sound (con jitter de pitch).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("CombatVFX")
local Assets = require(Shared:WaitForChild("Assets"))
local Types = require(Shared:WaitForChild("Types"))
local Context = require(script.Parent.Context)
local Pool = require(script.Parent.Parent.Pool)
local World = require(script.Parent.Parent.World)

local MiscLayers = {}

-- Congela la pose actual del atacante. color, trans, drift (studs hacia atrás), dur
function MiscLayers.Ghost(ctx: Context.Context, layer: Types.Layer)
	type Limb = { part: BasePart, key: any, frame: CFrame }
	local limbs: { Limb } = {}
	for _, source in ctx.character:GetChildren() do
		if not source:IsA("BasePart") or source.Transparency >= 1 or source.Name == "HumanoidRootPart" then
			continue
		end
		-- R15 clona su malla (una vez por MeshId); R6 usa bloques.
		local isMesh = source:IsA("MeshPart")
		local key = if isMesh then "Ghost:" .. (source :: MeshPart).MeshId else "Ghost:Block"
		local part = Pool.take(key, 48, function(): BasePart
			local copy: BasePart
			if isMesh then
				copy = source:Clone();
				(copy :: MeshPart).TextureID = ""
				copy:ClearAllChildren()
			else
				copy = Instance.new("Part")
			end
			World.setup(copy)
			return copy
		end)
		if part then
			part.Size = if source.Name == "Head" and not isMesh then Vector3.new(1.2, 1.2, 1.2) else source.Size
			part.Material = layer.material or Enum.Material.Neon
			table.insert(limbs, { part = part, key = key, frame = source.CFrame })
		end
	end
	local back = -ctx.root.CFrame.LookVector * (layer.drift or 0)
	ctx.tl:clip(layer.dur or 0.35, function(alpha)
		local color = Context.color(layer.color, alpha)
		local trans = Context.number(layer.trans or { 0.35, 1 }, alpha, 0)
		for _, limb in limbs do
			limb.part.CFrame = limb.frame + back * alpha
			limb.part.Color = color
			limb.part.Transparency = trans
		end
		return nil
	end, function()
		for _, limb in limbs do
			limb.part.CFrame = Pool.PARK
			Pool.give(limb.key, limb.part)
		end
	end)
end

type LightRig = { attachment: Attachment, light: PointLight }

-- color, brightness, range (curvas), dur, follow
function MiscLayers.Light(ctx: Context.Context, layer: Types.Layer)
	local frame = Context.frame(ctx, layer, "impact")
	if not frame then
		return
	end
	local rig: LightRig? = Pool.take("Light", 10, function()
		local attachment = Instance.new("Attachment")
		attachment.Name = "VFX_Light"
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Parent = attachment
		attachment.Parent = Workspace.Terrain
		return { attachment = attachment, light = light }
	end)
	if not rig then
		return
	end
	rig.attachment.WorldPosition = frame.Position
	ctx.tl:clip(layer.dur or 0.3, function(alpha)
		if layer.follow then
			rig.attachment.WorldPosition = (Context.frame(ctx, layer, "impact") or frame).Position
		end
		rig.light.Color = Context.color(layer.color, alpha)
		rig.light.Brightness = Context.number(layer.brightness or { 6, 0 }, alpha, 0)
		rig.light.Range = Context.number(layer.range or { 8, 20 }, alpha, 12)
		rig.light.Enabled = true
		return nil
	end, function()
		rig.light.Enabled = false
		Pool.give("Light", rig)
	end)
end

type SoundRig = { attachment: Attachment, sound: Sound }

-- sound, volume, pitch, jitter (0.08 = ±8 %), pitchPerStep (sube con el combo)
function MiscLayers.Sound(ctx: Context.Context, layer: Types.Layer)
	local id = Assets.sound(layer.sound)
	local frame = Context.frame(ctx, layer, "root")
	if not id or not frame then
		return
	end
	local rig: SoundRig? = Pool.take(id, 8, function()
		local attachment = Instance.new("Attachment")
		attachment.Name = "VFX_Sound"
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 12
		sound.RollOffMaxDistance = 140
		sound.Parent = attachment
		attachment.Parent = Workspace.Terrain
		return { attachment = attachment, sound = sound }
	end)
	if not rig then
		return
	end
	local jitter: number = layer.jitter or 0.07
	rig.attachment.WorldPosition = frame.Position
	rig.sound.PlaybackSpeed = ((layer.pitch or 1) + (layer.pitchPerStep or 0) * (ctx.stepIndex - 1))
		* (1 + (math.random() * 2 - 1) * jitter)
	rig.sound.Volume = (layer.volume or 0.6) * (0.92 + math.random() * 0.16)
	rig.sound.TimePosition = 0
	rig.sound:Play()
	ctx.tl:clip(layer.dur or 2.5, function()
		return nil
	end, function()
		rig.sound:Stop()
		Pool.give(id, rig)
	end)
end

return MiscLayers
