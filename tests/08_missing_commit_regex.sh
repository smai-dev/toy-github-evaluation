#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=08_missing_commit_regex

run_case "$CONFIG" valid_message_on_merge \
    --depth 1 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction \
    --cex-vars actor,request,branches,prs,pr_live

run_case "$CONFIG" fresh_review_on_merge \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,prs,pr_live,reviews,review_live

run_case "$CONFIG" protected_branch_integrity \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,prs,pr_live

run_case "$CONFIG" trusted_ci_on_merge \
    --depth 2 --base-k-step 2 --no-lemmas --incremental-bmc --split-induction --trusted-issuer ci-bot --ci-context ci \
    --cex-vars actor,request,branches,prs,pr_live,checks,check_live
