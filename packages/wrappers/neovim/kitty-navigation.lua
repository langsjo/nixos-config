-- ctrl+hjkl moves between nvim windows, and at the edge on to the neighbouring kitty window.
-- kitty's own ctrl+hjkl maps pass the keys through to nvim while the IS_VIM user var is true.

-- Sets the user var with an escape code: `kitten @ set-user-vars` would block startup on a process.
local function set_is_vim(value)
  vim.api.nvim_ui_send(('\27]1337;SetUserVar=IS_VIM=%s\7'):format(vim.base64.encode(value)))
end
set_is_vim('true')
vim.api.nvim_create_autocmd({ 'VimLeavePre', 'VimSuspend' }, {
  callback = function() set_is_vim('false') end,
})
vim.api.nvim_create_autocmd('VimResume', {
  callback = function() set_is_vim('true') end,
})

local function kitten(args, on_exit)
  return vim.system(vim.list_extend({ 'kitten', '@' }, args), { text = true }, on_exit)
end

local function focus_kitty_neighbor(direction)
  kitten({ 'ls', '--match', 'id:' .. vim.env.KITTY_WINDOW_ID }, function(ls)
    local ok, os_windows = pcall(vim.json.decode, ls.stdout or '')
    -- In the stack layout the neighbours are hidden windows, so stay in nvim.
    if not ok or os_windows[1].tabs[1].layout == 'stack' then
      return
    end
    kitten({ 'focus-window', '--match', 'neighbor:' .. direction })
  end)
end

for key, direction in pairs({ h = 'left', j = 'bottom', k = 'top', l = 'right' }) do
  vim.keymap.set('n', '<C-' .. key .. '>', function()
    local win = vim.api.nvim_get_current_win()
    local ok, err = pcall(vim.cmd.wincmd, key)
    if not ok then
      vim.notify(err, vim.log.levels.ERROR)
    elseif vim.api.nvim_get_current_win() == win and vim.env.KITTY_WINDOW_ID then
      focus_kitty_neighbor(direction)
    end
  end, { desc = 'Go to the window ' .. direction })
end
