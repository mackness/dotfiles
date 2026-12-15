# Lazy-loaded version managers. Each shim replaces itself with the real thing
# on first use, so a shell that never touches node or java pays nothing.
#
# NVM_DIR and JAVA_HOME are set in ~/.zsh/path.zsh, which also puts nvm's
# default node version on PATH — that's why node/npm/npx need no shims here.

# nvm (~900ms to source)
nvm() {
  unset -f nvm
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
  nvm "$@"
}

# jenv (~200ms to source)
jenv() {
  unset -f jenv
  eval "$(command jenv init -)"
  export JAVA_HOME="$(jenv prefix 2>/dev/null)"
  jenv "$@"
}
