require("love")

global CELL: integer = 40
global SIZE: integer = CELL * 15
global FINISH: integer = 57
global STEP_TIME: number = 0.14

global TRACK: {{integer}} = {
  {1,6},{2,6},{3,6},{4,6},{5,6},{6,5},{6,4},{6,3},{6,2},{6,1},{6,0},{7,0},{8,0},
  {8,1},{8,2},{8,3},{8,4},{8,5},{9,6},{10,6},{11,6},{12,6},{13,6},{14,6},{14,7},{14,8},
  {13,8},{12,8},{11,8},{10,8},{9,8},{8,9},{8,10},{8,11},{8,12},{8,13},{8,14},{7,14},{6,14},
  {6,13},{6,12},{6,11},{6,10},{6,9},{5,8},{4,8},{3,8},{2,8},{1,8},{0,8},{0,7},{0,6},
}

global HOME: {{{integer}}} = {
  {{1,7},{2,7},{3,7},{4,7},{5,7}},
  {{7,1},{7,2},{7,3},{7,4},{7,5}},
  {{13,7},{12,7},{11,7},{10,7},{9,7}},
  {{7,13},{7,12},{7,11},{7,10},{7,9}},
}

global START: {integer} = {1, 14, 27, 40}

global SAFE: {integer:boolean} = {
  [1]=true, [9]=true, [14]=true, [22]=true,
  [27]=true, [35]=true, [40]=true, [48]=true,
}

global YARD: {{integer}} = { {0,0}, {9,0}, {9,9}, {0,9} }
global SIDE: {{integer}} = { {-1,0}, {0,-1}, {1,0}, {0,1} }
global NAMES: {string} = {"Red", "Green", "Yellow", "Blue"}

global COLORS: {{number}} = {
  {0.86,0.2,0.18},
  {0.13,0.6,0.28},
  {0.93,0.7,0.05},
  {0.15,0.4,0.85},
  {0.0,0.0,0.0},
}

global enum GameState
  "menu" "roll" "rolling" "choose" "wait" "moving" "over"
end

global record Player
  tokens: {integer}
  bot: boolean
  num: integer
end

global record Anim
  i: integer
  t: number
  goal: integer
end

global record Token
  p: integer
  i: integer
  x: number
  y: number
  r: number
  moving: boolean
end

global record Button
  x: number
  y: number
  w: number
  h: number
  label: string
  action: string
end

global WIN_BUTTONS: {Button} = {
  {x = 180, y = 370, w = 240, h = 50, label = "Play again", action = "again"},
  {x = 180, y = 440, w = 240, h = 50, label = "Main menu", action = "menu"},
}

global players: {Player}
global turn: integer
global die: integer
global sixes: integer
global humanCount: integer
global timer: number
global movable: {integer}
global anim: Anim
global message: string
global state: GameState = "menu"
global font: love.graphics.Font
global bigFont: love.graphics.Font

global function trackIndex(p: integer, prog: integer): integer
  return (START[p] + prog - 2) % 52 + 1
end

global function tokenPos(p: integer, i: integer, prog: integer): number, number
  local cx, cy: number, number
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

global function newGame(humans: integer)
  local seats: {integer} = {1, 3, 2, 4} -- two humans sit opposite each other
  players = {}
  for p = 1, 4 do players[p] = {tokens = {0, 0, 0, 0}, bot = true} end
  for n = 1, humans do
    players[seats[n]].bot = false
    players[seats[n]].num = n
  end
  humanCount = humans
  turn, die, sixes, timer, anim = 1, 1, 0, 0, nil
  movable = {}
  state, message = "roll", "Red starts"
end

global function nextTurn()
  turn = turn % 4 + 1
  sixes, timer, state = 0, 0, "roll"
  message = NAMES[turn] .. "'s turn"
end

global function canMove(p: integer, i: integer, roll: integer): boolean
  local prog = players[p].tokens[i]
  if prog == 0 then return roll == 6 end
  return prog < FINISH and prog + roll <= FINISH
end

global function cell(c: {integer}, color: {number})
  local x, y = c[1] * CELL, c[2] * CELL
  local col: {number} = color or {1, 1, 1}
  love.graphics.setColor(col[1], col[2], col[3])
  love.graphics.rectangle("fill", x, y, CELL, CELL)
  love.graphics.setColor(0.3, 0.3, 0.3)
  love.graphics.rectangle("line", x, y, CELL, CELL)
end

