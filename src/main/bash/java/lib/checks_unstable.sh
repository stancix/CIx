#!/usr/local/bin/bash

CIX_BUILD_VARIANT='unstable'

#

    gradle --project-dir "${CIX_WORKDIR}" 'checkLicense' \
 && gradle --project-dir "${CIX_WORKDIR}" 'checkCodeStyle' \
 && gradle --project-dir "${CIX_WORKDIR}" "lib:check${CIX_BUILD_VARIANT^}Readme" \
 || . $checks/fail.sh "Checks \"${CIX_BUILD_VARIANT}\" error!"

#
