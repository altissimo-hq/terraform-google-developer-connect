<!-- BEGIN_TF_DOCS -->
# Altissimo - Google Developer Connect (Terraform Module)

[![Validate](https://github.com/altissimo-hq/terraform-google-developer-connect/actions/workflows/validate.yaml/badge.svg)](https://github.com/altissimo-hq/terraform-google-developer-connect/actions/workflows/validate.yaml)
[![Terraform Registry](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fregistry.terraform.io%2Fv1%2Fmodules%2Faltissimo-hq%2Fdeveloper-connect%2Fgoogle&query=%24.version&label=Terraform%20Registry&prefix=v&logo=terraform&logoColor=white&color=7B42BC)](https://registry.terraform.io/modules/altissimo-hq/developer-connect/google/latest)
[![Downloads](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fregistry.terraform.io%2Fv1%2Fmodules%2Faltissimo-hq%2Fdeveloper-connect%2Fgoogle&query=%24.downloads&label=downloads&color=blue)](https://registry.terraform.io/modules/altissimo-hq/developer-connect/google/latest)
[![Terraform >=1.3](https://img.shields.io/badge/Terraform-%3E%3D1.3-844FBA?logo=terraform&logoColor=white)](https://github.com/altissimo-hq/terraform-google-developer-connect/blob/main/main.tf)
[![Google Provider >=6.16.0](https://img.shields.io/badge/google-%3E%3D6.16.0-4285F4?logo=googlecloud&logoColor=white)](https://registry.terraform.io/providers/hashicorp/google/latest)
[![Google Beta Provider >=6.16.0](https://img.shields.io/badge/google--beta-%3E%3D6.16.0-4285F4?logo=googlecloud&logoColor=white)](https://registry.terraform.io/providers/hashicorp/google-beta/latest)
[![Agent Skill](https://img.shields.io/badge/Agent_Skill-altissimo--hq%2Fagent--skills-0A7EA4)](https://github.com/altissimo-hq/agent-skills)
[![License](https://img.shields.io/github/license/altissimo-hq/terraform-google-developer-connect)](https://github.com/altissimo-hq/terraform-google-developer-connect/blob/main/LICENSE)

Creates a [Developer Connect](https://cloud.google.com/developer-connect/docs/overview)
connection to a GitHub user or organization, and a Git repository link for each
repository you list. Cloud Build triggers use those links through
`developer_connect_event_config`. Firebase App Hosting uses them too.

Google supports both Developer Connect and Cloud Build repositories (2nd gen);
only 1st gen is legacy. This module is what Altissimo uses for new setups and
is required for Firebase App Hosting. If you need manual, Pub/Sub or webhook
triggers on a connected repository, use
[`altissimo-hq/terraform-google-cloudbuildv2-connection`](https://github.com/altissimo-hq/terraform-google-cloudbuildv2-connection)
instead; both modules connect GitHub only and both are maintained.

Published on the Terraform Registry as
[`altissimo-hq/developer-connect/google`](https://registry.terraform.io/modules/altissimo-hq/developer-connect/google).

## Before the first apply

After two one-time steps, everything else is Terraform: no console clicks, and
Google doesn't create a token secret of its own in your project.

1. **Install the Developer Connect GitHub App on the GitHub account or
   organization** that owns the repositories. This is the only browser step,
   and it's needed once per GitHub account or org, not once per project. It is
   a different app from the Cloud Build GitHub App that
   `cloudbuildv2-connection` uses, so an existing Cloud Build installation
   doesn't count.
   - If it isn't installed yet, apply without `github_app_installation_id`. The
     connection waits at `PENDING_INSTALL_APP`, and the `installation_state`
     output carries an `action_uri`. Open that link, install the app on the
     account or org, and grant it access to the repositories.
   - Its installation ID is the number at the end of the app's settings page:
     `https://github.com/settings/installations/<id>` for a user account, or
     `https://github.com/organizations/<org>/settings/installations/<id>` for
     an organization. Set it as `github_app_installation_id` and apply again.
2. **Put a GitHub token in Secret Manager.** Use a classic personal access
   token for an account with admin access to the repositories. Fine-grained
   tokens aren't supported. A token with `repo`, `user` and `read:org` is
   tested with this module. Google's Cloud Build docs list `repo` and
   `read:user`, plus `read:org` when the app is installed on an organization,
   as the minimum.
   - **Use a dedicated machine user** if you can. The connection acts as
     whoever owns the token, so if that person leaves the organization, loses
     admin access or revokes the token, every connection using it stops
     working.
   - With `create_secret = true` the module creates the secret, named
     `oauth_token_secret`, and grants the service agent access to it. Add the
     token as a secret version yourself, out of band, so it never enters
     Terraform state.
   - To use an existing secret, leave `create_secret = false`, set
     `oauth_token_secret` and, if it lives in another project,
     `secret_project`. Grant `roles/secretmanager.secretAccessor` on it to the
     Developer Connect service agent yourself. Its email is
     `service-<project number>@gcp-sa-devconnect.iam.gserviceaccount.com`, and
     the `service_agent_email` output returns it.

The connection is ready when `installation_state.stage` is `COMPLETE`.

If the project's IAM policy is authoritative, as with `altissimo-hq/project`'s
`iam_policy`, list the service agent under `roles/developerconnect.serviceAgent`.
Otherwise the next apply removes the role.

## Using it with Cloud Build

```hcl
module "developer_connect" {
  source  = "altissimo-hq/developer-connect/google"
  version = "~> 2.0"

  project                    = "my-project"
  region                     = "us-central1"
  github_login               = "my-org"
  github_app_installation_id = 12345678

  oauth_token_secret = "github-token"

  repositories = ["my-repo"]
}

resource "google_cloudbuild_trigger" "deploy" {
  project         = "my-project"
  location        = "us-central1"
  name            = "deploy"
  service_account = google_service_account.cloudbuild.id
  filename        = "cloudbuild.yaml"

  developer_connect_event_config {
    git_repository_link = module.developer_connect.repository_ids["my-repo"]
    push {
      branch = "^main$"
    }
  }
}
```

A trigger that runs as its own service account needs
`roles/developerconnect.readTokenAccessor` on the project, so that the build
can fetch the source through the repository link.

## Firebase App Hosting

`github_app` defaults to `DEVELOPER_CONNECT`. For Firebase App Hosting, set
`github_app = "FIREBASE"` and use the Firebase app's installation ID.

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3 |
| <a name="requirement_google"></a> [google](#requirement\_google) | >= 6.16.0 |
| <a name="requirement_google-beta"></a> [google-beta](#requirement\_google-beta) | >= 6.16.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | >= 6.16.0 |
| <a name="provider_google-beta"></a> [google-beta](#provider\_google-beta) | >= 6.16.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [google-beta_google_project_service_identity.developer_connect](https://registry.terraform.io/providers/hashicorp/google-beta/latest/docs/resources/google_project_service_identity) | resource |
| [google_developer_connect_connection.github](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/developer_connect_connection) | resource |
| [google_developer_connect_git_repository_link.repositories](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/developer_connect_git_repository_link) | resource |
| [google_secret_manager_secret.github_auth_token](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret) | resource |
| [google_secret_manager_secret_iam_member.developer_connect_github_auth_token](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_iam_member) | resource |
| [google_client_config.current](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/client_config) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_github_login"></a> [github\_login](#input\_github\_login) | GitHub login of the user or organization that owns the repositories | `string` | n/a | yes |
| <a name="input_project"></a> [project](#input\_project) | Google Project ID in which to create the Developer Connect resources | `string` | n/a | yes |
| <a name="input_connection_id"></a> [connection\_id](#input\_connection\_id) | Connection ID for the Developer Connect connection | `string` | `"github"` | no |
| <a name="input_create_secret"></a> [create\_secret](#input\_create\_secret) | Whether to create the GitHub OAuth Token Secret | `bool` | `false` | no |
| <a name="input_github_app"></a> [github\_app](#input\_github\_app) | The GitHub App the connection uses: DEVELOPER\_CONNECT for Cloud Build and other Developer Connect consumers, FIREBASE for Firebase App Hosting. | `string` | `"DEVELOPER_CONNECT"` | no |
| <a name="input_github_app_installation_id"></a> [github\_app\_installation\_id](#input\_github\_app\_installation\_id) | Installation ID of the GitHub App on the github\_login account. Without it the connection waits at PENDING\_INSTALL\_APP for a browser step (see installation\_state). | `number` | `null` | no |
| <a name="input_oauth_token_secret"></a> [oauth\_token\_secret](#input\_oauth\_token\_secret) | Name of the GitHub OAuth Token Secret | `string` | `"github-token"` | no |
| <a name="input_oauth_token_secret_version"></a> [oauth\_token\_secret\_version](#input\_oauth\_token\_secret\_version) | Secret Version ID of the GitHub OAuth Token | `string` | `"latest"` | no |
| <a name="input_region"></a> [region](#input\_region) | Region of the Developer Connect connection (e.g. us-central1). Defaults to the google provider's region; one of the two must be set. | `string` | `null` | no |
| <a name="input_repositories"></a> [repositories](#input\_repositories) | Names of the GitHub repositories to link, all owned by github\_login (e.g. my-repo for github.com/<github\_login>/my-repo) | `list(string)` | `[]` | no |
| <a name="input_secret_labels"></a> [secret\_labels](#input\_secret\_labels) | Optional labels to merge onto the Secret Manager secret created when create\_secret is true (overrides the module's default labels on matching keys) | `map(string)` | `{}` | no |
| <a name="input_secret_project"></a> [secret\_project](#input\_secret\_project) | Google Project ID in which the GitHub OAuth Token Secret is stored | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_connection_id"></a> [connection\_id](#output\_connection\_id) | Developer Connect connection ID |
| <a name="output_connection_name"></a> [connection\_name](#output\_connection\_name) | Full resource name of the Developer Connect connection |
| <a name="output_installation_state"></a> [installation\_state](#output\_installation\_state) | Connection installation state: stage (COMPLETE, PENDING\_INSTALL\_APP, PENDING\_USER\_OAUTH), message and action\_uri |
| <a name="output_oauth_token_secret_version"></a> [oauth\_token\_secret\_version](#output\_oauth\_token\_secret\_version) | Secret Version ID of the GitHub OAuth Token |
| <a name="output_repository_ids"></a> [repository\_ids](#output\_repository\_ids) | Map of Developer Connect Git Repository Links |
| <a name="output_service_agent_email"></a> [service\_agent\_email](#output\_service\_agent\_email) | Email of the Developer Connect service agent, which needs secretAccessor on the token secret |
<!-- END_TF_DOCS -->

## Using this module with an AI agent

Altissimo publishes an [agent skill](https://github.com/altissimo-hq/agent-skills) for its
Terraform modules. It teaches AI coding agents how this module behaves, what to check
before an apply, how to upgrade it, and how to report a problem.

- **Claude Code:** `/plugin marketplace add altissimo-hq/agent-skills`, then
  `/plugin install terraform-modules@altissimo-skills`
- **Codex:** `codex plugin marketplace add https://github.com/altissimo-hq/agent-skills.git`,
  then `codex plugin add terraform-modules@altissimo-skills`
- **Other agents:** see the [agent-skills README](https://github.com/altissimo-hq/agent-skills#readme).
