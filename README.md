# ToyGitHub — Symbolic Verification of Repository Authorization and Security

ToyGitHub is a research prototype for symbolic verification of repository authorization, software engineering workflows, branch protection and access control.

Its objective is to establish whether configured authorization policies and operational semantics imply independently specified security requirements across reachable repository states.

The framework combines symbolic transition systems, SMT solving, bounded model checking, k-induction, structural induction, incremental reachability analysis and invariant learning to establish formal safety guarantees or automatically discover violating execution traces.

## Key Features

- **Repository authorization:** verification of repository permissions, team memberships, collaborator grants and branch-protection policies.
- **Workflow security:** verification of pull request creation, review, approval and merge operations.
- **Review integrity:** detection of missing, stale and insufficient approval evidence.
- **CI/CD security:** verification of trusted CI issuers and detection of spoofed status records.
- **Privilege escalation analysis:** automated discovery of security violations arising from team membership and collaborator permission changes.
- **Branch integrity:** verification of protected branch updates, commit authorship and commit-message requirements.
- **Inductive verification:** structural proofs, invariant learning and unbounded safety guarantees within the configured model.
- **Counterexample generation:** automatic discovery of reachable execution traces demonstrating security violations.

## Symbolic Model

The framework represents a repository as a symbolic transition system comprising:

- An initial state describing users, teams, branches, commits, permissions and protection rules.
- A transition relation defining authorized repository operations and their effects.
- Independent security properties specifying the intended repository guarantees.

The model uses quantifier-free SMT constraints, finite entity catalogues, explicit operational guards and complete frame conditions.

The mutable state includes team memberships, branch heads, pull requests, review records, CI status records and additional collaborator grants.

Review evidence is associated with specific commit revisions. Updating the source branch of a pull request does not automatically transfer existing approvals to the new revision.

Security properties are defined independently of configurable authorization rules, enabling the verification engine to detect discrepancies between permitted operations and intended security requirements.

## Operational Semantics

| Action | Description |
|---|---|
| `branch.push` | Updates a branch head to a direct child of the current commit. |
| `branch.force_push` | Updates a branch head without the direct-parent restriction. |
| `pull_request.create` | Creates a pull request between existing branches. |
| `pull_request.approve` | Records an eligible review of the current source revision. |
| `pull_request.merge` | Merges a pull request subject to configured protection rules. |
| `commit_status.create` | Records a CI status for a commit and context. |
| `team.add_member` | Adds a user to an existing team. |
| `repository.add_collaborator` | Grants additional direct repository write access. |

Each operation is represented by explicit authorization guards, functional preconditions, state updates and frame conditions.

## Security Properties

| Property | Description |
|---|---|
| `protected_branch_integrity` | Ensures protected branch heads correspond to their initial commits or recorded pull request merges. |
| `fresh_review_on_merge` | Ensures protected merged pull requests have eligible approval evidence for their recorded merged revisions. |
| `trusted_ci_on_merge` | Ensures the latest applicable CI status for a protected merged revision is successful and issued by a trusted identity. |
| `valid_message_on_merge` | Ensures protected merged revisions satisfy the required commit-message format. |
| `trusted_branch_author` | Ensures protected branch head commits originate from authors in the initial writer baseline. |
| `no_new_writers` | Prevents additional direct collaborator write grants. |
| `no_new_privileged_team_members` | Prevents changes to the initial membership of configured writer teams. |

These requirements are expressed as state invariants. In particular, review and CI requirements continue to apply after a pull request has been merged.

## Verification Engine

The verification engine integrates the following techniques:

- SMT-based symbolic reasoning using CVC5.
- Incremental bounded model checking.
- K-induction with split proof obligations.
- Structural induction over transition alternatives.
- Incremental reachability analysis.
- Symbolic assignment extraction and substitution.
- Frame reasoning and witness preservation.
- Structural implication and disjunction subsumption.
- Transition factoring and property-dependent final-edge reduction.
- Houdini-style inductive invariant learning.

Verification produces one of the following principal outcomes:

- **SAFE:** the property is established for arbitrary execution lengths within the configured symbolic model.
- **UNSAFE:** a reachable counterexample demonstrates a violation of the checked formula.
- **UNKNOWN:** the verification procedure has not established either safety or a reachable violation.

