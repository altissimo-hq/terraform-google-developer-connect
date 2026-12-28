variable "create_secret" {
  description = "Whether to create the GitHub OAuth Token Secret"
  type        = bool
  default     = false
}

variable "github_app" {
  description = "The GitHub App the connection uses: DEVELOPER_CONNECT for Cloud Build and other Developer Connect consumers, FIREBASE for Firebase App Hosting."
  type        = string
  default     = "DEVELOPER_CONNECT"

  validation {
    condition     = contains(["DEVELOPER_CONNECT", "FIREBASE"], var.github_app)
    error_message = "github_app must be DEVELOPER_CONNECT or FIREBASE."
  }
}

variable "github_app_installation_id" {
  description = "Installation ID of the GitHub App on the github_login account. Without it the connection waits at PENDING_INSTALL_APP for a browser step (see installation_state)."
  type        = number
  default     = null
}

variable "connection_id" {
  description = "Connection ID for the Developer Connect connection"
  type        = string
  default     = "github"
}

variable "github_login" {
  description = "GitHub login of the user or organization that owns the repositories"
  type        = string
}

variable "oauth_token_secret" {
  description = "Name of the GitHub OAuth Token Secret"
  type        = string
  default     = "github-token"
}

variable "oauth_token_secret_version" {
  description = "Secret Version ID of the GitHub OAuth Token"
  type        = string
  default     = "latest"
}

variable "project" {
  description = "Google Project ID in which to create the Developer Connect resources"
  type        = string
}

variable "region" {
  description = "Region of the Developer Connect connection (e.g. us-central1). Defaults to the google provider's region; one of the two must be set."
  type        = string
  default     = null
}

variable "repositories" {
  description = "Names of the GitHub repositories to link, all owned by github_login (e.g. my-repo for github.com/<github_login>/my-repo)"
  type        = list(string)
  default     = []
}

variable "secret_labels" {
  description = "Optional labels to merge onto the Secret Manager secret created when create_secret is true (overrides the module's default labels on matching keys)"
  type        = map(string)
  default     = {}
}

variable "secret_project" {
  description = "Google Project ID in which the GitHub OAuth Token Secret is stored"
  type        = string
  default     = null
}
