#!/usr/local/bin/bash

unset CIX_BUILD_VARIANT
unset CIX_REP_NAME
unset CIX_REP_OWNER

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--build_variant') [[ -v CIX_BUILD_VARIANT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_BUILD_VARIANT="$2"; shift 2;;
  '--rep_name') [[ -v CIX_REP_NAME ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_NAME="$2"; shift 2;;
  '--rep_owner') [[ -v CIX_REP_OWNER ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_OWNER="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_BUILD_VARIANT CIX_REP_NAME CIX_REP_OWNER

#

    gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Metadata" \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}MavenMetadata" \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Jar" \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Source" \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:assemble${CIX_BUILD_VARIANT^}Pom" \
 || . $checks/fail.sh "Assemble \"${CIX_BUILD_VARIANT}\" error!"

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

ACTUAL_REP_OWNER="$(yq -Mer -p=yml -o=json '.repository.owner' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get repository owner error!'
. $checks/strings/eq.sh "${ACTUAL_REP_OWNER}" "${CIX_REP_OWNER}" 'Wrong repository owner!'

ACTUAL_REP_NAME="$(yq -Mer -p=yml -o=json '.repository.name' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get repository name error!'
. $checks/strings/eq.sh "${ACTUAL_REP_NAME}" "${CIX_REP_NAME}" 'Wrong repository name!'

ACTUAL_BUILD_VARIANT="$(yq -Mer -p=yml -o=json '.build.variant' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get build variant error!'
. $checks/strings/eq.sh "${ACTUAL_BUILD_VARIANT}" "${CIX_BUILD_VARIANT}" 'Wrong build variant!'

ACTUAL_BUILD_VERSION="$(yq -Mer -p=yml -o=json '.build.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get build version error!'

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_ARTIFACT_ID="$(yq -Mer -p=yml -o=json '.repository.artifactId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get artifact ID error!'
. $checks/strings/eq.sh "${ACTUAL_REP_NAME}" "${CIX_ARTIFACT_ID}" 'Wrong artifact ID!'

CIX_BUILD_VERSION="$(yq -Mer -p=yml -o=json '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'
. $checks/strings/eq.sh "${ACTUAL_BUILD_VERSION}" "${CIX_BUILD_VERSION}" 'Wrong version!'

#

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"
. $checks/files/not_empty.sh "${SUBJECT}"

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}-sources.jar"
. $checks/files/not_empty.sh "${SUBJECT}"

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.pom"
. $checks/files/not_empty.sh "${SUBJECT}"

#
