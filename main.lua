local Inputs = require("inputs")
local Logical = require("logical")
local Map = require("map")
local Light = require("light")
local Inventory = require("inventory")
local TorchDisplay = require("torch_display")
local Clues = require("clues")
local WorldClues = require("world_clues")

local GAME_WIDTH = 320
local GAME_HEIGHT = 180
local WINDOW_SCALE = 4

local TORCH_MAX = 20

local HUD_HEIGHT = 16

local DIRECTIONS = {
    left = "left",
    right = "right",
    up = "up",
    down = "down",
}

local FACING_ANGLES = {
    left = 0,
    up = math.pi / 2,
    right = math.pi,
    down = -math.pi / 2,
}

local canvas
local playerImage
local diceImages = {}
local rollingImage
local rollingQuads = {}

local ROLL_DURATION = 0.7
local ROLL_FRAME_TIME = 0.08
local rollTimer = 0
local rollFrameTimer = 0
local rollFrame = 1
local mapX, mapY = 0, 0

local player = { x = Map.startX, y = Map.startY, angle = FACING_ANGLES.up }
local torch = TORCH_MAX
local lastRoll = nil
local gameOver = false

local MESSAGE_DURATION = 2.5
local message = nil
local messageTimer = 0

local function getScreenTransform()
    local windowWidth, windowHeight = love.graphics.getDimensions()
    local scale = math.max(1, math.floor(math.min(windowWidth / GAME_WIDTH, windowHeight / GAME_HEIGHT)))
    local offsetX = math.floor((windowWidth - GAME_WIDTH * scale) / 2)
    local offsetY = math.floor((windowHeight - GAME_HEIGHT * scale) / 2)
    return scale, offsetX, offsetY
end

local function setTorch(value)
    torch = value
    Inventory.setLightLevel(torch / TORCH_MAX * 100)
    if torch <= 0 and not gameOver then
        gameOver = true
        Light.extinguish()
    end
end

local function roll()
    local result = Logical.logical({ Inputs.ROLL })
    if result == -1 then
        setTorch(0)
        return
    end
    lastRoll = result
    setTorch(torch - 1)
    rollTimer = ROLL_DURATION
    rollFrameTimer = 0
end

local function showMessage(text)
    message = text
    messageTimer = MESSAGE_DURATION
end

local function pickupClue()
    local clue = WorldClues.at(player.x, player.y)
    if not clue then
        return
    end
    if Inventory.addItem(clue) then
        WorldClues.remove(player.x, player.y)
        showMessage("Indice trouve : " .. clue.name)
    else
        showMessage("Inventaire plein")
    end
end

---@param direction string
local function move(direction)
    player.angle = FACING_ANGLES[direction]
    local result = Logical.logical({ Inputs.MOVE, direction })
    if type(result) == "table" and result[1] then
        player.x, player.y = result[1], result[2]
        setTorch(result[3])
        pickupClue()
    end
