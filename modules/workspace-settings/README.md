# Workspace settings

`workspace-settings.tf` names what is special about each workspace. Everything else follows from the defaults of this
module, never from a workspace's name:

| Attribute | Default | Effect |
| --- | --- | --- |
| `runner` | `executor-3` | Executor that takes the runs; each one works on one run at a time |
| `proxmox_api` | `false` | An apply writes one object at a time; a plan always reads ten |
| `daily_check` | `false` | Compares code and live state Monday to Saturday instead of only on Saturday |
| `requires` | none | An apply of the named workspace starts a run here |

A scheduled check that fails or finds a difference is reported through Terrakube's own notification. It uses the code of
the last apply, so a new CLI workspace needs one apply before its first check.

A value set by hand in Terrakube shows up as a difference in the daily check of this repository. Change it here instead.
