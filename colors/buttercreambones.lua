if not package.loaded.rexbones and #vim.api.nvim_get_runtime_file('lua/rexbones/init.lua', false) == 0 then
  vim.opt.runtimepath:append(vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h'))
end

require('rexbones').apply 'buttercreambones'
