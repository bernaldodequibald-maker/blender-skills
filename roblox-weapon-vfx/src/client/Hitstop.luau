--!strict
-- Congela animaciones, no física: el servidor sigue mandando sobre la posición.
-- Independiente de CameraFX y del Timeline; puedes usarlo solo.

local RunService = game:GetService("RunService")

local Hitstop = {}

type Frozen = { left: number, tracks: { [AnimationTrack]: number } }

local frozen: { [Model]: Frozen } = {}

function Hitstop.apply(model: Model, seconds: number)
	local entry = frozen[model]
	if entry then -- golpes solapados: se alarga, no se acumula
		entry.left = math.max(entry.left, seconds)
		return
	end
	local animator = model:FindFirstChildWhichIsA("Animator", true)
	if not animator or seconds <= 0 then
		return
	end
	local tracks = {}
	for _, track in animator:GetPlayingAnimationTracks() do
		tracks[track] = track.Speed
		track:AdjustSpeed(0)
	end
	frozen[model] = { left = seconds, tracks = tracks }
end

RunService.PreRender:Connect(function(dt: number)
	for model, entry in table.clone(frozen) do
		entry.left -= dt
		if entry.left <= 0 or not model.Parent then
			frozen[model] = nil
			for track, speed in entry.tracks do
				track:AdjustSpeed(speed)
			end
		end
	end
end)

return Hitstop
