require("love")
require("helper")

function love.load()
  love.window.setMode(SIZE, SIZE + 90)
  love.window.setTitle("Ludo")
  font, bigFont = love.graphics.newFont(18), love.graphics.newFont(40)
end

function love.update(dt: number)
  if state == "menu" or state == "over" then return end
  timer = timer + dt

  if state == "roll" and players[turn].bot and timer > 0.5 then
    roll()
  elseif state == "rolling" then
    die = math.floor(love.math.random(6))
    if timer > 0.4 then resolveRoll() end
  elseif state == "choose" and players[turn].bot and timer > 0.5 then
    local best: integer
    local bestScore: number = -math.huge
    for _, i in ipairs(movable) do
      local s = score(turn, i)
      if s > bestScore then best, bestScore = i, s end
    end
    startMove(best)
  elseif state == "wait" and timer > 1 then
    nextTurn()
  elseif state == "moving" then
    anim.t = anim.t + dt
    if anim.t >= STEP_TIME then
      local tokens = players[turn].tokens
      tokens[anim.i] = tokens[anim.i] == 0 and 1 or tokens[anim.i] + 1
      anim.t = 0
      if tokens[anim.i] == anim.goal then land() end
    end
  end
end

local function drawMenu()
  love.graphics.setColor(1, 1, 1)
  love.graphics.setFont(bigFont)
  love.graphics.printf("LUDO", 0, 150, SIZE, "center")
  love.graphics.setFont(font)
  for n = 1, 5 do
    local y = 180 + n * 70
    love.graphics.setColor(COLORS[n])
    love.graphics.rectangle("fill", 180, y, 240, 50, 10)
    love.graphics.setColor(1, 1, 1)
    local label = n == 5 and "Multi-players" or n .. (n == 1 and " player" or " players")
    love.graphics.printf(label, 180, y + 14, 240, "center")
  end
end

function love.draw()
  love.graphics.clear(0.12, 0.12, 0.14)
  love.graphics.setFont(font)

  if state == "menu" then
    drawMenu()
    return
  end

  drawBoard()

  for _, t in ipairs(layout()) do
    local active = state == "choose" and t.p == turn and not players[turn].bot and canMove(turn, t.i, die)
    love.graphics.setColor(0, 0, 0, 0.3)
    love.graphics.circle("fill", t.x + 2, t.y + 3, t.r)
    love.graphics.setColor(COLORS[t.p])
    love.graphics.circle("fill", t.x, t.y, t.r)
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("line", t.x, t.y, t.r * 0.6)
    love.graphics.setColor(0.1, 0.1, 0.1)
    love.graphics.circle("line", t.x, t.y, t.r)
    if active then
      love.graphics.setLineWidth(3)
      love.graphics.circle("line", t.x, t.y, t.r + 4 + math.sin(love.timer.getTime() * 6) * 2)
      love.graphics.setLineWidth(1)
    end
  end

  drawDie(20, SIZE + 15, 60, die)
  love.graphics.setColor(COLORS[turn])
  local who = players[turn].bot and " (Bot)" or " (Player " .. players[turn].num .. ")"
  love.graphics.print(NAMES[turn] .. who, 100, SIZE + 20)
  love.graphics.setColor(1, 1, 1)
  local hint = ""
  if not players[turn].bot then
    if state == "roll" then hint = "  -  click or press Space" end
    if state == "choose" then hint = "  -  pick a piece" end
  end
  love.graphics.print(message .. hint, 100, SIZE + 50)

  if state == "over" then drawWinScreen() end
end

function love.mousepressed(x: number, y: number, button: integer)
  if button ~= 1 then return end
  if state == "menu" then
    for n = 1, 4 do
      local by = 180 + n * 70
      if x >= 180 and x <= 420 and y >= by and y <= by + 50 then newGame(n) end
    end
  elseif state == "over" then
    for _, b in ipairs(WIN_BUTTONS) do
      if x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h then
        if b.action == "again" then newGame(humanCount) else state = "menu" end
        return
      end
    end
  elseif not players[turn].bot then
    if state == "roll" then
      roll()
    elseif state == "choose" then
      for _, t in ipairs(layout()) do
        if t.p == turn and (x - t.x)^2 + (y - t.y)^2 <= (t.r + 6)^2 and canMove(turn, t.i, die) then
          startMove(t.i)
          return
        end
      end
    end
  end
end

function love.keypressed(key: string)
  local n = tonumber(key)
  if key == "escape" then love.event.quit()
  elseif key == "r" then state = "menu"
  elseif state == "menu" and n and n >= 1 and n <= 4 then
    newGame(math.floor(n))
  elseif key == "space" and state == "roll" and not players[turn].bot then
    roll()
  end
end
