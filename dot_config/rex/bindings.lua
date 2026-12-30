-- Migrated from ~/.tmux.conf (prefix ctrl+space).

-- ctrl+space starts every sequence; press it twice to send it to the program.
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })

-- Splits
rex.bind("ctrl+space>-", "pane.split", { direction = "down" })
rex.bind("ctrl+space>shift+\\", "pane.split", { direction = "right" })

-- Layout
rex.bind("ctrl+space>shift+v", "pane.balance")
rex.bind("ctrl+space>shift+h", "pane.balance")

-- Reload config
rex.bind("ctrl+space>r", "client.config.reload")

-- Pane focus
rex.bind("ctrl+space>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+space>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+space>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+space>l", "pane.focus", { direction = "right" })

-- Back and forward through visited panes, like vim's ctrl+o and ctrl+i
rex.bind("ctrl+space>o", "client.navigate.back")
rex.bind("ctrl+space>i", "client.navigate.forward")

-- Copy mode
rex.bind("ctrl+space>[", "pane.copy_mode.enter")

-- Pane resize
rex.bind("ctrl+space>shift+up", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+space>shift+down", "pane.resize", { amount = 5, direction = "down" })

-- Sessions
rex.bind("ctrl+space>shift+n", "session.new")
rex.bind("ctrl+space>shift+p", "project_session")

-- tmux `bind -r`: ctrl+space then ctrl+r enters repeat mode; enter or escape leaves.
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+space>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/h", "pane.focus", { direction = "left" })
rex.bind("repeat/j", "pane.focus", { direction = "down" })
rex.bind("repeat/k", "pane.focus", { direction = "up" })
rex.bind("repeat/l", "pane.focus", { direction = "right" })
rex.bind("repeat/shift+up", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/shift+down", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/shift+n", "session.new")