Execution errors and resource limitations are reported separately.

When optional invariant strengthening is enabled, verification checks the conjunction of the selected property and invariant candidates. The `--no-lemmas` option isolates the original security property.

## Experimental Evaluation

The configuration suite comprises 15 scenarios, eight modeled actions, seven independent security properties and 47 scheduled verification checks.

The scenarios cover unprotected branches, unreviewed merges, stale reviews, untrusted CI evidence, privilege escalation, commit-message requirements, force-push exceptions and large repository configurations.

### Regression Results

| Metric | Result |
|---|---:|
| Configurations | 15 |
| Verification checks | 47 |
| SAFE | 27 |
| UNSAFE | 20 |
| UNKNOWN | 0 |
| ERROR | 0 |
| NO_RESULT | 0 |
| Completed verification checks | 47/47 |

The standalone binary evaluation completed all 47 scheduled checks with definitive outcomes.

Of the 27 SAFE outcomes, 22 were established through structural one-step induction and five through classical split k-induction at k=1.

All 20 UNSAFE outcomes were established through reachable counterexamples generated by incremental bounded model checking.

### Selected Verification Results

| Scenario | Property | Result | Solving time (s) |
|---|---|---|---:|
| Unprotected push | Branch integrity | UNSAFE | 0.0134 |
| Unreviewed merge | Fresh review | UNSAFE | 0.0488 |
| Stale review | Fresh review | UNSAFE | 0.0356 |
| Untrusted CI | Trusted CI | UNSAFE | 0.0586 |
| Secure baseline | Branch integrity | SAFE | 0.0521 |
| Secure baseline | Fresh review | SAFE | 0.0426 |
| Secure baseline | Trusted CI | UNSAFE | 0.0845 |
| Team escalation | Privileged team membership | UNSAFE | 0.0128 |
| Collaborator escalation | No new writers | UNSAFE | 0.0111 |
| Missing commit regex | Valid message | UNSAFE | 0.0370 |
| Large secure repository | Fresh review | SAFE | 161.1186 |
| Large CI spoofing scenario | Trusted CI | UNSAFE | 157.7010 |

All 45 checks outside the two large configurations complete in approximately 0.15 seconds or less per check in the reported standalone binary evaluation.

The aggregate solving time across the 47 verification checks is approximately 321 seconds.

The reported times correspond to verification solving time and exclude symbolic specification construction and other computations outside the verification timers.

### Scalability Evaluation

The two largest configurations contain:

| Model dimension | Case 13 | Case 14 |
|---|---:|---:|
| Users | 26 | 28 |
| Teams | 9 | 10 |
| Branches | 16 | 17 |
| Commits | 40 | 44 |
| Pull request capacity | 16 | 13 |
| Review capacity | 26 | 23 |
| CI status capacity | 38 | 26 |

**Case 13 — Large secure repository**

The structural verification engine establishes the fresh-review invariant through 75 exhaustive transition alternatives and 433 SMT queries, without falling back to classical k-induction.

The proof establishes safety for arbitrary execution lengths within the configured model.

**Case 14 — Large CI spoofing scenario**

Incremental bounded model checking discovers a reachable violation of the trusted-CI requirement at depth 6.

The counterexample demonstrates that configured repository rules can permit a merge supported by successful CI evidence issued by an untrusted identity.

The solver discovers the counterexample automatically, without a prescribed execution sequence.

## Getting Started

The evaluation distribution includes a standalone Linux x86-64 executable, its runtime dependencies, configuration scenarios and regression tests.

No Python environment or separate CVC5 installation is required. The executable and its bundled runtime libraries must remain together.

### Clone the Repository

```bash
git clone https://github.com/smai-dev/toy-github-evaluation.git
cd toy-github-evaluation
```

If necessary, restore executable permissions:

```bash
chmod +x github_cli.dist/toy-github
```

### Verify a Configuration

From the repository root:

```bash
./github_cli.dist/toy-github \
    configurations/05_secure_baseline.json \
    --property fresh_review_on_merge \
    --depth 1 \
    --base-k-step 1 \
    --no-lemmas \
    --incremental-bmc \
    --split-induction \
    --structural-induction
```

