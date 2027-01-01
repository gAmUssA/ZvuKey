# Settings and Home

Part of [ZvuKey for iPhone](../README.md).

Home's single screen and the four Settings pages, the Labs list,
and every `--snap-state` scene the app and the keyboard render.

## Settings (`ContentView`, `HEXMobile/Settings/`)

Home shows **Add ZvuKey** until iOS reports that the keyboard is enabled.
People who chose to start with typing see **Set up dictation**. After voice
setup, the header shows readiness, recording or the warm microphone alongside
the dictation controls.

Tap **Stats** under a Home dictation to see its model, recording length,
time after Stop and final text. For a replay, run a separate
[on-device test](dictation.md#test-dictation-in-the-app) from
**Dictation → Test dictation**. It leaves the Home transcript in place.

**Try ZvuKey** opens the [practice keyboard](onboarding-and-setup.md#try-zvukey).
**Report a problem** opens an editable [email draft](#report-a-problem).
The four settings pages, iOS Settings, **Run setup again**,
[What’s new](#whats-new-hexmobilewhatsnew) and **Acknowledgements** follow.
A build with a report key also offers [Send feedback](#send-feedback-hexmobilefeedback).

After 10 completed dictations (counted silently in the App Group under
`successful_dictation_count`), the container app invokes Apple's native StoreKit review
prompt at most once per `CFBundleShortVersionString` on a calm Home open (never inside the
keyboard extension, onboarding, a link handoff, or active dictation). Each row has a one-line description at most. While Home or its
setup sheet shows (and ZvuKey is active), Home reads the setup state once a second
(`KeyboardSetupMonitor.refresh`), as well as when ZvuKey comes to the foreground and when the
keyboard reports Full Access, so a change made with ZvuKey still in front (the keyboard's Allow
Paste flag in one of ZvuKey's own fields, a keyboard added from Settings beside ZvuKey in iPad
Split View) shows within a second. On a Settings page it doesn't run. Tap the
Parakeet V2 heading on Home to open **Dictation → Speech model in keyboard**.
When a model waits for Wi-Fi, **Use mobile data** on Home starts that download
without opening Settings. The button shows the download size.

In a wide window (a regular width: the iPhone Duo unfolded, an iPad) Home is two columns
from the top: the header, Dictate, its transcript and model cards on the left; the four pages
and every link below them on the right. The Settings pages keep one column, 680 pt wide,
each page's title lined up with its cards' leading edge. An iPhone (compact width) keeps its
500 pt column everywhere. The pages, one file each in `HEXMobile/Settings/`
(`DictationSettingsPage`, `KeyboardSettingsPage`, `PrivacySettingsPage`,
`ExperimentsSettingsPage`):

- **Dictation** starts with **Speech model** (`SpeechModelSummary`): the model the app
  uses or is preparing and what the keyboard can use now. Expand **Change model**
  to compare installed options before picking one. The rows describe a new
  dictation with Full Access on and the mic session off. A running mic session
  takes priority. GigaAM Dev needs a verified keyboard copy and enough memory
  to stay in the text field. Multilingual v2 opens ZvuKey. Other languages
  still use standard models. Picking a model turns **English only** off.
  Expanding the list never changes your selection or starts a download.
  The line below says whether speech stays on the iPhone. Home shows the
  model and where it runs under **Dictation**.
  **Speech model in keyboard** sits just below the summary. On iPhones with
  6 GB or more, pick Parakeet V2 or Parakeet Ultra. Download progress and the
  [mobile data option](dictation.md#using-mobile-data) sit below the picker.
  **Style and language** has Style, Dictation language,
  [English only](dictation.md#english-only) and Translate what I say.
  [Keyboard diagnostics](dictation.md#keyboard-diagnostics) lets you keep,
  clear or share a report about the latest local keyboard recording. You
  can leave it off and still use [English once](dictation.md#english-once).
  **Models and downloads**, after Microphone, starts with **Allow cellular
  downloads**. This switch applies to new GigaAM, TinyASR Lite, Rumble 2 Flash
  and Compact Ultra downloads. It defaults to off. Each pack also offers a
  [one-time choice](dictation.md#using-mobile-data). Below the switch are
  [Russian and English](dictation.md#russian-and-english-on-device), TinyASR Lite
  and Rumble 2 Flash. Compact Ultra is last, under **Experiments**.
  The Russian and English page (`settings-dictation-gigaam`,
  or `settings-dictation-gigaam-<preparing|loading|permission|recording|transcribing|verifying|failed|ready>`
  for each state its status card explains; `settings-dictation-speech-<state>` shows
  the same states on Dictation) groups both speech models and the optional
  Russian grammar and punctuation packs by installation status. Expand
  **Model files** below the current model to see the file sizes, including
  the keyboard copy of Dev. Selecting a GigaAM model preserves the
  in-keyboard model and Live words preferences for the standard engines.
  Under **Formatting**, [Dictation review](russian-dictation-review.md)
  (`settings-dictation-review`) offers **Review after dictation** for Russian
  punctuation and capitalization. **English spelling** and **Developer terms**
  are independent options under that switch. The example reflects your
  choices. This page also manages the optional RUPunct download.
  Formatting also includes Lowercase and Format lists. Verbatim hides
  Spoken punctuation, Numbers as digits and End with a period. Switching
  back to Polished or Casual restores those choices.
  **Live words** (iOS 26 and later): **Off**, **In bar** or **Into field**, one choice
  stored in Show what I say's and Type as I speak's two App Group keys (`LiveDictationMode`:
  Into field when Type as I speak's is on, In bar when only Show what I say's is, Off when
  neither; picking one writes both, so the two together, which 1.0.4 allowed, keep working
  until another is picked); then Clean up what I say and Custom vocabulary (below the
  switch while it's on: its list, then the **Word replacements** and **Words file** rows,
  and **Undo last import** while an import can still be undone; see
  [dictation.md](dictation.md#word-replacements-and-zvukey-words-files-settings--dictation--custom-vocabulary));
  Keep mic warm and Microphone.
- **Keyboard:** Keyboard, **Full** (the default) or **Dictation bar** (stored
  as `FullKeyboardSettings.isEnabled`, App Group key `experiments.fullKeyboard`
  from when the full keyboard was an experiment: unset or true is Full, false
  the dictation bar, so testers who turned that experiment off keep the bar;
  an iPad follows the same choice, where until build 117 it always showed the bar), with
  Auto-start (Never, On switch by default, or Always) below it while the dictation bar is
  chosen. Full offers Languages and dictation key controls. On a regular iPhone,
  Number row and [Split in landscape](keyboard.md#split-in-landscape) both default to off, and
  Key flicks (pull a letter down to type its corner symbol) to on. On a Duo, One keyboard when
  unfolded and [Keypad on both sides](keyboard.md) default to off. Under
  **Typing**, only while Full is chosen, Auto-capitalization, Autocorrect (with Spatial
  autocorrect below it while it's on), Swipe typing, Incognito and Vocabulary (ZvuKey's
  custom vocabulary list, how many words it holds); under **Feedback**, Key pop-ups (Full
  only), Animate suggestions (Full only; off, the strip's words fade rather than spring into
  place), Haptics (the dictation bar uses it too; Strength below it while it's on: Light, the
  default until you choose, Medium or Strong; choosing one plays a key tick at it), Emoji key,
  Emoji suggestions (Full only; the strip's emoji, with or without the key) and Clear emoji
  history while either is on, which asks first; the clipboard history; **Placement**;
  **Advanced** with Cursor speed, Long-press delay, Suggest swear words and Switch for
  passwords; and a field to try the keyboard in.
  **Keyboard › [Quick Fix](keyboard.md#russian-words-and-sentences)** includes
  practice examples, an editable field and controls to download, cancel or
  remove the optional Russian grammar pack. Choosing an example fills the
  practice field. The field stays above the keyboard while you scroll through
  examples or install the pack. Tap the keyboard icon beside the field to
  hide the keys. Checking and applying a suggestion are separate taps.
  **Try Rewrite** includes English, Russian and mixed-language samples.
  Use [Rewrite](keyboard.md#shorten-a-message) after a manual check to
  compare the shorter version with your original.
- **Privacy:** "Typing data stays on this iPhone", Learn how I type (what it
  learned below the switch), and under **Advanced**, Record typing logs (off
  by default) with its Typing logs viewer while it's on; last, under **Feedback**, what
  Send feedback sends and when (only in a build with a report key).
- **Labs › Dictation** includes **Provider** only when a relay is configured.
  Choose an entry and enable [Remote dictation or Astra dictation](dictation.md#astra-dictation).
  Switching provider turns remote dictation off and resets consent and recent
  reports. **Work context** is available with prompt support. **Stream while
  speaking** enables uploads during recording. **Transcribe during pauses**
  appears after enabling streaming and permits early model calls even if you
  later cancel. Each option starts off and requires confirmation. Diagnostics
  show the provider, recent attempts, a relay check and a local clear button.
  Privacy explains the audio route and timing reports.
  The [diagnostics row](dictation.md#diagnostics) under the switch shows
  the latest eligible result, time after Stop and a next step on failure.
- **Labs › Dictation** also offers [Keyboard words in dictation](dictation.md#keyboard-words-in-dictation),
  Voice isolation and Clean up with Apple Intelligence on supported devices.
  Keyboard words require **Privacy › Learn how I type** and stay on the phone.
- **Labs › Keys** has Comma and period keys and Key colors.
- **Labs › Typing** has Learn where I tap, Two-thumb selection, Steadier
  key haptics, Pull down to undo autocorrect, [Slide onto Delete](keyboard.md#slide-onto-delete),
  [Delete slider](keyboard.md#delete-slider), Emoji shortcodes and Don't
  suggest words. The two Delete switches start off. Slide onto Delete
  catches a missed key. Delete slider previews a swipe that starts on it.
- **Send feedback** appears in builds with a report key.

Simulator scenes: `--snap-state settings-home` (ready), `settings-whats-new` (Home with What's new open), `setup` (keyboard
added, Full Access not confirmed yet), `setup-sheet`, `setup-sheet-microphone`
(before iOS has asked for the microphone), and
`settings-<dictation|keyboard|privacy|experiments>[-on][-end]`, and
`model-card-<waiting|downloading|ready>` (Home's speech model card, with English
dictation and no keyboard limit, so nothing downloads),
`settings-dictation-model-<english|multilingual>-<waiting|downloading|ready>` (Settings ›
Dictation › Model with that model picked and its download in that state; waiting wants
`--simulate-cellular`, which makes ZvuKey read the connection as off Wi-Fi). Each settings scene writes
its page's switches to the App Group: off by default, on with `-on`; switches that are
on by default (Spatial autocorrect, Swipe typing, Emoji key, Emoji suggestions) stay on,
except the default-on Labs switches, written off without `-on` so Labs renders as before.
`-end` starts the page scrolled to the bottom. `settings-privacy-confirm`
opens Record typing logs' consent dialog. `--experiment-keyboard-themes` turns
Key colors on, and `--keyboard-theme automatic|black|white|navy|forest|ember|burgundy`
picks the theme. A theme colours the keys only (every keycap, special keys included, their
pressed and held states, the key pop-ups and the labels), the same in light and dark; the
background stays iOS's glass, matching the band iOS draws above a third-party keyboard and
the globe row below it, and the strip, emoji panel, menus and dictation bar keep the system
look.

## What's new (`HEXMobile/WhatsNew/`)

**What’s new** opens the latest notes and the **Try ZvuKey** button. Tap
**Done** or swipe down to return to Home. Build 3 covers phonetic typing,
transliteration, Russian swipes and optional speech setup.

- Add a `WhatsNewRelease` to `WhatsNew.releases` with the marketing version,
  optional minimum build, and a unique symbol, title and short description for
  each item. The app chooses the newest matching version and build. A build
  without new notes keeps the previous list for replay.
- Home records the displayed release in `whatsNew.seen`, for example
  `1.0.0+3`. Entries without a minimum build keep their earlier version-only
  identifiers. A first install or resumed onboarding marks the current list
  seen without interrupting setup.
- An upgrade shows the notes once on a plain launch. After a one-second
  delay, the app checks that Home is active, no link or other sheet needs
  attention and the microphone and transcription are idle. Otherwise the
  notes wait for a later visit. The keyboard never presents them.

## Report a problem

Home → **Report a problem** works without a feedback service key.
The tester can review and edit the message, toggle the device and layout
details and open a draft addressed to `support@gamov.io`. The email app
handles review and sending. ZvuKey never sends a report on its own.

The optional details contain the app version and build, iOS version,
device model and configured keyboard layouts, including the phonetic map.
The draft omits device names, account or installation identifiers, typed
history, dictation text, audio, logs and screenshots. Testers control the
text they enter. **Copy report** puts the displayed details and message
on the local pasteboard for ten minutes. If no mail app opens, the alert
also offers a copy button and the support address. Closing the form
discards the draft.

## Send feedback (`HEXMobile/Feedback/`)

The public fork leaves Send feedback off. A configured build sends to its own Bellhop inbox
(`POST https://api.blhp.app/v1/feedback`, https://blhp.app/docs/feedback), from Home's
**Send feedback** row (`metadata.screen` "Home") and the row at the end of Settings ›
Labs ("Settings › Labs"). Only the app has it: the keyboard target has no
feedback code or report key.

```ts
Send feedback (row)
├─ draws ZvuKey's key window (never the screen) → the form's first picture, JPEG
└─ the form: Problem · Idea · Question · Other, subject, message, pictures (✕ removes;
   Add opens the system photo picker, no permission, up to 5 in all), an optional email
   (without one the feedback is anonymous), and what is sent in plain words
   └─ Send → Idempotency-Key made now → multipart (payload JSON + screenshot parts), progress bar
      ├─ 201 → Thanks; email "pending" → "you'll get an email if they reply, confirm once"
      ├─ no connection / 5xx → retried (4 tries, 1 s, 2 s, 4 s), same body and key → offline words
      ├─ 409 request_pending, 429 → after Retry-After (≤ 60 s), same key
      ├─ 413, 415, 429 → kind words; 401, 403 feedback_disabled → "unavailable", logged as a fault
      └─ other 4xx → not retried
```

- **Payload** (`FeedbackRequest.payload`): message, subject and category when set, app
  (name, version, build), device (platform, os, model identifier, locale), metadata (screen,
  dictation_language, speech_model: internal ids for the team, never shown). With an email:
  the email and install_id (a random UUID in ZvuKey's `UserDefaults`, `feedback.installID`,
  made at the first such send). Without one: `anonymous: true`, no email, and no install_id
  (none is made). A typed email that isn't an address stops Send until it's fixed or cleared. Never `user` (no accounts)
  or `logs`, and nothing ZvuKey keeps (typing logs, dictations, vocabulary, learned words,
  recordings).
- **Pictures** (`FeedbackImage`): re-encoded as JPEG at 80% with the longest side at most
  2048 px (HEIC included). Limits are checked before sending: message 20,000 characters,
  subject 200, 5 pictures, 10 MiB each, 20 MiB in all.
- To enable this form, set `BELLHOP_REPORT_KEY` in the ignored
  `HEXMobile/Feedback.local.xcconfig` to a key for your own inbox.
  Leave the tracked setting empty. The app hides the form without a valid key.
- **Simulator proof** (debug builds only): `--feedback-log-request` writes each request
  (headers without the key, the payload, each picture's bytes and pixel size) and each answer
  to Documents/feedback-requests; `--feedback-key <key>` and `--feedback-endpoint <url>`
  replace the key or address; `--feedback-drop-first-response` loses the first answer as a
  dropped connection would; `--feedback-broken-image` cuts the last picture in half.
- No unit test covers it: none of `HEXMobileTests`' files is about the app's networking.
