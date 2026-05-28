#!/bin/bash

set -e

# Paraméter ellenőrzés
if [ $# -ne 2 ]; then
    echo "Használat: $0 <domain> <ip>"
    echo "Példa: $0 opns.example.local 192.168.1.10"
    exit 1
fi

DOMAIN="$1"
IPADDR="$2"

# Könyvtár ellenőrzés
if [ ! -d "demoCA" ]; then
    echo "Hiba: demoCA könyvtár nem található!"
    exit 1
fi

CONFIG_FILE="demoCA/"$DOMAIN".cnf"

echo $DOMAIN".cnf generálása..."

cat > "$CONFIG_FILE" <<EOF
[ req ]
prompt             = no
default_md         = sha256
req_extensions     = req_ext
distinguished_name = dn

[ dn ]
C  = HU
ST = Pest
L  = Budapest
O  = HOMELAB
CN = $DOMAIN

[ req_ext ]
subjectAltName = @alt_names
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth

[ alt_names ]
DNS.1 = $DOMAIN
DNS.2 = gyhome.myz.info
IP.1  = $IPADDR
EOF

echo "ECDSA kulcs generálása..."
openssl ecparam -name secp384r1 -genkey -noout -out demoCA/$DOMAIN.key

echo "CSR generálása..."
openssl req -new \
    -key demoCA/$DOMAIN.key \
    -out demoCA/$DOMAIN.csr \
    -config demoCA/$DOMAIN.cnf

echo "Tanúsítvány aláírása..."
openssl ca -batch \
    -config demoCA/openssl.cnf \
    -in demoCA/$DOMAIN.csr \
    -out demoCA/$DOMAIN.crt \
    -extensions v3_req

echo "PFX generálása..."
openssl pkcs12 -export \
    -out demoCA/$DOMAIN.pfx \
    -inkey demoCA/$DOMAIN.key \
    -in demoCA/$DOMAIN.crt \
    -certfile demoCA/ca.crt

echo "PEM generálása..."
cp demoCA/$DOMAIN.crt demoCA/$DOMAIN.pem
cat demoCA/$DOMAIN.key >> demoCA/$DOMAIN.pem

echo ""
echo "Kész!"
echo "Domain: "$DOMAIN
echo "IP: "$IPADDR
echo ""
echo "Létrejött fájlok:"
echo " - demoCA/"$DOMAIN".key"
echo " - demoCA/"$DOMAIN".csr"
echo " - demoCA/"$DOMAIN".crt"
echo " - demoCA/"$DOMAIN".pfx"
echo " - demoCA/"$DOMAIN".pem"
