require "nvchad.options"

local options = {
  number = true,
  relativenumber = true,
  cursorline = true,
  wrap = false,
  tabstop = 2,
  shiftwidth = 2,
  softtabstop = 2,
  expandtab = true,
  clipboard = "unnamedplus"
}

for k, v in pairs(options) do
  vim.opt[k] = v
end

vim.opt.iskeyword:remove("_")

-- Hide diagnostic virtual text in insert mode (without disabling the diagnostic engine)
vim.api.nvim_create_autocmd("InsertEnter", {
  callback = function()
    vim.diagnostic.config({ virtual_text = false, signs = false, underline = false })
  end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
  callback = function()
    vim.defer_fn(function()
      vim.diagnostic.config({ virtual_text = true, signs = true, underline = true })
    end, 100)
  end,
})
