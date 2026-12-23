resource "sentry_project" "this" {
  organization = var.organization
  teams        = [var.team]
  name         = var.name
  slug         = var.name
  platform     = var.platform

  # The alert below replaces Sentry's default rule, so there is exactly one.
  default_rules = false
  default_key   = true
}

data "sentry_key" "default" {
  organization = var.organization
  project      = sentry_project.this.slug
  first        = true
}

resource "sentry_issue_alert" "first_seen" {
  count = var.alert_first_seen ? 1 : 0

  organization = var.organization
  project      = sentry_project.this.slug
  name         = "New issue"
  action_match = "any"
  filter_match = "all"
  frequency    = 60

  conditions_v2 = [{ first_seen_event = {} }]
  actions_v2 = [{
    notify_email = {
      target_type      = "IssueOwners"
      fallthrough_type = "ActiveMembers"
    }
  }]
}
