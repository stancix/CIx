#!/usr/local/bin/bash

unset CIX_BOT_ID
unset CIX_BOT_SECRET_SRC
unset CIX_BUILD_VARIANT
unset CIX_CHAT_ID
unset CIX_DST_COMMIT
unset CIX_REP_NAME
unset CIX_REP_OWNER
unset CIX_SRC_COMMIT

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--bot_id') [[ -v CIX_BOT_ID ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_BOT_ID="$2"; shift 2;;
  '--bot_secret_src') [[ -v CIX_BOT_SECRET_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_BOT_SECRET_SRC="$2"; shift 2;;
  '--build_variant') [[ -v CIX_BUILD_VARIANT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_BUILD_VARIANT="$2"; shift 2;;
  '--chat_id') [[ -v CIX_CHAT_ID ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_CHAT_ID="$2"; shift 2;;
  '--dst_commit') [[ -v CIX_DST_COMMIT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_DST_COMMIT="$2"; shift 2;;
  '--rep_name') [[ -v CIX_REP_NAME ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_NAME="$2"; shift 2;;
  '--rep_owner') [[ -v CIX_REP_OWNER ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_OWNER="$2"; shift 2;;
  '--src_commit') [[ -v CIX_SRC_COMMIT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_SRC_COMMIT="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_BOT_ID CIX_BOT_SECRET_SRC CIX_BUILD_VARIANT CIX_CHAT_ID CIX_DST_COMMIT CIX_REP_NAME CIX_REP_OWNER CIX_SRC_COMMIT

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_GROUP_ID="$(yq -Mer '.repository.groupId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get group ID error!'

CIX_ARTIFACT_ID="$(yq -Mer '.repository.artifactId' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get artifact ID error!'

CIX_BUILD_VERSION="$(yq -Mer '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'

#

SUBJECT="${CIX_SHARED}/gh_commit.json"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_RESULT_COMMIT="$(yq -Mer '.sha' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get commit SHA error!'

#

. $checks/strings/require.sh CIX_BOT_ID CIX_CHAT_ID

CIX_REP_OWNER_URL="https://github.com/${CIX_REP_OWNER}"
CIX_REP_URL="https://github.com/${CIX_REP_OWNER}/${CIX_REP_NAME}"

#

SUBJECT="${CIX_SHARED}/gh_${CIX_BUILD_VERSION}_release.json"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_RELEASE_URL="$(yq -Mer '.html_url' "${SUBJECT}")" \
 || . $checks/fail.sh 'Get release url error!'

#

CIX_CHANGES_URL="${CIX_REP_URL}/compare/${CIX_DST_COMMIT}...${CIX_RESULT_COMMIT}"
CIX_SRC_URL="${CIX_REP_URL}/commit/${CIX_SRC_COMMIT}"
CIX_DST_URL="${CIX_REP_URL}/commit/${CIX_DST_COMMIT}"
CIX_RESULT_URL="${CIX_REP_URL}/commit/${CIX_RESULT_COMMIT}"
CIX_ARTIFACT_URL="${CIX_REP_URL}/releases/download/${CIX_BUILD_VERSION}/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"

#

CIX_MESSAGE="[${CIX_REP_OWNER}](${CIX_REP_OWNER_URL}) / [${CIX_REP_NAME}](${CIX_REP_URL})"
CIX_MESSAGE+=$'\n'
CIX_MESSAGE+=$'\n'"\`*\` [${CIX_RESULT_COMMIT::7}](${CIX_RESULT_URL})"
CIX_MESSAGE+=$'\n'"\`|\\\`"
CIX_MESSAGE+=$'\n'"\`| *\` [${CIX_SRC_COMMIT::7}](${CIX_SRC_URL})"
CIX_MESSAGE+=$'\n'"\`*\` [${CIX_DST_COMMIT::7}](${CIX_DST_URL})"
CIX_MESSAGE+=$'\n'
CIX_MESSAGE+=$'\n'"\`${CIX_BUILD_VERSION}\`"
CIX_MESSAGE+=' / '"[Release](${CIX_RELEASE_URL})"
CIX_MESSAGE+=' / '"[Changes](${CIX_CHANGES_URL})"

case "${CIX_BUILD_VARIANT}" in
 'release')
  CIX_DOCS_URL="https://${CIX_REP_OWNER}.github.io/${CIX_REP_NAME}/docs/${CIX_BUILD_VERSION}"
  CIX_MESSAGE+=' / '"[Docs](${CIX_DOCS_URL})"
  CIX_MVN_URL='https://central.sonatype.com'
  CIX_MVN_REP="${CIX_MVN_URL}/artifact/${CIX_GROUP_ID}/${CIX_ARTIFACT_ID}"
  CIX_MESSAGE+=' / '"[Maven](${CIX_MVN_REP}/${CIX_BUILD_VERSION})"
 ;;
 'unstable'|'snapshot')
  CIX_MVN_URL='https://central.sonatype.com/repository/maven-snapshots'
  CIX_MVN_REP="${CIX_MVN_URL}/${CIX_GROUP_ID//.//}/${CIX_ARTIFACT_ID}"
  CIX_MESSAGE+=' / '"[Maven](${CIX_MVN_REP}/${CIX_BUILD_VERSION}/maven-metadata.xml)"
 ;;
 *) . $checks/fail.sh "\"${CIX_BUILD_VARIANT}\" is not supported!";;
esac

CIX_MESSAGE+=' / '"[Artifact](${CIX_ARTIFACT_URL})"

SUBJECT="${CIX_WORKDIR}/lib/build/libs/${CIX_ARTIFACT_ID}-${CIX_BUILD_VERSION}.jar"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_MESSAGE_DST="$(mktemp)"
rm "${CIX_MESSAGE_DST}"
. $tgbots/send_document.sh "${CIX_BOT_ID}" "${CIX_BOT_SECRET_SRC}" "${CIX_CHAT_ID}" "${CIX_MESSAGE}" "${SUBJECT}" "${CIX_MESSAGE_DST}"
