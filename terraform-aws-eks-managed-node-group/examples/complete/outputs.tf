output "node_role_arn" {
  value = module.node_group.node_role_arn
}

output "managed_node_group" {
  value = module.node_group.managed_node_group
}
