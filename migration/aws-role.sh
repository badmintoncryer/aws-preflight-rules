#!/usr/bin/env bash
# Changes who may use the AWS role of the monthly verification. Run it on your own machine with an administrator profile:
#
#   AWS_PROFILE=<profile> migration/aws-role.sh show          the current policy, changes nothing
#   AWS_PROFILE=<profile> migration/aws-role.sh add           also lets main of aws-preflight-rules use the role
#   AWS_PROFILE=<profile> migration/aws-role.sh remove-cdk    takes cdk-preflight out. Only after the first monthly run here
#   AWS_PROFILE=<profile> migration/aws-role.sh restore FILE  puts a saved policy back
#
# Every change is shown first, asks for "yes", and saves the policy as it was. Needs the AWS CLI and jq.
set -euo pipefail
account=502761806921
role=cdkpf-monthly-verify
sid=AwsPreflightRulesMain
# GitHub writes the numbers of the owner and the repository since July 15, 2026. The oidc-subject workflow prints this value
subject='repo:badmintoncryer@64848616/aws-preflight-rules@1512429946:ref:refs/heads/main'
issuer=token.actions.githubusercontent.com

have="$(aws sts get-caller-identity --query Account --output text)"
if [ "$have" != "$account" ]; then echo "this profile is for account $have, not $account"; exit 1; fi
now="$(aws iam get-role --role-name "$role" --query Role.AssumeRolePolicyDocument --output json | jq -S .)"

change() {
  if [ "$now" = "$1" ]; then echo "nothing to change"; exit 0; fi
  diff -u <(echo "$now") <(echo "$1") || true
  read -r -p "Change the trust policy of $role like this? Type yes: " answer
  if [ "$answer" != yes ]; then echo "nothing was changed"; exit 1; fi
  saved="$role-trust-$(date +%Y%m%d-%H%M%S)-$$.json"
  echo "$now" > "$saved"
  aws iam update-assume-role-policy --role-name "$role" --policy-document "$1"
  echo "done. The policy as it was: $saved"
  echo "to go back: $0 restore $saved"
}

case "${1:-}" in
  show) echo "$now" ;;
  add)
    # A statement of its own, so that the one of cdk-preflight is not touched
    change "$(echo "$now" | jq -S --arg sid "$sid" --arg sub "$subject" --arg iss "$issuer" --arg acc "$account" '
      .Statement |= ((if type == "array" then . else [.] end) | map(select(.Sid != $sid)) + [{
        Sid: $sid, Effect: "Allow", Action: "sts:AssumeRoleWithWebIdentity",
        Principal: { Federated: "arn:aws:iam::\($acc):oidc-provider/\($iss)" },
        Condition: { StringEquals: { "\($iss):aud": "sts.amazonaws.com", "\($iss):sub": $sub } }
      }])')" ;;
  remove-cdk)
    if ! echo "$now" | jq -e --arg sid "$sid" 'any(.Statement[]; .Sid == $sid)' > /dev/null; then echo "run add first"; exit 1; fi
    change "$(echo "$now" | jq -S '.Statement |= map(select((.Condition // {} | tostring | test("badmintoncryer(@[0-9]+)?/cdk-preflight")) | not))')" ;;
  restore) change "$(jq -S . "${2:?which file}")" ;;
  *) sed -n '2,10s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
