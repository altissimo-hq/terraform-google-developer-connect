output "oauth_token_secret_version" {
  description = "Secret Version ID of the GitHub OAuth Token"
  value       = local.oauth_token_secret_version
}

output "repository_ids" {
  description = "Map of Developer Connect Git Repository Links"
  value       = { for repo in google_developer_connect_git_repository_link.repositories : repo.git_repository_link_id => repo.id }
}

output "connection_id" {
  description = "Developer Connect connection ID"
  value       = google_developer_connect_connection.github.connection_id
}

output "connection_name" {
  description = "Full resource name of the Developer Connect connection"
  value       = google_developer_connect_connection.github.name
}

output "installation_state" {
  description = "Connection installation state: stage (COMPLETE, PENDING_INSTALL_APP, PENDING_USER_OAUTH), message and action_uri"
  value       = google_developer_connect_connection.github.installation_state
}

output "service_agent_email" {
  description = "Email of the Developer Connect service agent, which needs secretAccessor on the token secret"
  value       = google_project_service_identity.developer_connect.email
}
