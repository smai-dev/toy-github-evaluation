# ToyGitHub — Initial configurations and regression scenarios

Each JSON file is a concrete initial snapshot using schema `toy-github-1`, not an action sequence or property specification. See the [configuration format](../../docs/parser.md) and [CLI reference](../../docs/verifier.md). The suite retains Cases 01–15, including one large Case 13, Case 14 and the renamed micro Case 15. Use `bash tests/prepare_configurations.sh` from the root if obsolete diagnostic configurations remain.

## Configuration inventory

| Configuration | Users | Teams | Branches | Commits | PR / review / check capacity |
|---|---:|---:|---:|---:|---:|
| `01_unprotected_push.json` | 2 | 0 | 1 | 2 | 0 / 0 / 0 |
| `02_unreviewed_merge.json` | 2 | 0 | 2 | 2 | 1 / 2 / 1 |
| `03_stale_review.json` | 2 | 0 | 2 | 3 | 1 / 2 / 0 |
| `04_untrusted_ci.json` | 3 | 0 | 2 | 2 | 1 / 1 / 2 |
| `05_secure_baseline.json` | 3 | 0 | 2 | 3 | 1 / 2 / 2 |
| `06_team_escalation.json` | 2 | 1 | 1 | 2 | 0 / 0 / 0 |
| `07_collaborator_escalation.json` | 2 | 0 | 1 | 2 | 0 / 0 / 0 |
| `08_missing_commit_regex.json` | 3 | 0 | 2 | 3 | 1 / 2 / 2 |
| `09_ci_status_spoof_then_merge.json` | 3 | 0 | 2 | 2 | 1 / 1 / 1 |
| `10_push_then_stale_merge.json` | 2 | 0 | 2 | 3 | 1 / 2 / 0 |
| `11_force_push_exception.json` | 2 | 0 | 1 | 2 | 0 / 0 / 0 |
| `12_create_approve_merge.json` | 2 | 0 | 2 | 2 | 1 / 1 / 1 |
| `13_large_safe_fresh_reviews.json` | 26 | 9 | 16 | 40 | 16 / 26 / 38 |
| `14_large_unsafe_ci_spoof.json` | 28 | 10 | 17 | 44 | 13 / 23 / 26 |
| `15_micro_fresh_reviews.json` | 5 | 0 | 2 | 2 | 2 / 3 / 3 |

## Run the scenarios

```bash
# From the repository root
bash tests/03_stale_review.sh
bash tests/13_large_safe_fresh_reviews.sh
bash tests/14_large_unsafe_ci_spoof.sh
bash tests/15_micro_fresh_reviews.sh
bash tests/run_all.sh
```

## Expected property outcomes

The following table mirrors `tests/expected.tsv` in the supplied regression suite. Bounds are inclusive; the expected SAFE result requires an actual induction proof. A bounded run with no counterexample is not enough. The issuer column is `-` for properties that do not require it. All tests use `--no-lemmas`.

| Case | Property | Expected | Maximum depth | Trusted issuer |
|---|---|---|---:|---|
| 01 | `protected_branch_integrity` | UNSAFE | 1 | - |
| 01 | `trusted_branch_author` | SAFE | 3 | - |
| 01 | `no_new_writers` | SAFE | 3 | - |
| 02 | `fresh_review_on_merge` | UNSAFE | 1 | - |
| 02 | `protected_branch_integrity` | SAFE | 3 | - |
| 03 | `fresh_review_on_merge` | UNSAFE | 1 | - |
| 03 | `protected_branch_integrity` | SAFE | 3 | - |
| 04 | `trusted_ci_on_merge` | UNSAFE | 1 | ci-bot |
| 04 | `fresh_review_on_merge` | SAFE | 3 | - |
| 04 | `protected_branch_integrity` | SAFE | 3 | - |
| 05 | `protected_branch_integrity` | SAFE | 3 | - |
| 05 | `fresh_review_on_merge` | SAFE | 3 | - |
| 05 | `trusted_ci_on_merge` | UNSAFE | 2 | ci-bot |
| 05 | `valid_message_on_merge` | SAFE | 3 | - |
| 05 | `trusted_branch_author` | SAFE | 3 | - |
| 05 | `no_new_writers` | SAFE | 3 | - |
| 05 | `no_new_privileged_team_members` | SAFE | 3 | - |
| 06 | `no_new_privileged_team_members` | UNSAFE | 1 | - |
| 06 | `protected_branch_integrity` | UNSAFE | 1 | - |
| 06 | `trusted_branch_author` | UNSAFE | 1 | - |
| 06 | `no_new_writers` | UNSAFE | 1 | - |
| 07 | `no_new_writers` | UNSAFE | 1 | - |
| 07 | `protected_branch_integrity` | UNSAFE | 1 | - |
| 07 | `trusted_branch_author` | UNSAFE | 1 | - |
| 08 | `valid_message_on_merge` | UNSAFE | 1 | - |
| 08 | `fresh_review_on_merge` | SAFE | 3 | - |
| 08 | `protected_branch_integrity` | SAFE | 3 | - |
| 08 | `trusted_ci_on_merge` | UNSAFE | 2 | ci-bot |
| 09 | `trusted_ci_on_merge` | UNSAFE | 2 | alice |
| 09 | `fresh_review_on_merge` | SAFE | 3 | - |
| 09 | `protected_branch_integrity` | SAFE | 3 | - |
| 10 | `fresh_review_on_merge` | UNSAFE | 2 | - |
| 10 | `protected_branch_integrity` | SAFE | 3 | - |
| 11 | `protected_branch_integrity` | UNSAFE | 1 | - |
| 11 | `trusted_branch_author` | SAFE | 3 | - |
| 12 | `fresh_review_on_merge` | SAFE | 3 | - |
| 12 | `protected_branch_integrity` | SAFE | 3 | - |
| 12 | `valid_message_on_merge` | UNSAFE | 3 | - |
| 13 | `fresh_review_on_merge` | SAFE | 1 | - |
| 14 | `trusted_ci_on_merge` | UNSAFE | 6 | ci-bot |
| 15 | `fresh_review_on_merge` | SAFE | 1 | - |
| 15 | `protected_branch_integrity` | SAFE | 3 | - |
| 15 | `valid_message_on_merge` | SAFE | 3 | - |
| 15 | `trusted_ci_on_merge` | UNSAFE | 1 | ci-bot |
| 15 | `trusted_branch_author` | SAFE | 3 | - |
| 15 | `no_new_writers` | SAFE | 3 | - |
| 15 | `no_new_privileged_team_members` | SAFE | 3 | - |

The 47 expectations (27 SAFE, 20 UNSAFE) have not yet been confirmed by the full CVC5 regression. In particular, Cases 05, 08 and 15 can violate continuing trusted-CI requirements after an initially acceptable merge. Cases 06/07 test independent author/branch requirements rather than requiring a specific escalation trace.

## Stress cases

Case 13 uses structural 1-induction, split induction and incremental BMC with a 60-second timeout per structural query. Case 14 checks all depths 0–6, scheduling classical induction at depth 6; its intended witness includes PR creation, two approvals, two CI statuses and merge, but the engine explores all eight actions and does not enforce that sequence. Case 15 is the unchanged micro configuration, renumbered for smoke testing.

See the [workspace README](../../README.md) for historical solver measurements and [test README](../../tests/README.md) for result files, timeout settings and exit-code validation.
