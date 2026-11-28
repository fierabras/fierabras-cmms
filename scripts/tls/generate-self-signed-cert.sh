#!/bin/bash
# Fierabras CMMS: creates a self-signed TLS certificate for an internal network.
# Run it from the folder that holds docker-compose.yml. It writes:
#   certs/cmms.crt  certificate, to install as trusted on the client computers
#   certs/cmms.key  private key; it never leaves the server
set -euo pipefail

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <host-name> <ip-address>" >&2
    exit 1
fi

NAME="$1"
IP="$2"
DAYS=825

if [ -e certs/cmms.crt ] || [ -e certs/cmms.key ]; then
    echo "certs/cmms.crt or certs/cmms.key already exists. Move them away first." >&2
    exit 1
fi

umask 077
mkdir -p certs
openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days "$DAYS" \
    -subj "/CN=$NAME" \
    -addext "subjectAltName=DNS:$NAME,IP:$IP" \
    -addext "basicConstraints=critical,CA:FALSE" \
    -addext "keyUsage=critical,digitalSignature,keyEncipherment" \
    -addext "extendedKeyUsage=serverAuth" \
    -keyout certs/cmms.key -out certs/cmms.crt

openssl x509 -in certs/cmms.crt -noout -subject -enddate -ext subjectAltName
