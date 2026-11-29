--!strict
-- Token-bucket rate limiter, one bucket per player. Use on every RemoteEvent handler.

export type RateLimit = {
	Allow: (self: RateLimit, player: Player) -> boolean,
	Forget: (self: RateLimit, player: Player) -> (),
}

type Bucket = { tokens: number, last: number }

local RateLimit = {}

-- rate: tokens per second; burst: bucket size.
function RateLimit.new(rate: number, burst: number): RateLimit
	local buckets: { [Player]: Bucket } = {}
	local limiter = {}

	function limiter.Allow(_self: RateLimit, player: Player): boolean
		local now = os.clock()
		local b = buckets[player]
		if not b then
			b = { tokens = burst, last = now }
			buckets[player] = b
		end
		b.tokens = math.min(burst, b.tokens + (now - b.last) * rate)
		b.last = now
		if b.tokens >= 1 then
			b.tokens -= 1
			return true
		end
		return false
	end

	function limiter.Forget(_self: RateLimit, player: Player)
		buckets[player] = nil
	end

	return limiter :: any
end

return RateLimit
