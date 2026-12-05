local Light = {
    innerTiles = 2,
    outerTiles = 3,
    flicker = 1.5,
    fadeOutDuration = 1.5,
}

local shader
local flickerOffset = 0
local flickerTimer = 0
local scale = 1
local extinguishing = false

local SHADER_CODE = [[
extern vec2 center;
extern float inner;
extern float outer;

vec4 effect(vec4 color, Image tex, vec2 texture_coords, vec2 screen_coords)
{
    float d = distance(screen_coords, center);
    float darkness = smoothstep(inner, outer, d);
    return vec4(0.0, 0.0, 0.0, darkness);
}
]]

function Light.load()
    shader = love.graphics.newShader(SHADER_CODE)
end

function Light.extinguish()
    extinguishing = true
end

---@return boolean true quand la lumière est complètement éteinte
function Light.isOut()
    return scale <= 0
end

---@param dt number
function Light.update(dt)
    if extinguishing and scale > 0 then
        scale = math.max(0, scale - dt / Light.fadeOutDuration)
    end
    flickerTimer = flickerTimer - dt
    if flickerTimer <= 0 then
        flickerTimer = 0.08 + math.random() * 0.08
        flickerOffset = (math.random() * 2 - 1) * Light.flicker
    end
end

---@param centerX number centre de la lumière à l'écran (pixels de la résolution interne)
---@param centerY number
---@param tileSize number
---@param width number taille de la zone à assombrir
---@param height number
function Light.draw(centerX, centerY, tileSize, width, height)
    if scale <= 0 then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", 0, 0, width, height)
        love.graphics.setColor(1, 1, 1, 1)
        return
    end
    shader:send("center", { centerX, centerY })
    shader:send("inner", (Light.innerTiles * tileSize + flickerOffset) * scale)
    shader:send("outer", (Light.outerTiles * tileSize + flickerOffset) * scale)
    love.graphics.setShader(shader)
    love.graphics.rectangle("fill", 0, 0, width, height)
    love.graphics.setShader()
end

return Light
