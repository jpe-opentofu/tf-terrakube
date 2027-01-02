#!/usr/bin/env bash
# Fails when a workspace in config/workspaces.yml, or a quoted literal shaped like one, is not a public name.
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
allowed='^(aws-account-audit-log|aws-github-audit-log|aws-github-events|aws-github-events-role|aws-website-redirect|github-org-secrets|iac-platform|iac-platform-semaphore|slack-apps|tf-agents|tf-cloudflare|tf-proxmox-ai|tf-proxmox-firewall|tf-proxmox-infrastructure|tf-proxmox-llm|tf-proxmox-logging|tf-proxmox-media|tf-smarthome|tofu-aws-production|tofu-github|tofu-github-jpe-cribl-packs|tofu-proxmox|tofu-proxmox-aws-infra|tofu-proxmox-servarr-config|tofu-runs-on|tofu-unifi)$'

hits=$({
  grep -rnoE --include='*.tf' '"(aws|tofu|iac)-[a-z0-9-]*[a-z0-9]"' "$repo_root" || true
  sed -nE '/^workspaces:/,$ s/^  ([^ #][^:]*):.*/config\/workspaces.yml:"\1"/p' "$repo_root/config/workspaces.yml"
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
