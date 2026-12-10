#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=15_micro_fresh_reviews

run_case "$CONFIG" fresh_review_on_merge \
    --depth 1 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,prs,pr_live,reviews,review_live

run_case "$CONFIG" protected_branch_integrity \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,prs,pr_live

run_case "$CONFIG" valid_message_on_merge \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,prs,pr_live

run_case "$CONFIG" trusted_ci_on_merge \
    --depth 1 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --trusted-issuer ci-bot --ci-context ci \
    --cex-vars actor,request,branches,prs,pr_live,checks,check_live

run_case "$CONFIG" trusted_branch_author \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,teams,extra_writers

run_case "$CONFIG" no_new_writers \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,extra_writers

run_case "$CONFIG" no_new_privileged_team_members \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,teams
