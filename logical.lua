local Inputs = require("inputs")
local export = {}

---@type number
local posX = 1
---@type number
local posY = 1

---@type number[][]
local map = {{}}

---@type integer
local roll = 0
---@type integer
local torch = 20
---@type integer
local TORCH_MAX = 20
---@type integer
local GREASE_AMOUNT = 4

--- verif if the player can move
---@param x integer
---@param y integer
local function canMove(x, y)
    if x <= 0 or y <= 0 then
        return false
    elseif y > #map or x > #map[y] then
        return false
    elseif map[y][x] == 0 then
        return false
    else
        return true
    end
end

--- handle the player movement
---@param input string[]
local function move(input)
    local direction = input[2]

    if roll <= 0 then
        return {null}
    end
    if direction == "left" and canMove(posX - 1, posY) then
        posX = posX - 1
    elseif direction == "right" and canMove(posX + 1, posY) then
        posX = posX + 1
    elseif direction == "up" and canMove(posX, posY - 1) then
        posY = posY - 1
    elseif direction == "down" and canMove(posX, posY + 1) then
        posY = posY + 1
    else
        return {posX, posY, torch}
    end
    if (map[posY][posX] == 1) then
        roll = roll - 1
    end
    return {posX, posY, torch}
end

--- update the game
---@param input string[]
function export.logical(input)
    if input[1] == Inputs.ROLL then
        torch = torch - 1
        if torch <= 0 then
            return -1
        end
        roll = math.random(1, 6)
        return roll

    elseif input[1] == Inputs.USE then
        if input[2] == "graisse" then
            torch = math.min(torch + GREASE_AMOUNT, TORCH_MAX)
            return torch
        end

    elseif input[1] == Inputs.MOVE then
        return move(input)

    end
end

---@return integer
function export.getRoll()
    return roll
end

--- init the game logic
---@param x number
---@param y number
---@param mapInit number[][]
function export.init(x, y, mapInit)
    posX = x
    posY = y
    map = mapInit
end

return export
