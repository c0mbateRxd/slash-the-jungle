-- Number formatting with GDD 02 suffix ladder.
local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "De" }

function Format.short(n)
	if n < 0 then
		return "-" .. Format.short(-n)
	end
	if n < 1000 then
		return string.format("%.0f", n)
	end
	local e = math.min(math.floor(math.log10(n) / 3), #SUFFIXES - 1)
	local scaled = n / (10 ^ (3 * e))
	return string.format("%.3g", scaled) .. SUFFIXES[e + 1]
end

function Format.full(n)
	local neg = n < 0
	local s = string.format("%.0f", math.abs(n))
	local rev = string.reverse(s):gsub("(%d%d%d)", "%1,"):gsub(",$", "")
	local out = string.reverse(rev)
	return if neg then "-" .. out else out
end

function Format.selfTest()
	assert(Format.short(1.5e12) == "1.5T", "expected 1.5T, got " .. Format.short(1.5e12))
	assert(Format.short(999) == "999", "expected 999, got " .. Format.short(999))
	assert(Format.short(1e15) == "1Qa", "expected 1Qa, got " .. Format.short(1e15))
	assert(Format.full(1234567) == "1,234,567", "expected 1,234,567, got " .. Format.full(1234567))
end

return Format
