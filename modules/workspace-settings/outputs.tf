output "runners" {
  description = "Executor of each workspace, keyed by workspace name."
  value       = { for name, settings in var.attributes : name => settings.runner }
}
