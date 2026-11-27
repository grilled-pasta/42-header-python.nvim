---@tag 42header.header

---@brief [[
---
---This module manages the header.
---
---@brief ]]

local M = {}
local config = require "42pyheader.config"
local SHEBANG = "#!/usr/bin/env python"

---Get username.
---@return string|nil
function M.user()
  return config.opts.user
end

---Get email.
---@return string|nil
function M.email()
  return config.opts.mail
end

function M.has_shebang()
  local first_line = vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]
  return first_line == SHEBANG
end

---Get left and right comment symbols from the buffer.
---@return string, string
function M.comment_symbols()
  local str = vim.api.nvim_buf_get_option(0, "commentstring")

  if vim.tbl_contains({ "c", "cc", "cpp", "cxx", "tpp" }, vim.bo.filetype) then
    str = "/* %s */"
  elseif vim.bo.filetype == "python" then
	  str = "# %s"
  end

  -- Checks the buffer has a valid commentstring.
  if str:find "%%s" then
    local left, right = str:match "(.*)%%s(.*)"

    if right == "" then
      right = left
    end

    return vim.trim(left), vim.trim(right)
  end

  return "#", "#" -- Default comment symbols.
end

---Generate a formatted text line for the header.
---@param text string: The text to include in the line.
---@param ascii string: The ASCII art for the line.
---@return string: The formatted header line.
function M.gen_line(text, ascii)
  local max_length = config.opts.length - config.opts.margin * 2 - #ascii

  text = (text):sub(1, max_length)

  local left, right = M.comment_symbols()
  local left_margin = (" "):rep(config.opts.margin - #left)
  local right_margin = (" "):rep(config.opts.margin - #right)
  local spaces = (" "):rep(max_length - #text)

  return left .. left_margin .. text .. spaces .. ascii .. right_margin .. right
end

---Generate a complete header.
---@return table: A table containing all lines of header.
function M.gen_header(shebang)
  local ascii = config.opts.asciiart
  local left, right = M.comment_symbols()
  local fill_line = left .. " " .. string.rep("*", config.opts.length - #left - #right - 2) .. " " .. right
  local empty_line = M.gen_line("", "")
  local date = os.date "%Y/%m/%d %H:%M:%S"

  local header = {
    fill_line,
    empty_line,
    M.gen_line("", ascii[1]),
    M.gen_line(vim.fn.expand "%:t", ascii[2]),
    M.gen_line("", ascii[3]),
    M.gen_line("By: " .. M.user() .. " <" .. M.email() .. ">", ascii[4]),
    M.gen_line("", ascii[5]),
    M.gen_line("Created: " .. date .. " by " .. M.user(), ascii[6]),
    M.gen_line("Updated: " .. date .. " by " .. M.user(), ascii[7]),
    empty_line,
    fill_line,
  }

  if shebang then
	  table.insert(header, 1, SHEBANG)
  end

  return header
end

---Checks if there is a valid header in the current buffer.
---@param header table: The header to compare with the contents of the existing buffer.
---@return boolean: `true` if the header exists, `false` otherwise.
function M.has_header(header)
  local lines = vim.api.nvim_buf_get_lines(0, 0, 13, false)

  local expected_offset = header[1] == SHEBANG and 1 or 0
  local existing_offset = M.has_shebang() and 1 or 0

  -- Immutable lines that are used for checking.
  for _, v in ipairs({ 1, 2, 3, 10, 11 }) do
    if header[v + expected_offset] ~= lines[v + existing_offset] then
      return false
    end
  end

  return true
end

---Insert a header into the current buffer.
---@param header table: The header to insert.
function M.insert_header(header)
  if not vim.api.nvim_buf_get_option(0, "modifiable") then
    vim.notify("The current buffer cannot be modified.", vim.log.levels.WARN, { title = "42 Header" })
    return
  end
  
  local existing_shebang = M.has_shebang()

  -- Remove the existing shebang before inserting the new header.
  if existing_shebang then
    vim.api.nvim_buf_set_lines(0, 0, 1, false, {})
  end

  -- Add an empty line between the header and existing content.
  if vim.api.nvim_buf_line_count(0) > 0 then
    table.insert(header, "")
  end

  vim.api.nvim_buf_set_lines(0, 0, 0, false, header)
end

---Update an existing header in the current buffer.
---@param header table: Header to override the current one.
function M.update_header(header)
  local existing_offset = M.has_shebang() and 1 or 0
  local expected_offset = header[1] == SHEBANG and 1 or 0

  local immutable = { 6, 8 }

  -- Copies immutable lines from existing header to updated header.
  for _, value in ipairs(immutable) do
    header[value + expected_offset] = 
		vim.api.nvim_buf_get_lines(
			0,
			value - 1 + existing_offset,
			value + existing_offset,
			false
		)[1]
  end

  vim.api.nvim_buf_set_lines(
	  0,
	  0,
	  11 + existing_offset,
	  false,
	  header
  )
end

---Inserts or updates the header in the current buffer.
function M.stdheader(shebang)
  if shebang == nil then
    shebang = M.has_shebang()
  end

  local header = M.gen_header(shebang)

  if not M.has_header(header) then
    M.insert_header(header)
  else
    M.update_header(header)
  end
end

return M
