-- Build the treesitter parsers listed in lua/plugins/init.lua and wait for them.
-- Run headless by the bootstrap scripts; needs tree-sitter-cli and a C compiler.
-- Exits non-zero if any parser is missing afterwards.
local ok, err = pcall(function()
  require("lazy").load { plugins = { "nvim-treesitter" } }
  local plugin = require("lazy.core.config").plugins["nvim-treesitter"]
  local langs = require("lazy.core.plugin").values(plugin, "opts", false).ensure_installed

  require("nvim-treesitter").install(langs):wait(600000)

  local failed = vim.tbl_filter(function(lang)
    return not vim.treesitter.language.add(lang)
  end, langs)
  if #failed > 0 then
    error("parsers not installed: " .. table.concat(failed, ", "), 0)
  end
  io.write("\nparsers ok: " .. table.concat(langs, ", ") .. "\n")
end)

if not ok then
  io.stderr:write("\n" .. tostring(err) .. "\n")
  vim.cmd "cquit 1"
end
vim.cmd "qall!"
