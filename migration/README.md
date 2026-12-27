# Moving the rules and their operations here

Until now the rules, and everything that proves them right, lived in cdk-preflight. This page says what moves, what stays, and how to switch and go back.
The folder is deleted when the migration is over.

**Today:** cdk-preflight is still the source. `sync.yml` copies from it every day, and nothing here runs on AWS by schedule.
**After the switch:** this repository is the source, and cdk-preflight and terraform-provider-preflight only read the bundle.

## What moves and what stays

| Moves here | Stays in cdk-preflight |
| --- | --- |
| `rules/` and `bundle-rules.ts` | The CDK plugin and its CLI (`src/`), the GitHub Action |
| `bench/`: deploying the fail templates, fixtures, reports, leftovers | `bench/perf.ts` (speed of the plugin) |
| `scripts/`: every sweep and scan of the rules | `scripts/smoke.sh` (the published package) |
| `test/`: the tests of the rules and of the tools above | The tests of the plugin, CLI, exports and report |
| `monthly-verify`, `leftover-check`, `monthly-crossrule`, and the rule jobs of `build` | `build` for the plugin, `release` to npm and PyPI |
| `AGENTS.md` and the skills for finding, adding and fixing rules | The opt-in quota check with `bench/verify-quota.sh`, `docs/rules.md` |
| The issue forms for false positives and missed errors | A form for problems of the plugin itself |

`src/private/` here is a copy of how cdk-preflight evaluates a rule, because the tools have to judge what CDK users will see. It stays a copy.
New here: what a rule does on Terraform is part of adding a rule ([docs/terraform.md](../docs/terraform.md)).

## Who can use the AWS role

This repository is public, so this matters. Four things have to fail before a stranger's code can reach the account:

1. The trust policy names one subject: this repository, by its number, on `main`. A pull request has another subject (`...:pull_request`).
2. GitHub gives no OIDC token to a workflow run of a pull request from a fork.
3. Jobs that ask for a token start by schedule or by hand only, and only on `main`. `scripts/check-workflows.ts` checks this in CI.
4. When a branch is verified, only its `rules/` is used. The scripts that hold the credentials are those of `main`.

What remains: whoever can push to `main` can use the role. That is the same as in cdk-preflight today.

GitHub writes the subject of this repository with numbers, `repo:badmintoncryer@64848616/aws-preflight-rules@1512429946:ref:refs/heads/main`, because it
was created after July 15, 2026. A policy with the old form (`repo:badmintoncryer/aws-preflight-rules:...`) does not match. The `oidc-subject`
workflow prints the real value without using AWS.

## The day of the switch

Not before the monthly verification of January 2, 2027 (03:00 in Japan) has finished cleanly in cdk-preflight. **(K)** marks what only the maintainer can do.

1. **Clear the desk.** Merge or close the open pull requests of cdk-preflight that touch rules. Check that no `monthly-verify` run is in progress there.
2. **(K) Let this repository use the role.** `migration/aws-role.sh add`. It saves the current policy, shows the difference and asks before it changes anything.
3. **Rehearse with one rule.** Nothing is scheduled yet, so this is the only run:
   ```console
   $ gh workflow run monthly-verify.yml -R badmintoncryer/aws-preflight-rules -f rules=pf-sqs-fifo-name-suffix
   ```
   The rule comes out CONFIRMED and nothing is left behind. If not, stop here. Nothing has been switched yet.
4. **Stop the schedules of cdk-preflight.** From here on nothing runs twice:
   ```console
   $ for w in monthly-verify leftover-check monthly-crossrule; do gh workflow disable $w.yml -R badmintoncryer/cdk-preflight; done
   ```
5. **Take the last copy.** Run `sync` here once more, and wait for `ci` to say that the bundle still equals cdk-preflight byte for byte.
6. **Switch cdk-preflight** with one pull request: the build reads the bundle of a pinned commit of this repository (`CDKPF_RULES_BUNDLE`), the
   moved files go away, and a daily workflow proposes the next commit. Its check is that `src/rules.generated.ts` does not change by one byte.
7. **Switch this repository** with one commit, `npx tsx migration/switch.ts`: it turns the schedules on, removes `sync.yml` and the comparison
   with cdk-preflight, puts the issue forms in place and takes the notes about the migration out of the guides.
8. **Watch** the first `leftover-check` (06:00 the next morning) and the first `monthly-verify` (the 2nd of the next month).
9. **(K) Close the old door**, after that first monthly run: `migration/aws-role.sh remove-cdk`.

## Going back

Until step 6 is merged, going back is `gh workflow enable` for the three workflows of cdk-preflight. After it:

1. Disable the three workflows here (`gh workflow disable`), so that nothing runs twice.
2. Revert the pull request of step 6. cdk-preflight has its own `rules/` again, as of the switch. Rules added here since then are copied over with
   `git checkout`-ed folders: the format is the same on both sides.
3. Enable the three workflows of cdk-preflight. Its access to the role is still there, because step 9 comes a month later.
4. Revert the commit of step 7. The daily copy starts again.
5. **(K)** `migration/aws-role.sh restore <saved file>`, if the role should be exactly as before.
