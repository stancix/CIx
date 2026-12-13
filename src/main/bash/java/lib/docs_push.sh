#!/usr/local/bin/bash

#

unset CIX_BUILD_VARIANT
unset CIX_REP_NAME
unset CIX_REP_OWNER
unset CIX_WORKER_PAT_SRC

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--build_variant') [[ -v CIX_BUILD_VARIANT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_BUILD_VARIANT="$2"; shift 2;;
  '--rep_name') [[ -v CIX_REP_NAME ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_NAME="$2"; shift 2;;
  '--rep_owner') [[ -v CIX_REP_OWNER ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_REP_OWNER="$2"; shift 2;;
  '--worker_pat_src') [[ -v CIX_WORKER_PAT_SRC ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_WORKER_PAT_SRC="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_BUILD_VARIANT CIX_REP_NAME CIX_REP_OWNER CIX_WORKER_PAT_SRC

#

SUBJECT="${CIX_WORKDIR}/lib/build/yml/maven_metadata.yml"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_BUILD_VERSION="$(yq -Mer -p=yml -o=json '.version' "${SUBJECT}" 2> /dev/null)" \
 || . $checks/fail.sh 'Get version error!'

#

CIX_COMMIT_MESSAGE="docs:${CIX_BUILD_VERSION}"
CIX_COMMIT_TAG="docs/${CIX_BUILD_VERSION}"

. $ghx/refs/not_exists.sh "${CIX_REP_OWNER}" "${CIX_REP_NAME}" "tags/${CIX_COMMIT_TAG}"

#

SUBJECT="${CIX_WORKDIR}/lib/build/docs/${CIX_BUILD_VARIANT}/index.html"
. $checks/files/not_empty.sh "${SUBJECT}"

#

CIX_DOCS_PATH="${CIX_SHARED}/docs"
mkdir "${CIX_DOCS_PATH}" || exit 1

#

VCS_URL="https://github.com/${CIX_REP_OWNER}/${CIX_REP_NAME}.git"

git -C "${CIX_DOCS_PATH}" init --quiet \
 || . $checks/fail.sh 'Git init error!'

git -C "${CIX_DOCS_PATH}" remote add origin "${VCS_URL}" \
 || . $checks/fail.sh 'Git remotes error!'

#

SUBJECT="${CIX_SHARED}/gh_user.json"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_USER_NAME="$(yq -Mer -p=json -o=json '.name' "${SUBJECT}")" \
 || . $checks/fail.sh 'Get user name error!'

CIX_USER_ID="$(yq -Mer -p=json -o=json '.id' "${SUBJECT}")" \
 || . $checks/fail.sh 'Get user ID error!'

CIX_USER_LOGIN="$(yq -Mer -p=json -o=json '.login' "${SUBJECT}")" \
 || . $checks/fail.sh 'Get user login error!'

CIX_USER_EMAIL="${CIX_USER_ID}+${CIX_USER_LOGIN}@users.noreply.github.com"

git -C "${CIX_DOCS_PATH}" config 'user.name' "${CIX_USER_NAME}" \
 || . $checks/fail.sh 'Git config name error!'

git -C "${CIX_DOCS_PATH}" config 'user.email' "${CIX_USER_EMAIL}" \
 || . $checks/fail.sh 'Git config email error!'

#

SUBJECT="${CIX_SHARED}/gh_gpg_keys.json"
. $checks/files/not_empty.sh "${SUBJECT}"

CIX_WORKER_KEY_ID="$(yq -Mer '.[0].key_id' "${SUBJECT}")" \
 || . $checks/fail.sh 'Get GPG key ID error!'

git -C "${CIX_DOCS_PATH}" config gpg.program '/usr/local/bin/gpg_loopback.sh' \
 || . $checks/fail.sh 'Git config GPG program error!'

git -C "${CIX_DOCS_PATH}" config user.signingkey "${CIX_WORKER_KEY_ID}" \
 || . $checks/fail.sh 'Git config GPG key error!'

#

CIX_DOCS_BRANCH='gh-pages'

GITHUBX_API='https://api.github.com'
GITHUBX_API_VERSION='2026-03-10'
HTTP_CODE=$(curl -m 8 -w '%{http_code}' \
 "${GITHUBX_API}/repos/${CIX_REP_OWNER}/${CIX_REP_NAME}/git/ref/heads/${CIX_DOCS_BRANCH}" \
 --header 'Accept: application/vnd.github+json' \
 --header "X-GitHub-Api-Version: ${GITHUBX_API_VERSION}" \
 -o /dev/null 2>/dev/null)

if [[ $? != 0 ]]; then
 echo 'Request error!' >&2; exit 1
elif [[ "${HTTP_CODE}" == '200' ]]; then
 git -C "${CIX_DOCS_PATH}" fetch origin "${CIX_DOCS_BRANCH}" --quiet \
  || . $checks/fail.sh "Git fetch \"${CIX_DOCS_BRANCH}\" error!"
 git -C "${CIX_DOCS_PATH}" switch "${CIX_DOCS_BRANCH}" --quiet \
  || . $checks/fail.sh "Git switch \"${CIX_DOCS_BRANCH}\" error!"
elif [[ "${HTTP_CODE}" == '404' ]]; then
 git -C "${CIX_DOCS_PATH}" checkout --orphan "${CIX_DOCS_BRANCH}" --quiet \
  || . $checks/fail.sh "Git checkout \"${CIX_DOCS_BRANCH}\" error!"
 printf '%s' "${CIX_REP_NAME}" > "${CIX_DOCS_PATH}/index.html" || exit 1
 git -C "${CIX_DOCS_PATH}" add "${CIX_DOCS_PATH}/index.html" \
  || . $checks/fail.sh 'Git add error!'
 GPG_HOMEDIR="${CIX_SHARED}/.gnupg" \
  git -C "${CIX_DOCS_PATH}" commit -S -m 'init pages' \
  || . $checks/fail.sh 'Git sign commit error!'
 git -C "${CIX_DOCS_PATH}" -c http.extraHeader="$(printf 'Authorization: Basic %s' "$(printf 'x-access-token:%s' "${!CIX_WORKER_PAT_SRC}" | base64 -w0)")" \
  push -u origin "${CIX_DOCS_BRANCH}" \
  || . $checks/fail.sh 'Push error!'
else
 echo 'Response error!' >&2; exit 1
fi

#

CHECKS_PATH="${CIX_DOCS_PATH}/docs/${CIX_BUILD_VERSION}"
if [[ -L "${CHECKS_PATH}" ]]; then
 echo "\"${CHECKS_PATH}\" is a symlink!" >&2; exit 1
elif [[ -e "${CHECKS_PATH}" ]]; then
 if [[ ! -d "${CHECKS_PATH}" ]]; then
  echo "\"${CHECKS_PATH}\" is not a dir!" >&2; exit 1; fi
 echo 'Docs version error!' >&2; exit 1
fi

mkdir -p "${CIX_DOCS_PATH}/docs" || exit 1
cp -r "${CIX_WORKDIR}/lib/build/docs/${CIX_BUILD_VARIANT}" "${CIX_DOCS_PATH}/docs/${CIX_BUILD_VERSION}" \
 || . $checks/fail.sh 'Copy docs error!'

#

git -C "${CIX_DOCS_PATH}" add . \
 || . $checks/fail.sh 'Git add error!'

GPG_HOMEDIR="${CIX_SHARED}/.gnupg" \
 git -C "${CIX_DOCS_PATH}" commit -S -m "${CIX_COMMIT_MESSAGE}" \
 || . $checks/fail.sh 'Git sign commit error!'

GPG_HOMEDIR="${CIX_SHARED}/.gnupg" \
 git -C "${CIX_DOCS_PATH}" tag -s "${CIX_COMMIT_TAG}" -m "${CIX_COMMIT_MESSAGE}" \
 || . $checks/fail.sh 'Git sign tag error!'

git -C "${CIX_DOCS_PATH}" -c http.extraHeader="$(printf 'Authorization: Basic %s' "$(printf 'x-access-token:%s' "${!CIX_WORKER_PAT_SRC}" | base64 -w0)")" \
 push --follow-tags \
 || . $checks/fail.sh 'Push error!'

#