global function star(x: number, y: number)
  local pts: {number} = {}
  for n = 0, 9 do
    local a = -math.pi / 2 + n * math.pi / 5
    local r = n % 2 == 0 and 14 or 6
    pts[#pts + 1] = x + math.cos(a) * r
    pts[#pts + 1] = y + math.sin(a) * r
  end
  love.graphics.setColor(0.4, 0.4, 0.4)
  love.graphics.polygon("line", pts)
end

global function drawBoard()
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
    local color: {number}
    for p = 1, 4 do
      if START[p] == idx then color = COLORS[p] end
    end
    cell(c, color)
    if SAFE[idx] and not color then star((c[1] + 0.5) * CELL, (c[2] + 0.5) * CELL) end
  end

  local a, b, m = 6 * CELL, 9 * CELL, 7.5 * CELL
  local tris: {{number}} = {{a,a, m,m, a,b}, {a,a, b,a, m,m}, {b,a, b,b, m,m}, {a,b, m,m, b,b}}
  for p = 1, 4 do
    love.graphics.setColor(COLORS[p])
    love.graphics.polygon("fill", tris[p])
  end
end

global function layout(): {Token}
  local list: {Token} = {}
  local groups: {string:{Token}} = {}
  for p = 1, 4 do
    for i, prog in ipairs(players[p].tokens) do
      local x, y = tokenPos(p, i, prog)
      local t: Token = {p = p, i = i, x = x, y = y, r = CELL * 0.35}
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

global function drawDie(x: number, y: number, s: number, n: integer)
  love.graphics.setColor(1, 1, 1)
  love.graphics.rectangle("fill", x, y, s, s, 10)
  love.graphics.setColor(0.1, 0.1, 0.1)
  local pips: {{integer}} = {{5}, {1,9}, {1,5,9}, {1,3,7,9}, {1,3,5,7,9}, {1,3,4,6,7,9}}
  for _, k in ipairs(pips[n]) do
    local col, row = (k - 1) % 3, math.floor((k - 1) / 3)
    love.graphics.circle("fill", x + s * (0.25 + col * 0.25), y + s * (0.25 + row * 0.25), s * 0.08)
  end
end

global function drawTrophy(x: number, y: number)
  love.graphics.setColor(0.95, 0.75, 0.15)
  love.graphics.rectangle("fill", x - 30, y - 30, 60, 45, 12)
  love.graphics.setLineWidth(5)
  love.graphics.circle("line", x - 36, y - 14, 12)
  love.graphics.circle("line", x + 36, y - 14, 12)
  love.graphics.setLineWidth(1)
  love.graphics.rectangle("fill", x - 6, y + 15, 12, 25)
  love.graphics.rectangle("fill", x - 25, y + 40, 50, 12, 3)
end

global function drawWinScreen()
  love.graphics.setColor(0, 0, 0, 0.7)
  love.graphics.rectangle("fill", 0, 0, SIZE, SIZE + 90)
  love.graphics.setColor(0.15, 0.15, 0.18)
  love.graphics.rectangle("fill", 110, 110, 380, 410, 16)
  drawTrophy(SIZE / 2, 170)

  local winner = players[turn]
  love.graphics.setFont(bigFont)
  love.graphics.setColor(1, 1, 1)
  local title = winner.bot and "Bot won" or "Player " .. winner.num .. " won"
  love.graphics.printf(title, 0, 265, SIZE, "center")
  love.graphics.setFont(font)
  love.graphics.setColor(COLORS[turn])
  love.graphics.printf(NAMES[turn], 0, 325, SIZE, "center")

  for _, b in ipairs(WIN_BUTTONS) do
    love.graphics.setColor(0.3, 0.3, 0.36)
    love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 10)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(b.label, b.x, b.y + 14, b.w, "center")
  end
end

global function roll()
  state, timer = "rolling", 0
end

global function pass(text: string)
  message, state, timer = text, "wait", 0
end

global function startMove(i: integer)
  local prog = players[turn].tokens[i]
  anim = {i = i, t = 0, goal = prog == 0 and 1 or prog + die}
  state = "moving"
end

global function resolveRoll()
  die = math.floor(love.math.random(6))
  sixes = die == 6 and sixes + 1 or 0
  if sixes == 3 then
    pass("Three sixes! Turn lost")
    return
  end

  movable = {}
  for i = 1, 4 do
    if canMove(turn, i, die) then movable[#movable + 1] = i end
  end
  if #movable == 0 then
    pass(NAMES[turn] .. " rolled " .. die .. ": no move")
    return
  end

  state, timer = "choose", 0
  message = NAMES[turn] .. " rolled " .. die

  -- auto-move when every option is identical
  local tokens, same = players[turn].tokens, true
  for _, i in ipairs(movable) do same = same and tokens[i] == tokens[movable[1]] end
  if same and not players[turn].bot then startMove(movable[1]) end
end

global function opponentsAt(p: integer, idx: integer): {{integer}}
  local found: {{integer}} = {}
  for q = 1, 4 do
    if q ~= p then
      for j, prog in ipairs(players[q].tokens) do
        if prog >= 1 and prog <= 51 and trackIndex(q, prog) == idx then
          found[#found + 1] = {q, j}
        end
      end
    end
  end
  return found
end

global function land()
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

global function inDanger(p: integer, idx: integer): boolean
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

global function score(p: integer, i: integer): integer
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
