local dap = require("dap")
dap.set_log_level('TRACE')

-- Graphics
vim.api.nvim_set_hl(0, 'DebuggerBreakpoint', { ctermfg= "Red" })
vim.api.nvim_set_hl(0, 'DebuggerBreakpointLine', { special= "White", underline = true })
vim.api.nvim_set_hl(0, 'DebuggerBreakpointRejectedLine', { special= "White", underdashed = true })
vim.api.nvim_set_hl(0, 'DebuggerCurrentLine', { ctermfg = "Black", ctermbg = "Red" })
vim.fn.sign_define("DapBreakpoint", { text = "", texthl = "DebuggerBreakpoint", linehl = "DebuggerBreakpointLine", numhl = "DebuggerBreakpointLine" })
vim.fn.sign_define("DapBreakpointRejected", { text = "", texthl = "DebuggerBreakpoint", linehl = "DebuggerBreakpointRejectedLine", numhl = "DebuggerBreakpointRejectedLine" })
vim.fn.sign_define("DapStopped", { text = "▶", texthl = "White", linehl = "DebuggerCurrentLine", numhl = "" })

-- NodeJs
require("dap-vscode-js").setup({
  -- node_path = "node", -- Path of node executable. Defaults to $NODE_PATH, and then "node"
  debugger_path = "/home/quentin/.local/share/vscode-js-debug", -- Path to vscode-js-debug installation.
  -- debugger_cmd = { "js-debug-adapter" }, -- Command to use to launch the debug server. Takes precedence over `node_path` and `debugger_path`.
  adapters = { 'pwa-node', 'pwa-chrome', 'pwa-msedge', 'node-terminal', 'pwa-extensionHost' }, -- which adapters to register in nvim-dap
  -- log_file_path = "(stdpath cache)/dap_vscode_js.log" -- Path for file logging
  -- log_file_level = false -- Logging level for output to file. Set to false to disable file logging.
  -- log_console_level = vim.log.levels.ERROR -- Logging level for output to console. Set to false to disable console output.
})

for _, language in ipairs({ "typescript", "javascript" }) do
  dap.configurations[language] = {
    {
      type = "pwa-node",
      request = "launch",
      name = "Launch file",
      program = "${file}",
      cwd = "${workspaceFolder}",
    },
    {
      type = "pwa-node",
      request = "attach",
      name = "Attach",
      -- processId = require'dap.utils'.pick_process,
      cwd = "${workspaceFolder}",
    }
  }
end

-- The variables' values written at the end of their lines while debugging, any language
require("nvim-dap-virtual-text").setup({
  -- A value at each use of a variable, not only at its declaration
  all_references = true,
  -- The plugin's default display, except for a variable without a value of its own: gdb gives a struct only its
  -- fields, shown as {…} (unfold them with <leader>dv) rather than as an empty " = "
  display_callback = function(variable, _, _, _, options)
    if variable.value == "" and (variable.variablesReference or 0) == 0 then return nil end
    local value = variable.value == "" and "{…}" or variable.value:gsub("%s+", " ")
    if options.virt_text_pos == "inline" then return " = " .. value end
    return variable.name .. " = " .. value
  end,
})

-- C, with gdb, which speaks DAP itself since gdb 14
dap.adapters.gdb = {
  type = "executable",
  command = "gdb",
  args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
}

-- The folder of the nearest Makefile up from the current file, or nil
local function makefile_dir()
  local path = vim.fn.expand("%:p:h")
  while path ~= "/" do
    if vim.fn.filereadable(path .. "/Makefile") == 1 then return path end
    path = vim.fn.fnamemodify(path, ":h")
  end
  return nil
end

-- The last program debugged, from the Makefile's folder, proposed again when the current file has no main()
local last_c_program = nil

-- Which program to debug, from the Makefile's naming: a program x.c (a .c holding a main()) is built as build/x.
-- The current file, if it holds a main(); otherwise a question, pre-filled with the current module's test
-- (test/test_<name>.c) if it has one, else the last program debugged, else the main program (build/src/main).
-- The program is built first, by asking make for that file.
local function c_program()
  local dir = makefile_dir()
  if not dir then
    vim.notify("No Makefile found", vim.log.levels.ERROR)
    return dap.ABORT
  end
  local current = string.sub(vim.fn.expand("%:p"), #dir + 2)

  local program
  if vim.fn.expand("%:e") == "c" and vim.fn.search([[^\s*int\s\+main\s*(]], "nw") > 0 then
    program = "build/" .. vim.fn.fnamemodify(current, ":r")
  else
    local test = "test/test_" .. vim.fn.expand("%:t:r")
    local default = vim.fn.filereadable(dir .. "/" .. test .. ".c") == 1 and "build/" .. test
      or last_c_program or "build/src/main"
    -- Asked as a full path, so that its completion works whatever Neovim's current folder
    local answer = vim.fn.input("Program to debug: ", dir .. "/" .. default, "file")
    if answer == "" then return dap.ABORT end
    program = answer:sub(1, #dir + 1) == dir .. "/" and answer:sub(#dir + 2) or answer
  end

  local result = vim.system({ "make", "-C", dir, "--no-print-directory", program }, { text = true }):wait()
  if result.code ~= 0 then
    vim.notify("make " .. program .. " failed:\n" .. (result.stdout or "") .. (result.stderr or ""), vim.log.levels.ERROR)
    return dap.ABORT
  end
  last_c_program = program
  return dir .. "/" .. program
end

dap.configurations.c = {
  {
    name = "Debug the current program",
    type = "gdb",
    request = "launch",
    program = c_program,
    cwd = function() return makefile_dir() or vim.fn.getcwd() end,
    -- LeakSanitizer cannot work under a debugger (both use ptrace): without this, the program ends on its fatal error
    env = { ASAN_OPTIONS = "detect_leaks=0" },
    stopAtBeginningOfMainSubprogram = false,
  },
}

-- Go
require('dap-go').setup({})

-- This invalidates the require cache; meaning live sourcing of init.vim will also resource this file
return false
