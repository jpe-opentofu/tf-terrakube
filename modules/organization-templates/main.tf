# Job templates (TCL flow definitions), as code.
#
# Every template whose flow ends in terraformApply or terraformDestroy must
# have an "approval" step immediately before it. The precondition below is
# load-bearing (unlike a `check` block, which only warns and still lets
# `plan`/`apply` exit 0) and reads the decoded content itself — not a
# hand-kept summary — so an edit to a template's flow that drops its
# approval step fails plan.
terraform {
  required_version = ">= 1.11"

  required_providers {
    terrakube = {
      source  = "azbuilder/terrakube"
      version = "~> 0.35.0"
    }
  }
}

locals {
  desired_state_enabled = var.desired_state_team_name != null
  clerk_enabled         = var.clerk_team_name != null

  # One step for every template that must never apply a delete.
  reject_deletes_step = chomp(<<-EOF
      - type: "customScripts"
        name: "Reject delete actions"
        step: 150
        commands:
          - runtime: "BASH"
            priority: 100
            after: true
            script: |
              set -euo pipefail
              cd "$workingDirectory"
              tofu show -json terraformLibrary.tfPlan | bash -c '
              ${indent(16, file("${path.module}/../../templates/scripts/plan-has-no-deletes.sh"))}
              '
      EOF
  )

  templates = merge({
    plan = {
      name        = "Plan"
      description = "Running Terraform plan"
      # chomp(): the live template has no trailing newline (single-step
      # flows only) — every other template below does.
      content = chomp(<<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
      EOF
      )
    }
    plan_pr = {
      name        = "plan-pr"
      description = "Running Terraform plan for a pull request"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
      EOF
    }
    apply_no_destroy = {
      name        = "apply-no-destroy"
      description = "Plan, reject delete actions, then apply the saved plan"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
          ${indent(2, local.reject_deletes_step)}
          - type: "approval"
            name: "Approve Apply"
            step: 175
            team: "TERRAFORM_CLI"
          - type: "terraformApply"
            name: "Apply"
            step: 200
      EOF
    }
    drift = {
      name        = "drift"
      description = "Running a scheduled Terraform plan for drift detection"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
      EOF
    }
    plan_and_apply = {
      name        = "Plan and apply"
      description = "Running Terraform plan and apply"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
          - type: "approval"
            name: "Approve Apply"
            step: 150
            team: "TERRAFORM_CLI"
          - type: "terraformApply"
            name: "Apply"
            step: 200
      EOF
    }
    # Same flow as plan_and_apply, run with a per-job target list (the job's
    # `targetAddrs`, see docs/targeted-apply.md). The template carries no targets
    # itself. The plan step turns the job's targets into -target flags and the
    # apply step applies that saved plan, so both cover the same addresses.
    plan_and_apply_targeted = {
      name        = "Plan and apply (targeted)"
      description = "Running Terraform plan and apply limited to the job's target addresses"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
          - type: "approval"
            name: "Approve Targeted Apply"
            step: 150
            team: "TERRAFORM_CLI"
          - type: "terraformApply"
            name: "Apply"
            step: 200
      EOF
    }
    destroy = {
      name        = "Destroy"
      description = "Running Terraform destroy"
      content     = <<-EOF
        flow:
          - type: "approval"
            name: "Approve Destroy"
            step: 50
            team: "TERRAFORM_CLI"
          - type: "terraformDestroy"
            name: "Destroy"
            step: 100
      EOF
    }
    # CLI-driven runs (cloud block) resolve their template by this fixed
    # organization-level name: the server looks up "Terraform-Plan/Apply-Cli"
    # for every `tofu apply` run, and terrakube_workspace_cli exposes no
    # per-workspace template attribute, so no dedicated template can be
    # attached to a single CLI workspace. requireSavedPlan (Terrakube 2.34.0+)
    # therefore binds every CLI-driven apply in the organization — the
    # tofu-github-jpe-cribl-packs workspace included — to the plan its own run
    # saved and approved, instead of re-planning at apply time, a plan OPA
    # never evaluates. The step numbers and the template name must not change:
    # the CLI backend depends on them.
    cli_plan_apply = {
      name        = "Terraform-Plan/Apply-Cli"
      description = "Running Terraform apply from Terraform CLI"
      content     = <<-EOF
        flow:
        - type: "terraformPlan"
          name: "Terraform Plan from Terraform CLI"
          step: 100
        - type: "approval"
          name: "Approve Plan from Terraform CLI"
          step: 150
          team: "TERRAFORM_CLI"
        - type: "terraformApply"
          name: "Terraform Apply from Terraform CLI"
          step: 200
          requireSavedPlan: true
      EOF
    }
    cli_plan_destroy = {
      name        = "Terraform-Plan/Destroy-Cli"
      description = "Running Terraform destroy from Terraform CLI"
      content     = <<-EOF
        flow:
        - type: "terraformPlanDestroy"
          name: "Terraform Plan Destroy from Terraform CLI"
          step: 100
        - type: "approval"
          name: "Approve Plan from Terraform CLI"
          step: 150
          team: "TERRAFORM_CLI"
        - type: "terraformApply"
          name: "Terraform Apply from Terraform CLI"
          step: 200
      EOF
    }
    }, local.desired_state_enabled ? {
    # Same flow as plan_and_apply, approval gated on the desired_state_apply team.
    desired_state_apply = {
      name        = "Desired state apply"
      description = "Running Terraform plan and apply for the desired-state gated apply workload"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
          - type: "approval"
            name: "Approve Apply"
            step: 150
            team: "${var.desired_state_team_name}"
          - type: "terraformApply"
            name: "Apply"
            step: 200
      EOF
    }
    } : {}, local.clerk_enabled ? {
    # The clerk approves this job's plan before the saved plan is applied.
    clerk_plan_apply = {
      name        = "Clerk plan and apply"
      description = "Plan, reject delete actions, then apply the saved plan with clerk-team approval"
      content     = <<-EOF
        flow:
          - type: "terraformPlan"
            name: "Plan"
            step: 100
          ${indent(2, local.reject_deletes_step)}
          - type: "approval"
            name: "Approve Apply"
            step: 175
            team: "${var.clerk_team_name}"
          - type: "terraformApply"
            name: "Apply"
            step: 200
      EOF
    }
  } : {})

  # Flow steps in step order, decoded from each template's own content — not
  # a hand-kept summary — so an edit to a template's flow is reflected here
  # without depending on YAML list ordering (Terrakube TCL is authored in
  # step order, but sort explicitly rather than relying on that).
  template_ordered_types = {
    for key, t in local.templates :
    key => [
      for pair in sort([
        for s in yamldecode(t.content).flow : "${format("%05d", s.step)}|${s.type}"
      ]) : split("|", pair)[1]
    ]
  }

  template_apply_or_destroy_gated = {
    for key, types in local.template_ordered_types :
    key => alltrue([
      for i, type in types :
      type != "terraformApply" && type != "terraformDestroy" || (i > 0 && types[i - 1] == "approval")
    ])
  }
}

resource "terrakube_organization_template" "this" {
  for_each = local.templates

  name            = each.value.name
  organization_id = var.organization_id
  description     = each.value.description
  version         = "1.0.0"
  content         = each.value.content

  lifecycle {
    precondition {
      condition     = local.template_apply_or_destroy_gated[each.key]
      error_message = "Every terraformApply/terraformDestroy step in this template's flow must be immediately preceded by an approval step."
    }
  }
}

# A drift plan ends as noChanges when code and live state agree, so completed means that they differ.
resource "terrakube_organization_notification_configuration" "drift" {
  count = var.drift_alert_url == null ? 0 : 1

  organization_id  = var.organization_id
  name             = "drift"
  description      = "Reports a scheduled check that failed or found a difference between code and live state"
  channel_type     = "WEBHOOK"
  destination_url  = var.drift_alert_url
  active           = true
  trigger_statuses = ["completed", "failed", "cancelled"]
  template_ids     = [terrakube_organization_template.this["drift"].id]
}
