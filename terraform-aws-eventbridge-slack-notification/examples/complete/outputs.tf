output "lambda_function_arn" {
  value = module.notification.lambda_function_arn
}

output "event_rule_arns" {
  value = module.notification.event_rule_arns
}
