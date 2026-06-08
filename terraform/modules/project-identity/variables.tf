variable "name" {
  description = "Name of the user-assigned managed identity (e.g. 'id-project-x')."
  type        = string

  validation {
    condition     = length(var.name) >= 3 && length(var.name) <= 128
    error_message = "Identity name must be between 3 and 128 characters."
  }
}

variable "resource_group_name" {
  description = "Resource group to host the user-assigned managed identity."
  type        = string
}

variable "location" {
  description = "Azure region for the user-assigned managed identity."
  type        = string
}

variable "federated_credentials" {
  description = <<-EOT
    Federated identity credentials for GitHub Actions. Each entry produces one FIC
    and constructs the subject according to subject_type:

      - branch:        repo:{repo}:ref:refs/heads/{value}
      - tag:           repo:{repo}:ref:refs/tags/{value}
      - environment:   repo:{repo}:environment:{value}
      - pull_request:  repo:{repo}:pull_request          (value is ignored, kept for symmetry)

    NOTE: Azure imposes a hard limit of 20 federated credentials per identity.
  EOT

  type = map(object({
    repo         = string
    subject_type = string
    value        = optional(string, "")
  }))
  default = {}

  validation {
    condition = alltrue([
      for fc in values(var.federated_credentials) :
      contains(["branch", "tag", "environment", "pull_request"], fc.subject_type)
    ])
    error_message = "subject_type must be one of: branch, tag, environment, pull_request."
  }

  validation {
    condition     = length(var.federated_credentials) <= 20
    error_message = "Azure allows a maximum of 20 federated identity credentials per identity."
  }
}

variable "role_assignments" {
  description = <<-EOT
    Optional Azure RBAC role assignments granted to this identity at the given scope(s).
    Keep these scoped tightly (resource or namespace-level) to keep blast radius small.
  EOT

  type = map(object({
    scope                = string
    role_definition_name = string
  }))
  default = {}
}

variable "tags" {
  description = "Tags to apply to the managed identity."
  type        = map(string)
  default     = {}
}
