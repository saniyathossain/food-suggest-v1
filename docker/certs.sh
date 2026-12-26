#!/usr/bin/env bash
# Certificate for https on this machine, made inside a container: docker/certs/localhost.pem + localhost-key.pem, and authority.pem, the
# small authority that signed them (never in git). The authority may only sign for localhost (name constraints) and its key is thrown away
# with the container, so trusting authority.pem cannot be used to fake any other site. Made again a week before it runs out.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p certs
image=${CERT_IMAGE:-rust:1-slim-trixie} # has openssl, and the Rust checks already use it
docker run --rm -i --network none --cap-drop ALL --security-opt no-new-privileges --user "$(id -u):$(id -g)" --tmpfs /work:mode=1777 \
  -v "$PWD/certs":/certs --entrypoint bash "$image" -s <<'INSIDE'
set -euo pipefail
umask 077
if [[ -f /certs/authority.pem && -f /certs/localhost-key.pem ]] \
  && openssl verify -CAfile /certs/authority.pem /certs/localhost.pem >/dev/null 2>&1 \
  && openssl x509 -checkend 604800 -noout -in /certs/localhost.pem >/dev/null; then
  exit 0
fi
cd /work
cat >authority.conf <<'CONF'
[req]
distinguished_name = name
x509_extensions = authority
prompt = no
[name]
CN = Pathya local https (localhost only)
[authority]
basicConstraints = critical, CA:TRUE, pathlen:0
keyUsage = critical, keyCertSign
subjectKeyIdentifier = hash
nameConstraints = critical, permitted;DNS:localhost, permitted;IP:127.0.0.1/255.255.255.255, permitted;IP:0:0:0:0:0:0:0:1/ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff
CONF
cat >site.conf <<'CONF'
basicConstraints = critical, CA:FALSE
keyUsage = critical, digitalSignature
extendedKeyUsage = serverAuth
subjectAltName = DNS:localhost, DNS:pathya.localhost, IP:127.0.0.1, IP:::1
authorityKeyIdentifier = keyid
CONF
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 800 -config authority.conf -keyout authority-key.pem -out authority.pem 2>/dev/null
openssl req -new -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -subj "/CN=localhost" -keyout localhost-key.pem -out site.csr 2>/dev/null
openssl x509 -req -in site.csr -CA authority.pem -CAkey authority-key.pem -set_serial "0x$(openssl rand -hex 16)" -days 800 -extfile site.conf -out localhost.pem 2>/dev/null
openssl verify -CAfile authority.pem localhost.pem >/dev/null
rm -f /certs/localhost.pem /certs/localhost-key.pem /certs/authority.pem
cp localhost-key.pem localhost.pem authority.pem /certs/
chmod 644 /certs/localhost.pem /certs/authority.pem
echo "certificate ready: docker/certs/localhost.pem"
INSIDE
