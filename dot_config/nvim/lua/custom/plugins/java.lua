-- Java: eclipse.jdt.ls via nvim-jdtls, plus Gradle helpers.
--
-- Metals handles Scala/sbt only; jdtls owns *.java (see the nvim-metals spec in init.lua).
-- Mason installs jdtls, java-debug-adapter, java-test and google-java-format
-- (ensure_installed in init.lua).

local jdk = require 'custom.jdk'
local jdk21 = jdk.jdk21

-- Run a Gradle wrapper command from the project root in the toggleterm float.
local function gradlew(args)
  local root = vim.fs.root(0, { 'gradlew' })
  if not root then
    vim.notify('No gradlew found above this buffer', vim.log.levels.WARN)
    return
  end
  require('toggleterm').exec(('./gradlew %s'):format(args), 1, nil, root)
end

-- java-debug + vscode-java-test jars that jdtls loads as plugins (debugging, test running).
local function jdtls_bundles()
  local share = vim.fs.joinpath(vim.env.MASON or vim.fs.joinpath(vim.fn.stdpath 'data', 'mason'), 'share')
  local bundles = vim.fn.glob(vim.fs.joinpath(share, 'java-debug-adapter', 'com.microsoft.java.debug.plugin-*.jar'), true, true)
  local excluded = {
    'com.microsoft.java.test.runner-jar-with-dependencies.jar',
    'jacocoagent.jar',
    'com.microsoft.java.test.plugin.jar', -- Mason's unversioned alias of the versioned jar; avoid loading it twice
  }
  for _, jar in ipairs(vim.fn.glob(vim.fs.joinpath(share, 'java-test', '*.jar'), true, true)) do
    if not vim.tbl_contains(excluded, vim.fs.basename(jar)) then table.insert(bundles, jar) end
  end
  return bundles
end

local function start_jdtls()
  if not (jdk21 and jdk.jdk25) then return end -- custom.jdk has already warned

  local root = vim.fs.root(0, { 'gradlew', 'mvnw', 'settings.gradle', 'pom.xml', '.git' })
  if not root then return end

  -- One workspace (index) per project root; keeps projects from clobbering each other.
  local workspace = vim.fs.joinpath(vim.fn.stdpath 'cache', 'jdtls', (root:gsub('/', '%%')))

  local settings = {
    java = {
      configuration = {
        runtimes = { { name = 'JavaSE-21', path = jdk21, default = true } },
      },
      import = {
        gradle = {
          enabled = true,
          wrapper = { enabled = true }, -- use the repo's pinned Gradle version
          java = { home = jdk21 }, -- JDK that runs the Gradle import daemon
          -- jdtls' APT init script resolves annotationProcessor configs without the
          -- exclusive lock Gradle 9 requires, which fails the whole model fetch
          -- (seen on a Gradle 9 repo). The repo declares no processors itself.
          annotationProcessing = { enabled = false },
        },
      },
      signatureHelp = { enabled = true },
      contentProvider = { preferred = 'fernflower' }, -- decompile library classes on goto-definition
    },
  }

  require('jdtls').start_or_attach({
    -- jdtls itself needs Java 25 to run; the project JDK (runtimes / Gradle below) stays 21.
    cmd = { 'jdtls', '--java-executable', vim.fs.joinpath(jdk.jdk25, 'bin', 'java'), '-data', workspace },
    root_dir = root,
    capabilities = require('blink.cmp').get_lsp_capabilities(),
    -- jdtls reads import settings from initializationOptions on first start; nvim-jdtls
    -- only sends `settings` later (workspace/configuration), after the Gradle import began.
    init_options = { bundles = jdtls_bundles(), settings = settings },
    settings = settings,
    on_attach = function(_, bufnr)
      local jdtls = require 'jdtls'
      local map = function(mode, keys, func, desc) vim.keymap.set(mode, keys, func, { buf = bufnr, desc = 'Java: ' .. desc }) end
      map('n', '<leader>jo', jdtls.organize_imports, '[O]rganize imports')
      map('n', '<leader>jv', jdtls.extract_variable, 'Extract [V]ariable')
      map('x', '<leader>jv', function() jdtls.extract_variable { visual = true } end, 'Extract [V]ariable')
      map('n', '<leader>jc', jdtls.extract_constant, 'Extract [C]onstant')
      map('x', '<leader>jc', function() jdtls.extract_constant { visual = true } end, 'Extract [C]onstant')
      map('x', '<leader>jm', function() jdtls.extract_method { visual = true } end, 'Extract [M]ethod')
      -- Debug-run tests through java-test (run them without the debugger via <leader>n* / neotest)
      map('n', '<leader>dJt', jdtls.test_nearest_method, 'Debug nearest test method')
      map('n', '<leader>dJc', jdtls.test_class, 'Debug test class')
    end,
  }, { dap = { hotcodereplace = 'auto' } })
end

return {
  {
    'mfussenegger/nvim-jdtls',
    ft = 'java',
    dependencies = { 'mfussenegger/nvim-dap', 'saghen/blink.cmp' },
    config = function()
      vim.api.nvim_create_autocmd('FileType', {
        pattern = 'java',
        group = vim.api.nvim_create_augroup('custom-jdtls', { clear = true }),
        callback = start_jdtls,
      })
    end,
  },

  { -- Gradle wrapper commands (run from the nearest gradlew) + quickfix via :make
    'akinsho/toggleterm.nvim',
    keys = {
      {
        '<leader>jb',
        function() gradlew 'build' end,
        desc = 'Java: Gradle [B]uild',
      },
      {
        '<leader>jt',
        function() gradlew 'test' end,
        desc = 'Java: Gradle [T]est (all)',
      },
      {
        '<leader>jC',
        function() gradlew 'compileJava compileTestJava' end,
        desc = 'Java: Gradle [C]ompile',
      },
    },
    init = function()
      vim.api.nvim_create_autocmd('FileType', {
        pattern = { 'java', 'groovy' },
        group = vim.api.nvim_create_augroup('custom-gradle-make', { clear = true }),
        callback = function(ev)
          local root = vim.fs.root(ev.buf, { 'gradlew' })
          if root then
            -- `:make compileJava` puts javac errors (as printed by Gradle) in the quickfix
            -- list (and Trouble). Neovim ships no gradle compiler; javac's errorformat fits.
            vim.cmd.compiler 'javac' -- buffer-local (no !)
            local gradlew_path = vim.fn.shellescape(vim.fs.joinpath(root, 'gradlew'))
            vim.bo[ev.buf].makeprg = ('%s -p %s --console=plain -q'):format(gradlew_path, vim.fn.shellescape(root))
          end
        end,
      })
    end,
  },
}
