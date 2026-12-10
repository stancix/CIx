#!/usr/local/bin/bash

unset CIX_DST_COMMIT
unset CIX_REP_NAME
unset CIX_REP_OWNER
unset CIX_SIGNING_PASSWORD_SRC
unset CIX_WORKER_PAT_SRC

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--dst_commit') [[ -v CIX_DST_COMMIT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_DST_COMMIT="$2"; shift 2;;
  '--rep_name') [[ -v CIX_REP_NAME ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_NAME="$2"; shift 2;;
  '--rep_owner') [[ -v CIX_REP_OWNER ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_OWNER="$2"; shift 2;;
  '--signing_password_src') [[ -v CIX_SIGNING_PASSWORD_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_SIGNING_PASSWORD_SRC="$2"; shift 2;;
  '--worker_pat_src') [[ -v CIX_WORKER_PAT_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_WORKER_PAT_SRC="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_DST_COMMIT CIX_REP_NAME CIX_REP_OWNER CIX_SIGNING_PASSWORD_SRC CIX_WORKER_PAT_SRC

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_ARTIFACT_ID="$(yq -Mer '.repository.artifactId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get artifact ID error!'

CIX_BUILD_VERSION="$(yq -Mer '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_SIGNING_GROUP="$(yq -Mer -p=yml -o=json '.signing.group' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get signing group error!'

CIX_SIGNING_ALIAS="$(yq -Mer -p=yml -o=json '.signing.alias' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get signing alias error!'

#

SUBJECT="${CIX_SHARED}/gh_commit.json"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_RESULT_COMMIT="$(yq -Mer '.sha' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get commit SHA error!'

#

echo 'Get public key...'

CIX_PUBLIC_KEY="${CIX_SHARED}/${CIX_SIGNING_GROUP}_${CIX_SIGNING_ALIAS}.pub"
. $ghx/pages/file.sh "${CIX_SIGNING_GROUP}" "src/main/res/${CIX_SIGNING_GROUP}_${CIX_SIGNING_ALIAS}.pub" "${CIX_PUBLIC_KEY}"

CIX_KEYSTORE="${CIX_SHARED}/${CIX_SIGNING_ALIAS}.pkcs12"
CIX_PRIVATE_KEY="${CIX_SHARED}/${CIX_SIGNING_ALIAS}.key"
. $secrets/pkcs12/key.sh "${CIX_KEYSTORE}" "${CIX_PRIVATE_KEY}" "${CIX_SIGNING_PASSWORD_SRC}"

CIX_CRT="${CIX_SHARED}/${CIX_SIGNING_ALIAS}.crt"
. $secrets/pkcs12/crt.sh "${CIX_KEYSTORE}" "${CIX_CRT}" "${CIX_SIGNING_PASSWORD_SRC}"
. $secrets/x509/valid.sh "${CIX_CRT}"

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"
. $secrets/signing/sign.sh "${SUBJECT}" "${SUBJECT}.sig" "${CIX_PRIVATE_KEY}" 'sha256' "${CIX_SIGNING_PASSWORD_SRC}"
. $secrets/signing/verify.sh "${SUBJECT}" "${SUBJECT}.sig" "${CIX_PUBLIC_KEY}" 'sha256'
. $hashes/sha256.sh "${SUBJECT}" "${SUBJECT}.sha256"

#

openssl ts -query -data "${SUBJECT}.sig" -sha256 -cert -out "${SUBJECT}.sig.tsq" \
 || . $checks/fail.sh "Get \"${SUBJECT}.sig.tsq\" error!"

. $checks/files/not_empty.sh "${CIX_SHARED}/tsa.pem"

HTTP_CODE="$(curl -m 8 -w '%{http_code}' \
 --url "$(cat "${CIX_SHARED}/tsa_url.txt")" \
 --header 'Content-Type: application/timestamp-query' \
 --data-binary "@${SUBJECT}.sig.tsq" \
 --output "${SUBJECT}.sig.tsr")" \
 && $checks/ints/eq.sh "${HTTP_CODE}" '200' \
 || . $checks/fail.sh "Get \"${SUBJECT}.sig.tsr\" error!"

openssl ts -verify \
 -in "${SUBJECT}.sig.tsr" \
 -queryfile "${SUBJECT}.sig.tsq" \
 -CAfile "${CIX_SHARED}/tsa.pem" \
 || . $checks/fail.sh "Verify \"${SUBJECT}.sig.tsr\" error!"

#

CIX_REP_URL="https://github.com/${CIX_REP_OWNER}/${CIX_REP_NAME}"

CIX_CHANGES_URL="${CIX_REP_URL}/compare/${CIX_DST_COMMIT}...${CIX_RESULT_COMMIT}"
CIX_DST_URL="${CIX_REP_URL}/commit/${CIX_DST_COMMIT}"
CIX_RESULT_URL="${CIX_REP_URL}/commit/${CIX_RESULT_COMMIT}"

CIX_RELEASE_MESSAGE="
[Changes](${CIX_CHANGES_URL}) from [${CIX_DST_COMMIT::7}](${CIX_DST_URL}) to [${CIX_RESULT_COMMIT::7}](${CIX_RESULT_URL})

sha256: \`$(xxd -ps -c 32 -l 32 "${SUBJECT}.sha256")\`
"

CIX_IS_PRERELEASE='true'

. $cix/gh/release.sh --rep_owner "${CIX_REP_OWNER}" --rep_name "${CIX_REP_NAME}" --version "${CIX_BUILD_VERSION}" --message "${CIX_RELEASE_MESSAGE}" --is_prerelease "${CIX_IS_PRERELEASE}" --worker_pat_src "${CIX_WORKER_PAT_SRC}"

#

SUBJECT="${CIX_SHARED}/gh_${CIX_BUILD_VERSION}_release.json"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_RELEASE_ID="$(yq -Mer '.id' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get release ID error!'

CIX_ASSET_NAME="${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"
CIX_ASSET_PATH="${CIX_WORKDIR}/lib/build/libs/${CIX_ASSET_NAME}"
CIX_UPLOAD_DST="$(mktemp)"

rm "${CIX_UPLOAD_DST}"
. $ghx/releases/upload.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "${CIX_WORKER_PAT_SRC}" "${CIX_RELEASE_ID}" \
 "${CIX_ASSET_PATH}" "${CIX_ASSET_NAME}" "${CIX_UPLOAD_DST}"

rm "${CIX_UPLOAD_DST}"
. $ghx/releases/upload.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "${CIX_WORKER_PAT_SRC}" "${CIX_RELEASE_ID}" \
 "${CIX_ASSET_PATH}.sha256" "${CIX_ASSET_NAME}.sha256" "${CIX_UPLOAD_DST}"

rm "${CIX_UPLOAD_DST}"
. $ghx/releases/upload.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "${CIX_WORKER_PAT_SRC}" "${CIX_RELEASE_ID}" \
 "${CIX_ASSET_PATH}.sig" "${CIX_ASSET_NAME}.sig" "${CIX_UPLOAD_DST}"

rm "${CIX_UPLOAD_DST}"
. $ghx/releases/upload.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "${CIX_WORKER_PAT_SRC}" "${CIX_RELEASE_ID}" \
 "${CIX_ASSET_PATH}.sig.tsr" "${CIX_ASSET_NAME}.sig.tsr" "${CIX_UPLOAD_DST}"

rm "${CIX_UPLOAD_DST}"
. $ghx/releases/upload.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "${CIX_WORKER_PAT_SRC}" "${CIX_RELEASE_ID}" \
 "${CIX_SHARED}/tsa.pem" 'tsa.pem' "${CIX_UPLOAD_DST}"

CIX_ASSET_NAME="${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}-sources.jar"
CIX_ASSET_PATH="${CIX_WORKDIR}/lib/build/libs/${CIX_ASSET_NAME}"

rm "${CIX_UPLOAD_DST}"
. $ghx/releases/upload.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "${CIX_WORKER_PAT_SRC}" "${CIX_RELEASE_ID}" \
 "${CIX_ASSET_PATH}" "${CIX_ASSET_NAME}" "${CIX_UPLOAD_DST}"

#
