local config = require "42pyheader.config"
local utils = require "42pyheader.utils.header"

local M = {}

function M.setup(opts)
  local custom = vim.api.nvim_create_augroup("custom_header_group", {})

  config.set(opts)
  vim.api.nvim_create_user_command("Pyheader", function(opts)
    local arg = opts.args

	if arg ~= "" and arg ~= "true" and arg ~= "false" then
		vim.notify(
			"Usage: :Pyheader [true|false]",
			vim.log.levels.ERROR,
			{ title = "42 Header"}
		)
		return
	end

	local shebang = nil

	if arg == "true" then
		shebang = true
	elseif arg == "false" then
		shebang = false
	end

	utils.stdheader(shebang)
  end, {
	nargs = "?",
	complete = function()
		return { "true", "false" }
	end,
  })

  if config.opts.auto_update == true then
    vim.api.nvim_create_autocmd("BufWritePre", {
      nested = true,
      group = custom,
      callback = function()
		local header = utils.gen_header(utils.has_shebang())

        if utils.has_header(header) then
          utils.update_header(header)
        end
      end,
    })
  end

  if config.opts.default_map == true then
    vim.keymap.set("n", "<F1>", ":Pyheader<CR>", { silent = true, noremap = true })
  end
end

return M
