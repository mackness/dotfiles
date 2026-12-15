-- Explicit JDK paths, shared by Metals, jdtls and the Gradle import.
--
-- Point at an exact Contents/Home, never a version-only lookup
-- (`/usr/libexec/java_home -v 21`): a version match doesn't pin the vendor.
-- To check what this selects: `<path>/bin/java -version` and `<path>/release`.
local jvms = vim.fs.joinpath(vim.env.HOME, 'Library/Java/JavaVirtualMachines')

return {
  -- Amazon Corretto 21 (user-level install): the project JDK. Project code is compiled
  -- for Java 21 (class file v65); Metals/Bloop, Gradle and jdtls' project runtime use it.
  jdk21 = vim.fs.joinpath(jvms, 'amazon-corretto-21.jdk/Contents/Home'),
  -- Amazon Corretto 25 (user-level tarball install): only *runs* eclipse.jdt.ls,
  -- which requires Java 25 as of jdtls v1.63. Projects are still analyzed as Java 21.
  jdk25 = vim.fs.joinpath(jvms, 'amazon-corretto-25.jdk/Contents/Home'),
}
