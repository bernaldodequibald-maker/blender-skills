--!strict
-- Object pooling genérico. Nada se destruye en combate: se aparca lejos y se reutiliza.
-- Con `cap` alcanzado, take devuelve nil y el layer se omite: es el freno de emergencia.

local Pool = {}

type Bucket = { free: { any }, total: number }

local buckets: { [any]: Bucket } = {}

Pool.PARK = CFrame.new(0, 9000, 0) -- arriba: por debajo de FallenPartsDestroyHeight se destruirían

function Pool.take<T>(key: any, cap: number, build: () -> T): T?
	local bucket = buckets[key]
	if not bucket then
		bucket = { free = {}, total = 0 }
		buckets[key] = bucket
	end
	local item = table.remove(bucket.free)
	if item then
		return item
	end
	if bucket.total >= cap then
		return nil
	end
	bucket.total += 1
	return build()
end

function Pool.give(key: any, item: any)
	local bucket = buckets[key]
	if bucket then
		table.insert(bucket.free, item)
	end
end

function Pool.stats(): { total: number, free: number }
	local total, free = 0, 0
	for _, bucket in buckets do
		total += bucket.total
		free += #bucket.free
	end
	return { total = total, free = free }
end

return Pool
