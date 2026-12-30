--!strict
-- Traduce datos de skin a efectos. Para inventar un tipo de layer nuevo: añade su
-- función aquí y su nombre a KINDS en shared/Skins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Context = require(script.Context)
local GroundLayers = require(script.GroundLayers)
local MeshLayers = require(script.MeshLayers)
local MiscLayers = require(script.MiscLayers)
local ParticleLayers = require(script.ParticleLayers)
local RibbonLayers = require(script.RibbonLayers)

export type Context = Context.Context

local Handlers: { [string]: (Context.Context, Types.Layer) -> () } = {
	Mesh = MeshLayers.Mesh,
	Shards = MeshLayers.Shards,
	Detonate = MeshLayers.Detonate,
	Emit = ParticleLayers.Emit,
	Beam = RibbonLayers.Beam,
	Trail = RibbonLayers.Trail,
	Crater = GroundLayers.Crater,
	Cracks = GroundLayers.Cracks,
	Spikes = GroundLayers.Spikes,
	Debris = GroundLayers.Debris,
	Decal = GroundLayers.Decal,
	Ghost = MiscLayers.Ghost,
	Light = MiscLayers.Light,
	Sound = MiscLayers.Sound,
}

local Layers = {}

local function wanted(ctx: Context.Context, layer: Types.Layer): boolean
	if (layer.tier or 1) > ctx.tier then
		return false
	end
	local finisher = ctx.step.finisher == true
	return not ((layer.only == "finisher" and not finisher) or (layer.only == "light" and finisher))
end

-- Programa una fase completa a partir de `anchor` (tiempo del Timeline).
function Layers.play(ctx: Context.Context, layers: { Types.Layer }, anchor: number, whiff: boolean?)
	for _, layer in layers do
		if not wanted(ctx, layer) or (whiff and not layer.onWhiff) then
			continue
		end
		local handler = Handlers[layer.kind]
		ctx.tl:at(anchor + (layer.at or 0), function()
			if ctx.root.Parent then
				handler(ctx, layer)
			end
		end)
	end
end

return Layers
