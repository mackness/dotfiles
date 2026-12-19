-- Project sessions, modelled on sesh: pick a directory, land in a session there
-- with nvim above claude. Picking a .bare-layout repo root (~/dev/<repo>) asks
-- for a branch and creates its worktree first.

local home = os.getenv("HOME")
local shell = "com.superlogical.terminal.shell"

-- The Rex server runs with the system's bare PATH, not a login shell's, so
-- point rex.exec at Homebrew (zoxide) and ~/.local/bin (git-worktree-get).
local path = "/opt/homebrew/bin:" .. home .. "/.local/bin:" .. (os.getenv("PATH") or "/usr/bin:/bin")
local function exec(argv, opts)
  opts = opts or {}
  opts.env = { PATH = path }
  return rex.exec(argv, opts)
end

-- stdout of a command as a list of lines; empty if it failed
local function lines(argv, opts)
  local out = {}
  local r = exec(argv, opts)
  if r and r.ok then
    for line in r.stdout:gmatch("[^\n]+") do out[#out + 1] = line end
  end
  return out
end

local function basename(path) return path:match("([^/]+)$") end
local function parent(path) return path:match("^(.*)/[^/]+$") end
local function tilde(path)
  if path:sub(1, #home) == home then return "~" .. path:sub(#home + 1) end
  return path
end

local function exists(path)
  local f = io.open(path)
  if f then f:close() end
  return f ~= nil
end

local function is_bare_root(dir) return exists(dir .. "/.bare/HEAD") end

-- <repo>/<worktree> inside a .bare-layout repo (as sesh names them), else the directory name
local function session_name(dir)
  local up = parent(dir)
  if up and is_bare_root(up) then return basename(up) .. "/" .. basename(dir) end
  return basename(dir)
end

local function pick_dir()
  local roots = lines({ "sh", "-c", 'for d in "$HOME"/dev/*/.bare; do [ -d "$d" ] && dirname "$d"; done' })
  local is_root = {}
  for _, root in ipairs(roots) do is_root[root] = true end

  local items = {}
  for _, dir in ipairs(lines({ "zoxide", "query", "-l" })) do
    if #items + #roots >= 2000 then break end -- rex.ui.pick's limit
    if not is_root[dir] then
      items[#items + 1] = { id = dir, title = session_name(dir), subtitle = tilde(dir), icon = "folder" }
    end
  end
  for _, root in ipairs(roots) do
    items[#items + 1] = { id = root, title = "New worktree in " .. basename(root), subtitle = tilde(root), icon = "plus" }
  end

  local dir = rex.ui.pick{
    title       = "Open project session",
    placeholder = "Filter directories, or type a path",
    items       = items,
    allow_other = true,
  }
  if type(dir) == "table" then dir = dir.text end
  return dir
end

local function pick_branch(root)
  -- Best effort, so the list isn't stale
  exec({ "git", "fetch", "--quiet", "origin" }, { cwd = root, timeout = 10 })
  local items = {}
  for _, branch in ipairs(lines({ "git", "for-each-ref", "--format=%(refname:lstrip=3)", "refs/remotes/origin" }, { cwd = root })) do
    if branch ~= "HEAD" then items[#items + 1] = { id = branch, icon = "branch" } end
  end

  local branch = rex.ui.pick{
    title       = "New worktree in " .. basename(root),
    placeholder = "Pick a branch, or type a new name",
    items       = items,
    allow_other = true,
  }
  if type(branch) == "table" then branch = branch.text end
  return branch
end

-- The worktree for <branch> in the repo at <root>, created if needed
local function worktree(root, branch)
  local name = branch:gsub("/", "-")
  local r, err = exec({ "git-worktree-get", name, branch }, { cwd = root })
  if not r then error(err, 0) end
  if not r.ok then error(r.stderr, 0) end
  return (r.stdout:gsub("%s+$", ""))
end

-- The ID of the session for <dir>, created if there isn't one yet
local function session_for(dir)
  local label = session_name(dir)
  local list = rex.call("session.list")
  for _, s in ipairs(list and list.sessions or {}) do
    if s.label == label then return s.session_id end
  end

  -- Same layout as sesh's default_session: nvim (top 60%) above claude. Typed at
  -- a shell prompt, so the `cc` alias works and quitting either leaves a shell.
  local function term(input)
    return rex.layout.block{ flavor = shell, options = { cwd = dir, initial_input = input .. "\n" } }
  end
  local created, err = rex.call("session.create", {
    label = label,
    initial_windows = { { layout = rex.layout.vertical(0.6, term("nvim ."), term("cc")) } },
  })
  if not created then error(err, 0) end
  exec({ "zoxide", "add", dir }) -- so new worktrees show up in the picker
  return created.session_id
end

rex.action{
  name  = "project_session",
  title = "Open Project Session…",
  args  = { dir = "string?", branch = "string?" },
  run   = function(ctx, args)
    local dir = args.dir or pick_dir()
    if not dir then return end
    dir = dir:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^~", home):gsub("(.)/+$", "%1")
    if dir == "" then return end

    if is_bare_root(dir) then
      local branch = args.branch or pick_branch(dir)
      if not branch or branch:match("^%s*$") then return end
      dir = worktree(dir, (branch:gsub("^%s+", ""):gsub("%s+$", "")))
    elseif not exists(dir .. "/.") then
      error("project_session: no such directory: " .. dir, 0)
    end

    local session_id = session_for(dir)
    if ctx.client_id then rex.client.queue("session.select", { session_id = session_id }) end
    return { session_id = session_id, dir = dir }
  end,
}
