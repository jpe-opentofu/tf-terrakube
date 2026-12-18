# Terrakube workspace manager

This OpenTofu root manages a Terrakube organization, CLI workspaces, catalog-backed VCS deployment workspaces, workspace variables, access teams, and approved job templates.

## Workspace and state ownership

The root selects the existing `iac-platform` CLI workspace. That workspace stores this root's state, including its own
workspace declaration. Keep the workspace name, resource addresses, workspace IDs, imports, and variable assignments
unchanged when moving this repository. Do not create a second manager workspace.

The stack declares fixed CLI workspaces for this management root and its consumers, along with other fleet workspaces. It
also manages two data-driven families: `tofu-github-<org>` and local workspaces supplied at runtime. These CLI
workspaces have no repository URL, branch, or working-directory setting. Each repository selects its workspace through
its `cloud` block.

## Scoped deployment units

The root declares the `biz_docker` deployment unit by default:

| Unit | Repository | Root | Workspace |
| --- | --- | --- | --- |
| `biz_docker` | `jpe-opentofu/tf-homelab-apps` | `deployments/biz/docker` | `tf-homelab-apps-biz-docker` |

`catalog_areas` defaults to `{}`. Supply catalog-backed area entries with a GitHub repository slug or HTTPS clone URL,
the repository-relative OpenTofu root, and the workspace name. An entry for an existing unit reuses that workspace; an
additional area creates a deployment workspace from its mapping:

```hcl
catalog_areas = {
  biz = {
    tofu_repo = "jpe-opentofu/tf-homelab-apps"
    tofu_root = "deployments/biz/docker"
    workspace = "tf-homelab-apps-biz-docker"
  }
  # Other areas use the same shape and are discovered from this map.
}
```

The protected application catalog resolves `all` to its enabled apps, `area/<area>` to apps in one area, and
`app/<area>/<app>` to one app. The resulting infrastructure unit resolves through `catalog_areas` to its repository,
root, and workspace. Keep catalog IDs and this map aligned; no area list is embedded in this root.

`deployment_units` can also be overridden at runtime, using the same selector keys, roots, workspace names, stages, and
prerequisites as the calling deployment workflow:

```hcl
deployment_repository    = "https://github.com/jpe-opentofu/tf-homelab-apps.git"
deployment_approval_team = "TERRAFORM_CLI"
deployment_units = {
  biz_docker = {
    root      = "deployments/biz/docker"
    workspace = "tf-homelab-apps-biz-docker"
    stage     = 0
  }
}
```

Keys use lowercase snake case, workspace names use lowercase kebab case, and roots are repository-relative paths without
dot segments. Roots and workspace names must be unique; names cannot overlap existing managed workspaces. Stage is `0`
or `1`. Only stage 1 units may declare `requires`, and every prerequisite must name a configured stage 0 unit. The workflow
enforces ordering; these values do not create dependencies between Terrakube jobs on their own.

`deployment_branch` defaults to `main`; the existing `TERRAFORM_CLI` team approves applies by default. Set
`deployment_vcs_id` to an existing connection when repository cloning needs authentication. Each unit gets a remote
OpenTofu VCS workspace with its own repository, `folder`, state, and the fleet engine version.
The workspaces join the existing non-secret workload identity variable configuration. Provision the corresponding
workload roles, VCS connection, and plan/apply team permissions separately; this module creates none of those credentials.

The reusable `modules/deployment-units` module creates a dedicated plan, approval, and apply template. Its apply step sets
`requireSavedPlan: true`. Supply an existing, explicitly named approval team through `deployment_approval_team`.
`deployment_apply_template_name` is the action's `TERRAKUBE_TEMPLATE` value; `deployment_unit_workspaces` returns workspace IDs
alongside the supplied mapping. The template ID is also exported for API consumers.

