# Onboarding and setup

Part of [ZvuKey for iPhone](../README.md).

ZvuKey's first run, the setup sheet, Full Access, the ways the keyboard
opens ZvuKey, and the cold-start handoff. The keyboard itself is in
[keyboard.md](keyboard.md); dictation in [dictation.md](dictation.md).

## First run (`HEXMobile/Onboarding.swift`)

On a new install, **Start typing** opens [Try ZvuKey](#try-zvukey). **Skip**
goes straight to Home. Neither needs a model, microphone permission, a
network connection or an installed keyboard. To use ZvuKey in other apps,
open **iOS Settings → ZvuKey → Keyboards** and enable it. In the other
app, touch and hold the globe key and select **ZvuKey**. Full Access is
optional for typing.

The app records the typing-only choice in `onboarding.typingOnly`. It pauses
speech preparation for the app and keyboard across launches, returns from
Settings and space-bar language changes. An explicit request for speech,
including a dictation handoff, clears the choice. People who had already
finished setup keep their previous dictation behavior. A saved setup page
resumes in place.

**Set up dictation** starts the optional voice flow. **Setting up ZvuKey**
prepares the selected speech model. The five bars fill from left to right.
If Parakeet stopped mid-load on the previous launch, tap **Try again**.
**With ZvuKey** shows the five bars on the dictation key. The demo moves
on automatically.

**Let ZvuKey hear you** explains microphone permission and Full Access.
The iOS microphone prompt follows a tap on **Continue**. Open Settings
takes you to ZvuKey’s keyboard controls. You can continue without granting
microphone access. **Almost ready** shows while the model downloads. You
can continue without a model after a failure or 30 seconds without progress.

**Your turn** keeps the keyboard up (in a wide window its field spans the
keyboard's width) and counts once a dictation arrives or
three words are typed with Full Access; an empty dictation says ZvuKey heard
nothing (the keyboard notes it in the App Group). The keyboard also notes
when it comes on screen and leaves (`KeyboardPresence`): when ZvuKey's
keyboard isn't up 2 s after a keyboard switch, the page says to tap the
globe until it is, and only words that arrive while it's up count as
typed. iOS's dictation and other keyboards take it off screen, so their
text never finishes the practice; the page says to tap the dictation key
instead. **ZvuKey is ready** shows
only once every step is done, else Almost ready with what's left. The
model step counts the keyboard's own model too
(`KeyboardSpeechPreparation`): on iOS 26 the keyboard dictates with
Apple Speech even when ZvuKey uses Parakeet, so ZvuKey installs that language's
model as the keyboard would; where Apple has none on the iPhone, it marks
`keyboardNeedsHex` (with `keyboardLanguageUnavailable`) so the dictation key says "<Language> isn't available on this iPhone yet" from the first tap, with only a ✕. Home's
Ready counts it the same way.
When [GigaAM](dictation.md#russian-and-english-on-device) is active, setup
follows the app’s model readiness. The keyboard needs Full Access for the
handoff. The app asks for microphone access, and the speech weights
stay in its private storage.
The app saves progress in `onboarding.page` and completion in
`onboarding.completed`. A working keyboard with microphone permission
also qualifies as an existing setup. **Run setup again** returns to the
keyboard welcome screen while speech is deferred. Otherwise it reruns
the voice setup.

Use `--snap-state onboarding-setup`, `-demo`, `-permissions`,
`-permissions-done`, `-waiting`, `-failed`, `-try`, `-try-done`, `-try-empty`,
`-try-off`, `-ready` and `onboarding-tour` for the voice pages.

## Try ZvuKey

Open **Try ZvuKey** from Home to start with phonetic typing. From the
build 22 **What’s new** page, **Try ZvuKey** goes straight to **Type symbols**.
The lesson menu lets you skip or revisit any step. A checkmark means the
lesson succeeded during this visit. **Try again** clears the current input.

| Lesson | Try | Result |
| --- | --- | --- |
| Phonetic | Tap п, р, и, в, е, т on ЯШЕРТЫ or ЯВЕРТЫ | привет |
| Combinations | `shchuka` on Транслит | щука |
| Phrase | `ya lyublyu tebya` | я люблю тебя |
| Swipe | Slide through `shkola` in one gesture | школа |
| Languages | Swipe across the space bar | Русский → English |
| Type symbols | Hold English `e` or flick it down, then lift. In Russian, flick down on `ю`. | `3` or `—` |
| Optional dictation | Use ZvuKey in the lesson’s text field | A new dictation is inserted |

The first six lessons run the regular keyboard engine and touch handling in
the app. The swipe lesson uses the keyboard’s bundled Russian dictionary.
Practice has its own temporary text target with no shared learned words,
journal or typing log. Leaving a lesson discards the text. Closing practice
clears the checkmarks. Dictation uses the installed keyboard with its usual
permissions and speech settings. A new insertion ID and text in the field
confirm that ZvuKey supplied the dictation.

In **Type symbols**, hold English `e` until `3` is selected and lift, or flick
down a little and lift as on iPad. The line above the keys shows **Lift to
type** and the selected character while your finger is down. Pulling back
cancels the flick. Either shortcut completes the lesson when you lift.
Try both in any order to see both checkmarks. With **Number row** on, the
example changes to `a` for `@`. **Keyboard → Full → Placement → Show corner hints**
controls the English labels on both the example and the keyboard. Both
shortcuts still work with the labels hidden.

Russian holds open letter variants such as ё. Use a flick for the em dash.
Turning off **Key flicks** leaves the English hold available. With VoiceOver
on, or in Russian with flicks off, the lesson offers the insertion button
without showing the practice keys. The button counts as completing the lesson
without marking a gesture. Switching languages here leaves installed layouts
alone. **Try again** keeps the chosen language and clears the gesture marks.

**Use in apps → Add layouts** saves English, ЙЦУКЕН, the selected phonetic
map and Транслит. Existing languages stay in order, including the language
that Automatic resolved to. Trying a different map alone changes nothing
outside practice. If you use the dictation bar, the last step points to
**Keyboard → Full** to show letter keys in other apps. Adding layouts keeps
your keyboard mode and swipe preference. To choose individual layouts,
open **Keyboard → Languages** with **Full** selected.

## Without Full Access (App Review 4.4.1)

ZvuKey is a keyboard first. The
full keyboard types without Full Access or network: letters, shift and caps
lock, numbers and symbols, accents, delete, return, the globe key, and
suggestions and autocorrect (`UITextChecker`, the supplementary lexicon,
and, where a typing model is bundled for the language, Spatial autocorrect's
model: English, Spanish and French, and German with its experiment on). Words
it learns may last only while the keyboard runs, as an iPhone may not let
it write the App Group; haptics, key clicks (Apple's keyboard guide), Paste and
dictation need Full Access. Without Full
Access the keyboard always mounts the full keyboard, whichever keyboard is
chosen (the dictation bar types only spaces and line breaks). Dictation needs
Full Access (ZvuKey's App Group and the microphone): tapping the dictation key, or
sliding for its menu, shows for 8 s in the suggestion strip "Allow Full
Access to dictate" and "Settings › Apps › ZvuKey › Keyboards", with an **Open
ZvuKey** chip (`io.gamov.zvukey.dictation://keyboard/setup`) that opens the app's setup
sheet. Nothing else opens ZvuKey without Full Access, and the strip shows no
notice until the dictation key is tapped.

## Setup

Home's status line counts the setup steps left ("Finish
setup · 1 step ›", else "Ready") and opens the same sheet: live status for
the keyboard, Full Access, the microphone ("For dictation" with
**Continue**, which iOS's prompt follows, until it's asked; never a button
that says Allow, per App Review 5.1.1(iv)), and the speech model, a field to
switch to ZvuKey in while Full Access is unconfirmed, and **Open Settings**
(ZvuKey's page in Settings) while the keyboard isn't ready. iOS reports Full
Access only inside the keyboard, so the keyboard reports it to the App Group
as it loads, each time it appears and every 5 s while shown
(`keyboard.fullAccessOn`/`Off`, with when its process started, and
`keyboard.fullAccessSeenAt` for an on), and posts a Darwin notification the
app refreshes on. Full Access shows as on once a keyboard has run with it,
and as off only when a keyboard said so since ZvuKey last came to the
foreground (it changes only in Settings), from a keyboard process no older
than the one that last saw it on. Otherwise the sheet says "Not confirmed
yet" with "Switch to ZvuKey below to confirm." under it, and focuses the field.

## Opening ZvuKey

SwiftUI `Link`, `openURL`, and `extensionContext.open`
do nothing in a keyboard extension, so the keyboard opens ZvuKey through
the `UIApplication` at the end of its responder chain
(`ContainingAppOpener`).

## Cold start (before iOS 26)

Tapping **Dictate** opens the containing app
(`io.gamov.zvukey.dictation://keyboard/record?...`) with a 10-second
handoff window and starts recording. ZvuKey never opens another app: the
handoff screen shows a quiet "Swipe bar to return" cue over the home
indicator, and you swipe back to the app you were typing in. The text goes in
once the keyboard is on screen there again: iOS often starts a new keyboard on
the way back, and one that inserted while it loaded, before its field was
connected, lost the text (iPad mini, iPadOS 18, TestFlight build 115).
