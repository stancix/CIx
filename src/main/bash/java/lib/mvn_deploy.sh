#!/usr/local/bin/bash

unset CIX_SNAPSHOT_USER
unset CIX_SNAPSHOT_PASSWORD_SRC

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--user') [[ -v CIX_SNAPSHOT_USER ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_SNAPSHOT_USER="$2"; shift 2;;
  '--password_src') [[ -v CIX_SNAPSHOT_PASSWORD_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_SNAPSHOT_PASSWORD_SRC="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_SNAPSHOT_USER CIX_SNAPSHOT_PASSWORD_SRC

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_ARTIFACT_ID="$(yq -Mer '.repository.artifactId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get artifact ID error!'

CIX_BUILD_VERSION="$(yq -Mer '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'

CIX_ARTIFACT_PATH="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"
. $checks/files/not_empty.sh "${CIX_ARTIFACT_PATH}"

CIX_SOURCES_PATH="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}-sources.jar"
. $checks/files/not_empty.sh "${CIX_SOURCES_PATH}"

CIX_POM_PATH="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.pom"
. $checks/files/not_empty.sh "${CIX_POM_PATH}"

#

CIX_MVN_URL='https://central.sonatype.com/repository/maven-snapshots'

mvn deploy:deploy-file \
 -DrepositoryId='central-portal-snapshots' \
 -Drepo.username="${CIX_SNAPSHOT_USER}" \
 -Drepo.password="${!CIX_SNAPSHOT_PASSWORD_SRC}" \
 -Durl="${CIX_MVN_URL}" \
 -Dfile="${CIX_ARTIFACT_PATH}" \
 -Dsources="${CIX_SOURCES_PATH}" \
 -DpomFile="${CIX_POM_PATH}" \
 || . $checks/fail.sh "Deploy \"${CIX_BUILD_VARIANT}\" error!"

echo 'Not implemented!' >&2; exit 1 # todo

#
