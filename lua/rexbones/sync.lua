local M = {}
local domain = 'com.superlogical.rex'
local group, pending
local enabled, applying, rerun, rerun_notify = false, false, false, false
local themes = {}

for name, variants in pairs(require 'rexbones.themes') do
  for background, id in pairs(variants) do
    themes[id] = { name = name, background = background }
  end
end

local function stop()
  enabled = false
  rerun = false
  rerun_notify = false
  if pending and pending.process then
    pending.process:kill(15)
  end
  pending = nil
  if group then
    vim.api.nvim_clear_autocmds { group = group }
  end
end

local function apply_theme(theme)
  if not theme or (vim.g.colors_name == theme.name and vim.o.background == theme.background) then
    return
  end

  local prev_colors = vim.g.colors_name
  local prev_bg = vim.o.background
  applying = true
  local ok, err = pcall(function()
    if prev_colors == theme.name then
      vim.o.background = theme.background
    else
      if prev_bg ~= theme.background then
        vim.g.colors_name = nil
        vim.o.background = theme.background
      end
      vim.cmd.colorscheme(theme.name)
    end
  end)

  if not ok then
    if prev_colors then
      if vim.o.background ~= prev_bg then
        vim.g.colors_name = nil
        vim.o.background = prev_bg
      end
      local restored = pcall(vim.cmd.colorscheme, prev_colors)
      if not restored then
        vim.g.colors_name = prev_colors
      end
    elseif vim.o.background ~= prev_bg then
      vim.o.background = prev_bg
    end
    applying = false
    vim.notify('rexbones: ' .. tostring(err), vim.log.levels.ERROR)
    return
  end

  applying = false
end

local function start_query(notify)
  local query = {}
  pending = query

  local function finish()
    if pending == query then
      pending = nil
    end
    if rerun and not pending then
      local next_notify = rerun_notify
      rerun = false
      rerun_notify = false
      start_query(next_notify)
    end
  end

  local function read(preferences, key, callback)
    local ok, process = pcall(vim.system, { '/usr/bin/defaults', 'read', preferences, key }, { text = true, timeout = 1000 }, function(result)
      vim.schedule(function()
        if pending == query then
          callback(result.code == 0 and vim.trim(result.stdout) or nil, result.code)
        end
      end)
    end)
    if not ok then
      rerun = false
      rerun_notify = false
      pending = nil
      vim.notify('rexbones: failed to read Rex preferences: ' .. tostring(process), vim.log.levels.WARN)
      return
    end
    query.process = process
  end

  local function load(background)
    read(domain, 'Workspace.' .. background .. 'ThemeID', function(id)
      pending = nil
      local theme = id and themes[id]
      if theme then
        apply_theme(theme)
      elseif notify then
        if id and id ~= '' then
          vim.notify(('rexbones: unknown Rex theme %q'):format(id), vim.log.levels.WARN)
        else
          vim.notify('rexbones: could not read Rex theme preference', vim.log.levels.WARN)
        end
      end
      finish()
    end)
  end

  read(domain, 'Workspace.appearance', function(appearance)
    if appearance == 'dark' or appearance == 'light' then
      load(appearance)
    elseif appearance and appearance ~= '' then
      -- Auto follows macOS. AppleInterfaceStyle is absent in light mode.
      read('-g', 'AppleInterfaceStyle', function(style, code)
        if code == 0 or code == 1 then
          load(style == 'Dark' and 'dark' or 'light')
        else
          if notify then
            vim.notify('rexbones: failed to read macOS appearance', vim.log.levels.WARN)
          end
          finish()
        end
      end)
    else
      if notify then
        vim.notify('rexbones: could not read Rex preferences', vim.log.levels.WARN)
      end
      finish()
    end
  end)
end

local function trigger(coalesce, notify)
  if pending then
    if coalesce then
      rerun = true
      rerun_notify = rerun_notify or notify == true
    end
    return
  end
  start_query(notify == true)
end

function M.sync()
  if vim.fn.has 'mac' ~= 1 then
    return false
  end
  trigger(true, true)
  return true
end

function M.setup(auto_sync)
  stop()
  if not auto_sync or vim.fn.has 'mac' ~= 1 then
    return
  end
  enabled = true
  group = vim.api.nvim_create_augroup('rexbones-sync', { clear = true })
  vim.api.nvim_create_autocmd({ 'VimEnter', 'UIEnter' }, {
    group = group,
    callback = function()
      if enabled then
        trigger(false)
      end
    end,
  })
  vim.api.nvim_create_autocmd('FocusGained', {
    group = group,
    callback = function()
      if enabled then
        trigger(true)
      end
    end,
  })
  vim.api.nvim_create_autocmd('ColorSchemePre', {
    group = group,
    callback = function()
      if not applying then
        stop()
      end
    end,
  })
  vim.api.nvim_create_autocmd('VimLeavePre', { group = group, callback = stop })
  vim.schedule(function()
    if enabled then
      trigger(false)
    end
  end)
end

return M
