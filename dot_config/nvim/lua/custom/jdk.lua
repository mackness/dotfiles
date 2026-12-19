-- JDK homes, shared by Metals, jdtls and the Gradle import.
--
-- mise installs the JDKs (~/.config/mise/config.toml) and `mise where` finds
-- them, so there are no paths to keep in step with upgrades. Ask for the vendor
-- by name: a version-only lookup (`java@21`, `/usr/libexec/java_home -v 21`)
-- doesn't pin it. To check a result: `<path>/bin/java -version` and `<path>/release`.
local function home(version)
  local ok, result = pcall(function() return vim.system({ 'mise', 'where', 'java@' .. version }, { text = true }):wait() end)
  if ok and result.code == 0 then return vim.trim(result.stdout) end
  vim.notify(('No JDK for java@%s; run `mise install`'):format(version), vim.log.levels.WARN)
end

return {
  -- Amazon Corretto 21: the project JDK. Project code is compiled for Java 21
  -- (class file v65); Metals/Bloop, Gradle and jdtls' project runtime use it.
  jdk21 = home 'corretto-21',
  -- Amazon Corretto 25: only *runs* eclipse.jdt.ls, which requires Java 25 as
  -- of jdtls v1.63. Projects are still analyzed as Java 21.
  jdk25 = home 'corretto-25',
}
