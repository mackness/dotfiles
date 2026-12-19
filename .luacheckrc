-- luacheck settings for the Lua in this repo. Run it with .scripts/lua-lint.
-- StyLua owns layout, so line length is not checked here.
max_line_length = false

-- Neovim runs LuaJIT and provides the `vim` global.
files["dot_config/nvim"] = {
  std = "luajit",
  globals = { "vim" },
}

-- Rex runs Lua 5.1 and provides the `rex` global.
files["dot_config/rex"] = {
  std = "lua51",
  read_globals = { "rex" },
}
