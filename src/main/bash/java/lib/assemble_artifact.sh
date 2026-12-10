#!/usr/local/bin/bash

unset CIX_BUILD_VARIANT

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--build_variant') [[ -v CIX_BUILD_VARIANT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_BUILD_VARIANT="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_BUILD_VARIANT

#

    gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Jar" \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Source" \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Pom" \
 || . $checks/fail.sh "Assemble \"${CIX_BUILD_VARIANT}\" artifact error!"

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

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}-sources.jar"
. $checks/files/not_empty.sh "${SUBJECT}"

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.pom"
. $checks/files/not_empty.sh "${SUBJECT}"

#
