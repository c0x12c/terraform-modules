variable "slack_webhook_url" {
  description = "Slack incoming webhook URL supplied at runtime"
  type        = string
  sensitive   = true
}
