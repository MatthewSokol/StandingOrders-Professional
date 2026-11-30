-- Core/Vendor: which crafting materials merchants sell, with no WoW API calls (tested offline in
-- Tests/Core/vendor_spec.lua). A starting list of common vendor reagents, plus what's learned at merchants
-- (Vendor.lua records items sold in unlimited supply, with their price per item).

local _, ns = ...
ns = ns or _G.ns -- Mechanic's sandbox loads this file with require(), which passes no addon table
local Vendor = {}
ns.Vendor = Vendor

-- Threads, dyes and bleach, vials, flux, salt, wood and rods, spices and water, coal, gun stocks.
Vendor.KNOWN = {
  [2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true,
  [2324] = true, [2325] = true, [2604] = true, [2605] = true, [4340] = true, [4341] = true, [4342] = true,
  [6260] = true, [6261] = true, [10290] = true,
  [3371] = true, [3372] = true, [8925] = true, [18256] = true,
  [2880] = true, [3466] = true, [4289] = true, [4470] = true, [6217] = true,
  [159] = true, [2678] = true, [2692] = true, [3713] = true, [3857] = true, [4399] = true, [4400] = true,
}

-- learned: { [itemID] = copper per item }, from merchants.
function Vendor.Is(id, learned)
  return Vendor.KNOWN[id] == true or (learned ~= nil and learned[id] ~= nil)
end

-- What `items` ({ [itemID] = count }) cost at a merchant, in copper, for the vendor items with a known price,
-- and whether any vendor item's price is still unknown.
function Vendor.Cost(items, learned)
  local copper, unknown = 0, false
  for id, n in pairs(items or {}) do
    if Vendor.Is(id, learned) then
      local price = learned and learned[id]
      if price then copper = copper + price * n else unknown = true end
    end
  end
  return copper, unknown
end

-- "1g 20s 5c".
function Vendor.Money(copper)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

return Vendor
