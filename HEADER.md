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
