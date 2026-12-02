local function get_file_name()
  return vim.api.nvim_buf_get_name(0)
end

local severities = {
  error = vim.diagnostic.severity.ERROR,
  warning = vim.diagnostic.severity.WARN,
  info = vim.diagnostic.severity.INFO,
}

-- rumdl 0.2.52 moved the findings for stdin input from stderr to stdout
local function get_stream()
  local ok, output = pcall(vim.fn.system, { "rumdl", "--version" })
  if ok and vim.v.shell_error == 0 then
    local version = vim.version.parse(vim.trim(output), { strict = false })
    if version and vim.version.lt(version, "0.2.52") then
      return "stderr"
    end
  end
  return "stdout"
end

return {
  cmd = "rumdl",
  args = { "check", "--stdin-filename", get_file_name, "--output", "json", "-" },
  stdin = true,
  stream = get_stream(),
  ignore_exitcode = true,
  parser = function(output)
    local decoded = vim.json.decode(output)
    local diagnostics = {}

    for _, item in ipairs(decoded) do
      table.insert(diagnostics, {
        lnum = item.line - 1,
        col = item.column - 1,
        severity = assert(severities[item.severity], "missing mapping for severity " .. item.severity),
        message = item.message,
        source = "rumdl",
        code = item.rule,
      })
    end

    return diagnostics
  end,
}
