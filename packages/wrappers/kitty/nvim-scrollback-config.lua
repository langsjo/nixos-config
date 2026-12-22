vim.bo.buftype = 'nofile' -- lets :q quit without asking to save
vim.bo.undolevels = -1    -- keeps u from bringing the raw colour codes back
vim.keymap.set('n', 'q', '<cmd>qa!<cr>', { buffer = true, nowait = true })

-- use the full window width, so lines fit exactly as they did in the terminal
vim.wo.number = false
vim.wo.relativenumber = false
vim.wo.signcolumn = 'no'
vim.wo.foldcolumn = '0'
vim.wo.statuscolumn = ''
vim.o.laststatus = 0
vim.o.cmdheight = 0
vim.wo.wrap = true

-- terminal colours: turn kitty's colour codes into highlights
vim.o.termguicolors = true
vim.api.nvim_set_hl(0, 'Normal', {}) -- terminal's own text and background colour

-- _G.kitty_colors is started with --cmd in kitty.conf
local colors = _G.kitty_colors or vim.system({ 'kitten', '@', 'get-colors' }, { text = true })
local palette = {}
for n, hex in (colors:wait().stdout or ''):gmatch('color(%d+)%s+(#%x+)') do
  palette[tonumber(n)] = hex
end

local underlines = { 'underline', 'underdouble', 'undercurl', 'underdotted', 'underdashed' }
local attrs = { [1] = 'bold', [2] = 'dim', [3] = 'italic', [7] = 'reverse', [9] = 'strikethrough' }

-- colours look like 38:5:208 (palette) or 38:2:100:150:255 (rgb)
local function extended_color(code)
  local n = code:match(':5:(%d+)$')
  if n then return palette[tonumber(n)] end
  return ('#%02x%02x%02x'):format(code:match('(%d+):(%d+):(%d+)$'))
end

local function apply(style, codes)
  for code in (codes == '' and '0' or codes):gmatch('[^;]+') do
    local n = tonumber(code:match('^%d+'))
    if n == 0 then for k in pairs(style) do style[k] = nil end
    elseif attrs[n] then style[attrs[n]] = true
    elseif n == 4 or n == 24 then
      for _, u in ipairs(underlines) do style[u] = nil end
      local kind = underlines[n == 4 and tonumber(code:match(':(%d)') or 1) or 0]
      if kind then style[kind] = true end
    elseif n == 22 then style.bold, style.dim = nil, nil
    elseif n == 23 or n == 27 or n == 29 then style[attrs[n - 20]] = nil
    elseif n >= 30 and n <= 37 then style.fg = palette[n - 30]
    elseif n >= 90 and n <= 97 then style.fg = palette[n - 82]
    elseif n >= 40 and n <= 47 then style.bg = palette[n - 40]
    elseif n >= 100 and n <= 107 then style.bg = palette[n - 92]
    elseif n == 38 then style.fg = extended_color(code)
    elseif n == 48 then style.bg = extended_color(code)
    elseif n == 58 then style.sp = extended_color(code)
    elseif n == 39 then style.fg = nil
    elseif n == 49 then style.bg = nil
    elseif n == 59 then style.sp = nil
    end
  end
end

local groups, group_count = {}, 0
local function highlight(style)
  local key = {}
  for k, v in pairs(style) do key[#key + 1] = k .. tostring(v) end
  table.sort(key)
  key = table.concat(key)
  if not groups[key] then
    group_count = group_count + 1
    groups[key] = 'Scrollback' .. group_count
    vim.api.nvim_set_hl(0, groups[key], style)
  end
  return groups[key]
end

local lines, marks = vim.api.nvim_buf_get_lines(0, 0, -1, false), {}
for row, line in ipairs(lines) do
  line = line:gsub('\27%].-\27\\', '') -- hyperlinks
  local text, col, pos, style = {}, 0, 1, {}
  while pos <= #line do
    local first, last, codes = line:find('\27%[([%d:;]*)m', pos)
    local chunk = line:sub(pos, (first or 0) - 1)
    if chunk ~= '' then
      if next(style) then marks[#marks + 1] = { row - 1, col, col + #chunk, highlight(style) } end
      text[#text + 1] = chunk
      col = col + #chunk
    end
    if not first then break end
    apply(style, codes)
    pos = last + 1
  end
  lines[row] = table.concat(text)
end
vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
local ns = vim.api.nvim_create_namespace('scrollback')
for _, m in ipairs(marks) do
  vim.api.nvim_buf_set_extmark(0, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
end

-- remove the command duration at the right edge of prompt lines
vim.cmd([[silent! keeppatterns %s/^❯\%(.*\S\)\?\zs\s\{3,}\d[0-9.dhms ]*s$//]])

vim.bo.undolevels = vim.go.undolevels -- undo works from here on
-- start at the last non-blank line
vim.cmd('normal! G0zb')
vim.fn.search('\\S', 'bcW')
