#!/usr/bin/env bash
# Fails when any quoted, workspace-shaped literal in this root is not a public workspace name.
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
allowed='^(aws-github-events|aws-github-events-role|iac-platform|iac-platform-semaphore|tofu-aws-production|tofu-github|tofu-github-jpe-cribl-packs|tofu-proxmox|tofu-proxmox-aws-infra|tofu-proxmox-servarr-config|tofu-runs-on|tofu-unifi)$'

hits=$({
  grep -rnoE --include='*.tf' '"(aws|tofu|iac)-[a-z0-9-]*[a-z0-9]"' "$repo_root" || true
  sed -nE 's/^  ((aws|tofu|iac)-[a-z0-9-]*):.*/config\/workspaces.yml:"\1"/p' "$repo_root/config/workspaces.yml"
} \
  | while IFS= read -r hit; do
      name=${hit##*:\"}; name=${name%\"}
      [[ $name =~ $allowed ]] || printf '%s\n' "${hit%%:\"*}: workspace-shaped literal outside the public allowlist"
    done)

if [[ -n $hits ]]; then
  printf '%s\n' "$hits"
  exit 1
fi
printf 'Terrakube workspace names match the public allowlist.\n'
