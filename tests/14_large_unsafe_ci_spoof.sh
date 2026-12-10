#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=14_large_unsafe_ci_spoof

run_case "$CONFIG" trusted_ci_on_merge \
    --depth 6 --base-k-step 6 --no-lemmas --incremental-bmc --split-induction --trusted-issuer ci-bot --ci-context ci \
    --cex-vars actor,request,branches,prs,pr_live,reviews,review_live,checks,check_live
