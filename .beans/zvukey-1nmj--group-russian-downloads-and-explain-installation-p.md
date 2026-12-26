---
# zvukey-1nmj
title: Group Russian downloads and explain installation progress
status: completed
type: feature
priority: normal
created_at: 2026-12-26T02:16:15Z
updated_at: 2026-12-26T02:55:25Z
parent: zvukey-3tgm
---

Help people distinguish available, downloading, verifying and installed packs. Keep the real installers, network choices and recovery actions.

- [x] Reuse a status presentation in Russian pack and GigaAM settings.
- [x] Test grouping, sizes, verification, failure recovery and selection.
- [x] Verify both settings flows in the simulator and document them.

## Summary of Changes

Grouped speech and review downloads in Russian and English and reused the pack controls on their existing pages. File sizes come from the installer pins. Transfers remain in reach for cancellation through verification.

The focused run passed 39 checks with 10 optional fixtures skipped. It installed and removed the published grammar, punctuation and GigaAM Dev downloads in temporary locations. On an isolated simulator, checked the Wi-Fi and mobile data choices in Russian, cancelled a grammar transfer from Quick Fix and removed a punctuation pack from Dictation Review after installing it from the shared list.

During another live Wi-Fi download from Quick Fix, the simulator reported a 20-point Cancel target. Moved the minimum height into the button label. The target now measures 53 by 44 points in English. Cancelling restores the grammar download control.
