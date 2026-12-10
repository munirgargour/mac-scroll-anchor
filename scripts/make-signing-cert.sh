#!/bin/bash
# One-time: creates a self-signed code-signing identity "MiddleScroll Dev" in the login keychain, so
# macOS keeps the Accessibility grant across rebuilds. Prompts for your login keychain password; run it yourself.
set -euo pipefail

NAME="MiddleScroll Dev"
KC="$HOME/Library/Keychains/login.keychain-db"

if security find-identity -p codesigning | grep -q "\"$NAME\""; then
    echo "Identity '$NAME' already exists; nothing to do."
    exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/openssl.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF
PASS=middlescroll
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$TMP/openssl.cnf" \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem"
# -legacy: macOS `security import` cannot read OpenSSL 3's default PKCS#12 encryption.
openssl pkcs12 -export -legacy -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -passout "pass:$PASS" -out "$TMP/id.p12" 2>/dev/null ||
    openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -passout "pass:$PASS" -out "$TMP/id.p12"

security import "$TMP/id.p12" -k "$KC" -P "$PASS" -T /usr/bin/codesign
security add-trusted-cert -p codeSign -k "$KC" "$TMP/cert.pem"
echo "Created '$NAME'. Re-run 'make app'."
