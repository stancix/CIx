#!/usr/local/bin/bash

#

echo 'Check rates...'

. $cix/gh/check_rates.sh

echo 'Check TSA...'

. $cix/tsa/check_tsa.sh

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

echo 'Assemble...'

. $cix/java/lib/assemble_metadata.sh --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}" --build_variant 'release'
. $cix/java/lib/assemble_artifact.sh --build_variant 'release'
. $cix/java/lib/assemble_docs.sh --build_variant 'release'
. $cix/java/lib/jar_sign.sh --signing_password_src SIGNING_PASSWORD

#

echo 'Commit...'

. $cix/java/lib/commit.sh --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}" --dst_branch "${VCS_DST_BRANCH}"

#

echo 'Checks...'

. $cix/java/lib/checks_release.sh

#

echo 'Push...'

. $cix/gh/push.sh --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}" --worker_pat_src GH_WORKER_PAT

echo 'Docs push...'

. $cix/java/lib/docs_push.sh --build_variant 'release' --rep_name "${VCS_REP_NAME}" --rep_owner "${VCS_REP_OWNER}" --worker_pat_src GH_WORKER_PAT

echo 'Deploy...'

. $cix/java/lib/mvn_deploy.sh --gpg_password_src GPG_PASSWORD --password_src MVN_PASSWORD --user "${MVN_USER}"

#

echo 'GitHub release...'

. $cix/java/lib/gh_release.sh --build_variant 'release' --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}" --dst_commit "${VCS_DST_COMMIT}" --worker_pat_src GH_WORKER_PAT --signing_password_src SIGNING_PASSWORD

#

echo 'Message...'

. $cix/java/lib/message.sh --build_variant 'release' --rep_owner "${VCS_REP_OWNER}" --rep_name "${VCS_REP_NAME}" --src_commit "${VCS_SRC_COMMIT}" --dst_commit "${VCS_DST_COMMIT}" --bot_id "${WORKER_BOT_ID}" --bot_secret_src WORKER_BOT_SECRET --chat_id "${WORKER_CHAT_ID}"

#
