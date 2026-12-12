-- Screenshot mode for the demo, development builds only: the TOC loads this file inside a
-- #@do-not-package@ block, release.ps1 and the packager leave it out, and tools/check-zip.js fails a zip
-- that has it. /sop demo shots hides the DEMO marker and the tour panel for listing screenshots
-- (/sop demo next still steps through). Players never see a demo without its marker.

local _, ns = ...

function ns.DemoShots()
  if not ns.demo then return ns.Print("Start the demo first (/sop demo), then /sop demo shots.") end
  ns.demoShots = not ns.demoShots
  if StandingOrdersProfessionalTour then StandingOrdersProfessionalTour:SetShown(not ns.demoShots) end
  if ns.RefreshWindow then ns.RefreshWindow() end
  if ns.RefreshSettings then pcall(ns.RefreshSettings) end
  ns.Print("Screenshot mode %s: the DEMO marker and tour panel are %s. Hide names before sharing a screenshot.",
    ns.demoShots and "on" or "off", ns.demoShots and "hidden" or "back")
end
