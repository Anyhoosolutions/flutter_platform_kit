---
created: 2026-12-23T06:28:23.284Z
updated: 2026-12-23T17:34:09.666Z
---

# Terraform CI: fmt, validate and plan on PR

Run terraform fmt -check and validate on terraform/ and examples/minimal in GitHub Actions; plan for apps needs a read-only service account. Also enforce the tag rule from PR https://github.com/Anyhoosolutions/flutter_platform_kit/pull/300: a PR that touches terraform/ must say in its description whether a new terraform-vN tag is needed.

Part of docs/plans/terraform_infrastructure.md; follows PR https://github.com/Anyhoosolutions/flutter_platform_kit/pull/299

## Sub-tasks

- [x] fmt and validate workflow for terraform/
- [ ] Read-only service account for plan on app repos
- [ ] plan comment on app PRs touching infra/
- [ ] PR check: a PR touching terraform/ must say in its description whether a terraform-vN tag is needed (and the next tag)
- [ ] Optional: fail a later PR that changes terraform/ when the README tag table has no new row

## History

- type: created
  date: 2026-12-23T06:28:23.284Z
  column: Backlog
  fromProgress: 0
  toProgress: 0
