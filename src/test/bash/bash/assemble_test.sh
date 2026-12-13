#!/usr/local/bin/bash

SCRIPT='src/main/bash/bash/assemble.sh'

echo "Running test for \"${SCRIPT}\"..."

. $asserts/files/execs.sh "${SCRIPT}"

if ! /usr/local/bin/bash -n "${SCRIPT}"; then
 echo "\"${SCRIPT}\" has invalid syntax!" >&2; exit 1; fi

STDOUT="$(mktemp)"
STDERR="$(mktemp)"

#

TEST_REP_OWNER='testrepowner'
TEST_REP_NAME='testrepname'
TEST_VARIANT='testvariant'
TEST_VERSION='testversion'
TEST_ALIAS='testalias'
TEST_GROUP='testgroup'

CIX_WORKDIR="$(mktemp -d)" || exit 1

printf '%s' "\
[[ '--build_variant' == \"\$1\" ]] || exit 1
[[ \"${TEST_VARIANT}\" == \"\$2\" ]] || exit 1
mkdir '${CIX_WORKDIR}/build/'
mkdir '${CIX_WORKDIR}/build/yml/'
printf '%s' '{
 \"repository\":{\"owner\":\"${TEST_REP_OWNER}\",\"name\":\"${TEST_REP_NAME}\"},
 \"build\":{\"variant\":\"${TEST_VARIANT}\",\"version\":\"${TEST_VERSION}\"},
 \"signing\":{\"alias\":\"${TEST_ALIAS}\",\"group\":\"${TEST_GROUP}\"}
}' > '${CIX_WORKDIR}/build/yml/metadata.yml'
mkdir '${CIX_WORKDIR}/build/tar/'
printf '42' > '${CIX_WORKDIR}/build/tar/${TEST_REP_NAME}-${TEST_VERSION}.tar.gz'
" > "${CIX_WORKDIR}/assemble.sh"
chmod +x "${CIX_WORKDIR}/assemble.sh"

#

:> "${STDOUT}"
:> "${STDERR}"
rm -rf "${CIX_WORKDIR}/build/"
PATH="${mocks}/curl/bin:${PATH}" \
 CIX_WORKDIR="${CIX_WORKDIR}" \
 MOCKS_CURL_HTTP_CODE=500 \
 "${SCRIPT}" --rep_owner "${TEST_REP_OWNER}" --rep_name "${TEST_REP_NAME}" --build_variant "${TEST_VARIANT}" --signing_alias "${TEST_ALIAS}" > "${STDOUT}" 2> "${STDERR}"
. $asserts/ints/eq.sh "${SCRIPT}" "$?" 1
. $asserts/files/empty.sh "${STDOUT}"
. $asserts/files/equals.sh "${STDERR}" 'Check signing group error!'$'\n'

#

:> "${STDOUT}"
:> "${STDERR}"
rm -rf "${CIX_WORKDIR}/build/"
PATH="${mocks}/curl/bin:${PATH}" \
 CIX_WORKDIR="${CIX_WORKDIR}" \
 MOCKS_CURL_HTTP_CODE=200 \
 "${SCRIPT}" --rep_owner "${TEST_REP_OWNER}" --rep_name "${TEST_REP_NAME}" --build_variant "${TEST_VARIANT}" --signing_alias "${TEST_ALIAS}" > "${STDOUT}" 2> "${STDERR}"
. $asserts/ints/eq.sh "${SCRIPT}" "$?" 0
. $asserts/files/empty.sh "${STDOUT}"
. $asserts/files/empty.sh "${STDERR}"

#

rm -rf "${CIX_WORKDIR}"
rm "${STDOUT}"
rm "${STDERR}"
