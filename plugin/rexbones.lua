if vim.g.loaded_rexbones then
  return
end
vim.g.loaded_rexbones = true

vim.api.nvim_create_user_command('RexbonesSync', function()
  if not require('rexbones').sync() then
    vim.notify('rexbones: Rex sync is only supported on macOS', vim.log.levels.WARN)
  end
end, { desc = 'Sync colorscheme with Rex' })
