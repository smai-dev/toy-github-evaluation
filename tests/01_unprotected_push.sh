#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=01_unprotected_push

run_case "$CONFIG" protected_branch_integrity \
    --depth 1 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction \
    --cex-vars actor,request,branches,prs,pr_live

run_case "$CONFIG" trusted_branch_author \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,branches,teams,extra_writers

run_case "$CONFIG" no_new_writers \
    --depth 3 --base-k-step 1 --no-lemmas --incremental-bmc --split-induction --structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS" \
    --cex-vars actor,request,extra_writers