end

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.window.setTitle("Grotte")
    love.window.setMode(GAME_WIDTH * WINDOW_SCALE, GAME_HEIGHT * WINDOW_SCALE, { resizable = true })
    canvas = love.graphics.newCanvas(GAME_WIDTH, GAME_HEIGHT)
    math.randomseed(os.time())

    Map.load()
    playerImage = love.graphics.newImage("assets/player.png")
    for i = 1, 6 do
        diceImages[i] = love.graphics.newImage("assets/" .. i .. ".png")
    end
    rollingImage = love.graphics.newImage("assets/rolling_dice.png")
    local rollWidth, rollHeight = rollingImage:getDimensions()
    for i = 0, math.floor(rollWidth / rollHeight) - 1 do
        rollingQuads[#rollingQuads + 1] = love.graphics.newQuad(i * rollHeight, 0, rollHeight, rollHeight, rollWidth, rollHeight)
    end
    Light.load()
    WorldClues.load(Clues, Map.cluePositions)

    Logical.init(player.x, player.y, Map.data)
    Inventory.load()
    setTorch(TORCH_MAX)
end

function love.update(dt)
    if rollTimer > 0 then
        rollTimer = rollTimer - dt
        rollFrameTimer = rollFrameTimer - dt
        if rollFrameTimer <= 0 then
            rollFrameTimer = ROLL_FRAME_TIME
            rollFrame = rollFrame % #rollingQuads + 1
        end
    end
    Inventory.update(dt)
    Light.update(dt)
    if messageTimer > 0 then
        messageTimer = messageTimer - dt
        if messageTimer <= 0 then
            message = nil
        end
    end
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
        return
    end

    if key == "i" or key == "tab" then
        Inventory.openCloseInventory("inv")
        return
    end

    local clue = Clues[tonumber(key)]
    if clue then
        Inventory.addItem(clue)
        return
    end

    if gameOver or Inventory.isOpen or rollTimer > 0 then
        return
    end

    if key == "space" or key == "r" then
        roll()
    elseif DIRECTIONS[key] then
        move(DIRECTIONS[key])
    end
end

function love.mousepressed(x, y, button)
    if button ~= 1 then
        return
    end
    local scale, offsetX, offsetY = getScreenTransform()
    Inventory.mousepressed((x - offsetX) / scale, (y - offsetY) / scale)
end

---@param screenSize number
---@param mapSize number
---@param target number position du joueur en pixels sur cet axe
---@param margin number marge à garder libre aux bords (pour ne pas passer sous l'interface)
local function cameraAxis(screenSize, mapSize, target, margin)
    if mapSize + margin * 2 <= screenSize then
        return math.floor((screenSize - mapSize) / 2)
    end
    local offset = screenSize / 2 - target
    return math.floor(math.max(screenSize - mapSize - margin, math.min(margin, offset)))
end

local function updateCamera()
    local mapWidth, mapHeight = Map.getPixelSize()
    local size = Map.tileSize
    mapX = cameraAxis(GAME_WIDTH, mapWidth, (player.x - 0.5) * size, 0)
    mapY = cameraAxis(GAME_HEIGHT, mapHeight, (player.y - 0.5) * size, HUD_HEIGHT)
end

local function drawPlayer()
    local sx, sy = Map.tileToScreen(player.x, player.y, mapX, mapY)
    local size = Map.tileSize
    local width, height = playerImage:getDimensions()
    love.graphics.draw(playerImage, sx + size / 2, sy + size / 2, player.angle,
        size / width, size / height, width / 2, height / 2)
end

local function drawHud()
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, GAME_WIDTH, HUD_HEIGHT)
    love.graphics.rectangle("fill", 0, GAME_HEIGHT - HUD_HEIGHT, GAME_WIDTH, HUD_HEIGHT)
    love.graphics.setColor(1, 1, 1, 1)

    TorchDisplay.draw(2, 0, Inventory.lightLevel)
    love.graphics.print(math.floor(Inventory.lightLevel + 0.5) .. "%", 20, 2)

    local rolling = rollTimer > 0
    local movesText = "Déplacements : " .. (rolling and "?" or Logical.getRoll())
    local movesX = GAME_WIDTH - 4 - love.graphics.getFont():getWidth(movesText)
    love.graphics.print(movesText, movesX, 2)
    if rolling then
        local x, y = movesX - 22 + love.math.random(-1, 1), love.math.random(-1, 1)
        love.graphics.draw(rollingImage, rollingQuads[rollFrame], x, y, 0, HUD_HEIGHT / rollingImage:getHeight())
    elseif lastRoll and diceImages[lastRoll] then
        local dieImage = diceImages[lastRoll]
        love.graphics.draw(dieImage, movesX - 22, 0, 0, HUD_HEIGHT / dieImage:getWidth(), HUD_HEIGHT / dieImage:getHeight())
    end
    if message then
        love.graphics.setColor(1, 0.85, 0.5, 1)
        love.graphics.print(message, 4, GAME_HEIGHT - 16)
        love.graphics.setColor(1, 1, 1, 1)
    else
        love.graphics.print("Espace: lancer   Fleches: bouger   I: inventaire", 4, GAME_HEIGHT - 16)
    end
end

function love.draw()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)

    updateCamera()
    Map.draw(mapX, mapY)
    WorldClues.draw(mapX, mapY, Map.tileSize)
    drawPlayer()

    local px, py = Map.tileToScreen(player.x, player.y, mapX, mapY)
    Light.draw(px + Map.tileSize / 2, py + Map.tileSize / 2, Map.tileSize, GAME_WIDTH, GAME_HEIGHT)

    drawHud()

    if Inventory.isOpen then
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", 0, 0, GAME_WIDTH, GAME_HEIGHT)
        love.graphics.setColor(1, 1, 1, 1)
        Inventory.draw()
    end

    if gameOver and Light.isOut() then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", 0, 0, GAME_WIDTH, GAME_HEIGHT)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf("La torche s'est eteinte, vous vous êtes perdus...", 0, GAME_HEIGHT / 2 - 6, GAME_WIDTH, "center")
    end

    love.graphics.setCanvas()

    local scale, offsetX, offsetY = getScreenTransform()

    love.graphics.clear(0, 0, 0, 1)
    love.graphics.draw(canvas, offsetX, offsetY, 0, scale, scale)
end
