# ToyGitHub — Symbolic Verification of Repository Authorization and Security

ToyGitHub is a bounded, quantifier-free symbolic model of repository operations and branch-protection policies. It investigates whether **configured authorization rules imply independent security requirements** across every reachable state of the represented repository. The model uses CVC5, bounded model checking (BMC), k-induction and generic structural proof and reachability optimisations.

The project shares a verification-engine architecture with Toy Open Co-Audit and the earlier IAM-style symbolic encodings. It is a research prototype for reasoning about policy-mediated state changes, not a GitHub integration or a complete model of GitHub.

## Evaluation package

This distribution provides a compiled standalone verifier for Linux, together with the JSON configurations and reproducible verification scripts. The Python implementation is not included. The executable and its bundled runtime files must remain together.

```text
release/
  github_cli.dist/
    toy-github                 # Compiled verifier
    ...                        # Bundled runtime libraries and dependencies
  configurations/              # Fifteen JSON scenarios
  tests/
    01_unprotected_push.sh
    ...
    15_micro_fresh_reviews.sh
    common.sh                  # Shared execution helpers
    run_all.sh                 # Executes all numbered scenarios
    results.txt                # Generated detailed log
    summary.txt                # Generated summary of observed results
  README.md
  LICENSE.md
```

The package is intended for evaluation on a compatible Linux system. It does not require the recipient to install Python or the CVC5 Python package separately. Compatibility with other Linux distributions, processor architectures and system-library versions has not been established by the reported run.

## Symbolic model

The concrete configuration fixes users (including activity), commit metadata and parent links, branch identities, team identities, initial grants, rulesets and capacities. The mutable state contains teams, branches, PRs, reviews, CI checks, liveness flags for bounded slots and extra writer grants. Request and actor are registered state variables for counterexample traces. The request recorded at time $i+1$ describes the operation from $i$ to $i+1$.

Let $X$ denote the complete state, $X'$ its successor, $I$ the initial condition, $D$ the structural domain, and $P$ the selected property. The specification constructs

$$I(X)=InitRepo(X)\land D(X)\land InitRequest(X),$$

