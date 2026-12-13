#!/usr/local/bin/bash

unset CIX_SIGNING_PASSWORD_SRC

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--signing_password_src') [[ -v CIX_SIGNING_PASSWORD_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_SIGNING_PASSWORD_SRC="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_SIGNING_PASSWORD_SRC

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_SIGNING_ALIAS="$(yq -Mer -p=yml -o=json '.signing.alias' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get signing alias error!'

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_ARTIFACT_ID="$(yq -Mer -p=yml -o=json '.repository.artifactId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get artifact ID error!'

CIX_BUILD_VERSION="$(yq -Mer -p=yml -o=json '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'

#

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_KEYSTORE="${CIX_SHARED}/${CIX_SIGNING_ALIAS}.pkcs12"
. $checks/files/not_empty.sh "${CIX_KEYSTORE}"

jarsigner -storetype pkcs12 -keystore "${CIX_KEYSTORE}" -keypass:env "${CIX_SIGNING_PASSWORD_SRC}" -storepass:env "${CIX_SIGNING_PASSWORD_SRC}" \
 -tsa "$(cat "${CIX_SHARED}/tsa_url.txt")" -tsadigestalg sha256 \
 -sigalg sha512withecdsa -digestalg sha512 "${SUBJECT}" "${CIX_SIGNING_ALIAS}" 2> /dev/null \
 || . $checks/fail.sh "Sign \"${SUBJECT}\" error!"

# todo secrets sing jar
# todo secrets sing jar check

#
