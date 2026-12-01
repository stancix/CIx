#!/usr/local/bin/bash

unset CIX_DST_BRANCH
unset CIX_DST_COMMIT
unset CIX_SRC_COMMIT

while [[ $# -gt 0 ]]; do
 . $checks/ints/gt.sh $# 1 'Wrong flags!'
 case "$1" in
  '--dst_branch') [[ -v CIX_DST_BRANCH ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_DST_BRANCH="$2"; shift 2;;
  '--dst_commit') [[ -v CIX_DST_COMMIT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_DST_COMMIT="$2"; shift 2;;
  '--src_commit') [[ -v CIX_SRC_COMMIT ]] && . $checks/fail.sh "\"$1\" already used!"
   CIX_SRC_COMMIT="$2"; shift 2;;
  *) . $checks/fail.sh "\"$1\" is not supported!";;
 esac
done

. $checks/strings/require.sh CIX_DST_BRANCH CIX_DST_COMMIT CIX_SRC_COMMIT

git -C "${CIX_WORKDIR}" fetch origin "${CIX_DST_BRANCH}" --quiet \
 || . $checks/fail.sh "Git fetch \"${CIX_DST_BRANCH}\" error!"

git -C "${CIX_WORKDIR}" fetch origin "${CIX_SRC_COMMIT}" --quiet \
 || . $checks/fail.sh "Git fetch \"${CIX_SRC_COMMIT}\" error!"

git -C "${CIX_WORKDIR}" switch "${CIX_DST_BRANCH}" --quiet \
 || . $checks/fail.sh "Git switch \"${CIX_DST_BRANCH}\" error!"

ACTUAL_DST_COMMIT="$(git -C "${CIX_WORKDIR}" rev-parse HEAD)" \
 || . $checks/fail.sh 'Get dst commit error!'
. $checks/strings/eq.sh "${ACTUAL_DST_COMMIT}" "${CIX_DST_COMMIT}" 'Wrong dst commit!'
