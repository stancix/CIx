#!/usr/local/bin/bash

CIX_BUILD_VARIANT='release'

#

    gradle --project-dir "${CIX_WORKDIR}" 'checkLicense' \
 && gradle --project-dir "${CIX_WORKDIR}" 'checkCodeStyle' \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:check${CIX_BUILD_VARIANT^}Readme" \
 && gradle --project-dir "${CIX_WORKDIR}" 'lib:checkUnitTest' \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:check${CIX_BUILD_VARIANT^}Coverage" \
 && gradle --project-dir "${CIX_WORKDIR}" 'lib:checkCodeQuality' \
 && gradle --project-dir "${CIX_WORKDIR}" 'lib:checkDocs' \
 || . $checks/fail.sh "Checks \"${CIX_BUILD_VARIANT}\" error!"

#
