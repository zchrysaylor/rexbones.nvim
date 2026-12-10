local M = {}

local function require_dep(mod, repo)
  local ok, result = pcall(require, mod)
  if not ok then
    error(('rexbones: missing dependency %q (%s)'):format(mod, repo), 0)
  end
  return result
end

local function resolve_config(specs_gen, name, background)
  local shared = specs_gen.get_global_config('rexbones', background)
  local own = specs_gen.get_global_config(name, background)
  if type(shared) ~= 'table' or vim.tbl_isempty(shared) then
    return own
  end
  if type(own) ~= 'table' or vim.tbl_isempty(own) then
    return shared
  end
  return vim.tbl_extend('force', shared, own)
end

local function ensure_command()
  if not vim.g.loaded_rexbones then
    vim.cmd.runtime 'plugin/rexbones.lua'
  end
end

function M.setup(opts)
  assert(opts == nil or type(opts) == 'table', 'rexbones: opts must be a table')
  opts = opts or {}
  assert(opts.auto_sync == nil or type(opts.auto_sync) == 'boolean', 'rexbones: auto_sync must be a boolean')
  ensure_command()
  if opts.auto_sync or package.loaded['rexbones.sync'] then
    require('rexbones.sync').setup(opts.auto_sync == true)
  end
end

function M.sync()
  ensure_command()
  return require('rexbones.sync').sync()
end

function M.apply(name)
  ensure_command()
  local lush = require_dep('lush', 'rktjmp/lush.nvim')
  local specs_gen = require_dep('zenbones.specs', 'zenbones-theme/zenbones.nvim')
  local term = require_dep('zenbones.term', 'zenbones-theme/zenbones.nvim')

  if not require('rexbones.themes')[name] then
    error('rexbones: unknown colorscheme ' .. tostring(name), 0)
  end
  local palettes = require('rexbones.palettes.' .. name)

  local background = vim.o.background
  if not palettes[background] then
    background = palettes.dark and 'dark' or 'light'
  end
  local p = palettes[background]

  vim.cmd 'highlight clear'
  vim.g.colors_name = name
  vim.o.background = background

  local config = resolve_config(specs_gen, name, background)
  local specs = specs_gen.generate(p, background, config)

  local extended = lush.extends({ specs }).with(function()
    return {
      FloatBorder { specs.FloatBorder, fg = p.bg1 },
      helpHyperTextJump { fg = p.leaf },
      helpOption { helpHyperTextJump },
      markdownUrl { helpHyperTextJump },
    }
  end)

  lush(extended, { force_clean = false })
  term.apply_colors(p)
end

return M
