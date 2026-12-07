std = "lua54"
read_globals = { "reaper" }
exclude_files = {
  "tests/luaunit.lua",
  -- Toolchains installed into the workspace by leafo/gh-actions-lua and leafo/gh-actions-luarocks in CI
  ".lua/**",
  ".luarocks/**",
}
max_line_length = false

files["tests/"] = {
  -- Tests install the fake REAPER API as the global "reaper"
  globals = { "reaper" },
  -- luaunit discovers test classes as top-level globals
  allow_defined_top = true,
  -- fake_reaper.lua keeps full API signatures for documentation
  unused_args = false,
}
