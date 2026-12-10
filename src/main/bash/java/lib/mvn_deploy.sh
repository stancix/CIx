#!/usr/local/bin/bash

unset CIX_MVN_USER
unset CIX_MVN_PASSWORD_SRC

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--user') [[ -v CIX_MVN_USER ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_MVN_USER="$2"; shift 2;;
  '--password_src') [[ -v CIX_MVN_PASSWORD_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_MVN_PASSWORD_SRC="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_MVN_USER CIX_MVN_PASSWORD_SRC

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_GROUP_ID="$(yq -Mer '.repository.groupId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get group ID error!'

CIX_ARTIFACT_ID="$(yq -Mer '.repository.artifactId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get artifact ID error!'

CIX_BUILD_VERSION="$(yq -Mer -p=yml -o=json '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'

CIX_GROUP_MVN="${CIX_GROUP_ID//.//}"

#

CIX_SRC='lib/build/libs'
CIX_DST=".excluded/mvn/${CIX_GROUP_MVN}/${CIX_ARTIFACT_ID}/${CIX_BUILD_VERSION}"
rm -rf '.excluded/mvn'
mkdir -p "${CIX_DST}"

#

#. $mt/secrets/sign/gpg.sh       "${DST_DIR}/${it}" "${GPG_KEY_ID}" "${GPG_PASSWORD}" # todo
#. $mt/secrets/sign/gpg/check.sh "${DST_DIR}/${it}" "${GPG_KEY_ID}" # todo

CIX_TMP="$(mktemp)"
for it in \
 "${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar" \
 "${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}-sources.jar" \
 "${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.pom" \
 "${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}-javadoc.jar" \
 ; do cp "${CIX_SRC}/${it}" "${CIX_DST}/${it}" \
  || . $checks/fail.sh "Copy \"${CIX_SRC}/${it}\" error!"
 . $checks/files/not_empty.sh "${CIX_DST}/${it}"
 openssl dgst -md5 -binary "${CIX_DST}/${it}" > "${CIX_TMP}" \
  && xxd -ps -c 32 -l 32 "${CIX_TMP}" > "${CIX_DST}/${it}.md5" \
  || . $checks/fail.sh "MD5 \"${CIX_SRC}/${it}\" error!"
 openssl dgst -sha1 -binary "${CIX_DST}/${it}" > "${CIX_TMP}" \
  && xxd -ps -c 40 -l 40 "${CIX_TMP}" > "${CIX_DST}/${it}.sha1" \
  || . $checks/fail.sh "SHA1 \"${CIX_SRC}/${it}\" error!"
done
rm "${CIX_TMP}"

#

(set -x; cd '.excluded/mvn' \
 && zip -Xqr9 "${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.zip" *; \
 CIX_CODE="$?"; cd "${CIX_WORKDIR}"; \
 $checks/ints/eq.sh "${CIX_CODE}" 0) \
 || . $checks/fail.sh 'Zip error!'

#

CIX_MVN_URL='https://central.sonatype.com'

CIX_MVN_PUB_TYPE='AUTOMATIC'

HTTP_CODE=$(curl -m 32 -w '%{http_code}' -X POST \
 --url "${CIX_MVN_URL}/api/v1/publisher/upload?name=${CIX_BUILD_VERSION}&publishingType=${CIX_MVN_PUB_TYPE}" \
 --form bundle=@".excluded/mvn/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.zip" \
 --header @<(printf 'Authorization: Bearer %s' "$(printf '%s' "${CIX_MVN_USER}:${!CIX_MVN_PASSWORD_SRC}" | base64 -w0)") \
 --output /dev/null)

if [[ $? -ne 0 ]]; then
 echo "Request \"${CIX_MVN_URL}\" error!" >&2; exit 1
elif [[ "${HTTP_CODE}" != '201' ]]; then
 echo "Response \"${CIX_MVN_URL}\" error!" >&2; exit 1
fi

#
