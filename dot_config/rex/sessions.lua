-- Project sessions for Rex, modelled on sesh.
--
-- Defines one action, project_session ("Open Project Session…"): pick a
-- directory and land in a Rex session there, with nvim above claude.
--
-- How to run it
--   ctrl+space shift+p                                  (bound in bindings.lua)
--   "Open Project Session…" in the command palette
--   rex do project_session dir=<path> [branch=<name or PR number>]
--
-- The directory picker lists, in this order:
--   1. directories that already have a session, marked "open"
--   2. every other directory zoxide knows, most used first
--   3. worktrees of the .bare-layout repos under ~/dev that zoxide hasn't seen
--   4. "New worktree in <repo>" for each .bare-layout repo under ~/dev
--      (~/dev/<repo>/{.bare,<worktree>/}, as git-get creates them)
--   A path can also be typed in.
--
-- Choosing a directory
--   If a session with its name is already open, that session is shown.
--   Otherwise a new one is created: nvim on top (60%), claude below, both
--   started in that directory. Sessions are named as sesh names them:
--   <repo>/<worktree> inside a .bare-layout repo, otherwise the directory name.
--
-- Choosing "New worktree in <repo>"
--   A second picker lists the repo's open pull requests, then its remote
--   branches. Typing a name that isn't listed creates a new branch, and typing
--   a number (12 or #12) means that pull request. The worktree is created at
--   <repo>/<branch>, with "/" in the branch name turned into "-", and a session
--   opens in it. If the branch is already checked out, that worktree is used.
--   A pull request from a fork is checked out as a local branch pr-<number>.
--
-- What it relies on
--   zoxide                             the directory list
--   git-worktree-get, git-worktree-pr  create the worktrees (~/.local/bin,
--                                      shared with the wt and wt-pr commands)
--   gh                                 lists and looks up pull requests; it
--                                      must be signed in for the repo's host
--   The cc alias                       starts claude in the lower pane

local home = os.getenv("HOME")

-- Commands --------------------------------------------------------------------

-- The Rex server runs with the system's bare PATH, not a login shell's, so add
-- Homebrew (zoxide, gh) and ~/.local/bin (git-worktree-get, git-worktree-pr).
local exec_path = "/opt/homebrew/bin:" .. home .. "/.local/bin:" .. os.getenv("PATH")

local function exec(argv, opts)
  opts = opts or {}
  opts.env = { PATH = exec_path }
  return rex.exec(argv, opts)
end

-- A command's output as a list of lines. Empty if the command failed.
local function lines(argv, opts)
  local result = exec(argv, opts)
  local out = {}
  if result and result.ok then
    for line in result.stdout:gmatch("[^\n]+") do
      out[#out + 1] = line
    end
  end
  return out
end

-- Paths -----------------------------------------------------------------------

local function basename(path) return path:match("([^/]+)$") end
local function parent(path) return path:match("^(.*)/[^/]+$") end

-- /Users/me/dev/x -> ~/dev/x, for display
local function tilde(path)
  if path:sub(1, #home) == home then return "~" .. path:sub(#home + 1) end
  return path
end

local function exists(path)
  local file = io.open(path)
  if file then file:close() end
  return file ~= nil
end

local function is_dir(path) return exists(path .. "/.") end
local function is_bare_root(dir) return exists(dir .. "/.bare/HEAD") end

-- Named as sesh names them: <repo>/<worktree> inside a .bare-layout repo,
-- otherwise just the directory's name.
local function session_name(dir)
  local repo = parent(dir)
  if is_bare_root(repo) then return basename(repo) .. "/" .. basename(dir) end
  return basename(dir)
end

-- Open sessions by name: { [label] = session_id }
local function open_sessions()
  local by_name = {}
  local list = rex.call("session.list")
  for _, session in ipairs(list and list.sessions or {}) do
    by_name[session.label] = by_name[session.label] or session.session_id
  end
  return by_name
end

-- Prompts ---------------------------------------------------------------------

local function trim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end

-- Ask in the command palette: choose an item or type something else.
-- Returns the item's id or the typed text, or nil if there was no answer.
local function pick(title, placeholder, items)
  local answer = rex.ui.pick {
    title = title,
    placeholder = placeholder,
    items = items,
    allow_other = true,
  }
  if type(answer) == "table" then answer = answer.text end -- typed text
  if answer and trim(answer) ~= "" then return trim(answer) end
end

-- Directories that have an open session (marked "open", with a terminal icon),
-- then the rest from zoxide, then worktrees zoxide hasn't seen, then one "new
-- worktree" entry per .bare-layout repo.
local function pick_dir()
  local sessions = open_sessions()
  local items, closed = {}, {}
  -- zoxide only knows directories a shell has visited, so add every worktree of
  -- the .bare-layout repos too: one made by `git worktree add` is then listed.
  local dirs = lines({ "zoxide", "query", "-l" })
  local worktrees = [[for bare in "$HOME"/dev/*/.bare; do
    git --git-dir="$bare" worktree list --porcelain; done | sed -n 's/^worktree //p']]
  for _, dir in ipairs(lines({ "sh", "-c", worktrees })) do
    if is_dir(dir) then dirs[#dirs + 1] = dir end
  end

  local seen = {}
  for _, dir in ipairs(dirs) do
    if not seen[dir] and not is_bare_root(dir) and basename(dir) ~= ".bare" then
      seen[dir] = true
      local name = session_name(dir)
      if sessions[name] then
        items[#items + 1] = {
          id = dir,
          title = name,
          subtitle = tilde(dir),
          icon = "terminal",
          detail = "open",
        }
      else
        closed[#closed + 1] = { id = dir, title = name, subtitle = tilde(dir), icon = "folder" }
      end
    end
  end
  for _, item in ipairs(closed) do
    items[#items + 1] = item
  end
  for _, bare in ipairs(lines({ "sh", "-c", 'ls -d "$HOME"/dev/*/.bare' })) do
    local root = parent(bare)
    items[#items + 1] = {
      id = root,
      title = "New worktree in " .. basename(root),
      subtitle = tilde(root),
      icon = "plus",
    }
  end
  return pick("Open project session", "Filter directories, or type a path", items)
end

-- The repo's open pull requests, then its remote branches. A typed name becomes
-- a new branch, and a typed number (12 or #12) means that pull request's branch.
local function pick_branch(root)
  -- Refresh the list first. Best effort: offline just means a stale list.
  exec({ "git", "fetch", "--quiet", "origin" }, { cwd = root, timeout = 10 })

  local items = {}
  local jq = ".[] | [.number, .headRefName, .title] | @tsv"
  local gh = { "gh", "pr", "list", "--json", "number,headRefName,title", "--jq", jq }
  local prs = lines(gh, { cwd = root, timeout = 10 })
  for _, pr in ipairs(prs) do
    local number, branch, title = pr:match("^(%d+)\t([^\t]*)\t(.*)$")
    if number then
      items[#items + 1] = {
        id = "#" .. number,
        title = "#" .. number .. " " .. title,
        subtitle = branch,
        icon = "link",
        detail = "PR",
      }
    end
  end

  local branches = lines(
    { "git", "for-each-ref", "--format=%(refname:lstrip=3)", "refs/remotes/origin" },
    { cwd = root }
  )
  for _, branch in ipairs(branches) do
    if branch ~= "HEAD" then items[#items + 1] = { id = branch, icon = "branch" } end
  end
  -- A short title leaves room for the placeholder, which is the only hint when
  -- the list is empty.
  return pick(basename(root), "Branch name or PR number", items)
end

-- Worktrees and sessions ------------------------------------------------------

-- The directory of <branch>'s worktree in the repo at <root>, created if
-- needed at <root>/<branch>, with "/" in the branch name turned into "-".
-- A number (12 or #12) is a pull request: its branch is looked up on the remote.
local function worktree(root, branch)
  local pr = branch:match("^#?(%d+)$")
  local argv = pr and { "git-worktree-pr", pr }
    or { "git-worktree-get", (branch:gsub("/", "-")), branch }
  local result, err = exec(argv, { cwd = root })
  if not result then error(err, 0) end
  if not result.ok then error(result.stderr, 0) end
  return trim(result.stdout)
end

-- Same layout as sesh's default_session: nvim on top (60%), claude below.
-- Each is typed at a shell prompt, so the `cc` alias works and quitting
-- either one leaves a shell behind.
local function create_session(name, dir)
  local function terminal(input)
    return rex.layout.block {
      flavor = "com.superlogical.terminal.shell",
      options = { cwd = dir, initial_input = input .. "\n" },
    }
  end
  local layout = rex.layout.vertical(0.6, terminal("nvim ."), terminal("cc"))

  local session, err = rex.call("session.create", {
    label = name,
    initial_windows = { { layout = layout } },
  })
  if not session then error(err, 0) end

  exec({ "zoxide", "add", dir }) -- so a new worktree is in the picker next time
  return session.session_id
end

-- Action ----------------------------------------------------------------------

rex.action {
  name = "project_session",
  title = "Open Project Session…",
  args = { dir = "string?", branch = "string?" },
  run = function(ctx, args)
    local dir = args.dir or pick_dir()
    if not dir then return end
    dir = dir:gsub("^~", home):gsub("/+$", "") -- expand ~, drop trailing slashes

    if is_bare_root(dir) then
      local branch = args.branch or pick_branch(dir)
      if not branch then return end
      dir = worktree(dir, branch)
    elseif not is_dir(dir) then
      error("project_session: no such directory: " .. dir, 0)
    end

    local name = session_name(dir)
    local session_id = open_sessions()[name] or create_session(name, dir)

    -- Switch the app to it. `rex do` from a shell has no app to switch.
    if ctx.client_id then rex.client.queue("session.select", { session_id = session_id }) end
    return { session_id = session_id, dir = dir }
  end,
}
