---
# zvukey-rrvy
title: Return TestFlight development and the build roadmap to main
status: completed
type: task
priority: normal
created_at: 2026-12-25T17:03:45Z
updated_at: 2026-12-25T17:48:24Z
parent: zvukey-3tgm
---

Make main the shared base for iPhone changes, Fastlane and Beans. Keep local credentials, personal build settings and release artifacts outside Git. This is a source integration only.

- [x] Check the release history, private data boundary, branch ancestry and the existing build records.
- [x] Reconcile the release tooling, tested app sources and numbered milestones with main. Retain the opt-in boundary for the Compact Ultra trial.
- [x] Verify the clean checkout, tests, tracker and documented release path.

## Summary of Changes

Preserved all 51 commits since main at 60017966, including the release history through build 12. The Swift sources, Fastlane lanes and project specification match eb9b2214. The release guide now starts from verified main commits and records their source revisions and optional flags in Beans. Restored the executable privacy audit, guarded release credentials and exercised motion capture on a disposable simulator.

The standard and Compact Ultra simulator suites each passed 1,757 tests with 21 conditional skips and no failures. Their 60 keyboard renders were byte-identical. Both replayed 76 eligible synthetic clips and rejected the over-limit clip. The separate English review reproduced the known GigaAM Dev issue in zvukey-iaf1. Dependency warnings and inherited lint work remain tracked in zvukey-l4ip.

Fastlane passed 140 assertions and produced an unsigned rehearsal archive containing the public app, keyboard and widget extension. Source and binary privacy checks passed. No build was signed for distribution or uploaded. Beans validated all 16 milestones and 66 assigned items.
