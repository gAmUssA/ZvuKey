---
# zvukey-zrwy
title: Prefer Fastlane API access for ZvuKey TestFlight
status: completed
type: task
priority: normal
created_at: 2026-12-20T03:38:38Z
updated_at: 2026-12-25T16:49:47Z
parent: zvukey-wefc
---

Record the requested workflow for the next beta. Ask for local API setup when unavailable. Keep private credentials outside the checkout and chat.

- [x] Verify the lane inputs and Fastlane API support
- [x] Document the first step for the next release in the iOS agent guide and release notes
- [x] Check configuration, examples and existing lane tests without making another upload

## Summary of Changes

The iOS agent guide directs the next release to use the Fastlane API first and ask the owner for local configuration if access is missing. The TestFlight guide and environment example describe the single JSON path variable, the read-only Pilot build list and separate distribution checks for the exact build.

Verified all seven shell examples in Bash and Zsh. Used a stand-in command to test missing variables and paths with spaces. Confirmed flags with installed Pilot help. Fastlane passed 10 tests with 124 assertions, and the source name and privacy checks passed. No API key was created, no live API login was attempted and no additional build was uploaded.
