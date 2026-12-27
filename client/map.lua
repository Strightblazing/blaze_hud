-- The minimap: a clean square, put exactly under the frame the HUD draws.
-- Numbers are parts of the screen (0.0 to 1.0). At normal size the frame is 13.9% wide and 20% high on a 16:9 screen.
-- The game paints the map over a bigger area (26.5% x 29.5%) and stretches web/mask.png over it: the white square in that
-- picture sits exactly where the frame is, the rest is see-through.
local W, HIGH, LEFT, BOTTOM = 0.139, 0.20, 0.010, 0.0575
local rect, masked, waiting

local function mask()
    if masked then return end
    masked = true
    local txd = CreateRuntimeTxd('blaze_hud')
    CreateRuntimeTextureFromImage(txd, 'mask', 'web/mask.png')
    AddReplaceTexture('platform:/textures/graphics', 'radarmasksm', 'blaze_hud', 'mask')
    AddReplaceTexture('platform:/textures/graphics', 'radarmask1g', 'blaze_hud', 'mask')
end

function H.placeMap(r)
    if type(r) ~= 'table' or not tonumber(r.left) or not tonumber(r.bottom) or not tonumber(r.high) then return end
    rect, waiting = r, true
end

function H.mapAgain() waiting = true end

local function apply(r)
    waiting = false
    mask()
    local wide = (16 / 9) / GetAspectRatio(false)              -- wider screens squeeze the map's numbers
    local safe = (1.0 - GetSafeZoneSize()) * 0.5
    local k = r.high / HIGH
    local kw = r.wide and r.wide / (W * wide) or k
    local x = (r.left - safe) / wide - LEFT * kw
    local y = -(r.bottom - safe - BOTTOM * k)                      -- up is minus
    SetMinimapClipType(0)
    SetMinimapComponentPosition('minimap', 'L', 'B', x + 0.0025 * kw, y - 0.0575 * k, 0.154 * kw, 0.200 * k) -- you, and the blips on the edge
    SetMinimapComponentPosition('minimap_mask', 'L', 'B', x - 0.035 * kw, y + 0.005 * k, 0.265 * kw, 0.295 * k)
    SetMinimapComponentPosition('minimap_blur', 'L', 'B', x - 0.035 * kw, y + 0.005 * k, 0.265 * kw, 0.295 * k)
    SetBigmapActive(true, false)                               -- the game only looks at the new numbers after this
    Wait(50)
    SetBigmapActive(false, false)
end

if not H.ownMap then return end -- another script has the map: everything below stays off

-- a new screen size or safe zone: line it up again
CreateThread(function()
    local was
    while true do
        Wait(250)
        local w, h = GetActiveScreenResolution()
        local now = ('%s %s %.3f'):format(w, h, GetSafeZoneSize())
        if now ~= was then was, waiting = now, true end
        -- not before you're in, and never while another HUD runs: then the map is not ours
        if waiting and rect and not H.other and LocalPlayer.state.isLoggedIn then apply(rect) end
    end
end)

-- GTA draws its own health and armor bars under the map: take them away while it shows
CreateThread(function()
    local movie = RequestScaleformMovie('minimap')
    while true do
        if H.other or IsRadarHidden() then Wait(500) else
            BeginScaleformMovieMethod(movie, 'SETUP_HEALTH_ARMOUR')
            ScaleformMovieMethodAddParamInt(3)
            EndScaleformMovieMethod()
            if (H.prefs.show or {}).trip ~= 'off' and not (H.never and H.never.trip) then -- GTA's own distance text: ours is already there
                BeginScaleformMovieMethod(movie, 'HIDE_SATNAV')
                EndScaleformMovieMethod()
            end
            Wait(0)
        end
    end
end)