The [official action's v2 contract][action-v2]
requires Terrakube 2.34.0 or later. Plan with an explicit root, workspace, and commit; after GitHub environment approval,
apply the same job ID, template, workspace, and commit. Keep the plan identity outside the approval team. Commit-pinned
jobs need the workspace's configured-branch apply restriction left unset; the workflow and federated identity must
enforce the deployment branch. The module disables CLI remote apply and requires approval for direct apply starts.

[action-v2]: https://github.com/terrakube-io/terrakube-action-github/blob/24949fa3198871bc89baf25c3433ed9414489514/README.md

## Engines and providers

The stack supports OpenTofu and Terraform versions allowed by `required_version` in the root configuration. Provider constraints and selected versions remain:

| Provider | Constraint | Locked version |
| --- | --- | --- |
| `azbuilder/terrakube` | `~> 0.35.0` | `0.35.1` |
| `hashicorp/vault` | `~> 5.10` | `5.14.0` |

The root cloud configuration selects `iac-platform`. Supply `TF_CLOUD_ORGANIZATION` and `TF_CLOUD_HOSTNAME` through the
approved runtime environment. Keep both values out of this repository.

## Inputs and outputs

Root inputs include:

- `organization_name`, `admin_group`, and `tofu_version`.
- `terrakube_endpoint`, `openbao_address`, `openbao_workload_audience`, and `openbao_workload_auth_path`.
- `desired_state_repo`, `desired_state_ref`, and `clerk_workspaces`.

Review changes that affect workspace names, identity, execution mode, provider versions, imports, or workspace variables
before planning.

The Terrakube API token is read ephemerally through OpenBao for provider configuration. The stack does not store the token
as a workspace variable. Remote workspaces receive these non-secret identity controls:

- `ENABLE_DYNAMIC_CREDENTIALS_VAULT`
- `WORKLOAD_IDENTITY_VAULT_AUDIENCE`
- `VAULT_ADDR`
- `WORKLOAD_IDENTITY_VAULT_ROLE`
- `WORKLOAD_IDENTITY_VAULT_AUTH_PATH`

The role convention is `terrakube-<workspace>`. The `tofu-github-<org>` family uses the shared
`terrakube-tofu-github` role.

<!-- BEGIN_TF_DOCS -->
## Requirements

The following requirements are needed by this module:

- terraform (>= 1.11)

- terrakube (~> 0.35.0)

- vault (~> 5.10)

## Providers

The following providers are used by this module:

- terrakube (~> 0.35.0)

- vault (~> 5.10)

## Modules

The following Modules are called:

### deployment\_workspaces

Source: ./modules/deployment-units

Version:

## Resources

The following resources are used by this module:

- [terrakube_workspace.local](https://registry.terraform.io/providers/azbuilder/terrakube/latest/docs/data-sources/workspace) (data source)
- [terrakube_workspace.slack_apps](https://registry.terraform.io/providers/azbuilder/terrakube/latest/docs/data-sources/workspace) (data source)
- [vault_kv_secret_v2.github_orgs](https://registry.terraform.io/providers/hashicorp/vault/latest/docs/data-sources/kv_secret_v2) (data source)
- [vault_kv_secret_v2.terrakube_local_workspaces](https://registry.terraform.io/providers/hashicorp/vault/latest/docs/data-sources/kv_secret_v2) (data source)

## Required Inputs

The following input variables are required:

### openbao\_address

Description: Internal HTTPS address of OpenBao, supplied at apply time because the real domain is not committed.

Type: `string`

### terrakube\_endpoint

Description: HTTPS URL of the Terrakube API, supplied at apply time because the real domain is not committed.

Type: `string`

## Optional Inputs

The following input variables are optional (have default values):

### admin\_group

Description: Admin team slug, qualified by the organization name to match TERRAKUBE\_ADMIN\_GROUP.

Type: `string`

Default: `"terrakube-admins"`

### catalog\_areas

Description: Catalog-backed area workspace mappings. Additional entries create deployment workspaces and supply data for all, area, and app scope selection.

Type:

```hcl
map(object({
    tofu_repo = string
    tofu_root = string
    workspace = string
  }))
```

Default: `{}`

### clerk\_workspaces

Description: Workspaces the clerk team may manage; an empty list disables the team and its template.

Type: `list(string)`

Default: `[]`

### deployment\_approval\_team

Description: Existing approval team authorized to release saved deployment plans.

Type: `string`

Default: `"TERRAFORM_CLI"`

### deployment\_branch

Description: Default repository branch for deployment units.

Type: `string`

Default: `"main"`

### deployment\_repository

Description: HTTPS repository clone URL for the default deployment unit.

Type: `string`

Default: `"https://github.com/jpe-opentofu/tf-homelab-apps.git"`

### deployment\_units

Description: Deployment units keyed by selector key. Includes the shared Biz Docker infrastructure workspace by default. Validated by the deployment-units module.

Type:

```hcl
map(object({
    root      = string
    workspace = string
    stage     = number
    requires  = optional(set(string), [])
  }))
```

Default:

```json
{
  "biz_docker": {
    "root": "deployments/biz/docker",
    "stage": 0,
    "workspace": "tf-homelab-apps-biz-docker"
  }
}
```

### deployment\_vcs\_id

Description: Existing Terrakube VCS connection ID for deployment units, when required.

Type: `string`

Default: `null`

### desired\_state\_ref

Description: Git ref claim required in the trusted token.

Type: `string`

Default: `"refs/heads/main"`

### desired\_state\_repo

Description: Repository whose GitHub Actions OIDC token is trusted; empty disables the team, credential, and template.

Type: `string`

Default: `""`

### openbao\_workload\_audience

Description: Audience bound by every OpenBao JWT role for Terrakube job identity.

Type: `string`

Default: `"openbao.workload.identity"`

### openbao\_workload\_auth\_path

Description: OpenBao JWT auth mount path used for login, such as `auth/<path>/login`.

Type: `string`

Default: `"terrakube"`

### organization\_name

Description: Terrakube organization holding every workspace (mirrors the GitHub org login).

Type: `string`

Default: `"dryvist"`

### tofu\_version

Description: OpenTofu version every workspace runs (single fleet-wide pin; bump deliberately).

Type: `string`

Default: `"1.12.2"`

## Outputs

The following outputs are exported:

### clerk\_plan\_apply\_template\_id

Description: Job template id for the clerk-approved plan and apply workflow

### clerk\_team\_name

Description: Org-qualified name of the clerk team

### deployment\_apply\_template\_id

Description: Template ID for deployment-unit API consumers.

### deployment\_apply\_template\_name

Description: Template name for the official Terrakube action TEMPLATE input.

### deployment\_unit\_workspaces

Description: Deployment-unit mapping with workspace IDs.

### desired\_state\_apply\_template\_id

Description: Job template id for the desired-state gated apply workflow input

### organization\_id

Description: Terrakube organization id

### tofu\_github\_workspace\_id

Description: Workspace id for the tofu-github consumer

### workspace\_ids

Description: Workspace ids keyed by the fleet-wide Terrakube workspace name
<!-- END_TF_DOCS -->

## Run and approve

1. Prepare the CLI environment using the approved runtime so the cloud organization and hostname are supplied without committing them.
2. Authenticate with `tofu login`, then run `tofu init` and `tofu plan` from this repository.
3. Review the selected workspace and complete plan. Apply through the approved Terrakube run after its required human
   approval. CI never runs a credentialed plan or apply.

## Offline checks

With the locked provider plugins available locally, run:

```sh
tofu test
bash scripts/check-terrakube-workspace-names.sh
```

The existing workspace tests plan an empty fixture module and read this stack's source text, because the provider configuration depends
on an ephemeral secret read that mock providers cannot serve. They check that every workspace runs OpenTofu at
`var.tofu_version` and that each workspace's OpenBao role follows its name, without reading secrets or contacting Terrakube.

Deployment-unit tests plan the reusable module with a mocked Terrakube provider. They cover the empty default, root and
workspace wiring, the saved-plan approval flow, and rejected mappings. These checks validate configuration; they do not
prove a live Terrakube run or an applied infrastructure change.

## Cutover and rollback

Keep the current manager as the only writer until both consumer roots are ready. Freeze applies from the old root before
attaching this root to the existing `iac-platform` workspace. Confirm the workspace identity and state lineage. Accept
only a plan with zero resource actions, no workspace create, delete, or replacement, unchanged state lineage and serial,
and no provider-version drift.

If workspace selection, state identity, plan, or workspace-variable changes differ, do not apply. Confirm the state is
unchanged and return run ownership to the old root. Never bootstrap a replacement manager workspace. Remove the old
source tree only in the later parent-repository follow-up, after this root has passed readbacks and is the sole manager.
