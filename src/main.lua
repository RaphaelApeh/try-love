local _tl_compat; if (tonumber((_VERSION or ''):match('[%d.]*$')) or 0) < 5.3 then local p, m = pcall(require, 'compat53.module'); if p then _tl_compat = m end end; local ipairs = _tl_compat and _tl_compat.ipairs or ipairs; local math = _tl_compat and _tl_compat.math or math; local pairs = _tl_compat and _tl_compat.pairs or pairs; local table = _tl_compat and _tl_compat.table or table
require("love")

local CELL = 40

local SIZE = CELL * 15

local FINISH = 57

local STEP_TIME = 0.14

local TRACK = {
   { 1, 6 }, { 2, 6 }, { 3, 6 }, { 4, 6 },
   { 5, 6 }, { 6, 5 }, { 6, 4 }, { 6, 3 },
   { 6, 2 }, { 6, 1 }, { 6, 0 }, { 7, 0 },
   { 8, 0 }, { 8, 1 }, { 8, 2 }, { 8, 3 },
   { 8, 4 }, { 8, 5 }, { 9, 6 }, { 10, 6 },
   { 11, 6 }, { 12, 6 }, { 13, 6 }, { 14, 6 },
   { 14, 7 }, { 14, 8 },
   { 13, 8 }, { 12, 8 }, { 11, 8 }, { 10, 8 },
   { 9, 8 }, { 8, 9 }, { 8, 10 }, { 8, 11 }, { 8, 12 },
   { 8, 13 }, { 8, 14 }, { 7, 14 }, { 6, 14 },
   { 6, 13 }, { 6, 12 }, { 6, 11 }, { 6, 10 },
   { 6, 9 }, { 5, 8 }, { 4, 8 }, { 3, 8 }, { 2, 8 },
   { 1, 8 }, { 0, 8 }, { 0, 7 }, { 0, 6 },
}
local HOME = {
   { { 1, 7 }, { 2, 7 }, { 3, 7 }, { 4, 7 }, { 5, 7 } },
   { { 7, 1 }, { 7, 2 }, { 7, 3 }, { 7, 4 }, { 7, 5 } },
   { { 13, 7 }, { 12, 7 }, { 11, 7 }, { 10, 7 }, { 9, 7 } },
   { { 7, 13 }, { 7, 12 }, { 7, 11 }, { 7, 10 }, { 7, 9 } },
}
local START = { 1, 14, 27, 40 }

local SAFE = {
   [1] = true,
   [9] = true,
   [14] = true,
   [22] = true,
   [27] = true,
   [35] = true,
   [40] = true,
   [48] = true,
}

local YARD = {
   { 0, 0 },
   { 9, 0 },
   { 9, 9 },
   { 0, 9 },
}

local SIDE = { { -1, 0 }, { 0, -1 }, { 1, 0 }, { 0, 1 } }
local NAMES = { "Red", "Green", "Yellow", "Blue" }

local COLORS = {
   { 0.86, 0.2, 0.18 },
   { 0.13, 0.6, 0.28 },
   { 0.93, 0.7, 0.05 },
   { 0.15, 0.4, 0.85 },
   { 0.0, 0.0, 0.0 },
}

local RANDOM_USERNAME = {
   [0] = "Mary",
   [1] = "Jane",
   [2] = "John",
}

local players, turn, die, sixes, timer, movable, anim, message
local state = "menu"
local font, bigFont

local function trackIndex(p, prog)
   return (START[p] + prog - 2) % 52 + 1
end

local function tokenPos(p, i, prog)
   local cx, cy
   if prog == 0 then
      cx = YARD[p][1] + 2 + ((i - 1) % 2) * 2
      cy = YARD[p][2] + 2 + math.floor((i - 1) / 2) * 2
   elseif prog <= 51 then
      local c = TRACK[trackIndex(p, prog)]
      cx, cy = c[1] + 0.5, c[2] + 0.5
   elseif prog < FINISH then
      local c = HOME[p][prog - 51]
      cx, cy = c[1] + 0.5, c[2] + 0.5
   else
      cx, cy = 7.5 + SIDE[p][1] * 0.9, 7.5 + SIDE[p][2] * 0.9
   end
   return cx * CELL, cy * CELL
end

local function newGame(humans)
   local seats = { 1, 3, 2, 4 }
   players = {}
   for p = 1, 4 do players[p] = { tokens = { 0, 0, 0, 0 }, bot = true } end
   for n = 1, humans do players[seats[n]].bot = false end
   turn, die, sixes, timer, anim = 1, 1, 0, 0, nil
   state, message = "roll", "Red starts"
end

local function nextTurn()
   turn = turn % 4 + 1
   sixes, timer, state = 0, 0, "roll"
end

local function canMove(p, i, roll)
   local prog = players[p].tokens[i]
   if prog == 0 then return roll == 6 end
   return prog < FINISH and prog + roll <= FINISH
