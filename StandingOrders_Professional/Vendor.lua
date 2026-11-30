-- Vendor materials: what merchants sell (Core/Vendor's list, plus what's learned here when a merchant
-- window opens) and whether your requests ask for it, per scope: your own other characters, direct
-- requests, guild members and friends (open requests). A direct request that leaves vendor items out asks
-- for their gold value instead, when the price is known (Share.lua).

local _, ns = ...
local Vendor = ns.Vendor
local DEFAULT = { self = true, direct = false, open = false }

local function Ask()
  local db = ns.db
  db.vendorAsk = db.vendorAsk or {}
  return db.vendorAsk
end

function ns.VendorAsk(scope)
  local v = Ask()[scope]
  if v == nil then return DEFAULT[scope] end
  return v
end
function ns.IsVendorItem(id) return Vendor.Is(id, ns.db and ns.db.vendor) end
-- True when this scope's requests leave vendor item `id` out. scope: "self", "direct" or "open".
function ns.VendorExcluded(id, scope) return ns.IsVendorItem(id) and not ns.VendorAsk(scope) end
function ns.VendorPrice(id) return ns.db and ns.db.vendor and ns.db.vendor[id] end

-- At a merchant: remember the crafting materials sold in unlimited supply, with their price per item.
local GetInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local function LearnMerchant()
  if not (ns.db and GetMerchantNumItems and GetMerchantItemInfo and GetMerchantItemLink) then return end
  ns.db.vendor = ns.db.vendor or {}
  local learned = 0
  for i = 1, (GetMerchantNumItems() or 0) do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    local _, _, price, quantity, available = GetMerchantItemInfo(i)
    local classID = id and GetInstant and select(6, GetInstant(id))
    if id and price and price > 0 and available == -1 and classID == 7 then -- 7: trade goods
      local each = math.floor(price / math.max(1, quantity or 1))
      if ns.db.vendor[id] ~= each then learned = learned + 1 end
      ns.db.vendor[id] = each
    end
  end
  if learned > 0 then ns.Debug("learned %d vendor material price(s) at this merchant", learned); ns.Invalidate() end
end

ns.AddSettings(function(B)
  B.Header("Vendor materials")
  B.Note("Materials merchants sell (threads, dyes, vials, flux...). Ask for them, or leave them for you to buy.", { advanced = true })
  B.Check("Ask your other characters for them", "Your alts mail vendor materials too.",
    function() return ns.VendorAsk("self") end, function(on) Ask().self = on; ns.Invalidate() end, { advanced = true, default = true })
  B.Check("Ask for them in direct requests", "Unticked: a direct request asks for their gold value instead (once you've seen the price at a merchant).",
    function() return ns.VendorAsk("direct") end, function(on) Ask().direct = on; ns.Invalidate() end, { advanced = true, default = false })
  B.Check("Ask guild members and friends for them", "Your shared list includes vendor materials.",
    function() return ns.VendorAsk("open") end, function(on) Ask().open = on; ns.Invalidate() end, { advanced = true, default = false })
end)

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "MERCHANT_SHOW")
f:SetScript("OnEvent", LearnMerchant)
