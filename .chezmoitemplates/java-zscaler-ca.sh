# Trust the Zscaler root CA in every user-owned JDK. Shared by
# run_before_00-java-zscaler-ca.sh (every apply) and
# run_onchange_after_install-mise-tools.sh (right after mise installs a JDK).
# Idempotent; exits 0 early on a machine without the Zscaler root CA.
cert_name="Zscaler Root CA"
alias_name="zscaler-root-ca"

pem=$(security find-certificate -c "$cert_name" -p /Library/Keychains/System.keychain 2>/dev/null || true)
[[ -n "$pem" ]] || exit 0

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf '%s\n' "$pem" > "$tmp/zscaler-root.pem"
fingerprint=$(openssl x509 -in "$tmp/zscaler-root.pem" -noout -fingerprint -sha256 | cut -d= -f2)

shopt -s nullglob
# mise's JDKs have a Contents/Home too (a link back to the install directory).
for jdk in "$HOME"/Library/Java/JavaVirtualMachines/*.jdk /Library/Java/JavaVirtualMachines/*.jdk \
           "$HOME"/.local/share/mise/installs/java/*; do
  home="$jdk/Contents/Home"
  keytool="$home/bin/keytool"
  [[ -x "$keytool" ]] || continue

  # JDK 9+: lib/security/cacerts; JDK 8: jre/lib/security/cacerts
  cacerts="$home/lib/security/cacerts"
  [[ -f "$cacerts" ]] || cacerts="$home/jre/lib/security/cacerts"
  [[ -f "$cacerts" ]] || continue

  # Already trusted (under any alias)?
  if "$keytool" -list -keystore "$cacerts" -storepass changeit 2>/dev/null | grep -qi "$fingerprint"; then
    continue
  fi

  if [[ ! -w "$cacerts" ]]; then
    echo "java-zscaler-ca: skipping $(basename "$jdk") (not writable; import manually with sudo keytool)"
    continue
  fi

  "$keytool" -importcert -noprompt -trustcacerts -alias "$alias_name" \
    -file "$tmp/zscaler-root.pem" -keystore "$cacerts" -storepass changeit >/dev/null 2>&1
  echo "java-zscaler-ca: added $cert_name to $(basename "$jdk")"
done
