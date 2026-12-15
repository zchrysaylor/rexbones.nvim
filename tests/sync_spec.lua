-- Headless unit tests for lua/rexbones/sync.lua.
-- Run with: nvim --headless -u NONE -l tests/sync_spec.lua

local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')
vim.opt.runtimepath:prepend(root)

local passed, failed = 0, 0

local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print('PASS: ' .. name)
  else
    failed = failed + 1
    print('FAIL: ' .. name .. ' -> ' .. tostring(err))
  end
end

local function assert_eq(actual, expected, msg)
  if actual ~= expected then
    error(('%s: expected %q, got %q'):format(msg or 'assertion failed', tostring(expected), tostring(actual)), 2)
  end
end

local function with_mocks(defaults_responses, fn)
  local orig_system = vim.system
  local orig_notify = vim.notify
  local orig_colorscheme = vim.cmd.colorscheme
  local orig_has = vim.fn.has
  local orig_new_fs_event = vim.uv.new_fs_event

  local calls = {}
  local notifications = {}
  local applied = {}
  local watchers = {}

  vim.uv.new_fs_event = function()
    local w = {
      started_path = nil,
      callback = nil,
      stopped = false,
      closed = false,
    }
    function w:start(path, _, cb)
      self.started_path = path
      self.callback = cb
      return true
    end
    function w:stop()
      self.stopped = true
    end
    function w:is_closing()
      return self.closed
    end
    function w:close()
      self.closed = true
    end
    table.insert(watchers, w)
    return w
  end

  vim.fn.has = function(feat)
    if feat == 'mac' then
      return 1
    end
    return orig_has(feat)
  end

  vim.notify = function(msg, level)
    if type(msg) == 'string' and vim.startswith(msg, 'rexbones:') then
      table.insert(notifications, { msg = msg, level = level })
    end
  end

  vim.cmd.colorscheme = function(name)
    table.insert(applied, { name = name, background = vim.o.background })
    vim.g.colors_name = name
  end

  vim.system = function(cmd, _, on_exit)
    local domain = cmd[3]
    local key = cmd[4]
    local lookup = domain .. ':' .. key
    table.insert(calls, lookup)
    local resp = defaults_responses[lookup] or { code = 1, stdout = '', stderr = '' }
    vim.schedule(function()
      on_exit(resp)
    end)
    return { kill = function() end }
  end

  local orig_rexbones = package.loaded['rexbones']
  package.loaded['rexbones'] = { apply = function() end }
  package.loaded['rexbones.sync'] = nil
  vim.g.colors_name = nil
  vim.o.background = 'dark'

  local sync = require 'rexbones.sync'
  local ok, err = pcall(fn, sync, calls, notifications, applied, watchers)

  pcall(sync.setup, false)
  vim.uv.new_fs_event = orig_new_fs_event
  vim.system = orig_system
  vim.notify = orig_notify
  vim.cmd.colorscheme = orig_colorscheme
  vim.fn.has = orig_has
  package.loaded['rexbones.sync'] = nil
  package.loaded['rexbones'] = orig_rexbones

  if not ok then
    error(err, 0)
  end
end

local function flush(ms)
  vim.wait(ms or 100, function()
    return false
  end, 10)
end

