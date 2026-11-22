# snowflake_dcm

[![DCM pipeline](https://github.com/WI-KIWI/snowflake_dcm/actions/workflows/dcm.yml/badge.svg?branch=main)](https://github.com/WI-KIWI/snowflake_dcm/actions/workflows/dcm.yml)
[![uv](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/astral-sh/uv/main/assets/badge/v0.json)](https://github.com/astral-sh/uv)
[![prek](https://img.shields.io/badge/prek-enabled-brightgreen)](https://github.com/j178/prek)
[![yamlfmt](https://img.shields.io/badge/code%20style-yamlfmt-blue)](https://github.com/google/yamlfmt)
[![yamllint](https://img.shields.io/badge/lint-yamllint-blue)](https://github.com/adrienverge/yamllint)
[![Dependabot](https://img.shields.io/badge/dependabot-enabled-025E8C?logo=dependabot)](.github/dependabot.yml)
[![Snowflake DCM](https://img.shields.io/badge/Snowflake-DCM%20Projects-29B5E8?logo=snowflake&logoColor=white)](https://docs.snowflake.com/en/user-guide/dcm-projects/dcm-projects-use)

Infrastructure-as-code for a Snowflake medallion layout, managed with
[Snowflake DCM Projects](https://docs.snowflake.com/en/user-guide/dcm-projects/dcm-projects-use)
and the Snowflake CLI (`snow dcm`). Python tooling is managed with [uv](https://docs.astral.sh/uv/).

## What this project deploys

| Database      | Layer  | Purpose                          | Schemas   |
|---------------|--------|----------------------------------|-----------|
| `"10_BRONZE"` | Bronze | Raw / landed data                | `EXT_STG` |
| `"20_SILVER"` | Silver | Data Vault 2.0 (dbt)             | `STAGE`, `RAW_VAULT`, `BUSINESS_VAULT`, `DM_PREP` (star-schema tables) |
| `"30_GOLD"`   | Gold   | Business-ready data (dbt)        | `DATA_MARTS` (views for consumers), `SEMANTIC_LAYER` (semantic views, Cortex Agents) |

> **Quoting:** these database names start with a digit, so Snowflake only accepts them
> as double-quoted identifiers, which are case-sensitive. Always write them as
> `"10_BRONZE"`, `"20_SILVER"` and `"30_GOLD"`, in definitions, queries and grants.

The DCM project object itself lives at `OPS_DB.IAC.DCM_MEDALLION`, outside the
databases it manages, so it is not affected by changes to them.

## Repository layout

```
snowflake_dcm/
├── .github/
│   ├── workflows/dcm.yml                # CI/CD: secret scan → lint → plan → (approved) deploy
│   ├── actions/setup-dcm/action.yml     # shared setup: uv, key file, manifest, SNOW_CONN
│   └── dependabot.yml                   # weekly updates: uv packages, GitHub Actions
├── .gitleaks.toml                       # secret-scan rules (defaults + Snowflake account id)
├── manifest.example.yml                 # DCM manifest template (committed)
├── manifest.yml                         # your copy with the real account identifier (git-ignored)
├── sources/
│   └── definitions/
│       ├── 00_databases.sql             # DEFINE DATABASE statements
│       ├── 10_schemas.sql               # DEFINE SCHEMA statements
│       ├── 20_warehouses.sql            # DEFINE WAREHOUSE (DBT_WH)
│       ├── 30_roles.sql                 # DEFINE ROLE (TECH_ROLE__DBT)
│       └── 90_grants.sql                # privileges for TECH_ROLE__DBT
├── setup/
│   ├── 00_bootstrap_trial.example.sql   # one-time account bootstrap (template, committed)
│   └── 00_bootstrap_trial.sql           # your filled-in copy (git-ignored)
├── pyproject.toml / uv.lock             # uv-managed tooling (snowflake-cli)
└── out/                                 # local output from `snow dcm plan` (git-ignored)
```

## Accounts, roles and objects

| Item                | Name                     | Notes                                              |
|---------------------|--------------------------|----------------------------------------------------|
| Account (target)    | `<ORGNAME>-<ACCOUNTNAME>` | Your account, target `TRIAL` in `manifest.yml`    |
| Deployer role       | `TECH_ROLE__DCM`                | Owns the DCM project and every object it deploys   |
| Service user        | `TECH_USER__DCM`                | `TYPE = SERVICE`, key-pair (JWT) authentication    |
| Warehouse           | `DCM_WH`                 | Standard, Gen1, XSMALL, auto-suspend 60 s          |
| Project home        | `OPS_DB.IAC`           | Holds the DCM project object                       |
| CLI connection      | `snowflake_trial_dcm`    | In `~/.snowflake/connections.toml`                 |
| dbt role            | `TECH_ROLE__DBT`                 | Deployed by DCM; see "dbt access" below            |
| dbt warehouse       | `DBT_WH`                 | Deployed by DCM; Standard, Gen1, XSMALL            |

### dbt access (`TECH_ROLE__DBT`)

`TECH_ROLE__DBT` is defined in `sources/definitions/30_roles.sql`, is granted to `SYSADMIN`, and has:

| Scope                        | Privileges                                                                  |
|------------------------------|-----------------------------------------------------------------------------|
| `DBT_WH`                     | `USAGE`, `OPERATE`                                                          |
| `"10_BRONZE"`, `"20_SILVER"`, `"30_GOLD"` | `USAGE`, `CREATE SCHEMA`                                       |
| `"10_BRONZE".EXT_STG`        | `USAGE`, `CREATE TABLE / VIEW / EXTERNAL TABLE / STAGE / FILE FORMAT`       |
| `"20_SILVER".STAGE`, `RAW_VAULT`, `BUSINESS_VAULT`, `DM_PREP` | `USAGE`, `CREATE TABLE`, `CREATE VIEW`                |
| `"30_GOLD".DATA_MARTS`                              | `USAGE`, `CREATE TABLE`, `CREATE VIEW`                |
| `"30_GOLD".SEMANTIC_LAYER`                          | `USAGE`, `CREATE SEMANTIC VIEW`, `CREATE AGENT`, `CREATE VIEW` |

dbt owns every schema, table and view it creates, so it needs no future grants for its
own objects. If another role loads data into `EXT_STG`, that role must grant
`SELECT` to `TECH_ROLE__DBT` on the objects it creates.

## Prerequisites

- [uv](https://docs.astral.sh/uv/getting-started/installation/) (for example, `brew install uv`)
- `ACCOUNTADMIN` access to the target account, for the one-time bootstrap only
- `openssl`, to generate the key pair

Install the tooling (this provides the `snow` CLI inside the project environment):

```bash
uv sync
uv run snow --version
uv run prek install    # enable the git pre-commit hook (once per clone)
```

All tool versions are pinned exactly (`snowflake-cli` in `dependencies`, `prek` and
`yamllint` in the `dev` group) and locked in `uv.lock`. Dependabot
(`.github/dependabot.yml`) opens a weekly PR against the default branch (`main`) to update them.

### Pre-commit hooks

`.pre-commit-config.yaml` runs with [prek](https://prek.j178.dev) on every commit:
whitespace / end-of-file / line-ending fixes, YAML and TOML syntax, merge-conflict
markers, large files, **private keys** (`detect-private-key`), `uv lock` when
`pyproject.toml` changes, `yamlfmt` and `yamllint --strict`. SQL is not formatted.

```bash
uv run prek run --all-files    # run all hooks on the whole repo
```

## One-time setup

### 1. Generate a key pair for the service user

```bash
mkdir -p ~/.snowflake/keys
openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -nocrypt \
  -out ~/.snowflake/keys/snowflake_trial_dcm_rsa_key.p8
openssl rsa -in ~/.snowflake/keys/snowflake_trial_dcm_rsa_key.p8 -pubout \
  -out ~/.snowflake/keys/snowflake_trial_dcm_rsa_key.pub
chmod 600 ~/.snowflake/keys/snowflake_trial_dcm_rsa_key.p8
```

The private key (`.p8`) never leaves your machine and must never be committed.

### 2. Create your manifest

```bash
cp manifest.example.yml manifest.yml
```

Replace `<ORGNAME>-<ACCOUNTNAME>` in `manifest.yml` with your account identifier.
`manifest.yml` is git-ignored, so the account identifier is never committed.

### 3. Bootstrap the account

```bash
cp setup/00_bootstrap_trial.example.sql setup/00_bootstrap_trial.sql
# Print the public key body (no BEGIN/END lines) to paste into the script:
grep -v -- '-----' ~/.snowflake/keys/snowflake_trial_dcm_rsa_key.pub | tr -d '\n'; echo
```

Replace `<PASTE_PUBLIC_KEY_BODY_HERE>` in `setup/00_bootstrap_trial.sql` with that value,
then run the whole script as `ACCOUNTADMIN` in a Snowsight worksheet. The script is safe
to re-run: it uses `IF NOT EXISTS` and plain grants. It creates:

- the role `TECH_ROLE__DCM`, with `CREATE DATABASE`, `CREATE WAREHOUSE` and `CREATE ROLE` on the account
- the Gen1 warehouse `DCM_WH`
- `OPS_DB.IAC`, with `CREATE DCM PROJECT` granted to `TECH_ROLE__DCM`
- the service user `TECH_USER__DCM`, with the public key attached

> If `DCM_WH` already existed before you ran the script, `CREATE WAREHOUSE IF NOT EXISTS`
> skips it. To switch an existing warehouse to Gen1:
> `ALTER WAREHOUSE DCM_WH SUSPEND; ALTER WAREHOUSE DCM_WH SET GENERATION = '1';`

### 4. Add the CLI connection

Add this block to `~/.snowflake/connections.toml`, and keep that file at `chmod 600`:

```toml
[snowflake_trial_dcm]
account = "<ORGNAME>-<ACCOUNTNAME>"
host = "<ORGNAME>-<ACCOUNTNAME>.snowflakecomputing.com"
user = "TECH_USER__DCM"
authenticator = "SNOWFLAKE_JWT"
private_key_file = "~/.snowflake/keys/snowflake_trial_dcm_rsa_key.p8"  # use the absolute path if ~ is not expanded
role = "TECH_ROLE__DCM"
warehouse = "DCM_WH"
database = "OPS_DB"
schema = "IAC"
```

Check that the connection works:

```bash
uv run snow connection test -c snowflake_trial_dcm
```

### 5. Create the DCM project object

Run this once per target:

```bash
uv run snow dcm create -c snowflake_trial_dcm
```

## Day-to-day workflow

1. Edit or add definition files under `sources/definitions/`.
2. Preview the changes. This is a dry run, and nothing is applied:
   ```bash
   uv run snow dcm plan -c snowflake_trial_dcm
   ```
3. Review the plan output (written locally to `out/`).
4. Apply the changes:
   ```bash
   uv run snow dcm deploy -c snowflake_trial_dcm
   ```

Other useful commands:

```bash
uv run snow dcm describe          -c snowflake_trial_dcm
uv run snow dcm list-deployments  -c snowflake_trial_dcm
uv run snow dcm --help
```

> `snow dcm purge` drops **every object managed by the project**, and `snow dcm drop`
> removes the project object itself (deployed objects are kept). Do not run either
> unless you mean to.

## CI/CD (GitHub Actions)

[`.github/workflows/dcm.yml`](.github/workflows/dcm.yml):

| Trigger                     | Secret scan | Lint (prek) | `snow dcm plan` | `snow dcm deploy` |
|-----------------------------|-------------|-------------|-----------------|-------------------|
| Push to any branch ≠ `main` | ✓           | ✓           | ✓               | –                 |
| Pull request                | ✓           | ✓           | ✓ (not for forks: no secrets) | – |
| Push to `main`              | ✓           | ✓           | ✓               | ✓ after plan is green **and** manual approval |

Stages run in this order, and a failed stage blocks every later one.

- **Secret scan** runs [gitleaks](https://github.com/gitleaks/gitleaks) over the **full git
  history** with [`.gitleaks.toml`](.gitleaks.toml): the default rules (private keys, cloud
  tokens, JWTs, …) plus a rule for real Snowflake account identifiers in manifests and
  connection configs (the `<ORGNAME>-<ACCOUNTNAME>` placeholder is allowed). Findings are
  redacted in the log. The gitleaks version and checksum are pinned in the workflow `env`.

- **Manual approval** is the GitHub Environment `snowflake-trial` with required reviewers.
  The deploy job waits with **Review deployments → Approve and deploy** in the run view.
- The plan output is shown in the job summary and uploaded as artifact `dcm-plan`
  (`plan.txt`, `out/*.json`). `out/rendered/` is never uploaded because it contains the
  account identifier, and artifacts of a public repo are downloadable by anyone.
- CI generates `manifest.yml` from `manifest.example.yml` and connects with a
  temporary key-pair connection as `TECH_USER__DCM` / `TECH_ROLE__DCM`.

### One-time setup

1. **CI key for the service user.** CI uses its own key pair, in the user's second key slot,
   so the local key never leaves your machine:
   ```bash
   openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -nocrypt \
     -out ~/.snowflake/keys/snowflake_trial_dcm_ci_rsa_key.p8
   openssl rsa -in ~/.snowflake/keys/snowflake_trial_dcm_ci_rsa_key.p8 -pubout \
     -out ~/.snowflake/keys/snowflake_trial_dcm_ci_rsa_key.pub
   ```
   ```sql
   ALTER USER TECH_USER__DCM SET RSA_PUBLIC_KEY_2 = '<public key body, no BEGIN/END lines>';
   ```
2. **Repository secrets** (Settings → Secrets and variables → Actions → New repository secret):

   | Secret                      | Value                                                  |
   |-----------------------------|--------------------------------------------------------|
   | `SNOWFLAKE_ACCOUNT`         | account identifier, `<ORGNAME>-<ACCOUNTNAME>`          |
   | `SNOWFLAKE_DCM_PRIVATE_KEY` | full content of `snowflake_trial_dcm_ci_rsa_key.p8`, including the BEGIN/END lines |

3. **Environment with approval** (Settings → Environments → New environment):
   name `snowflake-trial`, enable **Required reviewers** and add yourself. Optionally
   restrict **Deployment branches** to `main`.

## Writing definitions

- Definition files may contain only `DEFINE`, `GRANT` or `ATTACH` statements.
- Each object may be defined only once across the whole project.
- Use fully qualified names for schema-level objects, for example
  `"10_BRONZE".EXT_STG.MY_TABLE`.
- Removing a `DEFINE` and deploying again **drops** that object. Always review
  `snow dcm plan` before you deploy.

Example of adding a schema to the silver layer, in `sources/definitions/10_schemas.sql`:

```sql
DEFINE SCHEMA "20_SILVER".CORE COMMENT = 'Conformed core entities';
```

## Security notes

- `manifest.yml` is git-ignored because it contains your account identifier. Commit
  changes to `manifest.example.yml` instead.
- `setup/00_bootstrap_trial.sql` is git-ignored because it contains account-specific
  values. Commit changes to `00_bootstrap_trial.example.sql` instead.
- Private keys live under `~/.snowflake/keys/` and are never stored in this repository.
- To rotate the key, generate a new pair, then run
  `ALTER USER TECH_USER__DCM SET RSA_PUBLIC_KEY_2 = '<new key>';`, switch `private_key_file`
  to the new key, and finally `ALTER USER TECH_USER__DCM UNSET RSA_PUBLIC_KEY;`.