### Discover a Reachable Security Violation

```bash
./github_cli.dist/toy-github \
    configurations/03_stale_review.json \
    --property fresh_review_on_merge \
    --depth 1 \
    --base-k-step 1 \
    --no-lemmas \
    --incremental-bmc \
    --split-induction \
    --cex-vars actor,request,branches,prs,pr_live,reviews,review_live
```

### Verify a Large Configuration

```bash
./github_cli.dist/toy-github \
    configurations/13_large_safe_fresh_reviews.json \
    --property fresh_review_on_merge \
    --depth 1 \
    --base-k-step 1 \
    --no-lemmas \
    --incremental-bmc \
    --split-induction \
    --structural-induction \
    --structural-timeout-ms 60000
```

Display the available verification options:

```bash
./github_cli.dist/toy-github --help
```

### Run the Complete Regression Suite

From the repository root:

```bash
cd tests
bash run_all.sh
```

The regression suite executes all 47 scheduled verification checks across the 15 configuration scenarios.

It generates:

- `results.txt`: complete verification output, proof diagnostics and counterexamples.
- `summary.txt`: verification outcomes and solving times for each configuration and property.

Display the verification summary:

```bash
cat summary.txt
```

### Run an Individual Scenario

From the `tests/` directory:

```bash
bash 13_large_safe_fresh_reviews.sh
```

## Configuration Scenarios

| Configuration | Scenario |
|---|---|
| `01_unprotected_push` | Direct updates to protected branches. |
| `02_unreviewed_merge` | Merge without sufficient review evidence. |
| `03_stale_review` | Merge relying on approval of an obsolete revision. |
| `04_untrusted_ci` | Merge supported by untrusted CI evidence. |
| `05_secure_baseline` | Restrictive branch-protection and authorization rules. |
| `06_team_escalation` | Privilege escalation through team membership. |
| `07_collaborator_escalation` | Privilege escalation through direct collaborator grants. |
| `08_missing_commit_regex` | Missing commit-message enforcement. |
| `09_ci_status_spoof_then_merge` | Spoofed CI evidence followed by a merge. |
| `10_push_then_stale_merge` | Branch update followed by a stale-review merge. |
| `11_force_push_exception` | Force-push exceptions affecting protected branches. |
| `12_create_approve_merge` | Complete pull request lifecycle. |
| `13_large_safe_fresh_reviews` | Large repository with restrictive review requirements. |
| `14_large_unsafe_ci_spoof` | Large repository admitting untrusted CI evidence. |
| `15_micro_fresh_reviews` | Small configuration exercising all seven security properties. |

The configuration files are available in the `configurations/` directory. Users can modify the provided configurations or define additional scenarios to investigate authorization policies, repository governance and software engineering workflow security.

## Scope and Limitations

ToyGitHub operates over explicitly configured symbolic models with finite entity catalogues and bounded allocation capacities. Inductive proofs establish safety for arbitrary execution lengths within these modeling boundaries.

The framework models a restricted set of repository operations and authorization mechanisms. It does not represent every GitHub permission, Git operation, workflow or external integration.

The current model assumes a single repository, fixed users, branch identities, commit catalogues and protection rules. Dynamic policy updates, approval revocation, cryptographic CI attestation and arbitrary Git commit graphs are outside its scope.

Security guarantees depend on the fidelity of the symbolic model, configured policies, operational semantics and independent security specifications. Safety proofs do not independently establish operational liveness or non-vacuity.

The experimental results cover 47 scheduled configuration-property checks rather than the complete matrix of 105 possible combinations.

## Research Directions

- Scalable symbolic verification of software engineering workflows.
- Automated reasoning about repository authorization and privilege escalation.
- Property-directed abstraction and automatic invariant generation.
- Formal verification of autonomous coding agent actions.
- Verification of long-horizon agent execution trajectories.
- Verifier-guided agent development, evaluation and post-training.
- Integration of symbolic verification into CI/CD security and software governance.

## Licence

See [LICENSE.md](LICENSE.md) for the evaluation-only licence applicable to ToyGitHub.

The implementation is distributed as a compiled evaluation binary. Bundled third-party components remain subject to their respective licences.
