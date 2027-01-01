--!strict
-- Todo lo que un layer necesita saber del golpe, y utilidades de curvas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Types"))
local Weapons = require(ReplicatedStorage:WaitForChild("CombatVFX"):WaitForChild("Weapons"))
local Timeline = require(script.Parent.Parent.Timeline)
local World = require(script.Parent.Parent.World)

export type Context = {
	tl: Timeline.Timeline,
	character: Model,
	root: BasePart,
	step: Types.Step,
	stepIndex: number,
	tier: number,
	involved: boolean,
	state: { suspended: { () -> () } }, -- memoria del combo, por atacante
	impact: CFrame?, -- punto de contacto, mirando en la dirección del golpe
	ground: World.Ground?,
	resolve: ((string) -> CFrame?)?, -- marcos extra de las ultis
}

local Context = {}

local DEG = math.pi / 180

-- La cámara mira desde atrás y arriba: un arco horizontal se vería de canto. Levantar
-- su frente estos grados lo abre hacia el jugador. Se anula con step.pitch.
local ARC_PITCH = 17

function Context.swingFrame(ctx: Context): CFrame
	local step = ctx.step
	local pitch = step.pitch or (if Weapons.Profiles[step.profile].kind == "line" then 0 else ARC_PITCH)
	return ctx.root.CFrame
		* CFrame.new(0, step.height or 0.2, 0)
		* CFrame.fromOrientation(pitch * DEG, (step.yaw or 0) * DEG, 0)
		* CFrame.Angles(0, 0, step.roll * DEG)
end

-- Devuelve nil si el marco no existe en este golpe (p. ej. "impact" en un fallo).
function Context.frame(ctx: Context, layer: Types.Layer, default: string): CFrame?
	local name = layer.frame or default
	local base: CFrame?
	if name == "swing" then
		base = Context.swingFrame(ctx)
	elseif name == "impact" then
		base = ctx.impact
	elseif name == "ground" then
		local g = ctx.ground
		base = if g then World.align(g.position + g.normal * 0.06, g.normal, ctx.root.CFrame.LookVector) else nil
	else
		base = (ctx.resolve and ctx.resolve(name)) or ctx.root.CFrame
	end
	if not base then
		return nil
	end
	local offset: Vector3? = layer.offset
	local rot: Vector3? = layer.rot
	if offset then
		base *= CFrame.new(offset)
	end
	if rot then
		base *= CFrame.Angles(rot.X * DEG, rot.Y * DEG, rot.Z * DEG)
	end
	return base
end

-- Elige por golpe si el valor es una lista (p. ej. un polígono con un lado más cada vez).
function Context.byStep(ctx: Context, value: any): any
	if type(value) == "table" then
		return value[math.min(ctx.stepIndex, #value)]
	end
	return value
end

function Context.ease(layer: Types.Layer, alpha: number): number
	return TweenService:GetValue(alpha, layer.ease or Enum.EasingStyle.Quart, layer.easeDir or Enum.EasingDirection.Out)
end

-- Curvas: un número/color fijo o una lista repartida por igual en la vida del layer.
function Context.number(curve: any, alpha: number, default: number): number
	if curve == nil then
		return default
	elseif type(curve) == "number" then
		return curve
	end
	local x = alpha * (#curve - 1)
	local i = math.min(math.floor(x), #curve - 2)
	return curve[i + 1] + (curve[i + 2] - curve[i + 1]) * (x - i)
end

function Context.color(curve: any, alpha: number): Color3
	if curve == nil then
		return Color3.new(1, 1, 1)
	elseif typeof(curve) == "Color3" then
		return curve
	end
	local x = alpha * (#curve - 1)
	local i = math.min(math.floor(x), #curve - 2)
	return (curve[i + 1] :: Color3):Lerp(curve[i + 2], x - i)
end

return Context
