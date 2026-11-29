#!/usr/local/bin/bash

#

echo 'Check rates...'

. $cix/gh/check_rates.sh

#

echo 'Init...'

. $cix/gh/init.sh --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}"

echo 'Checkout...'

. $cix/git/checkout.sh --src_commit "${VCS_SRC_COMMIT}" --dst_branch "${VCS_DST_BRANCH}"

echo 'Config...'

. $cix/gh/config.sh --worker_pat_src GH_WORKER_PAT

echo 'Merge...'

. $cix/git/merge.sh --src_commit "${VCS_SRC_COMMIT}"

#

echo 'Assemble...'

. $cix/java/lib/assemble.sh --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}" --build_variant 'unstable' --signing_alias "${SIGNING_ALIAS}"

# .../java/lib/commit.sh
# .../java/lib/unstable/check.sh

#

# .../gh/push.sh
# .../java/lib/unstable/mvn/deploy.sh
# .../java/lib/unstable/gh/release.sh
# .../java/lib/unstable/message.sh

#

echo 'Not implemented!' >&2; exit 1 # todo
