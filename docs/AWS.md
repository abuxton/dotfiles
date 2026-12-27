# AWS Access

How AWS access works in these dotfiles, and the helpers `.aws_profile` adds.

## Access model

| Identity | Used for | Not used for |
| --- | --- | --- |
| Root user | AWS console sign-in only | CLI, Terraform, SSM, any client |
| IAM user (source profile) | Only as the `source_profile` that assumes the role | Direct API calls |
| IAM role, assumed with MFA (`DOTFILES_AWS_PROFILE`) | CLI, Terraform, SSM Session Manager | |

No access keys are exported by the dotfiles. The AWS CLI reads profiles from
`~/.aws/config` and caches the temporary role session in `~/.aws/cli/cache`.

## `~/.aws/config` shape

```ini
[profile lv426-iac]            # IAM user; keys live in ~/.aws/credentials
region = eu-west-2

[profile lv426]                # role assumed for all work
role_arn = arn:aws:iam::<account-id>:role/<role-name>
source_profile = lv426-iac
mfa_serial = arn:aws:iam::<account-id>:mfa/<device-name>
duration_seconds = 14400
region = eu-west-2
```

The default profile is set per machine: `DOTFILES_AWS_PROFILE` in
`machines/<name>.sh` (`lv426` on the home Mac). Where it is set, `.aws_profile`
sets `AWS_PROFILE` to it in every new shell, so a bare `aws` call uses the
role, not `[default]`. Where it is empty (the work Macs), `AWS_PROFILE` is
left unset. An `AWS_PROFILE` already set, for example in `~/.bash_secrets`,
wins; switch for one session with `aws_use <profile>`.

## Commands

### Identity and profiles

| Command | What it does |
| --- | --- |
| `aws_whoami` | Show the current profile and caller ARN. Warns if the credentials are root. |
| `aws_use` | List profiles and show the current one. |
| `aws_use <profile>` | Switch `AWS_PROFILE` in this shell. |
| `aws_console` | Open the console sign-in page (the only place to use root). |

The first AWS call in a session prompts for an MFA code. The CLI caches the
role session for `duration_seconds` (4 hours above).

### Tools that cannot prompt for MFA

Terraform and some SDK clients can't answer an MFA prompt. Export a temporary
session into the shell first:

```bash
aws_session_export          # uses $AWS_PROFILE; prompts for MFA if needed
terraform plan
aws_session_clear           # unset the exported session
```

These are short-lived STS credentials, not stored keys.

### SSM Session Manager

Requires `session-manager-plugin` (`brew install --cask session-manager-plugin`).
Targets can be an instance ID or a `Name` tag (first running match).

| Command | What it does |
| --- | --- |
| `aws_ssm_ls` | List instances registered with SSM and their ping status. |
| `aws_ssm <target>` | Open a shell on the instance. |
| `aws_ssm_forward <target> <remote-port> [local-port]` | Forward a port on the instance to `localhost`. |

Examples:

```bash
aws_ssm_ls
aws_ssm web-01
aws_ssm_forward web-01 5432          # localhost:5432 -> instance:5432
aws_ssm_forward i-0abc123 80 8080    # localhost:8080 -> instance:80
```

The plain CLI equivalents:

```bash
aws ssm start-session --target i-0abc123
aws ssm start-session --target i-0abc123 \
  --document-name AWS-StartPortForwardingSession \
  --parameters 'portNumber=5432,localPortNumber=5432'
```