end

local function opponentsAt(p, idx)
   local found = {}
   for q = 1, 4 do
      if q ~= p then
         for j, prog in ipairs(players[q].tokens) do
            if prog >= 1 and prog <= 51 and trackIndex(q, prog) == idx then
               found[#found + 1] = { q, j }
            end
         end
      end
   end
   return found
end

local function inDanger(p, idx)
   if SAFE[idx] then return false end
   for q = 1, 4 do
      if q ~= p then
         for _, prog in ipairs(players[q].tokens) do
            if prog >= 1 and prog <= 51 then
               local dist = (idx - trackIndex(q, prog)) % 52
               if dist >= 1 and dist <= 6 and prog + dist <= 51 then return true end
            end
         end
      end
   end
   return false
end

local function score(p, i)
   local prog = players[p].tokens[i]
   local new = prog == 0 and 1 or prog + die
   local s = new
   if prog == 0 then s = s + 300 end
   if new == FINISH then s = s + 1000 end
   if new <= 51 then
      local idx = trackIndex(p, new)
      if SAFE[idx] then s = s + 60
      elseif #opponentsAt(p, idx) > 0 then s = s + 500 end
      if inDanger(p, idx) then s = s - 150 end
   elseif prog <= 51 then
      s = s + 100
   end
   if prog >= 1 and prog <= 51 and inDanger(p, trackIndex(p, prog)) then s = s + 120 end
   return s
end

local function startMove(i)
   anim = { i = i, t = 0, goal = players[turn].tokens[i] == 0 and 1 or players[turn].tokens[i] + die }
   state = "moving"
end

local function land()
   local tokens = players[turn].tokens
   local prog = tokens[anim.i]
   local captured = false
   anim = nil

   if prog <= 51 then
      local idx = trackIndex(turn, prog)
      if not SAFE[idx] then
         for _, o in ipairs(opponentsAt(turn, idx)) do
            players[o[1]].tokens[o[2]] = 0
            captured = true
         end
      end
   end

   local won = true
   for _, t in ipairs(tokens) do won = won and t == FINISH end

   if won then
      state, message = "over", NAMES[turn] .. " wins! Press R"
   elseif die == 6 or captured or prog == FINISH then
      state, timer = "roll", 0
      message = NAMES[turn] .. (captured and " captured!" or "") .. " Roll again"
   else
      nextTurn()
   end
end

local function pass(text)
   message, state, timer = text, "wait", 0
end

local function resolveRoll()
   die = love.math.random(6)
   sixes = die == 6 and sixes + 1 or 0
   if sixes == 3 then return pass("Three sixes! Turn lost") end

   movable = {}
   for i = 1, 4 do
      if canMove(turn, i, die) then movable[#movable + 1] = i end
   end
   if #movable == 0 then return pass(NAMES[turn] .. " rolled " .. die .. ": no move") end

   state, timer = "choose", 0
   message = NAMES[turn] .. " rolled " .. die


   local tokens, same = players[turn].tokens, true
   for _, i in ipairs(movable) do same = same and tokens[i] == tokens[movable[1]] end
   if same and not players[turn].bot then startMove(movable[1]) end
end

local function roll()
   state, timer = "rolling", 0
end

local function drawTrophy(x, y)
   love.graphics.setColor(1, 0.78, 0.15)
   love.graphics.arc("fill", x, y, 40, 0, math.pi)
   love.graphics.rectangle("fill", x - 40, y - 25, 80, 26)
   love.graphics.rectangle("fill", x - 6, y + 36, 12, 24)
   love.graphics.rectangle("fill", x - 28, y + 58, 56, 12, 4)
   love.graphics.setLineWidth(6)
   love.graphics.circle("line", x - 46, y - 6, 14)
   love.graphics.circle("line", x + 46, y - 6, 14)
   love.graphics.setLineWidth(1)
end

local function drawWinScreen()
   love.graphics.setColor(0, 0, 0, 0.7)
   love.graphics.rectangle("fill", 0, 0, SIZE, SIZE + 90)
   love.graphics.setColor(0.15, 0.15, 0.18)
   love.graphics.rectangle("fill", 110, 110, 380, 410, 16)
   drawTrophy(SIZE / 2, 170)

   love.graphics.setFont(bigFont)
   love.graphics.setColor(1, 1, 1)
   love.graphics.printf("Player " .. players[turn].num .. " won", 0, 265, SIZE, "center")
   love.graphics.setFont(font)
   love.graphics.setColor(COLORS[turn])
   love.graphics.printf(NAMES[turn] .. (players[turn].bot and " (bot)" or ""), 0, 325, SIZE, "center")

   for _, b in ipairs(WIN_BUTTONS) do
      love.graphics.setColor(0.3, 0.3, 0.36)
      love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 10)
      love.graphics.setColor(1, 1, 1)
      love.graphics.printf(b.label, b.x, b.y + 14, b.w, "center")
   end
end

function love.load()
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




local function layout()
   local list, groups = {}, {}
   for p = 1, 4 do
      for i, prog in ipairs(players[p].tokens) do
         local x, y = tokenPos(p, i, prog)
         local t = { p = p, i = i, x = x, y = y, r = CELL * 0.35 }
         if anim and p == turn and i == anim.i then
            local nx, ny = tokenPos(p, i, prog == 0 and 1 or prog + 1)
            local k = anim.t / STEP_TIME
            t.x = x + (nx - x) * k
            t.y = y + (ny - y) * k - math.sin(k * math.pi) * 12
            t.moving = true
         else
            local key = math.floor(x) .. "," .. math.floor(y)
            groups[key] = groups[key] or {}
            table.insert(groups[key], t)
         end
         list[#list + 1] = t
      end
   end
   for _, g in pairs(groups) do
      if #g > 1 then
         for n, t in ipairs(g) do
            local a = (n - 1) / #g * math.pi * 2
            t.x, t.y = t.x + math.cos(a) * 9, t.y + math.sin(a) * 9
            t.r = CELL * 0.25
         end
      end
   end
   return list
end

local function cell(c, color)
   local x, y = c[1] * CELL, c[2] * CELL
   love.graphics.setColor(color or { 1, 1, 1 })
   love.graphics.rectangle("fill", x, y, CELL, CELL)
   love.graphics.setColor(0.3, 0.3, 0.3)
   love.graphics.rectangle("line", x, y, CELL, CELL)
end

local function star(x, y)
   local pts = {}
   for n = 0, 9 do
      local a, r = -math.pi / 2 + n * math.pi / 5, n % 2 == 0 and 14 or 6
      pts[#pts + 1] = x + math.cos(a) * r
      pts[#pts + 1] = y + math.sin(a) * r
   end
   love.graphics.setColor(0.4, 0.4, 0.4)
   love.graphics.polygon("line", pts)
end

local function drawBoard()
   love.graphics.setColor(1, 1, 1)
   love.graphics.rectangle("fill", 0, 0, SIZE, SIZE)

   for p = 1, 4 do
      local x, y = YARD[p][1] * CELL, YARD[p][2] * CELL
      love.graphics.setColor(COLORS[p])
      love.graphics.rectangle("fill", x, y, CELL * 6, CELL * 6)
      love.graphics.setColor(1, 1, 1)
      love.graphics.rectangle("fill", x + CELL, y + CELL, CELL * 4, CELL * 4, 12)
      love.graphics.setColor(COLORS[p])
      for i = 1, 4 do
         local sx, sy = tokenPos(p, i, 0)
         love.graphics.circle("line", sx, sy, CELL * 0.5)
      end
      for _, c in ipairs(HOME[p]) do cell(c, COLORS[p]) end
   end

   for idx, c in ipairs(TRACK) do
      local color
      for p = 1, 4 do
         if START[p] == idx then color = COLORS[p] end
      end
      cell(c, color)
      if SAFE[idx] and not color then star((c[1] + 0.5) * CELL, (c[2] + 0.5) * CELL) end
   end

   local a, b, m = 6 * CELL, 9 * CELL, 7.5 * CELL
   local tris = { { a, a, m, m, a, b }, { a, a, b, a, m, m }, { b, a, b, b, m, m }, { a, b, m, m, b, b } }
   for p = 1, 4 do
      love.graphics.setColor(COLORS[p])
      love.graphics.polygon("fill", tris[p])
   end
end

local function drawDie(x, y, s, n)
   love.graphics.setColor(1, 1, 1)
   love.graphics.rectangle("fill", x, y, s, s, 10)
   love.graphics.setColor(0.1, 0.1, 0.1)
   local pips = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }
   for _, k in ipairs(pips[n]) do
      local col, row = (k - 1) % 3, math.floor((k - 1) / 3)
      love.graphics.circle("fill", x + s * (0.25 + col * 0.25), y + s * (0.25 + row * 0.25), s * 0.08)
   end
end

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

   drawDie(20, SIZE + 15, 60, die)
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

function love.mousepressed(x, y, button)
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
            if t.p == turn and (x - t.x) ^ 2 + (y - t.y) ^ 2 <= (t.r + 6) ^ 2 and canMove(turn, t.i, die) then
               startMove(t.i)
               return
            end
         end
      end
   end
end

function love.keypressed(key)
   if key == "escape" then love.event.quit()
   elseif key == "r" then state = "menu"
   elseif state == "menu" and tonumber(key) and tonumber(key) >= 1 and tonumber(key) <= 4 then
      newGame(tonumber(key))
   elseif key == "space" and state == "roll" and not players[turn].bot then
      roll()
   end
end
