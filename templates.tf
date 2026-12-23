locals {
  # The alert hub is served under the same domain as the Terrakube API and renders the webhook's JSON with this template.
  drift_alert_message = "{{.workspace}}: {{if eq .status \"completed\"}}live state and code differ{{else}}check {{.status}}{{with .failureReason}} ({{.}}){{end}}{{end}} {{.runUrl}}"
  drift_alert_url = join("", [
    replace(var.terrakube_endpoint, "terrakube-api.", "ntfy."),
    "/observability?template=yes&priority=high&title=${urlencode("Terrakube check")}&message=${urlencode(local.drift_alert_message)}",
  ])
}

# Template resources live in a child module so their plan can be tested without
# evaluating unrelated root-module imports.
module "organization_templates" {
  source = "./modules/organization-templates"

  organization_id         = terrakube_organization.org.id
  desired_state_team_name = try(terrakube_team.desired_state_apply[0].name, null)
  clerk_team_name         = try(terrakube_team.clerk[0].name, null)
  drift_alert_url         = local.drift_alert_url
}

moved {
  from = terrakube_organization_template.this
  to   = module.organization_templates.terrakube_organization_template.this
}

import {
  to = module.organization_templates.terrakube_organization_template.this["plan"]
  id = "${terrakube_organization.org.id},69f64b04-ac84-45fe-b9e3-ceca128f1ae3"
}
import {
  to = module.organization_templates.terrakube_organization_template.this["plan_and_apply"]
  id = "${terrakube_organization.org.id},d5e37c74-2500-4305-bcf1-294e2021850f"
}
import {
  to = module.organization_templates.terrakube_organization_template.this["destroy"]
  id = "${terrakube_organization.org.id},cc233693-86aa-4129-9e03-784437b6b5e1"
}
import {
  to = module.organization_templates.terrakube_organization_template.this["cli_plan_apply"]
  id = "${terrakube_organization.org.id},e0483d1e-e70b-4df6-955c-9954362f7f95"
}
import {
  to = module.organization_templates.terrakube_organization_template.this["cli_plan_destroy"]
  id = "${terrakube_organization.org.id},568668c8-6b1e-4f6a-bbb4-dfe1c8cb6375"
}
