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

gradle --project-dir "${CIX_WORKDIR}" 'dokkaGeneratePublicationHtml' \
 || . $checks/fail.sh "Assemble \"${CIX_BUILD_VARIANT}\" docs error!"

#

SUBJECT="${CIX_WORKDIR}/lib/build/docs/${CIX_BUILD_VARIANT}/index.html"
. $checks/files/not_empty.sh "${SUBJECT}"

#
