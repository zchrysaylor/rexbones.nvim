# rexbones.nvim

All 41 palettes from [Rex](https://www.superlogical.com/rex) packaged as 39 Neovim colorschemes built on [zenbones.nvim](https://github.com/zenbones-theme/zenbones.nvim), with optional macOS auto-sync to follow Rex's active theme.

![rexbones palette preview](assets/palettes.png)

## Requirements

- Neovim 0.10+ with `termguicolors`
- [zenbones.nvim](https://github.com/zenbones-theme/zenbones.nvim) and [lush.nvim](https://github.com/rktjmp/lush.nvim)
- macOS (only needed for `auto_sync` / `:RexbonesSync`)

## Install

### lazy.nvim

```lua
{
  'zchrysaylor/rexbones.nvim',
  dependencies = {
    'zenbones-theme/zenbones.nvim',
    'rktjmp/lush.nvim',
  },
  lazy = false,
  priority = 1000,
  config = function()
    vim.o.termguicolors = true
    vim.cmd.colorscheme 'petrolbones'
    -- Optional: follow Rex's active theme on macOS
    -- require('rexbones').setup { auto_sync = true }
  end,
}
```

### vim.pack (Neovim 0.12+)

```lua
vim.pack.add {
  'https://github.com/rktjmp/lush.nvim',
  'https://github.com/zenbones-theme/zenbones.nvim',
  'https://github.com/zchrysaylor/rexbones.nvim',
}

vim.o.termguicolors = true
vim.cmd.colorscheme 'petrolbones'
-- Optional: follow Rex's active theme on macOS
-- require('rexbones').setup { auto_sync = true }
```

## Usage

Switch themes with `:colorscheme <name>`. Single-appearance themes set `background` automatically; `merinobones` and `silverpointbones` adapt to `set background=dark` or `set background=light`.

### Following Rex (macOS)

Auto-sync is off by default—the colorschemes work standalone without calling `setup()`. To track Rex's active theme automatically, load a fallback colorscheme first and enable `auto_sync`:

```lua
vim.cmd.colorscheme 'petrolbones'
require('rexbones').setup { auto_sync = true }
```

This checks Rex's local preferences asynchronously on startup, `FocusGained`, and event-driven preference file changes in `~/Library/Preferences` (no background polling), and follows macOS light/dark appearance when Rex is set to Auto (including when `Workspace.appearance` is unset). Manually switching to another colorscheme stops tracking; run `:RexbonesSync` (or `require('rexbones').sync()`) to sync once, or call `setup { auto_sync = true }` to resume. Note that tracking reads Rex's internal `com.superlogical.rex` preference keys, which are undocumented and may change in future Rex versions.

## Configuration

Standard [zenbones.nvim](https://github.com/zenbones-theme/zenbones.nvim) options can be set globally via `vim.g.rexbones` or per colorscheme via `vim.g.<name>` before loading the theme:

```lua
-- Applies to all rexbones colorschemes
vim.g.rexbones = {
  italic_comments = false,
  -- transparent_background = true,
}

-- Overrides for a single colorscheme
vim.g.abyssalbones = {
  darkness = 'warm',
}
```

## Colorschemes

<details>
<summary>All 39 colorschemes (41 Rex palettes)</summary>

| Colorscheme | Rex theme | Appearance |
| --- | --- | --- |
| `abyssalbones` | Abyssal Trench | dark |
| `alpinebones` | Alpine Milk | light |
| `basaltbones` | Basalt Shore | dark |
| `buttercreambones` | Buttercream Diner | light |
| `cathodebones` | Cathode Amber | dark |
| `charcoalbones` | Charcoal Atelier | dark |
| `cinderbones` | Cinder Peak | dark |
| `coastalbones` | Coastal Linen | light |
| `cobaltbones` | Cobalt Foundry | dark |
| `emberbones` | Ember Hollow | dark |
| `glacierbones` | Glacier Mint | light |
| `heliotropebones` | Heliotrope Haze | dark |
| `inkbones` | Ink Meridian | dark |
| `ivorybones` | Ivory Gallery | light |
| `juniperbones` | Juniper Smoke | dark |
| `lavenderbones` | Lavender Postcard | light |
| `merinobones` | Merino Dark / Merino Light | dark / light |
| `midnightbones` | Midnight Tundra | dark |
| `mistybones` | Misty Forest | dark |
| `mossbones` | Moss Cathedral | dark |
| `neonbones` | Neon Arcade | dark |
| `newsprintbones` | Newsprint Fog | light |
| `nocturnebones` | Nocturne Rose | dark |
| `orchardbones` | Orchard Breeze | light |
| `oxbloodbones` | Oxblood Library | dark |
| `peachbones` | Peach Veranda | light |
| `petrolbones` | Petrol Lagoon | dark |
| `phosphorbones` | Phosphor Archive | dark |
| `polarbones` | Polar Aurora | dark |
| `porcelainbones` | Porcelain Morning | light |
| `saffronbones` | Saffron Nightfall | dark |
| `silverpointbones` | Silver Point Dark / Silver Point Light | dark / light |
| `sonoranbones` | Sonoran Dusk | dark |
| `staticbones` | Static Noir | dark |
| `sunlitbones` | Sunlit Parchment | light |
| `terracottabones` | Terracotta Noon | light |
| `umberbones` | Roasted Umber | dark |
| `velvetbones` | Velvet Dusk | dark |
| `whitbybones` | Whitby Bay | dark |

</details>

## License

The plugin code is licensed under MIT — see [LICENSE](LICENSE). The color palettes are extracted from [Rex](https://www.superlogical.com/rex), and `zenbones.nvim` and `lush.nvim` are separate dependencies with their own licenses.
