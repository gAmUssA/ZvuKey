# 0002. Separate ZvuKey verification, signing and TestFlight upload

## Status

accepted

## Date

2026-12-25

## Context

The upstream release job runs under a different developer team. We need
a reproducible check of our own app and extensions on a Mac without
Apple credentials. Both GigaAM variants are runtime downloads. Building
separate editions would duplicate signing and verification work.

The first twelve betas accumulated release tooling and delivery notes
on a local branch. A checkout of `main` could no longer reproduce the
latest beta or show the complete roadmap.

## Decision

Use `main` as the source for TestFlight. Merge changes through short-lived
pull requests. Track each build in one Beans milestone with its source
commit and any optional build flags.

Keep one public iPhone scheme with the default prefix `io.gamov.zvukey`.
Derive the extension IDs, App Group and handoff URL from the configured
prefix. Preserve personal overrides and isolate the research targets.

Pin Fastlane with Bundler. Use XcodeGen and native Xcode commands for
simulator checks and archives. Keep the real Dev download opt-in. Build
an unsigned archive locally, then use explicit, separate commands for
a signed export and a TestFlight upload. Repeat the bundle and signature
checks on the exact IPA before upload. Keep provisioning in Xcode.

## Consequences

Contributors can check the release structure without a signing team.
A release operator must provision all three targets, choose a version
and build number, and check processing in App Store Connect. Keep release
keys outside the checkout. Refresh the locked gems in a focused change
and rerun the [local checks](../../ios/docs/testflight.md#local-checks).
Hardware validation still covers background capture and keyboard handoff.
