#!/usr/local/bin/bash

#

echo 'Check rates...'

. $cix/gh/check_rates.sh

#

echo 'Init...'

. $cix/gh/init.sh --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}"

echo 'Checkout...'

. $cix/git/checkout.sh --dst_branch "${VCS_DST_BRANCH}" --dst_commit "${VCS_DST_COMMIT}" --src_commit "${VCS_SRC_COMMIT}"

echo 'Config...'

. $cix/gh/config.sh --worker_pat_src GH_WORKER_PAT

echo 'Merge...'

. $cix/git/merge.sh --src_commit "${VCS_SRC_COMMIT}"

#

echo 'Not implemented!' >&2; exit 1 # todo

#
