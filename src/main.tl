require("love")
helper = require("helper")

function love.load(): nil
  love.window.setMode(SIZE, SIZE + 90)
  love.window.setTitle("Ludo")
  font, bigFont = love.graphics.newFont(18), love.graphics.newFont(40)
end

function love.update(dt)
  if state == "menu" or state == "over" then return end
  timer = timer + dt

  if state == "roll" and players[turn].bot and timer > 0.5 then
    roll()
  elseif state == "rolling" then
    die = love.math.random(6)
    if timer > 0.4 then resolveRoll() end
  elseif state == "choose" and players[turn].bot and timer > 0.5 then
    local best, bestScore = nil, -math.huge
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

-- local function star(x, y)
--   local pts = {}
--   for n = 0, 9 do
--     local a, r = -math.pi / 2 + n * math.pi / 5, n % 2 == 0 and 14 or 6
--     pts[#pts + 1] = x + math.cos(a) * r
--     pts[#pts + 1] = y + math.sin(a) * r
--   end
--   love.graphics.setColor(0.4, 0.4, 0.4)
--   love.graphics.polygon("line", pts)
-- end


function love.draw()
  love.graphics.clear(0.12, 0.12, 0.14)
  love.graphics.setFont(font)

  if state == "menu" then
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(bigFont)
    love.graphics.printf("LUDO", 0, 150, SIZE, "center")
    love.graphics.setFont(font)
    for n = 1, 5 do
      local y = 180 + n * 70
      love.graphics.setColor(COLORS[n])
      love.graphics.rectangle("fill", 180, y, 240, 50, 10)
      love.graphics.setColor(1, 1, 1)
      if n ~= 5 then
        love.graphics.printf(n .. (n == 1 and " player" or " players"), 180, y + 14, 240, "center")
      else
        love.graphics.printf("Multi-players", 180, y + 14, 240, "center")
      end
    end
    if state == "over" then drawWinScreen() end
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

  helper.drawDie(20, SIZE + 15, 60, die)
  love.graphics.setColor(COLORS[turn])
  love.graphics.print(NAMES[turn] .. (players[turn].bot and " (Bot)" or " (Player " .. turn .. ")"), 100, SIZE + 20)
  love.graphics.setColor(1, 1, 1)
  local hint = ""
  if not players[turn].bot then
    if state == "roll" then hint = "  -  click or press Space" end
    if state == "choose" then hint = "  -  pick a piece" end
  end
  love.graphics.print(message .. hint, 100, SIZE + 50)
end

function love.mousepressed(x: number, y: number, button)
  if button ~= 1 then return end
  if state == "menu" then
    for n = 1, 4 do
      local by = 180 + n * 70
      if x >= 180 and x <= 420 and y >= by and y <= by + 50 then newGame(n) end
    end
  elseif state == "over" then
    state = "menu"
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
  if key == "escape" then love.event.quit()
  elseif key == "r" then state = "menu"
  elseif state == "menu" and tonumber(key) and tonumber(key) >= 1 and tonumber(key) <= 4 then
    newGame(tonumber(key))
  elseif key == "space" and state == "roll" and not players[turn].bot then
    roll()
  end
end
