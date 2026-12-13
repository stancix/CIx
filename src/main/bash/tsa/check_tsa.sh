#!/usr/local/bin/bash

#

if [[ -s "${CIX_SHARED}/tsa.pem" || -s "${CIX_SHARED}/tsa_url.txt" ]]; then
 echo 'Environment error!' >&2; exit 1; fi

#

CIX_TMP_DIR="$(mktemp -d)" || exit 1
printf '%s' '42' > "${CIX_TMP_DIR}/foo.txt"

openssl ts -query -data "${CIX_TMP_DIR}/foo.txt" -sha256 -cert -out "${CIX_TMP_DIR}/foo.txt.tsq"
if [[ $? != 0 ]]; then
 echo 'Get TSQ error!' >&2; exit 1; fi

#

VALUES=(
 'https://timestamp.sigstore.dev/api/v1/timestamp/certchain' 'https://timestamp.sigstore.dev/api/v1/timestamp'
 'https://timestamp.githubapp.com/api/v1/timestamp/certchain' 'https://timestamp.githubapp.com/api/v1/timestamp'
 'https://freetsa.org/files/cacert.pem' 'https://freetsa.org/tsr'
)
for ((i = 0; i < ${#VALUES[@]}; i+=2)); do
 rm "${CIX_TMP_DIR}/tsa.pem"
 rm "${CIX_TMP_DIR}/foo.txt.tsr"
 #
 HTTP_CODE="$(curl -m 8 -w '%{http_code}' \
  --url "${VALUES[i]}" \
  --output "${CIX_TMP_DIR}/tsa.pem")"
 if [[ $? != 0 || "${HTTP_CODE}" != 200 ]]; then
  echo "Get \"${VALUES[i]}\" error!" >&2; continue; fi
 #
 HTTP_CODE="$(curl -m 8 -w '%{http_code}' \
  --url "${VALUES[i+1]}" \
  --header 'Content-Type: application/timestamp-query' \
  --data-binary "@${CIX_TMP_DIR}/foo.txt.tsq" \
  --output "${CIX_TMP_DIR}/foo.txt.tsr")"
 if [[ $? != 0 || "${HTTP_CODE}" != 200 ]]; then
  echo "Get \"${VALUES[i+1]}\" error!" >&2; continue; fi
 #
 openssl ts -verify \
  -in "${CIX_TMP_DIR}/foo.txt.tsr" \
  -queryfile "${CIX_TMP_DIR}/foo.txt.tsq" \
  -CAfile "${CIX_TMP_DIR}/tsa.pem"
 if [[ $? != 0 ]]; then
  echo "Verify \"${VALUES[i]}\" error!" >&2; continue; fi
 #
 mv "${CIX_TMP_DIR}/tsa.pem" "${CIX_SHARED}/tsa.pem" \
  && printf '%s' "${VALUES[i+1]}" > "${CIX_SHARED}/tsa_url.txt" || exit 1
 rm -rf "${CIX_TMP_DIR}"
 break
done

#

if [[ ! -s "${CIX_SHARED}/tsa.pem" || ! -s "${CIX_SHARED}/tsa_url.txt" ]]; then
 echo 'No TSA!' >&2; exit 1; fi

#
