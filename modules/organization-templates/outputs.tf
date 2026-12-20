output "template_ids" {
  description = "Organization template IDs keyed by template configuration name."
  value       = { for key, template in terrakube_organization_template.this : key => template.id }
}
