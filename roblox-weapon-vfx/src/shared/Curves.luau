--!strict
-- Atajos para escribir skins: listas repartidas por igual en el tiempo.

local Curves = {}

function Curves.num(...: number): NumberSequence
	local values = { ... }
	local points = {}
	for i, v in values do
		points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), v)
	end
	return NumberSequence.new(points)
end

function Curves.col(...: Color3): ColorSequence
	local values = { ... }
	local points = {}
	for i, v in values do
		points[i] = ColorSequenceKeypoint.new((i - 1) / (#values - 1), v)
	end
	return ColorSequence.new(points)
end

Curves.hex = Color3.fromHex
Curves.range = NumberRange.new

return Curves