test('missing Workspace.appearance (code 1) falls back to Auto -> macOS Dark', function()
  with_mocks({
    ['com.superlogical.rex:Workspace.appearance'] = { code = 1, stdout = '' },
    ['-g:AppleInterfaceStyle'] = { code = 0, stdout = 'Dark\n' },
    ['com.superlogical.rex:Workspace.darkThemeID'] = { code = 0, stdout = 'petrol-lagoon\n' },
  }, function(sync, calls, notifications, applied)
    sync.sync()
    flush()
    assert_eq(#notifications, 0, 'notifications: ' .. vim.inspect(notifications))
    assert_eq(#applied, 1, 'colorscheme calls')
    assert_eq(applied[1].name, 'petrolbones', 'colorscheme')
    assert_eq(applied[1].background, 'dark', 'background')
    assert_eq(calls[2], '-g:AppleInterfaceStyle', 'queried AppleInterfaceStyle')
  end)
end)

test('missing Workspace.appearance (code 1) falls back to Auto -> macOS Light', function()
  with_mocks({
    ['com.superlogical.rex:Workspace.appearance'] = { code = 1, stdout = '' },
    ['-g:AppleInterfaceStyle'] = { code = 1, stdout = '' },
    ['com.superlogical.rex:Workspace.lightThemeID'] = { code = 0, stdout = 'merino-light\n' },
  }, function(sync, _, notifications, applied)
    sync.sync()
    flush()
    assert_eq(#notifications, 0, 'notifications: ' .. vim.inspect(notifications))
    assert_eq(#applied, 1, 'colorscheme calls')
    assert_eq(applied[1].name, 'merinobones', 'colorscheme')
    assert_eq(applied[1].background, 'light', 'background')
  end)
end)

test('explicit dark appearance bypasses AppleInterfaceStyle', function()
  with_mocks({
    ['com.superlogical.rex:Workspace.appearance'] = { code = 0, stdout = 'dark\n' },
    ['com.superlogical.rex:Workspace.darkThemeID'] = { code = 0, stdout = 'abyssal-trench\n' },
  }, function(sync, calls, notifications, applied)
    sync.sync()
    flush()
    assert_eq(#notifications, 0, 'notifications: ' .. vim.inspect(notifications))
    assert_eq(#calls, 2, 'only 2 defaults reads')
    assert_eq(applied[1].name, 'abyssalbones', 'colorscheme')
  end)
end)

test('missing Rex domain notifies cleanly on manual sync', function()
  with_mocks({
    ['com.superlogical.rex:Workspace.appearance'] = { code = 1, stdout = '' },
    ['-g:AppleInterfaceStyle'] = { code = 0, stdout = 'Dark\n' },
    ['com.superlogical.rex:Workspace.darkThemeID'] = { code = 1, stdout = '' },
  }, function(sync, _, notifications, applied)
    sync.sync()
    flush()
    assert_eq(#applied, 0, 'no colorscheme applied')
    assert_eq(#notifications, 1, 'one warning')
    assert_eq(notifications[1].msg, 'rexbones: could not read Rex theme preference', 'warning message')
  end)
end)

test('unexpected defaults error (code 124) notifies on manual sync', function()
  with_mocks({
    ['com.superlogical.rex:Workspace.appearance'] = { code = 124, stdout = '' },
  }, function(sync, _, notifications, applied)
    sync.sync()
    flush()
    assert_eq(#applied, 0, 'no colorscheme applied')
    assert_eq(#notifications, 1, 'one warning')
    assert_eq(notifications[1].msg, 'rexbones: could not read Rex preferences', 'warning message')
  end)
end)

test('fs_event watches ~/Library/Preferences and syncs on Rex plist change', function()
  local responses = {
    ['com.superlogical.rex:Workspace.appearance'] = { code = 1, stdout = '' },
    ['-g:AppleInterfaceStyle'] = { code = 0, stdout = 'Dark\n' },
    ['com.superlogical.rex:Workspace.darkThemeID'] = { code = 0, stdout = 'merino-dark\n' },
  }
  with_mocks(responses, function(sync, _, _, applied, watchers)
    sync.setup(true)
    flush()
    assert_eq(#watchers, 1, 'started one fs_event watcher')
    assert_eq(watchers[1].started_path, vim.fs.joinpath(vim.env.HOME, 'Library', 'Preferences'), 'watched dir')
    assert_eq(applied[#applied].name, 'merinobones', 'initial theme')

    responses['com.superlogical.rex:Workspace.darkThemeID'] = { code = 0, stdout = 'petrol-lagoon\n' }
    watchers[1].callback(nil, 'com.superlogical.rex.plist')
    flush(180)
    assert_eq(applied[#applied].name, 'petrolbones', 'updated theme from Rex plist event')
  end)
end)

test('fs_event syncs on .GlobalPreferences.plist change and ignores unrelated or nil filenames', function()
  local responses = {
    ['com.superlogical.rex:Workspace.appearance'] = { code = 1, stdout = '' },
    ['-g:AppleInterfaceStyle'] = { code = 0, stdout = 'Dark\n' },
    ['com.superlogical.rex:Workspace.darkThemeID'] = { code = 0, stdout = 'merino-dark\n' },
    ['com.superlogical.rex:Workspace.lightThemeID'] = { code = 0, stdout = 'merino-light\n' },
  }
  with_mocks(responses, function(sync, calls, _, applied, watchers)
    sync.setup(true)
    flush()
    local baseline_calls = #calls

    watchers[1].callback(nil, nil)
    watchers[1].callback(nil, 'com.apple.finder.plist')
    flush(180)
    assert_eq(#calls, baseline_calls, 'unrelated/nil events ignored')

    responses['-g:AppleInterfaceStyle'] = { code = 1, stdout = '' }
    watchers[1].callback(nil, '.GlobalPreferences.plist')
    watchers[1].callback(nil, '.GlobalPreferences.plist')
    watchers[1].callback(nil, '.GlobalPreferences.plist')
    flush(180)
    assert_eq(vim.o.background, 'light', 'switched to light mode')
    assert_eq(#calls - baseline_calls, 3, 'debounced burst to one sync (3 defaults reads)')
  end)
end)

test('manual ColorSchemePre stops and closes watcher cleanly', function()
  with_mocks({
    ['com.superlogical.rex:Workspace.appearance'] = { code = 0, stdout = 'dark\n' },
    ['com.superlogical.rex:Workspace.darkThemeID'] = { code = 0, stdout = 'merino-dark\n' },
  }, function(sync, _, _, _, watchers)
    sync.setup(true)
    flush()
    assert_eq(watchers[1].closed, false, 'watcher active')

    vim.api.nvim_exec_autocmds('ColorSchemePre', { modeline = false })
    assert_eq(watchers[1].stopped, true, 'watcher stopped')
    assert_eq(watchers[1].closed, true, 'watcher closed')

    -- Calling setup(false) again must not error on already-closed handle
    sync.setup(false)
  end)
end)

print(('Summary: %d passed, %d failed'):format(passed, failed))
if failed > 0 then
  vim.cmd 'cquit 1'
end
