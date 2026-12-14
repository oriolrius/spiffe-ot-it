#!/bin/sh
# Show what is inside an SVID file: SPIFFE ID, CN, issuer, validity.
f=${1:-/run/svid/svid.pem}
openssl x509 -in "$f" -noout -subject -issuer -serial -startdate -enddate -ext subjectAltName 2>/dev/null | sed 's/^/    /'
echo "    chain length: $(grep -c 'BEGIN CERTIFICATE' "$f")"