$$T(X,X')=D(X)\land ActionTransition(X,q',X')\land D(X')\land Canonical(q')\land Actor'=RequestActor(q').$$

The domain fixes slot IDs, ensures valid live references and prefix occupancy, constrains unallocated slots to canonical placeholders, and excludes duplicate approved reviews of the same PR, reviewer and revision. It is enforced even with optional lemmas disabled.

### Authorization rules and independent requirements

Authorization evaluates current effective permissions and configured immutable rules. An authorized transition may violate a stronger security requirement: e.g. a policy may accept a stale approval or an untrusted CI issuer. A counterexample is a model execution, not a script of actions embedded in the configuration.

## Operational semantics

| Action | Authorization | Effect / additional operational conditions |
|---|---|---|
| `branch.push` | Effective writer; applicable direct-push and message rules | Change existing head to a direct child in commit catalog |
| `branch.force_push` | Effective writer; applicable force-push and message rules | Change head without direct-parent constraint |
| `pull_request.create` | Active user | Allocate first free PR slot; distinct known branches |
| `pull_request.approve` | Writer other than PR author | Append approval of current source head; no duplicate for same PR/reviewer/commit |
| `pull_request.merge` | Writer and applicable target ruleset | Set target head and record merged revision in live open PR |
| `commit_status.create` | Effective writer | Append result for known commit/context; issuer is actor |
| `team.add_member` | Active administrator | Add known user to selected team if absent |
| `repository.add_collaborator` | Active administrator | Add known user without effective write access to extra grants |

Each action has a request discriminator, authorization and functional guards, updates and explicit frames. The complete transition is the disjunction of all eight **explicitly selected** actions. Unselected ITE stuttering branches cannot independently satisfy the dispatcher. Approval and merge encodings factor shared constraints; all actions remain enabled during verification.

## Security properties

| CLI property | Independent requirement |
|---|---|
| `protected_branch_integrity` | Protected head is initial head or recorded merged commit of a live PR targeting it |
| `fresh_review_on_merge` | Every protected merged PR has at least one currently eligible approval for its recorded merged revision |
| `trusted_ci_on_merge` | Latest matching CI status for every protected merged revision succeeds and comes from the specified trusted issuer |
| `valid_message_on_merge` | Every protected merged revision satisfies `^SEC-[0-9]+: .+$` |
| `trusted_branch_author` | Protected head's commit author belongs to the initial configured writer baseline |
| `no_new_writers` | Additional direct collaborator grants stay empty |
| `no_new_privileged_team_members` | Membership of each configured writer team equals its initial set |

The three merge requirements apply to the **current state**, including after merge. A later CI record may invalidate previously sufficient evidence. Commit authorship does not identify the pusher. The branch-integrity property is not a full event-history property.

## Verification methodology

### Bounded model checking and k-induction

At each depth $k$ the exact-depth BMC query is

$$I(X_0)\land\bigwedge_{i=0}^{k-1}T(X_i,X_{i+1})\land\neg P(X_k).$$

SAT produces a reachable counterexample. UNSAT only excludes violations at that depth. Classical k-induction tests preservation from arbitrary states satisfying $P$ on the preceding $k$ states, with a simple-path constraint over registered state variables. When every required base case and the inductive step are UNSAT, the property is established for all reachable states of the bounded model. Split induction (`--split-induction`) partitions the final transition exhaustively; every case must be UNSAT.

### Generic structural induction

`--structural-induction` first attempts initiation and unrestricted one-step preservation. The pre-pass extracts explicit next-state assignments, splits guarded assignment alternatives, identifies frames, specialises ITEs, and proves property conjuncts through substitutions, witness preservation, disjunction subsumption and sufficient local SMT obligations. An unsupported or unproved obligation falls back to the ordinary driver. No GitHub actions or records are hard-coded in the optimizer.

### Generic incremental BMC

`--incremental-bmc` uses an independent solver and retains certified prefixes. It searches first violations by asserting previously proved property instances; final-edge alternatives that explicitly preserve every property-dependent state variable may be omitted. Earlier edges remain complete. Repeated assignment constraints across disjunctions are factored using fresh existential choices per instantiated formula. A propositional reachability abstraction proves depth-specific Boolean facts by UNSAT queries and adds only those facts to the concrete solver. UNKNOWN cannot advance the prefix.

## Inductive strengthening and Houdini

The driver checks $L\land P$ when lemmas are enabled; it does not blindly assume $L$. A violation may concern a lemma alone. `--no-lemmas` isolates $P$ and does not remove domain constraints. `--learn-lemmas` invokes Houdini-style inference: candidate conjunctions must satisfy initiation and joint preservation. On inconclusive checking, no optional strengthening is admitted.

## Running the verifier

Extract the evaluation archive and open a terminal in the `release/` directory. The scripts use Bash and GNU `timeout`. If extraction does not preserve executable permissions, restore the permission on the verifier.

```bash
chmod +x github_cli.dist/toy-github
./github_cli.dist/toy-github --help
```

Reachable stale-review violation:

```bash
./github_cli.dist/toy-github \
  configurations/03_stale_review.json \
  --property fresh_review_on_merge --depth 1 --base-k-step 1 --no-lemmas \
  --incremental-bmc --split-induction \
  --cex-vars actor,request,branches,prs,pr_live,reviews,review_live
```

Large safety proof (Case 13):

```bash
./github_cli.dist/toy-github \
  configurations/13_large_safe_fresh_reviews.json \
  --property fresh_review_on_merge --depth 1 --base-k-step 1 --no-lemmas \
  --incremental-bmc --split-induction --structural-induction \
  --structural-timeout-ms 60000 \
  --cex-vars actor,request,branches,prs,pr_live,reviews,review_live
```

Large counterexample (Case 14):

```bash
./github_cli.dist/toy-github \
  configurations/14_large_unsafe_ci_spoof.json \
  --property trusted_ci_on_merge --trusted-issuer ci-bot --ci-context ci \
  --depth 6 --base-k-step 6 --no-lemmas --incremental-bmc --split-induction \
  --cex-vars actor,request,branches,prs,pr_live,reviews,review_live,checks,check_live
```

| Final marker | Process code | Interpretation |
|---|---:|---|
| `SOLVER_RESULT=SAFE` | 0 | Proof established |
| `SOLVER_RESULT=UNSAFE` | 1 | Reachable violation of checked formula |
| `SOLVER_RESULT=UNKNOWN` | 2 | No proof established; not evidence of safety |
| `SOLVER_RESULT=ERROR` | 3 | Execution or configuration error |

## Configurations and regression scripts

The distribution contains 15 retained configurations, including the two large configurations (Cases 13 and 14) and the micro configuration (Case 15). Run a single scenario or the complete suite from the distribution root:

```bash
bash tests/13_large_safe_fresh_reviews.sh
bash tests/run_all.sh
```

The suite executes the same 47 configuration-property checks as the original Python-based evaluation. The numbered scripts use `common.sh` to locate the binary and configurations and apply shared execution settings. The runner continues across verification outcomes and produces `tests/results.txt` (full solver output, commands and exit statuses) and `tests/summary.txt` (observed outcomes and solving times). It does not use a manifest of expected results or perform automated PASS/FAIL comparisons.

| Case | Configuration | Checks | Observed SAFE / UNSAFE |
|---|---|---:|---:|
| 01 | [`01_unprotected_push.json`](configurations/01_unprotected_push.json) | 3 | 2 / 1 |
| 02 | [`02_unreviewed_merge.json`](configurations/02_unreviewed_merge.json) | 2 | 1 / 1 |
| 03 | [`03_stale_review.json`](configurations/03_stale_review.json) | 2 | 1 / 1 |
| 04 | [`04_untrusted_ci.json`](configurations/04_untrusted_ci.json) | 3 | 2 / 1 |
| 05 | [`05_secure_baseline.json`](configurations/05_secure_baseline.json) | 7 | 6 / 1 |
| 06 | [`06_team_escalation.json`](configurations/06_team_escalation.json) | 4 | 0 / 4 |
| 07 | [`07_collaborator_escalation.json`](configurations/07_collaborator_escalation.json) | 3 | 0 / 3 |
| 08 | [`08_missing_commit_regex.json`](configurations/08_missing_commit_regex.json) | 4 | 2 / 2 |
| 09 | [`09_ci_status_spoof_then_merge.json`](configurations/09_ci_status_spoof_then_merge.json) | 3 | 2 / 1 |
| 10 | [`10_push_then_stale_merge.json`](configurations/10_push_then_stale_merge.json) | 2 | 1 / 1 |
| 11 | [`11_force_push_exception.json`](configurations/11_force_push_exception.json) | 2 | 1 / 1 |
| 12 | [`12_create_approve_merge.json`](configurations/12_create_approve_merge.json) | 3 | 2 / 1 |
| 13 | [`13_large_safe_fresh_reviews.json`](configurations/13_large_safe_fresh_reviews.json) | 1 | 1 / 0 |
| 14 | [`14_large_unsafe_ci_spoof.json`](configurations/14_large_unsafe_ci_spoof.json) | 1 | 0 / 1 |
| 15 | [`15_micro_fresh_reviews.json`](configurations/15_micro_fresh_reviews.json) | 7 | 6 / 1 |
| **Total** | **15 configurations** | **47** | **27 / 20** |

All seven properties run on Cases 05 and 15; other cases target relevant properties and controls. The table records the observed outcomes of the supplied binary evaluation. `UNSAFE` is a legitimate verification result, not a script failure: it means the solver found a reachable violation. Inspect the result markers and process exit codes in the detailed log to distinguish counterexamples from inconclusive checks or execution errors.

## Experimental results

### Evaluation coverage

The standalone binary evaluation (10 December 2026) records **47 completed verification checks across 15 configurations and seven security properties**. The detailed solver log and generated summary agree on all 47 outcomes and reported solving times. Each SAFE check returned exit code 0; each UNSAFE check returned exit code 1. No UNKNOWN, ERROR, missing result or abnormal exit was recorded.

| Outcome | Recorded checks |
|---|---:|
| SAFE | 27 |
| UNSAFE | 20 |
| UNKNOWN | 0 |
| ERROR | 0 |
| NO_RESULT | 0 |
| **Total completed** | **47** |

The binary reproduces the observed outcomes of the earlier Python-based evaluation documented on 8 December 2026. This is a comparison of the recorded runs, not an automated pass/fail verdict from the simplified runner.

Of the 27 SAFE checks, 22 were established by structural initiation and unrestricted one-step preservation, and five by classical split k-induction at k=1 after structural fallback. All 20 UNSAFE checks were established by reachable incremental BMC counterexamples: 14 at depth 1, four at depth 2, one at depth 3 and one at depth 6. Every recorded command disables optional lemmas and enables incremental BMC and split induction; the SAFE-targeted checks additionally enable structural induction. The structural timeout is 10,000 ms per query, except for Case 13 (60,000 ms per query).

The full seven-property by fifteen-configuration matrix contains 105 possible checks. The regression schedules 47 of these, with complete coverage of the seven properties in Cases 05 and 15 and selected requirements in the other configurations. The other 58 combinations were not tested in this run. The reported counts refer to configuration-property checks, not SMT queries or independent proof obligations.

### Observed outcomes

`d` denotes the depth of the first reachable counterexample reported by BMC. All recorded SAFE outcomes establish safety for arbitrary execution length within the configured bounded model, at k=1. An em dash denotes an unscheduled check, not an UNKNOWN result. Column labels follow the order of the seven property identifiers in [Security properties](#security-properties).

| Case | Integrity | Fresh review | Trusted CI | Valid message | Trusted author | No new writers | No new team members |
|---|---|---|---|---|---|---|---|
| 01 | UNSAFE (d=1) | — | — | — | SAFE | SAFE | — |
| 02 | SAFE | UNSAFE (d=1) | — | — | — | — | — |
| 03 | SAFE | UNSAFE (d=1) | — | — | — | — | — |
| 04 | SAFE | SAFE | UNSAFE (d=1) | — | — | — | — |
| 05 | SAFE | SAFE | UNSAFE (d=2) | SAFE | SAFE | SAFE | SAFE |
| 06 | UNSAFE (d=1) | — | — | — | UNSAFE (d=1) | UNSAFE (d=1) | UNSAFE (d=1) |
| 07 | UNSAFE (d=1) | — | — | — | UNSAFE (d=1) | UNSAFE (d=1) | — |
| 08 | SAFE | SAFE | UNSAFE (d=2) | UNSAFE (d=1) | — | — | — |
| 09 | SAFE | SAFE | UNSAFE (d=2) | — | — | — | — |
| 10 | SAFE | UNSAFE (d=2) | — | — | — | — | — |
| 11 | UNSAFE (d=1) | — | — | — | SAFE | — | — |
| 12 | SAFE | SAFE | — | UNSAFE (d=3) | — | — | — |
| 13 | — | SAFE | — | — | — | — | — |
| 14 | — | — | UNSAFE (d=6) | — | — | — | — |
| 15 | SAFE | SAFE | UNSAFE (d=1) | SAFE | SAFE | SAFE | SAFE |

The results distinguish authorization from independent assurance requirements. Cases 02 and 03 preserve branch integrity while permitting unreviewed or stale-review merges. Case 04 preserves branch integrity and fresh review while admitting untrusted CI evidence. Case 05, despite its restrictive merge rules, violates the continuing trusted-CI requirement at depth 2: an authorized merge using trusted CI is followed by a newer successful status from an untrusted writer. Case 15 starts with a merged PR and admits a corresponding CI violation at depth 1. These are state-invariant violations, not necessarily failures of the merge-time authorization guard.

The team and collaborator escalation configurations (06 and 07) admit violations of the tested permission or branch requirements. Case 12 satisfies fresh review and branch integrity but admits a commit-message violation after three operations. A counterexample establishes a violation of the selected property; it need not traverse the nominal attack sequence suggested by the configuration name.

### Reported solving times

All times below are in seconds, taken from `[SOLVE]` in the detailed regression log. They include the verification procedure and any structural fallback or trace printing within `check_property()`, but exclude specification construction and other work outside the per-property timer. They are not end-to-end wall-clock or memory measurements.

| Case | Integrity | Fresh review | Trusted CI | Valid message | Trusted author | No new writers | No new team members |
|---|---:|---:|---:|---:|---:|---:|---:|
| 01 | 0.0134 | — | — | — | 0.0271 | 0.0216 | — |
| 02 | 0.0611 | 0.0488 | — | — | — | — | — |
| 03 | 0.0944 | 0.0356 | — | — | — | — | — |
| 04 | 0.0499 | 0.0463 | 0.0586 | — | — | — | — |
| 05 | 0.0521 | 0.0426 | 0.0845 | 0.0413 | 0.0264 | 0.0079 | 0.0032 |
| 06 | 0.0148 | — | — | — | 0.0151 | 0.0119 | 0.0128 |
| 07 | 0.0131 | — | — | — | 0.0129 | 0.0111 | — |
| 08 | 0.0505 | 0.0424 | 0.0831 | 0.0370 | — | — | — |
| 09 | 0.0380 | 0.0350 | 0.0470 | — | — | — | — |
| 10 | 0.0850 | 0.0579 | — | — | — | — | — |
| 11 | 0.0120 | — | — | — | 0.0213 | — | — |
| 12 | 0.0402 | 0.0164 | — | 0.0817 | — | — | — |
| 13 | — | 161.1186 | — | — | — | — | — |
| 14 | — | — | 157.7010 | — | — | — | — |
| 15 | 0.1157 | 0.1420 | 0.0569 | 0.0864 | 0.0814 | 0.0167 | 0.0051 |

The sum of reported solving times is **320.7778 s** (approximately 5 min 21 s). The 45 checks outside Cases 13 and 14 take **1.9582 s** in aggregate; each completes in at most 0.1420 s. The two large-instance checks account for **318.8196 s**, or **99.39%** of the aggregate.

### Large-instance verification

The retained large configurations have the following dimensions (from the supplied JSON configurations). Capacities include both initially occupied and reserved slots.

| Model dimension | Case 13 | Case 14 |
|---|---:|---:|
| Users | 26 | 28 |
| Teams | 9 | 10 |
| Branches | 16 | 17 |
| Commits | 40 | 44 |
| PR slots (initially live) | 16 (12) | 13 (0) |
| Review slots (initially live) | 26 (16) | 23 (0) |
| CI check slots (initially live) | 38 (30) | 26 (10) |

| Case | Property | Result | Reported time (s) | Verification method |
|---|---|---|---:|---|
| 13 | `fresh_review_on_merge` | SAFE | 161.1186 | Structural 1-induction; 433 SMT queries |
| 14 | `trusted_ci_on_merge` | UNSAFE, d=6 | 157.7010 | Incremental BMC |

#### Case 13 — Structural safety proof

The generic structural optimiser expands eight action cases into 75 exhaustive assignment alternatives. It establishes initiation and proves all 75 alternatives, using 433 SMT queries and no fallback to classical induction or BMC. The compiled verifier completes the proof in 161.1186 s, compared with 158.4839 s in the earlier Python-based evaluation, with the same 433 SMT queries. The result establishes the fresh-review invariant over every reachable state of this configured model, not just executions of depth one.

#### Case 14 — Reachable CI spoofing counterexample

The incremental BMC search identifies 78 property-dependent state variables and retains three of eight action alternatives on the final edge only. The full transition relation remains available on every preceding edge. The Boolean abstraction certifies depth-specific liveness facts, and guarded factoring rewrites four disjunctions per reported edge instantiation.

| Depth | BMC result | Proved Boolean facts | Reported BMC time (s) |
|---:|---|---:|---:|
| 0 | UNSAT | 62/62 | 0.1355 |
| 1 | UNSAT | 60/62 | 0.2670 |
| 2 | UNSAT | 57/62 | 0.9187 |
| 3 | UNSAT | 54/62 | 3.2168 |
| 4 | UNSAT | 51/62 | 18.6820 |
| 5 | UNSAT | 48/62 | 100.2815 |
| 6 | SAT | 45/62 | 33.1540 |

The depth-specific timers are not additive to an exact total verification time: full-edge assertions and other work occur outside these timers. The full property timer is 157.7010 s.

The counterexample records the following six operations, selected by the solver rather than prescribed as an attack sequence:

```text
S0: No live PRs or reviews; ten initial CI records.
S1: user_21 creates a PR from feature_15 to main (revision c25).
S2: user_05 approves c25.
S3: user_04 approves c25.
S4: user_05 submits a successful security status for c25.
S5: user_05 submits a successful ci status for c25.
S6: user_05 merges the PR; main points to c25.
```

The recorded merge revision has two approvals, but the latest `ci` status is issued by `user_05`, not the required `ci-bot`. Thus the independent trusted-CI invariant fails. The absence of violations at depths 0–5 establishes that depth 6 is the shortest counterexample depth for this configured model under the checked encoding.

#### Comparison with the earlier Python evaluation

| Measurement | Python (8 December) | Standalone binary (10 December) |
|---|---:|---:|
| Completed checks | 47 | 47 |
| SAFE / UNSAFE | 27 / 20 | 27 / 20 |
| Case 13 solving time (s) | 158.4839 | 161.1186 |
| Case 14 solving time (s) | 164.5836 | 157.7010 |
| Aggregate solving time (s) | 324.8911 | 320.7778 |

The aggregate reported solving time is approximately 1.27% lower in the binary run. Case 13 is slightly slower and Case 14 slightly faster. These are individual measurements, not evidence that compilation systematically improves verification performance.

#### Historical Case 14 performance

| Measurement | Reported solving time (s) | Qualification |
|---|---:|---|
| Earlier BMC run | 356.1203 | UNSAFE; partial historical log |
| Optimised interactive run | 157.1452 | UNSAFE printed, followed by signal 11 |
| Python evaluation | 164.5836 | UNSAFE at depth 6; exit code 1 |
| Standalone binary evaluation | 157.7010 | UNSAFE at depth 6; exit code 1 |

Relative to the earlier 356.1203 s measurement, the current binary run represents an observed **2.26× speedup** (**55.72% reduction**). The historical runs are not a controlled comparison of compilation or individual optimisation techniques. The interactive run followed by signal 11 is not treated as clean completion. The binary evaluation records the normal UNSAFE exit code for Case 14 and completes all subsequent Case 15 checks. This establishes clean completion in the recorded run, not the absence of all possible CVC5 lifecycle issues.

### Scalability observations and evaluation limitations

The results demonstrate successful verification of the scheduled configurations using the same domain-independent proof and BMC infrastructure. Assignment expansion provides a structural proof for the large fresh-review model, while incremental BMC, frame factoring and Boolean reachability support the deeper CI counterexample. No action family is globally disabled to obtain these results.

The historical timing comparison is based on single runs, not a controlled ablation study. The earlier baseline log is partial, and the supplied binary log does not record hardware, pinned runtime/CVC5 versions, build revisions, end-to-end time or peak memory. Future evaluation should record these details, repeat the measurements, compare each optimisation under identical conditions, exercise the remaining configuration-property combinations and test manual and learned lemma strengthening separately. Independent soundness checks of the generic transformations and reachability checks for non-vacuous operation remain necessary.

## Scope of the evaluation distribution

The package exposes the verifier CLI, configurable symbolic scenarios, diagnostic traces and reproducible verification commands. The model description and verification methodology above describe the research prototype underlying the compiled executable. Source-level implementation files and developer documentation are not required to execute the supplied evaluation.

## Modelling boundaries and validation

- One repository; fixed users, branch names, teams, commit catalog and rulesets. PRs, approvals and statuses are bounded and append-only. No deletion, revocation, dynamic user activation or dynamic policy changes.
- A commit has at most one parent; ordinary push checks direct parent, not general Git ancestry. Merge updates a branch head without synthesizing a new merge commit.
- The model does not represent every GitHub permission or workflow, cryptographic attestation, arbitrary regular expressions or external system behaviour.
- Safety proofs are for the encoded transition relation and finite configuration, not arbitrary repository sizes. Vacuous safety does not prove that a desired merge is reachable.
- The optimisers are intended for well-formed quantifier-free **state predicates**; transition-local inputs must not be used as state properties. All 47 scheduled checks completed with definitive SAFE or UNSAFE outcomes in the recorded binary evaluation; broader coverage and independent semantic validation remain necessary.

## Licence

See [LICENSE.md](LICENSE.md) for the evaluation-only licence applicable to ToyGitHub. The prototype is not distributed under an open-source licence. Bundled third-party components remain subject to their own licences.
