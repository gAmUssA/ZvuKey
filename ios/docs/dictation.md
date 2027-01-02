# Dictation

Part of [ZvuKey for iPhone](../README.md).

The dictation pipeline: engines and speech models, styles and cleanup,
dictation language and translation, warm sessions and live dictation,
capture, audio and the Action Button. The keyboard's own keys are in
[keyboard.md](keyboard.md).

## Test dictation in the app

Open **Dictation → Test dictation** under **Tests and diagnostics**. Tap **Record**,
read the sample or say your own phrase, then tap **Stop**. The test uses the
app’s current on-device model, even if you enabled a relay. You can use it
without installing the keyboard or enabling keyboard reports.

- **Recording** shows how long the microphone recorded. **After Stop**
  measures the wait from stopping the recording to the final text, including
  any cleanup, formatting or translation. Replay preparation is excluded.
- **Engine** identifies the recognition software. **Speech model** names the
  model that returned the words. **Dictation language** is the setting at
  recording time. A multilingual model can recognize other languages too.
- **Format** describes the WAV file the recorder writes. The microphone can
  run at a different sample rate. Compare the transcript with **Play** to
  check names, punctuation and mixed languages. When the final text changed,
  expand **Before formatting** to see the recognizer’s original words.
  A short wait alone says nothing about accuracy.

**Record again** replaces the test. Closing the sheet or leaving the app
discards the replay and test text. The temporary recording file is removed
after transcription. Only the open test keeps a replay in memory. The test
doesn’t copy text, replace your Home transcript or add a keyboard report.
Using the Action Button to stop a test leaves its result in the window.
Shortcuts receives no text from the test or from an earlier Home recording.

After dictating on **Home**, tap **Stats** below the text to see the same
measurements. Home doesn’t keep a replay. For a relay result the engine
shows the provider when available and the model is marked **Not reported**.
**Clear text** also clears the measurements.

For a keyboard-only model such as TinyASR Lite or Rumble 2 Flash, use the
[guided test](#guided-dictation-test) in **Keyboard diagnostics**. The app
and the keyboard can use different models.

## Rumble 2 Flash

Try **Rumble 2 Flash (Experimental)** for short Russian or English messages
on iOS 26 or later. It runs in the keyboard after you tap the checkmark.
It is off by default and uses more memory than [TinyASR Lite](#tinyasr-lite).
On some phones the keyboard may close during recognition.

1. Give the keyboard Full Access and allow the microphone in ZvuKey.
   Turn off **English only** and any remote dictation provider.
2. Go to **ZvuKey → Dictation → Models and downloads → Rumble 2 Flash**. Choose [Wi-Fi or mobile data](#using-mobile-data).
   The app downloads 440 MB from Hugging Face. Allow 1.5 GB free for setup.
   The installed files take about 470 MB. Downloading leaves Rumble off.
3. Choose **Русский** or **English**. This turns off TinyASR Lite and keeps
   its files. End any active ZvuKey mic session to try the keyboard model.
4. In Notes, tap the waveform, say “Привет, как у тебя дела?” or “Can you
   check the build before the meeting?” in the selected language and tap
   the checkmark. Keep each recording, including pauses, to eight seconds.
   To switch languages, [use the waveform menu](keyboard.md#switch-the-spoken-language)
   or the compact bar. The typing layout stays the same.

Rumble uses one language per recording. Names, code switching and English
spoken with a Russian accent can still go wrong. For longer recordings or
low memory, ZvuKey tries the whole clip with an installed Apple Speech
model for the same language. If that fails, try a shorter phrase. Turning
on **Keyboard diagnostics** lets you check which model actually ran.
These recordings never go to a remote recognizer. Cancel, hide the keyboard
or change fields to discard the turn.

**English once**, the app and active mic sessions keep their own routes.
Choose **Off** to return to your usual keyboard model. Select a language
again to retry after an interrupted load. If the files are damaged, use
**Remove Rumble 2 Flash** and download again.

See the [simulator results](../benchmark/dictation/rumble.md) and
[phone checks](testflight.md#try-rumble-and-gigaam-dev-in-build-19).

## TinyASR Lite

**TinyASR Lite (Experimental)** runs in the keyboard on iOS 26 or later.
It is off by default. Use it for a short message in one language. For
Russian and English in the same sentence, try [GigaAM](#russian-and-english-on-device).

1. Allow Full Access for the keyboard and microphone access for ZvuKey.
   Turn off **English only** and any remote dictation provider.
2. Open **ZvuKey → Dictation → Models and downloads → TinyASR Lite**. Choose
   [Wi-Fi or mobile data](#using-mobile-data). The app downloads 35.3 MB from Hugging Face. Allow room
   for about 77 MB of model files after setup. Downloading leaves Lite off.
3. Choose **Русский**, **English** or **Українська**. End any active mic
   session in ZvuKey so the next recording runs in the keyboard.
4. In Notes, tap the waveform, speak, then tap the checkmark. The meter
   moves while you speak. Text appears once at the end. On the full
   keyboard, slide from the waveform and tap **Language** to switch.
   Holding still starts push-to-talk. On the compact bar, tap the
   language above the waveform. Scroll the row for other shortcuts.

The app and active mic sessions keep their own recognizer. Changing the
typing layout leaves Lite's language alone. **English only** and remote
dictation pause Lite. [English once](#english-once) uses its own route
for one recording. To restore your usual keyboard model, choose **Off**
on the Lite page or choose a language in **Rumble 2 Flash**. **Remove
TinyASR Lite** also deletes the downloaded files and their local cache.

### What to expect

- The experimental path needs a regular text field with a document ID.
  Cancelling, dismissing the keyboard or switching fields discards the
  turn. Finish before leaving the field. No live partials are inserted.
- Low memory, an unavailable microphone or an unavailable capture page
  can prevent the keyboard from starting. During recognition, the keyboard
  can try an installed Apple Speech model for the same language if Lite
  fails or the recording exceeds 90 seconds. It never sends a Lite
  recording to a server. No matching recognizer means no result.
- If Lite is paused after an interrupted load, choose a language again
  to retry. If the app reports damaged files, remove the pack and download
  it again. Leave the app open while it verifies the files.
- Watch for names, unexpected capitals after pauses and language switches.
  For example, a synthetic «Привет, как у тебя дела?» sometimes produced
  «Привет, Как у тебя дела?» after a long silence.
- On a phone, use the [guided test](#guided-dictation-test) to compare two
  attempts with the same phrase and model. Note the iPhone, iOS version,
  recognizer, fallback, free memory and time after Stop. Try Airplane Mode
  after setup. Simulator measurements do not establish phone performance.

See the [runtime decision](../../docs/adr/0012-tinyasr-keyboard.md) and
[synthetic replay](../benchmark/dictation/README.md#tinyasr-lite).

## English once

To dictate one English message while keeping Russian as your usual language,
give the keyboard Full Access. In an ordinary text field, slide from the
waveform to **English once** and lift your finger. On the compact bar, tap
the language and choose **English once**. Say “Please send me the meeting
notes by Friday” and stop the recording. Tap the waveform normally for your
next message. During the recording the compact bar says **English** and
the keyboard hides the translation badge. Your saved language, model,
translation and typing layout stay the same, even if you cancel.

The shortcut uses an available local Parakeet V2 or installed Apple English
speech recognition. On iOS 26 and later the keyboard can record on its own.
On earlier systems, start a mic session in ZvuKey first. The shortcut skips
translation, live preview, remote services and new model downloads. If you
see **Set up English dictation in ZvuKey first**, prepare English under
[English only](#english-only) and switch it back off.

### When Dev hears sound but returns no words

GigaAM Dev can mistake a running fan for someone saying «Да». Before
decoding each window, Dev now checks for syllable-scale changes in volume
and signs of voicing or changes in tone. This runs in the app and the
keyboard, including offline with no other model installed. It never
filters words out of a transcript. A very short or whispered answer can
still sound like background noise. If no text appears, try again closer
to the microphone.

If GigaAM Dev detects sustained, varying sound but produces no text for a
short recording, the keyboard can show **Try again in English** for eight
seconds. Tap it and speak again. It starts a fresh recording. The retry
doesn't keep or replay your audio. Tap × to dismiss. Changing fields or
editing the text also dismisses the offer.

Volume changes can come from background noise or speech in any language.
This prompt makes no guess about what you said. Silence, short taps,
cancellations and partial results from longer recordings don't trigger it.
The [English spelling suggestion](russian-dictation-review.md) for an
existing transcript is a separate feature.

## Keyboard diagnostics

Open **ZvuKey → Dictation → Keyboard diagnostics** and turn on **Keep the
latest report** before starting a recording. It's off by default. Dictate
a sample in Notes and return here to check the result. A report can show

- Where recognition ran, in the keyboard or a ZvuKey mic session.
- Whether it returned words, returned nothing or failed. Where known, it
  includes the recognizer and the reason another model took over.
- Milliseconds from tapping Stop until the keyboard gets the result. This
  includes processing and any wait for the app to reply.
- For successful GigaAM Dev recordings in the keyboard, separate times
  for file verification, model loading and speech recognition. **Full**
  means the keyboard checked the entire file. **Reused** means the same
  keyboard process had already checked this copy. The decoder still
  loads for each recording. Other work after Stop can make the total
  longer than the sum of these times.
- The keyboard's remaining memory allowance at Stop, in MiB, when available.
  This differs from the phone's total RAM and free storage.

Both diagnostics and the retry require the same eligible field with Full
Access. They skip protected fields, Incognito, fields without an identifier
and remote requests. The retry works with diagnostics off.

Only the latest eligible result is available. The keyboard writes the
versioned report to the shared App Group. It expires after 24 hours and is
discarded on the next read. **Clear report** removes it and leaves reporting
on. Turning reporting off clears it too. Both actions invalidate any recording
already in progress. **Share report** opens the share sheet with the displayed
measurements. It excludes audio, transcripts, field identifiers, timestamps,
device identifiers and the internal consent token.

### Guided dictation test

In **Keyboard diagnostics**, tap **Guided dictation test**. This is a
short way to check the delay you experience on your iPhone, especially
when memory is tight. Leave remote dictation off. The test is unavailable
in Incognito.

1. Enable **Keep the latest report** if you want to run the test. Choose
   **English**, **Русский** or **Українська** for the sample. This changes only the
   sentence you read. Make sure your current recognizer supports it.
2. Tap **Start first attempt**. In a blank note in Notes, use the ZvuKey
   keyboard with Full Access. Tap the waveform, read the sentence once
   and tap Stop. Wait for the result before switching back to ZvuKey.
3. Check that the result is for your attempt. The guide reads only the
   most recent eligible report finished after you started this step.
   If it hasn't arrived, tap **Check for a new report**. Retry if you
   dictated something else or the recognizer returned no words.
4. Confirm the result to start the second attempt. Read the same sentence
   at a similar pace with the same mic session and settings. Come back
   and tap **Compare results**.

The guide shows both reports. It calculates the difference in time after
Stop only when the recognizer, fallback reason and location match. A
change in available keyboard memory can help explain a fallback. The test
doesn't measure peak memory, startup time or word accuracy. Two readings
cannot establish a reliable speed for a model.

To check GigaAM Dev, end the app mic session and use the experimental
keyboard model for both attempts. Look for **Ran in → Keyboard** and
**Speech model → GigaAM Dev**. A second **Full** check can mean iOS
restarted the keyboard, the previous turn failed or the app replaced
the file. A first **Reused** result is possible if you already dictated
in this process. Clearing a report leaves verification unchanged.

You have ten minutes for both attempts. Switching to Notes keeps the
comparison open. Going back, canceling, clearing reports or turning them
off ends the comparison. It also ends if iOS closes ZvuKey to free memory.
Only the existing latest report can be kept or shared. Turn off reporting
on the diagnostics page to delete it.

## English only

When a whole English sentence comes out partly in Cyrillic, try
**ZvuKey → Dictation → Language and translation → English only** before recording. On iOS 26 or later
with Full Access, slide from the keyboard waveform to **Language**, then
tap **English only**. In the compact bar, tap the current language to find
the same switch.

1. Dictate a sentence such as “Please send me the meeting notes by Friday.”
2. Check the recognizer name beside **Undo** or under the transcript in the app.
   A ready Parakeet V2 can handle English when memory and settings permit.
   Otherwise ZvuKey requests English from Apple Speech. iOS may need to
   install its speech assets. Before iOS 26, the app uses the on-device
   speech recognizer when V2 is unavailable.
3. Turn off **English only** to restore the saved language and model.
   Choosing a language, including Automatic, or tapping **Use** on a
   GigaAM model also ends the shortcut. The typing layout stays where
   you left it.

This shortcut starts off. It skips bilingual recognition and uses only an
existing V2 download. It leaves the saved model files, translation and
optional remote dictation settings alone. If remote dictation is on, the
row points you to **Labs** to turn it off for local recognition. If an app
recording is underway, the change takes effect after that recording.
[English spelling](russian-dictation-review.md)
is a separate text suggestion you can apply or dismiss after dictation.

## Russian and English on device

Open **ZvuKey → Dictation → Models and downloads**. Choose **GigaAM Dev**
or **GigaAM Multilingual v2** under **App and active mic sessions**.
Check the size and choose [Wi-Fi or mobile data](#using-mobile-data).
Keep ZvuKey open while it downloads. You can cancel during transfer or
verification. If the connection fails, retry on the network you prefer.

**Connecting** appears before the first bytes arrive. The progress bar
shows the downloaded amount, total size and percentage. **Verifying**
means ZvuKey is checking the files. Tap **Use** when installation finishes.
Downloading alone leaves the current model in place. To return to Apple
Speech or Parakeet, open **Standard speech models** and tap **Use standard
speech models**.

The keyboard can have a separate choice. Switching the app model preserves
TinyASR Lite or Rumble 2 Flash. Turn off the keyboard-only choice in
**Models and downloads** to use your usual keyboard route. An active
mic session uses the app model.

Under **Russian text packs**, [Russian grammar](russian-grammar.md) opens
Quick Fix and [Russian punctuation](russian-dictation-review.md) opens
Dictation review. These downloads do not change the recognizer.

Expand **Model files** under **Downloads** to see the local file sizes.
The breakdown covers Parakeet, GigaAM with its optional Dev keyboard copy,
TinyASR Lite, Rumble, the Compact Ultra encoder in trial builds, and the
two Russian text packs. Apple-managed files and temporary download
files are excluded. Finished files in an incomplete model folder count toward
the subtotal. Copies can share disk space. If some files are unreadable,
the card shows a subtotal or **Unavailable**.

The app reads file information while this page is open. It refreshes the
total when you return to the app and after downloads, copies or removals.
To remove only the keyboard copy, turn off **GigaAM Dev in keyboard
(experimental)**. Removing Dev from the app removes both copies.

The card at the top of the page names the model in use or getting ready, with
its current step and a progress bar once the engine reports a share. You can
choose another installed model while one loads: ZvuKey cancels the first load
and downloads nothing again. **Remove** and the keyboard switch wait for that
load. Changing models waits during a microphone request, a recording, a
transcription or verification of the keyboard's copy, and the card says which.
After a failed load it offers **Try again**. VoiceOver reads each change once.
The keyboard's copy of Dev and its switch don't follow the app's selection.

| Model | Download | When to try it |
| --- | ---: | --- |
| GigaAM Multilingual v2 | 828 MB | Everyday Russian and English, including switches within a sentence |
| GigaAM Dev | 255 MB | Russian with English programming terms, or a phone with less free memory |

Start with Multilingual v2 if you switch languages for several words at a
time. For development work, try Dev. For other supported languages, choose
**Models and downloads → Standard speech models → Parakeet Ultra**
on an eligible iPhone. See the
[synthetic speech comparison](../benchmark/dictation/README.md).
Check your own names and terms before deciding.
Both GigaAM models share the same language settings. Dictation language selects
the formatting language. Recognition accepts both languages without a hint.

Under **Text**, [Dictation review](russian-dictation-review.md)
can suggest Russian punctuation and capitals after a local recording.
For an English sentence with Cyrillic spellings, turn on **Review after
dictation** and **English spelling**. The keyboard inserts the original
transcript first. Tap **Review** to compare the two versions, then **Apply**
or **×**. This check works on text from either GigaAM model and other
eligible local engines. It leaves the speech model and language unchanged.

**From the keyboard**

1. Use a build with a [shared App Group](../Signing/README.md), enable Full
   Access for ZvuKey, and grant microphone permission to the app.
2. Choose **Automatic** or a Russian or English dictation language. With
   multiple keyboards and **Switch dictation too** enabled, Automatic follows
   the space bar. All Russian layouts use `ru-RU`. Other languages keep
   their existing speech engines.
3. Tap the dictation key. If prompted, tap **Open ZvuKey**, then return to
   the original text field. The app handles this recording. Tap **✓**
   to insert the result or **×** to discard it. The [recording meter](keyboard.md#recording-meter)
   responds during capture. GigaAM returns a single result after Stop.
4. For repeated use, choose a duration under **Microphone → Keep mic warm**. While the
   session is active the keyboard starts the next recording in place. The
   orange iOS microphone indicator remains visible. Selecting GigaAM alone
   leaves warming off unless you already chose a duration.

With **Switch dictation too** enabled, you can start speaking right after
switching between English and either Russian keyboard. In the app, the
loaded GigaAM model stays ready. Only the language used to format the
next result changes.

**Try Dev without opening the app**

On iOS 26 or later, download and select **GigaAM Dev**. Turn on **GigaAM
Dev in keyboard (experimental)** under **From the keyboard**. The app
verifies a copy in the shared group before enabling the switch. This can
take up to 255 MB more space. Turning it off removes only the copy. Removing
Dev also removes the copy. Multilingual v2 always runs in the app.

With the mic session off, return to a text field and tap the waveform.
When the keyboard can record and has enough memory, it starts there. Tap
**✓** to transcribe or **×** to discard. The keyboard never loads an extra
live recognizer for Dev. It splits long speech near pauses in windows of at
most eight seconds and returns one result. For continuous speech, pause
between sentences to avoid splitting words. A warm session still takes priority.

If the model copy, capture API or memory is unavailable before recording,
use **Open ZvuKey**. If the keyboard runs out of headroom during recognition,
it stops without inserting partial text or switching speech models. Start
a fresh recording in the app. After a memory, verification or load failure,
or two interrupted decoder runs, the keyboard leaves Dev to the app for
a day on that build. To retry sooner, turn the experiment off and on again
to prepare a fresh copy.

**Privacy and recovery**

- Leave **Remote dictation** or **Astra dictation** off to keep recognition
  on the phone. Choosing GigaAM preserves an explicitly enabled remote
  provider. Its existing routing rules still apply.
- The app downloads GGUF files from Hugging Face over HTTPS. Its private
  `Application Support/GigaAM` directory is excluded from backup. Nothing
  downloads during inference. The app verifies file length and SHA-256
  before installation and on load, then checks the native decoder variant.
- **Standard speech models** restores the regular settings. Select it before
  removing the active download. In the app a missing, invalid or unloadable file clears
  the GigaAM selection and retries the standard local engine. Check the message
  on the model page. Remove a damaged file and download it again. If memory
  is short, try Dev. A failed or cancelled transcription returns no partial
  text. Continuous long speech without pauses can still lose words.
- For recordings longer than 25 seconds, the app scans its 16 kHz mono
  PCM file for pauses in one-second blocks. It then reads one phrase
  at a time for both GigaAM models. The cuts stay at the same pauses
  as before. Uninterrupted speech may still need one long buffer.
  Short clips and other formats use the regular loader. The keyboard
  keeps its shorter windows and its own memory checks.
- The shared preference `settings.dictation.gigaAM` holds `gigaam` or
  `gigaam-dev`. An absent or unknown value selects the standard route.
  The opt-in `settings.dictation.gigaAM.keyboardDev` is absent by default.
  The app writes a fresh copy ID only after successful verification.
  The keyboard checks the SHA-256 digest of the copy in `KeyboardDev/`
  on first use. After success, the same process can reuse the check for
  the same unchanged publication. It checks file identity around loading
  and before returning text. The keyboard still checks the model variant
  and frees the decoder after each recording. The folder is excluded
  from backups. Interrupted recordings can carry an optional `devLanguage`.
  Existing commands, meter snapshots and result formats remain compatible.

See [ADR 0014](../../docs/adr/0014-gigaam-verification.md) and the
[offline test](build-and-test.md#check-gigaam-with-synthetic-speech).

## App status and engines

Cohere Transcribe 2 Nano can wrap a whole passage in extra quotation
marks. ZvuKey removes a single enclosing pair from each chunk before joining
the transcript. Quotes within a sentence and separately quoted phrases stay
intact. This step runs only on Cohere output, before spoken punctuation.

The self-built iPhone app (`HEXMobile`), custom keyboard extension
(`HEXKeyboard`), and Live Activity + Control Center widget extension
(`HEXWidgets`) share settings. The containing app records a generation-scoped temporary WAV,
and by default transcribes on-device with Apple Speech on iOS 26+ (`SpeechTranscriber`, or
`DictationTranscriber` for the languages it lacks, such as Norwegian, Danish,
Swedish and Hebrew) or FluidAudio Parakeet V2 (iOS 18+, English). Before iOS 26,
every other language, and English on 3 GB iPhones (iPhone XR, SE 2nd generation)
or after Parakeet couldn't load, goes to Apple's `SFSpeechRecognizer` on device
only (`OnDeviceSpeechTranscriber`, chosen by `SpeechEngineChoice`). ZvuKey removes
each capture's file after inference, cancellation, or failure. During a warm session the keyboard
extension sends commands and inserts completed text over the shared App Group
configured for the build. With the standard models and no warm session it dictates by itself (in-keyboard
dictation, iOS 26+): iOS refuses to record from a keyboard extension
directly, so it captures through `getUserMedia` in a hidden `WKWebView`
under ZvuKey's microphone permission, writes a temporary WAV, and transcribes
it on-device with Apple Speech, downloading the speech assets on first use
(`HEXKeyboard/KeyboardLocalDictation.swift`), or, with Settings › Dictation › Models and downloads › Standard speech models › Speech model in
keyboard on, with Parakeet on the Neural Engine in the keyboard's own process
(`HEXKeyboard/KeyboardParakeet.swift`, below). With Full Access, the web view
and its page load as the keyboard shows (unless memory is already short), without
the microphone, so no orange dot shows until you dictate; the full keyboard's
dictation key prepares only the page on touch-down. Capture starts when the tap or
hold commits. Sliding to the style menu never opens the microphone.

When the keyboard records, you can tap **Done** immediately on the full
keyboard or compact bar. The dots stay still and Done has the VoiceOver
value “Starting microphone” until the first audio arrives. On the compact
bar, the waveform becomes a status icon during dictation. The recording
clock appears once audio starts. An early tap waits up to 750 ms
for that audio. If there is too little speech, try again and speak a little
longer. **✕** cancels. For a recording handled by the app, Done appears
once recording starts. A spinner still indicates transcription.

iOS ends a keyboard that passes
its device-specific memory limit, so while less is left
than starting needs (`os_proc_available_memory`: 32 MB for the first
dictation, 24 MB once the capture web view is loaded) Dictate and the dictation key
say "Not enough memory to dictate here" in one line with **Open ZvuKey** and ✕
instead, and nothing opens unless Open ZvuKey is tapped (`KeyboardDictationBlock`).
The optional Dev decoder needs more headroom. It checks for 56 MiB at
capture start, 40 MiB before loading the model and 32 MiB before each
decode window. The simulator tests inject these limits. Actual headroom
depends on the phone. Audio stays on the iPhone by default. From iOS 26 ZvuKey
never asks for Speech Recognition access: that permission covers `SFSpeechRecognizer`,
which ZvuKey uses only before iOS 26, and `SpeechAnalyzer` runs without it in the app and
the keyboard alike (a TestFlight tester who turned it off dictated, iOS 27.0.1, build 51).
Before iOS 26 ZvuKey asks for it as it gets `SFSpeechRecognizer` ready (setup, or Set up),
never at a launch by itself.

## Keyboard words in dictation

For names you type regularly, turn on **Settings › Privacy › Learn how I type**
and **Settings › Labs › Dictation › Keyboard words in dictation**. The Lab starts
off. It helps Apple's on-device speech recognizer, including when a remote
attempt falls back to Apple Speech. It leaves Parakeet, translation, live
previews, cleanup rules and the relay's [Work context](#work-context) alone.
For exact spelling or a phrase, use **Settings › Dictation › Vocabulary and cleanup › Custom vocabulary**.

ZvuKey gives the recognizer your vocabulary and corrections first. It fills
any remaining slots, up to 100 total, with single words the keyboard has
already learned. A word gets three credits when learned, then one per day
you use it and leave it in place through the next word. Credits halve
every 30 days. For ties, newer words come first. Among the first 1,000
candidates, names missing from the bundled typing dictionary take priority.
Active suggestion blocks, pending words, numbers, handles and stretched
spellings stay out. The recognizer decides whether a hint fits the audio.

The keyboard and app need shared settings. The keyboard also needs Full
Access, a normal text field and the same field at the start and end. ZvuKey
skips hints for Incognito, protected fields, recovered keyboard recordings
and a cold handoff to the app. Only the local recognizer gets the extra
words. Neither provider requests nor diagnostics receive the list.

Turning off the Lab clears the extra usage scores (up to 500 words per
learned list). The keyboard keeps its learned words. **Delete what ZvuKey
learned** in Privacy clears both. Turning off **Learn how I type** pauses
use and scoring.

## Astra dictation

Astra is the original remote route. A build with a configured relay also
offers **Settings › Labs › Dictation › Provider**. Open it to request the
[available providers](../relay/providers.md) from that relay. The list contains names,
opaque route IDs and a flag for prompt support. The private relay owns all
service URLs, credentials and models. The app has no provider key.

Choose a provider, then turn on **Remote dictation** (**Astra dictation**
on the original route). It starts off. Confirmation triggers a readiness
check with no audio. If the check fails, the switch stays off. Turn it
off to keep later dictations on the phone. Changing providers turns it off
and clears the other switches, recent diagnostics and handoff permission.
A warm keyboard session, shortcut or recording in progress cannot move
to a newly selected provider. ZvuKey never retries through another provider.
Earlier uploads cannot be recalled.

ZvuKey prefers the enabled provider for clips from 0.3 to 30 seconds in the app,
the keyboard, keyboard auto-start, warm sessions, Shortcuts and the Action
Button. ZvuKey keeps the local recognizer ready for fallback. The [route
icon](keyboard.md#where-dictation-ran) shows which engine supplied the words.
The phone sends mono 16 kHz PCM16 samples and the selected style.

- **Send after stop** is the default when remote dictation is enabled. The phone waits until
  you finish, then sends one recording to your relay.
- **Stream while speaking** has its own confirmation and audio-free relay check.
  It starts off, including on upgrade. It overlaps transfer to the relay with
  recording. A cloud with an up arrow appears when uploading starts. If you stop
  before any samples are available, ZvuKey uses the original whole recording path.
  With this switch alone the relay waits for Stop before calling the provider.
- **Transcribe during pauses** appears when streaming is on. It starts off and
  requires separate confirmation and a relay capability check. Turning off
  streaming or remote dictation clears it. A filled cloud with an up arrow means that
  phrases may go to the provider while you speak.

With phrase transcription on, the relay looks for sustained quiet after
speech. It sends up to two pieces to the provider during capture, one at a time.
On Stop it can send a final piece while the previous one is still running.
If only quiet remains it can return work already done. With no suitable
pause it sends one clip at Stop. Each piece has its own context, so a cut
can change punctuation or recognition. The relay joins the pieces in order
and returns one transcript. The final words may still take a few seconds.

Both streaming modes send the remaining samples, a final style byte and
a SHA-256 digest of the finished recording and style on Stop. The relay
requires a matching digest to release any result. Phrase mode also sends
the style at the start. Switching into or out of Verbatim during a phrase
stream uses the local engine for that recording.

If you cancel, lose permission or exceed the selected time limit, the relay
may have received audio. **In phrase mode the provider may also have received
it.** Cancelling discards the result but cannot recall those requests. The
relay accepts one recording at a time and six starts per minute. A timeout,
empty piece or relay error uses the complete local recording without a retry.

ZvuKey inserts one final transcript. On prompt-capable routes Plain asks for
punctuation and Verbatim asks for `[pause]` and `[laughs]`. Audio-only routes
use the provider’s own transcription defaults. Existing local correction, style and translation
steps still apply. The iPhone supplies [Live words](#live-words-dictation--microphone-ios-26)
where available. ZvuKey sends no typed words, local vocabulary or partial text.

Incognito, protected fields, missing Full Access and recovered recordings stay
local. The keyboard rechecks the visible field and access at stop and while
uploading. If iOS omits a field ID, ZvuKey requires one uninterrupted keyboard
appearance and stable input traits. If an ID arrives later, it binds to that
field. A different or lost ID ends eligibility for the recording.

During a warm upload the keyboard confirms the job after each batch of
samples is read. If confirmation stalls before the first request, ZvuKey waits for
a permitted stop to send one whole clip. If the upload already started, it
ends without retrying. Commands with no permission cannot authorize audio.

Opening ZvuKey from the keyboard requires a fresh one-use permit from a named
field in the App Group. A URL alone cannot grant it. This path waits for
Done in the foreground app or a stop from the original field. Only a
per-job digest is used to match the field on return.

### Work context

In **Settings › Labs › Dictation**, enable a provider that supports prompts,
then turn on **Work context**. Audio-only entries hide this switch. ZvuKey checks for a profile on your relay without sending
audio. The switch starts off and turning off remote dictation clears it. You can use
it independently of streaming and phrase transcription.

The relay gives the selected provider a short reference for your work, projects, fleet
names and vocabulary. It uses the same profile for every piece of one
dictation. The aim is to resolve names that sound alike while preserving
ordinary speech. A question stays a question. The model can still make
mistakes. Update the profile on the server when projects change.

On eligible keyboards a Send key, search field or social keyboard can
suggest a message, search or post. ZvuKey uses a general profile elsewhere.
It never looks up the host app or sends the contents of the field. Typing
context, local corrections and the glossary on your phone stay local.

Work context extends the audio limit to 60 seconds. Tap Stop before the
recorder times out. An automatic cutoff cannot stand in for a confirmed
stop. Every opted-in model call includes the profile, which the proxy or
provider may retain. In phrase mode this can happen while you speak.
Disabling Work context during a recording discards the remote result but
cannot recall audio or hints already sent. The next recording uses the
usual 30-second limit.

### Diagnostics

With remote dictation on, look directly below its switch in Labs. The
latest eligible attempt shows the provider, the outcome and how long
you waited after Stop, including local processing. **On-device** means
the iPhone supplied the words. **No transcript** means the attempt
finished without usable text. A private recording adds no entry, so
the last eligible attempt can be older than the last tap.

- **Can't reach the relay** — check Tailscale and connectivity.
- **Access denied** — check the phone allowlist and login on the relay.
- **Relay busy** — let the previous recording finish and try again.
- **The provider changed** (HTTP 409) — open **Provider**, choose the
  current entry and confirm remote dictation again. ZvuKey won't redirect
  your audio automatically.
- **Over the recording limit** — shorten the recording or check whether
  your provider supports [Work context](#work-context) for longer clips.

**Settings › Labs › Dictation diagnostics** (**Astra diagnostics** on the
original route) shows the provider and has an audio-free **Check relay**
button. This verifies phone access and the enabled upload protocol. It
doesn't run the speech model. The latest 20 eligible attempts stay in the
App Group until replaced, cleared on the phone or remote dictation is turned off.
Each records the build, how capture started, whether iOS supplied a field ID,
requested and actual upload modes, outcome, HTTP status, clip length, time
from stop to engine decision and time to final text. A fresh random number
links the phone and relay events for a single attempt.

When Work context is on, **Check relay** also checks the profile. After
a remote result, **Work context used** confirms the relay included its
profile. **Work context unavailable** means you still got a remote
transcript, but the relay could not confirm a profile. The phone stores
only that outcome. Neither the profile nor the field category appears in
the reports.

In **Phrase mode**, the breakdown shows the number of provider calls, how many
started before Stop and how many milliseconds of model work overlapped
the upload. Zero early calls means no qualifying pause reached the relay
in time. **Total after stop** includes the remaining wait and local processing.
The phone displays the relay's counts locally without sending them back.

ZvuKey sends one best-effort metadata report to the private relay separately
from audio. A report failure has no effect on dictation. No report contains
audio, text, field identifiers, device or app names, URLs or error messages.
Disabled, private, revoked and cancelled jobs produce no phone report. The
relay can still record timing for requests it already received. Its journal
retention is independent of the phone. Typing logs are unnecessary.

### Private build configuration

Follow the [relay setup and verification guide](../relay/README.md) to run your own server.

The relay processes samples in memory. A proxy may save recordings or transcripts
in logs and temporary files, including error messages that quote input. Proxy
retention varies by installation. Deleting the iPhone capture does not remove
server copies. The personal setup uses a phone allowlist and explicitly accepts
proxy logging. To require local-only speech, leave the Lab off.

Provide the ignored
`ios/HEXShared/JexDictationRelay.plist` to XcodeGen. Its only entry is a string
`Endpoint` containing the relay's HTTPS tailnet URL ending in `/v1/dictate`. Both
the app and extension need this resource. It contains no key or other credentials.
Omit it to hide the Lab and disable the entire path. Run `AstraProviderTests`, `AstraDictationTests`,
`AstraRoutingTests`, `AstraStreamTests` and `DictationStateMachineTests`
with synthetic audio. The standalone Mac smoke test in `ios/scripts` is separate
from the app and uses synthesized speech only.

## Warm session (`Off`, `5m`, `15m`, `1h`)

Picking a duration on **Keep
mic warm** starts an `AVAudioEngine` input session immediately so
subsequent taps on **Dictate** record directly inside the keyboard with zero
app switches; picking `Off` or tapping the header timer ends it. Unless
chosen, it is `Off` where the keyboard dictates by
itself (`KeyboardSelfDictation`: iOS 26, and the keyboard hasn't opened ZvuKey
for a dictation in the last 7 days, for any reason: the keyboard records its
own (memory, a missing speech model) and ZvuKey records
every keyboard launch, since TestFlight build 129 showed keyboards that opened
ZvuKey for reasons they left no record of; a dictation the keyboard finishes by
itself clears it), and `15m` elsewhere; worked out on each read, never
stored. The row is always visible in Settings › Dictation › Microphone. Once on iOS 26, a stored `15m` (which tapping the old
default to warm the mic also stored) was taken for not chosen where the
keyboard dictates by itself. A Dictate that opens ZvuKey there brings the `15m`
default back from that launch, so it warms as before 129.

An explicitly saved non-Off duration also warms when ZvuKey opens or returns to the
foreground, once the model is ready and microphone access is already allowed.
It never asks for permission automatically. An accepted in-app recording (at least
0.30 s) carries over into that warm window; starting, cancelling or discarding a
short cold recording does not. Turn off suppresses automatic warming until the
next background-to-foreground visit; expiry and errors do not. The Warm ZvuKey
Keyboard Shortcut warms once without changing an Off preference.

Choosing **Off** while ZvuKey waits for permission or starts warming
the microphone cancels that request. A late reply cannot turn it back
on. The app waits for a pending release before the next start, including
after interruptions. On iOS 27 the app can wait for the system without
blocking the main thread. The iOS 18 and 26 paths keep the synchronous
system call. See [ADR 0008](../../docs/adr/0008-serialize-app-audio-session-transitions.md).

## Styles (`TranscriptFormatter`, run by `DictationPipeline` wherever ZvuKey dictates: the app, the keyboard's warm session and cold start, the Action Button, Control Center and in-keyboard dictation)

`Polished` (full
sentences: fillers trimmed, each sentence capitalized, "I" too, and ended,
in Chinese and Japanese with "。"), `Casual` (texting: sentences may start
lowercase, though never an acronym or a word with inner capitals; "i" for
"I"; no comma after an opening "yeah" or "ok"; no final full stop on a
message of one line and up to three sentences), `Notes` (spoken `"bullet"`
/ `"new line"` markers, else several sentences become a bulleted list and
"Shopping list: eggs, milk and bread" bullets its items; no opening "so",
"yeah" or "and then", no final full stops), and `Verbatim` (as the speech
model wrote it), with cursor-aware insertion spacing and repeating
backspace. On an already punctuated sentence ("Sounds good, see you at
5.") Polished and Verbatim read the same; they differ on fillers, missing
capitals or endings, and with Clean up what I say on.

## Lowercase (Settings › Dictation › Style and formatting › Lowercase)

Off by default. After the
style and custom vocabulary's spellings, everything is lowercased, custom
vocabulary included, as desktop's Lowercase step (`str::to_lowercase` on the
final text) does, on every path (`DictationLowercaseSettings`, App Group key
`settings.dictationLowercase`). Off doesn't add capitals back: Casual still starts
sentences lowercase and writes "i", so while Casual is the style the row says "Casual starts
sentences lowercase anyway. Pick Polished for capitals." (TestFlight build 149 read the
switch as broken; the style can change from the dictation key's style menu without a visit to
Settings).

## French spacing (every style but Verbatim)

Dictation in French, or translated
into it, gets the spaces French puts around punctuation, last in the pipeline
(`FrenchSpacing`): a narrow no-break space (U+202F) before `? ! ;` and a no-break
space (U+00A0) before `:` and inside `« »`; Canadian French none before `? ! ;`
(OQLF), Swiss French narrow ones inside `« »` too. Whatever was there becomes
exactly that one space, and only a mark that ends a word is spaced, so 10:30, URLs,
addresses, emoticons (":)", ";-)"), code in backticks and a mark at a line's start
stay as they are. Apple Speech writes a plain space before "?" in fr-FR and fr-CH and
none in fr-CA's `DictationTranscriber` (macOS 27.2.1, `say` voices), and every
style but Verbatim took the space out ("ça va?"). Apple's French keyboards type
no space before a mark (iOS 27.2 simulator, black box), so the full keyboard
doesn't either.

## Format lists (Settings › Dictation › Style and formatting › Format lists)

On by default
(`DictationListSettings`, App Group key `settings.dictationFormatLists`), in
English and Spanish, every style but Verbatim (`SpokenLists`, inside the
style after its fillers, so each style ends the lines its own way). "first …
second …" ("1st … 2nd …", "primero … segundo …", "en primer lugar …"),
"number one … number two …" (also "step", "item", "point", "número", "paso")
and "one, … two, …" become `1. …` lines; "bullet", "bullet point", "next
item", "dash" ("viñeta", "guion") said twice or more become `- …` lines; "new
line" and "new paragraph" ("nueva línea", "nuevo párrafo", "salto de línea")
break lines. Text before the list gets its own line (with a colon unless it
ends a sentence), and what follows the last item's sentence its own line.
Guards keep prose: markers count up from one, at least two non-empty items,
each marker at a clause start (the start, after a mark or line break, or
after "and"/"then"/"y"/"luego" that are), a bare number needs its comma, and
words like "the first time", "second guess", "a new line of", "bullet
points" stay as said. `TranscriptCleanupTests` holds the list cases and
62 prose sentences that must not change.

## Spoken punctuation (Settings › Dictation › Style and formatting › Spoken punctuation)

On by
default (`DictationPunctuationSettings`, App Group key
`settings.dictationSpokenPunctuation`), in English, Spanish, French, German,
Italian and Portuguese, every style but Verbatim (`SpokenPunctuation`, inside
the style after Format lists, so "dash … dash …" stays a list). Punctuation
said by name becomes the mark: "comma", "period"/"full stop", "question
mark", "exclamation point", "colon", "semicolon", "ellipsis", "dash",
"hyphen", "apostrophe", "hashtag", "dollar sign", "open quote … close
quote" (or "quote … end quote"/"unquote"), "open paren … close paren" and
"smiley" (":-)"), and each language's own words ("coma", "punto", "signo de
interrogación", "abrir comillas", "punto y aparte"; "virgule", "point
d'interrogation", "ouvrez les guillemets"; "Komma", "Fragezeichen",
"Anführungszeichen unten … oben", "Klammer auf … zu"; "virgola", "punto
interrogativo", "apri virgolette"; "vírgula", "ponto final", "abre aspas").
Quotes are “ ” (« » in French, „ “ in German), French spacing follows
(`FrenchSpacing`), and a word after "." "?" "!" gets a capital. Black box
(macOS 27.2.1, `say` voices): `DictationTranscriber` already writes every
mark, so its text has no names left; `SpeechTranscriber` writes "comma",
"question mark" and some French, German and Italian names, leaving the
rest as words, often between commas; Parakeet writes every name as words
("noon, comma, see you soon, period", "tonight question mark?"). A mark the
model already put beside a name is replaced, never doubled. Guards keep
prose: never after an article, possessive, preposition or a word that
makes the name a noun ("a period of time", "the comma is", "Oxford comma",
"trial period", "ein wichtiger Punkt"), before one that continues it
("question mark tattoo", "colon cancer", "punto de vista"), in a compound
("comma-separated"), or between numbers ("two comma five"); the names that
are everyday nouns ("period", "point"/"Punkt"/"punto"/"ponto", "question
mark", "dash", "smiley") also need the line's end, a mark after them or a
clause start after them; a colon needs words after it; a closing quote or
bracket closes only an open one. `TranscriptCleanupTests` holds the
models' transcripts and 141 prose sentences (84 English) that must not
change. Polished no longer ends a line that ends in "," or ";" ("Hi
Sarah," before a line break) with a period, and keeps the space before an
emoticon (":-)").

## Spoken "@" (English, every style but Verbatim)

"at the rate" (India's
name for @) and "at sign" become "@", and an address said around it joins
up: "John at the rate Gmail dot com" becomes "john@gmail.com", "dot" turning
into "." only inside the address (`SpokenCleanupRules.spokenSymbols`, run by
`DictationPipeline.run` with Clean up what I say on or off, in the app
and in-keyboard dictation). "at the rate" needs a domain after it, so "at the
rate of 5%" and "at the rate we planned" stay; "at" alone is never touched.
Apple's `SpeechTranscriber` glues the domain to the word before ("at the
rategmail.com"), which is split again; `DictationTranscriber` already writes
"@" for "at sign" and for "john at gmail dot com". Polished leaves an address's
case alone, starts no sentence at a full stop inside a word ("gmail.com"),
and ends no lone address with a full stop.

## Spoken counts (English, every style but Verbatim)

A count of three
numbers or more from one, in words or digits with only commas or spaces
between them, is written in digits: Apple's `SpeechTranscriber` writes
"Test one, 2, 3." where Parakeet writes "Test 1, 2, 3", and both become "Test
1, 2, 3." "123" right after "test" or "testing" and ending its clause, which
Parakeet and `DictationTranscriber` write for a quick "testing one two
three", becomes "1, 2, 3" too (`SpokenCleanupRules.spokenCounts`, run by
`DictationPipeline.run` before cleanup tagging, with Clean up what I say on
or off). Other numbers stay ("Chapter one, two and three", "room 123", "test
123 passed").

## Numbers as digits (Dictation → Style and formatting)

Numbers said in words are written in digits, as Apple's
`SpeechTranscriber` writes them, so every engine reads the same
(`SpokenNumbers`, run by `DictationPipeline.run` after Spoken counts and before
cleanup tagging, so the tagger never removes a number in digits outside a paired self-correction).
Parakeet V2 now and then writes a whole sentence in words ("The ratio is five point
five.", "november twenty second"), mostly in a real voice: 53 of 80 test sentences in
Ryan's cloned voice against 11 of 80 in macOS voices (macOS 27.2.1). It writes decimals ("5.5", "3.1.4", "1.2
million"), percentages ("20%"), numbers from ten up and compounds ("25", "312",
"15,000"; commas from 10,000, as Apple writes "8000"), years ("1999", "2026"), money
with "dollars" ("$5", "$15.40"), two to nine before a plural noun or unit ("2 dogs", "6
foot"), ranges ending in one ("5 to 10 minutes"), times with am, pm or o'clock ("6 am",
"7:15 pm"), ordinals in dates ("November 22nd", "the 4th of July"; "May" and "March"
only with a capital), three or more spoken digits ("4729", "555-123-4567"), and minus or
negative before a number ("-5", "-$40"). Text already in digits keeps its form ("2,400",
"$4.99"). All of a number converts or none of it ("a hundred and fifty" 150, "one point
twenty one" 1.21, "one in ten people" 1 in 10, "five to ten percent" 5 to 10%, "five foot
six" 5 foot 6, "oh four seven two" 0472 mid-sentence); arithmetic stays as said ("ten
minus five is five"), as do "two to three hundred" and "one or two hundred". A number the
engine capitalised as a name stays: mid-sentence or with a capital inside, before another
capitalised word ("I love Twenty One Pilots", "Ten Thousand Villages", "Fifty Shades"), but
"Area fifty one", "Forever Twenty One" and "Twenty people came" convert. Custom vocabulary
and learned words are never converted (`protectedTerms`, matched word by word without
case): adding "Five Guys" or "Twenty One Pilots" keeps them, the fix for brands the engine
writes in lower case, which no rule can tell from a count. Not yet: "one" alone ("one of them", "no one", "one more"), times and prices
without a marker ("three thirty", "four ninety nine", "twelve fifty"), ranges and scores
without a unit ("eight to twelve", "three to one"), fractions, ordinals outside dates
("finished first", "twenty first floor", "a second"), small numbers before anything else
("at eight", "GPT five"), and any run of number words that reads two ways ("one thirty").
Other languages keep their words: each needs its own number words, compounds (German
"fünfundzwanzig", French "quatre-vingt-dix") and separators ("5,5" and "15.000" in
German, French, Spanish, Italian and Dutch). `SpokenCleanupRulesTests` holds the 80
sentences as both engines wrote them in both voices.

## Mid-sentence dictation

When the text before the cursor doesn't end a
sentence (`.` `!` `?` `…` or a line break), the keyboard lowercases the
dictation's first word, except "I" and its contractions, acronyms, words
with inner capitals, and words the dictation language's `UITextChecker`
dictionary doesn't know in lowercase (likely names). German keeps the case,
since its dictionary takes nouns in lowercase; so does a language with no
dictionary on the iPhone (`TranscriptFormatter.insertionText`).

## Live words (Dictation → Microphone, iOS 26+)

While the keyboard records by itself (in-keyboard dictation),
the capture's chunks also go to Apple's `SpeechAnalyzer` as they arrive
(`AppleLiveTranscriber`: `SpeechTranscriber` with volatile and fast results, or
`DictationTranscriber`'s progressive long dictation for its languages), only when the
language's model is already on the iPhone: it never downloads one. **Live words** is
one choice of three, kept in two App Group keys (`LiveDictationSettings`: Show what I say's
and Type as I speak's, the two switches it replaced): **Off**, **In bar** (the default)
or **Into field**. **In bar**: the full keyboard's keys go and the words so far take their place
under the recording bar (`LiveDictationPreviewView`), the settled words in the keys'
ink and the tail the recogniser may still change muted, the newest line in view with
whole lines above it. The unfolded Duo keeps the bar and words in a centred column
no wider than 600 pt, with ✕ and ✓ at its end. On a phone with
[Split in landscape](keyboard.md#split-in-landscape), the controls sit at opposite ends
of the [recording meter](keyboard.md#recording-meter). The preview takes every touch
where the keys were, so nothing types while
it shows, and a tap on the words finishes the dictation as ✓ does (✕ is still the only
way to throw one away). Only a tap, by the keys' own measures: a touch that moves more
than a key's slop (`FullKeyboardEngine.accentSlop`, 10 pt) or is held as long as a key
takes to open its accents (`accentHoldDelay`, 0.36 s) does nothing, and so does one
landing within 0.4 s of the words appearing (their 0.3 s fade in and 0.1 s more: the end
of the tap that started the dictation, or a thumb settling); it finishes once. The
recording bar's ✕ and ✓ work as before, and an iPhone with a Home button keeps its globe
key where it was. VoiceOver reads it as one element, never announced as words change;
activating it, or its Finish dictation action, finishes the dictation. Its motion is one family, a spring with no bounce by its duration
(`LiveWordsMotion`, `LiveDictationPreviewHost.Motion`, and the recording bar's morph and
fades), and Core Animation runs every frame of it, so it keeps the display's pace however
busy the main thread is with the capture, the recogniser and the Dot Scope (a display link
drawing the words got a quarter of its frames on time on an iPhone 17 Pro): the keys fade
(0.2 s) as the words fade in rising 6 pt (0.3 s); whatever changes in the words (new words,
a settled tail turning to ink, a word the recogniser changed) cross-fades in place (0.3 s,
the cubic closest to the spring) while what didn't change stays exactly as it is; a new line
moves the block up (0.3 s) and the line leaving the top fades through a 14 pt band, then out
of it once the words are at rest. With Reduce Motion, the cross-fade only (0.2 s) and lines
jump. `LiveWordsView` draws the words once per update into one layer (TextKit 1) and drops
the lines above the box, whole, at rest. When the dictation goes in, the preview's words
fade drifting 6 pt up (0.15 s) as the keys come back (0.3 s), and they stop taking touches
at once; the field gets the dictation's own text, with its style, clean-up,
punctuation, held results and Undo dictation as before, so it can differ from the
preview: with the speech model in keyboard (Parakeet, English's default) the preview's
words are Apple's and the text Parakeet's ("10" can go in as "ten"). The words on screen
are never what goes in: ✓ (or a tap on the words) while some are still muted throws none
of what was said away, since the recogniser is stopped and the whole recording is read
again for the text. **Into field**:
the words are typed into the field as they come
(`LiveFieldTyping`), only the changed tail retyped. It keeps exactly what it typed and
edits only while the text before the cursor still ends with it; when the dictation's
text goes in, its words come out first, so the text goes in where and as it would without
them, in one step. ✕, a failure or nothing heard take them out. The keyboard hiding
mid-dictation takes them out where the app still takes edits; one gone to the background
doesn't, so they are noted (`LiveDictationSettings.leftover`) and the held text, inserted by
itself or with Paste dictation, replaces them where the field still ends with them.
Once the field changes under it (a key, a cursor move, a selection, or an app that
reports no text), it stops and leaves its words, and the text goes in at the cursor as
without it. One change is a send instead: the app emptying the field while it ends with
the words (a chat's Send, or select all and delete; `LiveFieldTyping.wasSent`) and still
empty 0.3 s later. Those words went out as typed: they count as a kept dictation for
`DictationEditTracker` (as a host clearing the field always has), Undo forgets them, and
the dictation so far ends there, its audio deleted. The microphone stays on: the audio from
the moment the field first read empty (held meanwhile, every chunk in exactly one
dictation) starts a new dictation with its own file, live words from the first, final text
at ✓, length and memory checks, so talk, Send, talk, Send works hands-free. An app that
changes the words without emptying the field (an edit, a mention) still stops the typing. Never in secure, password, one-time code or card number fields, over a
selection or a two-thumb Dictate's range, in an app that reports no text, or with Translate
what I say on; where it can't type a dictation for one of these, the words show over the keys
instead, as In bar does, so Into field never shows nothing (`LiveDictationSettings.liveWords`;
what is stored doesn't change). Both keys on (1.0.4's two switches together, until another
choice is picked) types into the field and shows the words over the keys. Neither runs
before iOS 26, for dictations recorded through ZvuKey (Keep mic warm), when less than 32 MB
is left once the capture runs (`KeyboardLiveDictation`: the recogniser's share in the
keyboard with margin, and the speech model's transcription after it), on an error, or
when the recogniser isn't running 4–6 s into the audio; under 24 MB, or on a memory warning, the recogniser goes
and the dictation goes on. The dictation bar shows no preview (Into field works
there, unverified on an iPhone). On an iPhone 17 Pro (iOS 27.2, keyboard limit 177 MB,
Parakeet loaded, a clip played from a Mac's speaker): the first words show about 1.2–1.3 s
after speech starts (2 s after the capture's first audio; 2.1 s and 3 s on the first
dictation after the keyboard starts), then about a second behind; over a 60 s dictation
the keyboard ended at 60.1 MB with the preview against 58.1 MB without (peak while
recording 66.5 against 60.1, at Parakeet's transcription 78.7 against 76.6), and two-sentence
dictations 0.4–0.8 MB higher. A scrolling text view holding the whole text had peaked
27 MB higher there, so the preview draws only about its box's worth. Measured on the Mac
Studio (macOS 27.2.1) with the keyboard's own code fed a clip in the page's
4,096-sample chunks in real time: first words 0.5–1.0 s after the first word ends, then
0.6–0.8 s behind (90% within 1.2 s), in bursts about once a second; 2% of words shown
were rewritten (7 of 336, "730." to "7.30."); words settle only at a pause. Without fast
results words came 2.7–3.5 s late, and `DictationTranscriber` rewrote 15% of them. The simulator has no speech models: in
simulator builds only, `LiveTranscriptReplay` plays a recorded run (`live-replay.json` in
the App Group, or the keyboard's own Library for an unsigned build) from the first audio.

## Apple Intelligence cleanup (Settings › Labs › Clean up with Apple Intelligence, iOS 26+)

Off by default. For every style but `Verbatim`,
one on-device FoundationModels pass before formatting fixes clearly
misheard words and spoken self-corrections, within a 2 s budget. A
timeout, error, empty or implausible output keeps the raw transcript, and
the toggle is disabled with a reason when Apple Intelligence is unusable.

## Parakeet V2 and Parakeet Ultra

On eligible iPhones with 6 GB or more, open **Dictation → Models and downloads →
Standard speech models**. The picker offers
**Parakeet V2** for English and **Parakeet Ultra** for 25 European languages.
These are the existing English and Multilingual choices. The saved values
and files stay compatible. V2 is the default. The picker shows each
download size before you choose. Other languages use Apple Speech.
Turn off **English only** to change the saved model. If GigaAM is saved
for Russian and English, a different dictation language such as French
can still use the standard models. You can manage Parakeet for that
language without removing your saved GigaAM choice.

ZvuKey removes the previous model only after the chosen one has downloaded and loaded
once, in ZvuKey or the keyboard (`SpeechModelChoice.unpicked`, checked whenever ZvuKey comes to the
front and when ZvuKey has loaded the multilingual model; `KeyboardParakeetSettings.hasLoadedOnce`),
and never while ZvuKey dictates with it; until then it stays and keeps dictating English
(`KeyboardParakeetPlan`: `readyV2` while the multilingual model downloads,
`awaitingV2DownloadUsingUltra` while English's does), so a download that fails or stops leaves
the old one in use. Removing a model clears its "loaded once", its compile record and the
keyboard's state about it, and asks the keyboard to clear its compiled copies
(`KeyboardParakeetSettings.purgesCompiled`): before its next load it removes
`Library/Caches/<bundle>/com.apple.e5rt.e5bundlecache` (234 MB for English's model on an
iPhone 17 Pro; the picked model then compiles again, 12 to 17 s). The Neural Engine's own
cache (`/var/mobile/Library/Caches/com.apple.aned`) and ZvuKey's own compiled copy are iOS's to
purge. Picking English stops a multilingual download and deletes it if it isn't complete. On
the iPhone, English takes about 700 MB (464 MB and the keyboard's 234 MB compiled copy) and
Multilingual about 0.9 to 1.2 GB (632 MB and compiled copies not yet measured), both for a
while during a switch. Multilingual is
`MultilingualParakeetSettings` (App Group `experiments.multilingualParakeet`, the key
Experiments used). While Multilingual is picked, ZvuKey dictates
Parakeet Ultra's 25 languages (Moondream's post-training of NVIDIA Parakeet TDT
0.6B v3) with it, which hears them mixed within a sentence (Dutch with English
words, a TestFlight request); any other dictation language keeps the engine ZvuKey
picks without it. The language Ultra takes is the one set, else the one Automatic
follows on the keyboard, else the iPhone's first. Picking it never takes
dictation away: until Ultra is ready, ZvuKey and the keyboard dictate as they would
with it off, and ZvuKey switches to Ultra once it has loaded (a dictation in flight
isn't interrupted). Picking it downloads
FluidInference's Core ML build (`Repo.parakeetUltra`, 632 MB, each file streamed into
`.partial` and resumed by byte range through FluidAudio `0.18.5`'s `ModelHub`) into the
shared App Group (`SpeechModelStore.parakeetUltra`, `parakeet-ultra`), out of backups,
beside that engine (`ParakeetUltraDownload`): home and the switch say "Downloading the
multilingual model: 123.4 MB of 632.2 MB" with a bar. A
dropped connection, or bytes that stop for 20 s, tries again by itself after 2, 4, 8,
16, then 30 s, starting over whenever it got further; in the background it waits for
ZvuKey to come back to the front, which picks it up at once (and starts a fresh
connection after 25 s away). After six tries in a row that got nothing further, or a
refused request or a full iPhone, it says what happened in plain words with Try again
and Turn off. Once downloaded, Ultra's first load (Core ML's compile, a minute or
more) runs beside the usual engine too, except where Parakeet V2 dictates and leaves
no room for it (English before iOS 26), where Ultra takes V2's place for that load;
later launches load it directly when Core ML has compiled it for this iOS. Picking English stops the download, then deletes it
unless it is complete; a launch deletes a part-way leftover only when English reads as
stored, never when the App Group can't be read (a launch before the first unlock). Both
the host app (`AsrModels.load(version: .ultra)`) and the keyboard (`AsrModelVersion.ultra`
with per-bundle cancellation checks) load it natively as `.ultra`. It is chosen only with 1.5 GB left to load it
(`os_proc_available_memory`), and never again after a load that ended ZvuKey
(`ParakeetLoadGuard`, its own keys) until Try again beside the status, or English
picked and Multilingual again. The keyboard dictates its languages itself, as it does English: with
it once Settings › Dictation › Models and downloads › Standard speech models › Speech model in keyboard has it loaded there (below), and
with Apple's speech recognition until then or wherever it can't load. Which model is picked
never opens ZvuKey (until 2026-11-24, once ZvuKey had it ready, Dictate and the dictation key opened
ZvuKey for its languages unless the keyboard had it loaded too). Measured on macOS:
mixed Dutch-English test sentences 7.5% WER against Apple Speech nl-NL's 26.9%,
pure Dutch 0.9% (0.4%), pure English 0% (0%). Load memory, compile time and speed
on an iPhone are unmeasured.

## Using mobile data

### GigaAM, TinyASR Lite, Rumble 2 Flash and Compact Ultra

Open **Dictation → Models and downloads**. Set **Allow cellular downloads**
under **Downloads**. Each speech pack offers a one-time override.
Check the displayed size before starting. Data charges may apply.

| Switch | Main button | Other choice |
| --- | --- | --- |
| Off (default) | **Download on Wi-Fi** keeps this transfer on Wi-Fi. | **Use mobile data once** allows cellular data for this transfer only. |
| On | **Download** allows Wi-Fi or cellular data. | **Wi-Fi only** restricts this transfer and leaves the switch on. |

The switch is shared across these packs and survives relaunch. Changing
it does not start a transfer or change one already running. To change
networks during a download, cancel and choose again. After a cancellation
or failure, retries use the current switch and offer both choices again.
One choice covers all files in the same pack.

`SpeechPackNetwork` owns the app-only Boolean
`settings.optionalSpeechPacks.allowCellular` in standard user defaults.
It defaults to off. The installer passes the chosen value to each request
in `ModelDownload.fetch`. Russian grammar and punctuation packs retain
their own **Wi-Fi only** and **Allow mobile data** confirmation.

### Automatic Parakeet downloads

ZvuKey waits for Wi-Fi before automatically downloading Parakeet V2
(about 464 MB) or Ultra (about 632 MB) for the keyboard. On Home or in **Models and downloads
→ Standard speech models**, tap **Use mobile data** beside the waiting model. The button
shows the full download size. Leave it alone to wait for Wi-Fi.

The choice covers one model download, including retries and reopening
ZvuKey. Installing the model, turning off its download or choosing the
other model clears the choice. Switching models asks again. Turning on
**Speech model in keyboard** alone does not grant permission.

If the phone blocks mobile data, check ZvuKey's cellular access in iPhone
Settings or use Wi-Fi. Apple Speech language files are managed by iOS.

See the [network checks](build-and-test.md#check-mobile-data-for-model-downloads).

## Speech model in keyboard (Settings › Dictation › Models and downloads › Standard speech models › Speech model in keyboard, iOS 26+)

**Build 12 experiment.** [Compact Ultra](compact-ultra.md) is a separate,
optional download for a smaller keyboard memory budget. It still requires
regular Ultra, iOS 26 or later and at least 6 GB of device RAM. It waits
until you stop recording and uses overlapping five-second windows. Check
the recognizer above the keys after each turn. The ordinary rules below
apply when the experiment is off.

On unless the person turns it off, and disabled (shown off) on iPhones under
6 GB (`KeyboardParakeetSettings`, in the App Group; a value stored by hand wins, so a
switch turned off stays off). Off, nothing of it loads and the keyboard dictates exactly
as before. On, ZvuKey downloads Parakeet V2 (464 MB, about 700 MB with the keyboard's
compiled copy) into the App Group (`KeyboardParakeetDownload`; turning it off stops and
deletes it unless ZvuKey itself dictates with V2). By itself it downloads only where the
keyboard would use it (`KeyboardParakeetDownload.hold`): English dictation without
Two-language dictation or the Multilingual model, the keyboard's own memory limit
measured on this iPhone (the keyboard writes footprint plus `os_proc_available_memory`
to the App Group at each launch and tells ZvuKey with a Darwin notification) and at least
`KeyboardParakeetBudget.requiredLimit`, a connection that isn't expensive, constrained or
cellular (`NWPathMonitor`, `KeyboardParakeetDownload.isUnmetered`: not cellular, even 5G that
iOS calls not expensive under "Allow More Data on 5G", a personal hotspot or Low Data Mode),
and 2 GB free.
ZvuKey checks at launch, on returning to the foreground, when the network
changes and when the keyboard reports its limit. The row says whether
ZvuKey is waiting for first use, Wi-Fi or space on the phone.

`SpeechModelDownloadNetwork` keeps the selected model's name in the App Group
under `settings.speechModel.mobileData`. A missing value means no mobile-data
permission. If Wi-Fi drops without permission, the download pauses. Ultra
checks the current network and permission again after the previous transfer
has stopped writing. Its next request can resume from the partial file.
Home shows the same status under **Parakeet V2** wherever the
keyboard would use it (`SpeechModelHomeCard`: the switch on, an iPhone that fits, English
and no other engine); once it's ready in the keyboard the card can be dismissed, for good. The keyboard's own dictation transcribes with Parakeet in
the keyboard's process (`HEXKeyboard/KeyboardParakeet.swift`), with the app closed:
V2 for English, and Parakeet Ultra for a language **Standard speech models → Parakeet Ultra**
dictates once its files are there. Parakeet's files are in the App Group
(`SpeechModelStore`); each folder is marked complete (`.hex-complete`) once every file
is there, and the keyboard loads only a marked one. The keyboard loads it after its
first frame and launch work, off the main thread (the preprocessor on the CPU, the rest
on the CPU and Neural Engine, one chunk at a time, never the GPU, which iOS gives a
keyboard only in the background role), and keeps it while its process lives, until a
memory warning. Its first load compiles it for the Neural Engine in the keyboard's own
Caches (17 s for V2, 12 s for Ultra on an iPhone 17 Pro on FluidAudio 0.15.5; re-measure on 0.18.5); a dictation never waits for
that, and uses Apple's speech recognition exactly as with the switch off whenever
the model isn't loaded, isn't on the Neural Engine (the keyboard's Neural Engine memory,
else Core ML's compute plan before iOS 27), another transcription runs, the keyboard's
memory limit (footprint plus `os_proc_available_memory`) is under 131 MB (V2 and Ultra
alike: with the model loaded the keyboard records at up to 91 MB, and Ultra's
transcription rose 9 MB in ZvuKey's keyboard, V2's 16 MB), too little is
left, the recording is longer than 90 s or there isn't room for it (`KeyboardPCMFile`
downsamples capture chunks incrementally to a 16 kHz mono PCM16 WAV so transcription avoids
48 kHz resample spikes and maps clips over 15 s in place, counted at 0.125 MB a second on
top of the 24 MB transcription headroom; Apple's speech recognition streams longer files),
it hears nothing, or it fails
(`KeyboardParakeetBudget` has the measured numbers). Core ML keys what it compiled to the files themselves: a model downloaded
again, or moved, compiles again, so the log calls a load "cold" by its time (5 s or
more), and moving a legacy folder forgets the app's compile record for it
(`ParakeetCompileRecord.forget`), so V2 says it's optimizing for this iPhone and Ultra
gets ready beside the engine that dictates. The Settings › Dictation row says what it's doing: downloading,
downloaded, getting ready in the keyboard, ready, or why the keyboard couldn't use it
(`KeyboardParakeetSettings.keyboardState` and `unavailableReason`, written by the keyboard):
too little memory left when it last opened ("It tries again the next time it opens"), no
Neural Engine, or a load that failed or didn't land on the Neural Engine (with **Try again**,
which has the keyboard drop its compiled copies and load it again at its next open, even in
the process that set it aside, via `purgesCompiled`). A load or transcription iOS ended the
keyboard during (past its memory limit, so the system keyboard showed) is noted in the App
Group (`KeyboardParakeetKillGuard`, a `ParakeetLoadGuard` per model): after two in a row the
keyboard keeps that model out for a day on this build and says the load failed, so the next
keyboard doesn't load it again and end the same way each time it opens; Try again forgets
them. A keyboard limit under 131 MB says this
iPhone's keyboard doesn't have the memory for it. Until 2026-11-25 all of these read "The
keyboard can't use it right now", which stayed up after the cause had passed: only the
keyboard's next load, the switch or removing the model clears what it said, and unlike
"Getting ready" (3 minutes) it never expires, so each line now says what happens next
rather than that it's so now. A load still going after `loadPatience` (180 s) is only logged;
it used to say the keyboard couldn't use it. Every keyboard open that decides not to load
says why: after a memory warning (in that view controller, or within `reloadAfterWarning`)
it writes `shortOfMemory` rather than nothing, and a model still loaded says ready again if
ZvuKey cleared it. Where the plan picks no model (a limit under 131 MB, another language, nothing
downloaded) the keyboard writes nothing and ZvuKey says why from the same plan: a limit under
131 MB says so even when an earlier installation left the model on disk. The keyboard writes a reason with every `.unavailable`, before the state, so no
reason means the keyboard hasn't said anything since: "Downloaded. The keyboard gets it
ready the next time it opens." The two memory causes carry their numbers where the keyboard
measured them, whole megabytes rounded down, and stay on the iPhone: "This iPhone's keyboard
has 118 MB; the model needs 131 MB, …" (the limit it records at each open) and "The keyboard
had 41 MB free when it last opened; loading the model needs 58 MB, …" (`keyboardStateFree`,
written with `shortOfMemory` by the budget check, not after a memory warning); without them
the same words without numbers. Manually enabling the model can skip the
initial keyboard measurement and automatic storage checks. The network rule
and a measured keyboard limit below 131 MB still apply.
Where English's model is on the iPhone and the keyboard is too small for
it, the line offers **Remove (464 MB)** (the folder's size on disk), which deletes it as
turning the switch off does, with the switch left on; never by itself, not while ZvuKey
dictates with that model, and not for Multilingual, which ZvuKey dictates with too. Dictating in another
language than English, Hinglish included, it says "Only for English dictation." even once
downloaded: Apple's speech recognition takes that dictation whatever the keyboard last wrote
(build 147 said "Ready in the keyboard", which reads as Parakeet taking Hinglish).

In Debug builds, `keyboard-capture-probe.log` includes the engine and timing.
Memory samples at startup, first audio and stop include the footprint, peak,
headroom, internal memory and compressed memory. A value of −1 means the
process counters were unavailable. Compare successive runs on the same
iPhone with the same model. These debug samples stay out of TestFlight
builds and the optional report.

Measured in ZvuKey's keyboard on an iPhone 17 Pro
(iOS 27.2, FluidAudio 0.15.5, keyboard limit 177 MB; re-measure on a physical iPhone on
FluidAudio 0.18.5) with the app force-quit: V2's first load 15.4 s, the
keyboard recording at 56 MB and peaking at 72 MB while V2 transcribed 9.4 s of audio in
0.28 s (Apple's speech recognition, same clip: 0.34 s), with 468 MB on the Neural Engine
outside the footprint. Twenty dictations in one keyboard process stayed on V2 with a
peak of 96 MB, ten hide-and-show cycles and a five-minute hide kept the process and the
model, a new process reloaded it in 0.3 s, and Ultra peaked at 66 MB (607 MB on the
Neural Engine). A probe keyboard
put 60 s of audio at 0.25–0.5 s; on the CPU, four chunks at once passed the limit
there, so the keyboard never runs that. On 0.15.5, linking FluidAudio into the keyboard grew its binary from
5.9 to 12.6 MB (`project.yml` passes `traits: []` on 0.18.5 so TTS, G2P, diarizer and
`NemoTextProcessing` stay out) and, with the switch off, its footprint at launch by about 0.2 MB
(writable data dyld fixes up), with no change to its first frame.

## Clean up what I say (Settings › Dictation › Vocabulary and cleanup › Clean up what I say)

On by default. For every style but `Verbatim`, Spanish, German and Norwegian run
deterministic word rules (`SpokenCleanupRules`) in both the app and `HEXKeyboard.appex`,
while English dictations in the host app run ZvuKey's schema-3 structural Span-CRF model
(`CleanupTaggerV3.1`, `HEXMobile/CleanupV3/`, matching desktop's `GuardMode::Pure`).
`HEXKeyboard.appex` ships no cleanup model weights and keeps full deterministic formatting
(`spokenSymbols`, `spokenCounts`, `SpokenNumbers`, and non-English `SpokenCleanupRules`)
inside `DictationPipeline.run`. In the host app, `CleanupV3ModelStore` downloads
`HexCleanupTagger-3-macos.zip` (`model-cleanup-tagger-3`) on demand into
`Application Support/models/cleanup-v3/`, compiles `CleanupTaggerV3.mlpackage` once per
package content hash, loads on `.cpuOnly`, warms on a serial worker queue, unloads on memory
warnings or when toggled off, and enforces pure safety invariants (`CleanupV3Safety`) plus
post-tagger compound, email, 24-hour clock, and developer-token normalization within a
350 ms–1,000 ms windowed budget while preserving every newline and paragraph break.

## Custom vocabulary (Settings › Dictation › Vocabulary and cleanup › Custom vocabulary)

Off by default.
A local list of up to 100 names and phrases, applied to every engine, in the
app and in-keyboard dictation. The full keyboard uses the same list whether or not the
switch is on (Settings › Keyboard › Vocabulary edits it too; TestFlight build 56:
"custom dictionary for uncommon programmer slang"): its words, and each word of a
phrase, are never autocorrected away, a different case is put right on space ("github"
→ "GitHub"), the strip completes them before the dictionary's words ("kub" →
"kubectl") with no spelling guesses for them, Swipe typing reads them as your own words,
and a bilingual partner shares them. Holding the word you typed in the strip's left slot
offers **Add to vocabulary** there (`FullKeyboardView+Vocabulary`; a capital only a
sentence's start gave the word is left out); without Full Access
the keyboard can't write the App Group, so the word is kept for that session only.
Before this the keys knew only iOS's text replacements and Contacts names
(`requestSupplementaryLexicon`), never ZvuKey's list. After
transcription, matching words are rewritten to the listed spelling across
case, spaces, tabs, a single hyphen, and possessive apostrophes, before
cleanup and again after formatting, so a style cannot undo a spelling. In
English, a name heard with another spelling then takes the listed one
(`SoundAlikeSpelling`; every engine writes a name's commonest spelling, so
TestFlight build 130's "Stacey" kept coming back "Stacy"): a word the engine
capitalized that reads the same as a listed term of three or more letters
starting with a capital, once interchangeable spellings are evened out (ph
and f; a hard c, k and ck; chr and kr; a soft c and s; ae and e; a leading
ai and a; a final y, ey, ie, ee and i; any other y and i; a silent h;
doubled letters), takes the term ("Stacy" → "Stacey", "John" → "Jon",
"Catherine's" → "Katherine's", "Amy" → "Aimee"). Inside a sentence, and not
right after another capitalized word, it may instead sound the same by a
Metaphone-style key (its consonants with voicing kept, first vowel sound,
vowel ending and vowel groups) and be at most two edits away ("Jeff" →
"Geoff", "Versal" → "Vercel"). Lowercase words, words in capitals, listed
words and two equally close terms stay as heard. The
listed spelling is kept exactly, even at a sentence start (an all-lowercase
term stays lowercase), and a term that spells its own boundaries ("iPhone 7",
"X-ray") matches those boundaries exactly. A word that carries its own
apostrophe only matches a term that has one, several transcript words are
joined only when the term reads as a compound, and compound terms like
"WeChat" can also match the plain phrase ("we chat"). On iOS 26 Apple Speech
the list is also sent as a best-effort recognition hint, in the app and in
in-keyboard dictation (through build 130 the keyboard sent only Learn how I
type's words: #2103 added the list's rewrite there but not its hint);
Parakeet's batch path gets no hint.

## Word replacements and ZvuKey words files (Settings › Dictation › Vocabulary and cleanup › Custom vocabulary)

While Custom vocabulary is on, its card adds two rows under the list (`HexWordsRows`), and
**Undo last import** shows there whenever an import can still be undone. Off, nothing applies.
The words are Android's (`words_*` strings), with "phone" as "iPhone".

**Word replacements** (`WordReplacementsPage`; `WordReplacementsSettings`, App Group key
`wordReplacements.entries`) is a list of up to 1,000 heard words → what to write. Each entry
keeps the words file's limits (heard: letters or digits, at most 128 characters and 8 words;
write: at most 1,000 characters), and an empty or blank output isn't allowed on the iPhone yet.
They apply wherever ZvuKey dictates (`DictationPipeline`, so the app and in-keyboard dictation
alike) right before the learned dictation fixes, with `DictationCorrections.apply`'s whole-word,
case-following matching, allowing up to 8 words. A replacement wins over a learned fix with the
same heard words; learned fixes themselves never change. They never touch a translated
dictation: while Translate what I say would translate one they wait, and apply only if it goes
in as spoken (a failed or skipped translation).

**Words file** (`WordsFilePage`) has **Open a words file…** (the Files picker), **Export** with
**Include fixes ZvuKey learned** (off by default, shown only while a learned fix is in use) and
**Share…**, the share sheet with `hex-words.hexwords` (`HexWordsWriter`; its Save to Files is
where Android's Save to… goes), written atomically to a temporary folder that is deleted once
sharing ends. The line under it then says what was exported and what was left out and why. It
writes Custom vocabulary's terms, Word replacements and, with the switch on, the learned
dictation fixes in use (applied and not switched off in Typing insights) marked `learned`; a
learned fix for words a replacement already covers is left out. `madeBy.version` is the app's
`CFBundleShortVersionString` (`MARKETING_VERSION`).

**Opening a file** (`.hexwords`, [file format](specs/hex-words.md), code in `HEXShared/HexWords/`).
ZvuKey declares `anomaly.hex.words` (conforming to `public.json`, extension `hexwords`, MIME type
`application/vnd.anomaly.hex-words+json`) and owns it as a document type that is copied in
(`LSSupportsOpeningDocumentsInPlace` NO), so AirDrop, Files and Open in ZvuKey arrive in
`onOpenURL` as a copy iOS makes in ZvuKey's container (`Documents/Inbox`, or `tmp/<bundle id>-Inbox`
on iOS 27). **Open a words file…** (`WordsFilePage`'s `.fileImporter`) instead hands ZvuKey a
security-scoped URL in place, including from remote File Providers such as Tailscale Taildrive
or iCloud Drive: `HexInbox` coordinates reading it off `@MainActor` with `NSFileCoordinator`
while holding the security scope, checks the 8 MB limit and copies the coordinated URL into its
private temporary folder inside the accessor, reads it there, and presents the sheet back on
`@MainActor`. Local Inbox copies delete both copies when the sheet closes (after Add, Cancel or
a refusal), while in-place picker URLs delete only ZvuKey's temporary copy (a launch also clears
copies a sheet never got to delete; Inbox copies only once an hour old). It logs
counts and reasons only. A refused file shows one sentence and Done, and so does one that can't
be opened at all ("ZvuKey couldn’t open that file."). Otherwise the sheet
(`HexWordsReviewSheet`) shows the file's claimed maker, a Vocabulary and a Word replacements
switch with what each adds, what's already there and what differs from yours, each clash with
Keep mine (the default) or Use this one, what can't be used on this iPhone grouped by reason
with examples, and what the file skipped. Every string from the file is shown verbatim
(`Text(verbatim:)`), each in its own direction-isolated run, and cut at 64 characters. While
Custom vocabulary is off the sheet offers to turn it on; Add still adds the words, unused until
it's on. Add merges by the spec's phone column (`HexWordsMerge`): new terms are added without
spellings, each spelling becomes a replacement to its term after the file's own replacements,
`learned` is dropped, nothing is removed. The sheet then reads **Words added**, one line of what
happened, Undo and Done.

**Undo** (`HexWordsImport`, App Group key `hexWords.undo`) keeps both lists from before the
import and whether the sheet turned Custom vocabulary on. It is offered after Add and as
**Undo last import** while both lists are still exactly as the import left them, so editing
either list (Word replacements, the vocabulary list, Keyboard › Vocabulary, or the keyboard's Add
to vocabulary) or importing again ends it. It survives a restart and never holds the file.
`HexWordsSharedCasesTests` runs the spec's shared cases from [the shared fixtures](../Fixtures/hex-words/).

## Dictation language (Settings › Dictation › Language and translation › Dictation language, iOS 26+)

Automatic by
default: the first of the iPhone's preferred languages (then its region's
locale, then US English) that Apple Speech transcribes, so a Norwegian iPhone
dictates Norwegian with no setup; Nynorsk tries Bokmål, the only Norwegian
Apple has. Apple Speech's Spanish includes es-ES, es-MX and es-US (and es-CL on
recent systems), and Spanish follows the iPhone rather than always Spain: a region
Apple has keeps it (es-CL on a Chilean phone), es-419, es-CO, es-AR and any other
Latin American, United States or unlisted region is the Americas' Spanish (es-US,
then es-MX), plain `es` is the iPhone's Region's (es-MX in Mexico, es-US in the
United States, Puerto Rico and Latin America, es-ES elsewhere), and only Spain and
Equatorial Guinea stay on es-ES (`DictationLanguageSwitch.spanishCandidates`,
`spanish(forRegion:)`). Before iOS 26 `SFSpeechRecognizer` lists es-CO and es-419
itself, so the on-device pick keeps them, then falls through es-US, es-MX and
Spain's. While
the keyboard switches between two or more languages, Automatic follows the one
it shows only with Settings › Keyboard › Languages › Switch dictation too on (on iOS 26+;
before iOS 26, where neither that switch nor this menu is offered, it always follows; Keyboard
languages, below). The menu also lists every locale
`SpeechTranscriber` or
`DictationTranscriber` supports, by name. `SpeechTranscriber` is used wherever
it has the language (as before); `DictationTranscriber` (preset
`longDictation`) covers the rest (`SpeechLanguagePicker`,
`AppleSpeechLanguages`, `AppleSpeechModule`). The setting lives in the App Group
(`settings.dictationLanguage`, nil for Automatic) so in-keyboard dictation uses
the same rule and the same downloaded assets; both record the language they
resolved (`settings.dictationLanguage.resolved`). Picking a language prepares
(and if needed downloads) its model at once, or after the dictation in flight.
An iPhone without `SpeechTranscriber` (A13: iPhone 11, SE 2nd generation, all
3–4 GB) dictates English with `DictationTranscriber` on iOS 26+: loading
Parakeet there sat at 50% (Core ML's compile) until iOS ended ZvuKey, at every
launch. Parakeet stays where it fits (6 GB) and before iOS 26, for English only, on
an iPhone without `SpeechTranscriber`: an iPhone that has it keeps English on Apple
Speech, on `DictationTranscriber` too while `SpeechTranscriber`'s English is set
aside, and goes to Parakeet only once neither Apple module's English installed twice
in a row (TestFlight build 126: one failed install sent an iPhone 15 Pro Max to a
Parakeet download that stalled, until a reinstall). When Apple Speech doesn't answer,
English stays on it there too, and any other language stays on Apple Speech, which
says it can't dictate it, rather than going to Parakeet as English
(`DictationController.appleSpeechLanguage`). After ZvuKey ended twice in a row while
loading Parakeet, the next launches wait for Set up instead of loading it again, for
a day and on that build only (`ParakeetLoadGuard`: iOS ending ZvuKey in the background
or a swipe away mid-load once is no evidence), and a Parakeet download that sits at
one fraction for 90 s ends with a message. A preparation that says nothing for 30 s
("Checking the speech model": Speech or its asset store not answering), or nothing
new for 120 s after, ends with "The speech model isn't ready. Try again."
(`watchPreparation`), as does the keyboard model's check behind setup's last step,
whose row then offers **Try again**. Apple's reservation and asset status are watched
at 60 s the same way (`SpeechModelDeadline`), a reservation or release that never
answers is forgotten so the next attempt asks again, and a keyboard check that hangs
counts no strike toward ZvuKey's handoff (`SpeechModelNeedsHex.keyboardError`).
**When a model won't install**
(`SpeechModelInstall`, shared by the app and in-keyboard dictation): Apple lists
some languages whose `SpeechTranscriber` asset never arrives ("transcription.ru
asset not found after attempted download"), so ZvuKey then installs the same
language on `DictationTranscriber`, and after the second such failure in a row goes
straight to it for three days. After 60 seconds without progress, ZvuKey records
a stalled download before cancelling the request. This lets it try the other
module. Cancelling the download yourself still ends the wait.
When neither module installs while the iPhone is online, twice in a row,
Automatic sets the language aside for three days and dictates the next one ("Russian
isn't available on this iPhone yet. Using English."); a language picked by hand says
so and offers that one ("Try English", with **Use English** in the app). A model that
installs clears the failures so far. Only ZvuKey's own failures set anything aside:
in-keyboard dictation's are often its own (each process holds its own reservation, one
released, removed or over Apple's limit reads as not installed there, "Too many asset
locales allocated"). With nothing else to move
to (an English-only iPhone), Automatic tries the set-aside language again
rather than none, so "Apple's speech recognition can't dictate this language" means neither
module lists any of the iPhone's languages. Offline or stalled, it
says the download failed and tries again next time. In the keyboard, a model it
can't get itself says "ZvuKey couldn't transcribe that. Try again." the first time, and the
second time in a row (within 6 h, no model in place since) "Download English in ZvuKey to
dictate" with **Open ZvuKey** and ✕: Dictate and the dictation key then say that instead of
dictating (from iOS 26 nothing else opens ZvuKey), and Open ZvuKey opens it, which downloads it, until a model
installs (in either process; ZvuKey checks again each time it comes to the front), a
language is chosen, or a day passes (`SpeechModelNeedsHex`,
`settings.dictationLanguage.keyboardNeedsHex`). Where ZvuKey itself found Apple has no model for
the language on this iPhone (`KeyboardSpeechPreparation`: Speech lists nothing, or the
language isn't on this iPhone with nothing to fall back to), downloading can't help, so the
line says "Maltese isn't available on this iPhone yet" with only a ✕
(`settings.dictationLanguage.keyboardNeedsHex.unavailable`). Only a language ZvuKey itself set aside keeps
its sentence in the keyboard ("Russian isn't available on this iPhone yet. Try English."): the
keyboard sets nothing aside, and through TestFlight build 147 its own failed install of a
language picked by hand on an English iPhone (Hebrew, Norwegian, German) said it wasn't
available at every dictation and never went to ZvuKey, which could download it. Every other
failure is ZvuKey's to download, Hebrew included (`SpeechModelNeedsHex.keyboardError`).
Coming back to ZvuKey after it was in the background starts over a check that failed or
never answered, and a check that gives up bumps its generation so a
late answer can't reopen the row (`KeyboardSpeechPreparation`). Reservations make room
under `AssetInventory.maximumReservedLocales` by releasing others first. Only
ZvuKey's own error text reaches the app or keyboard (`HexDescribedError`); Apple's
and other packages' descriptions go to logs, however readable.
The setup sheet's Speech model row names the language ("Norwegian Bokmål ·
Apple"). Steps that only know English follow the language: Clean up what I
say (an English tagger) uses word rules in Spanish, German and Norwegian and
skips other languages; Clean up with Apple
Intelligence runs only when the on-device model supports the language; the
styles trim English fillers (um, uh, er, ah) only in English, Nordic ones (eh,
ehm, øh, hm) in Norwegian, Danish and Swedish, Spanish ones (eh, em, mmm) in
Spanish, German ones (äh, ähm, öhm) in German, and none elsewhere (Norwegian
"er" is "is", Portuguese "um" is "a"), and a trimmed filler takes its own comma or
full stop with it and keeps line breaks; translation's source is the dictation
language rather than a guess. Custom vocabulary works in any language.

## Voice isolation (Settings › Labs › Voice isolation)

Off by default
(`experiments.voiceIsolation`, App Group). While on, the app records in
`AVAudioSession`'s `.voiceChat` mode instead of `.measurement`, so Control
Center's Mic Mode can offer Voice Isolation while ZvuKey records, and
in-keyboard dictation asks `getUserMedia` for echo cancellation and noise
suppression (automatic gain stays off). Other audio may be lowered while
recording, and Bluetooth headphones may switch to their hands-free call
profile. With it off, both record exactly as before. Not verified on a
device: that Control Center actually offers Voice Isolation for ZvuKey, and how
the mode changes a recording's level.

## Two-language dictation (Settings › Labs › Two-language dictation, iOS 26+)

Off by default (`experiments.twoLanguageDictation`, App Group). While on, and while
dictation uses Apple Speech's `SpeechTranscriber`, one recording is read twice: in the
language dictation resolved (unchanged) and in the first other language in Settings ›
Keyboard › Languages whose base language differs from it, mapped by the same rule the
keyboard-follow language uses (`LanguageSettings.dictationLanguage(for:)`). Both must
resolve to `SpeechTranscriber`, and the second language's model must already be installed
(`AssetInventory.status`): dictation never downloads for it, and a language whose
`SpeechTranscriber` model was set aside as failing is skipped. So the switch does
nothing for a language Apple reads only with `DictationTranscriber` (on macOS 27.2.1
`SpeechTranscriber` lists 45 locales, without Ukrainian, Czech, Polish, Russian, Hebrew
or Dutch), on either side of the pair. Two `SpeechAnalyzer`s
read the same WAV, each with its own `AVAudioFile`, prepared with
`prepareToAnalyze(in: nil)` before starting, and a `SpeechTranscriber(locale:`,
`transcriptionOptions: [], reportingOptions: [],`
`attributeOptions: [.audioTimeRange, .transcriptionConfidence])`; both get custom
vocabulary's contextual strings. Each final result's timed runs give the merge its words
(the run's own characters, leading whitespace included, start, end, confidence), and a
run without letters or without a time range keeps its characters on the word before it.
`TwoLanguageMerger` cuts both readings at the earlier of two word ends within 150 ms,
and at any word end of one reading that no word of the other spans (more than 150 ms
either side): where the language really changes, the reading that can't follow it hears
a few long garbled words or none, so the two rarely end a word together there, and
without those cuts the speech on both sides of the change fell in one piece and one
language's words were dropped (an English-then-Chinese clip lost its last 6 s of
English). It scores each reading in a segment by its confidence-weighted seconds clipped to the
segment, and picks a reading per segment with a two-state Viterbi that charges 0.35 s of
confident audio for each language change, ties going to the primary. A word the new
reading starts with is dropped only when it repeats the last word kept, case and
punctuation aside, and the two spans overlap by at least half of the shorter one. The
winning runs are joined with their own characters, inserting one space at a language
change only when neither side has whitespace there. Whenever the second language wins no
piece, the primary's original text is used unchanged, so Chinese, Thai, punctuation and
untimed runs are exactly as Apple gave them. The text then runs through the same pipeline
with the primary language. No second installed language, a second analyzer that throws,
or no timed words in either reading dictates exactly as before; a primary reading that
finished without hearing anything reports empty so its caller throws its own no-speech
error without transcribing again; with the switch off no two-language work starts.
`TwoLanguageMergeTests` cover the merge and the run extraction. The app, keyboard,
widgets, and tests built on a macOS 26 GitHub runner with 33 tests passing (run
45005571072, the latest observed verification); nothing here has been measured on an
iPhone, and the simulator can't transcribe.

## Switching the dictation language in the keyboard (iOS 26+, Full Access)

The dictation bar shows the language beside the style ("Norsk ⌄") and opens a
tray of chips; the full keyboard's dictation key menu has a Language row with its
own page, and the space bar names the language faintly ("English", "Norsk"),
unless the keyboard switches between two or more languages: then it names the keyboard's.
Both offer Automatic plus up to five languages: the one set, the ones picked
lately (`settings.dictationLanguage.recent`), then the iPhone's preferred
languages, each matched to one Apple Speech has (`DictationLanguageSwitch`;
the keyboard lists Apple's languages once per process and caches them in
`settings.dictationLanguage.supported`). One variant per language, the first
of the current, the recents and the preferred winning, so Spain's Spanish and
Mexico's never both take a chip; picking one drops its siblings from the
recents (Norwegian's nb/nn/no aliases stay one language). Chinese stays
apart, so Mandarin's zh-CN, Taiwan's zh-TW and Cantonese's zh-HK each keep a
chip and a pick keeps the others in the recents. Names are each language's
own ("Español", "Deutsch", "עברית"), with the region where Apple Speech has
more than one of that language ("Español (US)" or "Español (ES)", "English
(GB)"; Norwegian stays "Norsk"), so the menu and the dictation bar's chips
say which variant dictation actually uses. Under Automatic, Settings ›
Dictation language says the same itself while the keyboard follows: "Follows
keyboard: English (US) · Spanish (US)" names each keyboard language's
dictation language, and is refreshed when ZvuKey comes back to the foreground,
not only when the row
appears. A long press on a language (a chip, or a row on the dictation key menu's Language
page) shows **Remove**, which takes it off (`settings.dictationLanguage.removed`, so one
of the iPhone's own languages stays off too) and puts the one set back on Automatic;
Settings › Dictation language's **Remove a quick-switch language** does the same (TestFlight build
56: a language couldn't be removed, and one could only be added in ZvuKey). **More
languages…** lists every other language Apple Speech has, the iPhone's own first, and
picking one there adds it (in the dictation bar the list takes the keys' place). Removing
or adding one never changes Automatic, which still follows the keyboard's language.
A pick writes the same App Group setting as ZvuKey's menu, so
in-keyboard dictation uses it at once; a warm ZvuKey session follows it within
100 ms and prepares the language between dictations, and a handoff or the
Action Button picks it up before recording.

## Translate what I say (Dictation → Language and translation, iOS 26+)

Off by default. Translates
each dictation on the iPhone with Apple's Translation framework into the
language picked under Insert in, once its pack is downloaded. When it
can't (no pack, a pair Apple can't translate, or a translation that fails
twice, each in a new `TranslationSession`, never one kept), the
transcript goes in as spoken and the keyboard says so for 8 s:
"Couldn't translate, pasted as spoken" over the fix ("Download Chinese in
Settings"), with **Open ZvuKey**, the only part that opens anything, and ✕, which
puts it away, in both keyboards; Open ZvuKey opens Settings ›
Dictation (`io.gamov.zvukey.dictation://keyboard/translation`). Settings keeps the
last failure (`experiments.translateDictation.lastFailure`, with Apple's
error code, never the text) beside the download until a dictation
translates. With Hinglish on, Hindi going into another language is
translated from its Devanagari, and romanized only if it goes in as
spoken; Greeklish does the same for Greek, translated from Greek letters.
Where you dictate, a "Translate to
English" switch turns it on or off without opening ZvuKey (testers asked for
a button, not a setting): a row in the full keyboard's dictation key menu, lit
with a checkmark while on, and a chip in the dictation bar's language tray.
It writes Settings' own switch (`experiments.translateDictation`), the
only switch: nothing else turns translation off (build 56's "Paste in
Hindi" left `experiments.translateDictation.pastesTranslation` false
with Settings still on; that reads as off, and the next switch removes
it), and Settings re-reads it when it shows. Below it, Translation language lists
up to six targets (the current one, English, the dictation and preferred
languages, then common ones, only those Apple translates into); picking one
sets `experiments.translateDictation.target` and turns translation on.
Settings keeps the full language list and the pack download under Insert in. While dictations paste translated, the ZvuKey
key wears the target's code ("EN") in its corner, the dictation bar shows
"→ EN" beside the ZvuKey mark, and the space bar reads "Español → English".
The App Group carries the switch, so in-keyboard dictation, a warm
session, and the Action Button all follow it. The keyboard shares the
app's String Catalog, so the dictation key menu is in Chinese on a Chinese iPhone.

Settings checks and downloads the pair the keyboard translates: from the
language the keyboard dictates in (Settings › Dictation language, else the
keyboard's language Automatic follows, else the language of the keyboard's
last dictation on Automatic, which the keyboard writes as a code and a time in
`experiments.translateDictation.keyboardAutomaticLanguage`, else what the
keyboard's Automatic picks: the iPhone's first language ZvuKey dictates, then US
English), never ZvuKey's
own Automatic pick, which follows ZvuKey's language when it is set apart from the
iPhone's in iOS Settings (the keyboard keeps the iPhone's: TestFlight build
149, ZvuKey in English on a Chinese iPhone). Turning the switch on or picking a
target there checks the pair and, when its packs aren't on the iPhone, shows
Apple's download sheet at once; opening the page only shows where the pair
stands ("Chinese to English is ready. Works offline.", or the download
button), and before ZvuKey has listed Apple's languages and the keyboard has
dictated, it says to dictate once with the ZvuKey keyboard. A first dictation from the keyboard's switch or menu
still finds out from the keyboard's note. Debug simulator builds take
`-hexTranslationStatus installed|supported|unsupported` in place of Apple's
answer, which the simulator reports as unsupported for every pair.

## Screen stays on while dictating in ZvuKey

Recording and transcribing set
`isIdleTimerDisabled`, and every way out (done, cancel, failure) hands the
screen back to Auto-Lock. It is ZvuKey's own idle timer ("for the app", Apple's
`UIApplication.isIdleTimerDisabled`), so it keeps the screen on only while ZvuKey
is in front: the handoff screen and in-app recording, not a warm session or
in-keyboard dictation, where another app is in front. A keyboard extension has
no public way to keep the screen on: an app extension can't reach
`UIApplication.shared` (Apple's App Extension Programming Guide, "Some APIs Are
Unavailable to App Extensions"). Apple doesn't say in so many words that the
timer counts only while the app is in front, and the simulator has no
Auto-Lock to check it.

When the iPhone locks (Auto-Lock, or the side button), ZvuKey's own recording
goes on: the app, a warm session and the Action Button record in the
background (`audio` background mode), up to the app's 60 s limit, and their
text goes where it would have (the app's transcript, Paste dictation, the
clipboard). In-keyboard dictation stops at the lock, since a keyboard
can't record in the background, and keeps what was said up to it (below).
Measured on the iOS 27.2 simulator (its lock button), locking 20, 45 and 80 s
into a two-minute dictation: the keyboard kept 20.1, 44.9 and 79.5 s, and the
app, a warm session and the Action Button each kept 59.8 s.

## Resilient capture & expiry contract (`DictationController`)

- Monotonic `jobGeneration`, retained `transcriptionTask`, and unique
  per-capture WAV filenames ensure an expiring warm session never drops an
  already-accepted transcription (deliverable for 30s), while a stale
  winding-down inference can never overwrite a newer capture or delete its
  audio file.
- A keyboard's dictation never leaves the keyboard stuck. ZvuKey reads the
  keyboard's Done and Cancel and heartbeats the job's snapshot until its
  text is in, in a warm session and in One shot alike (One shot used to
  ignore them, so a handed-off recording ran to its 60 s limit), and asks
  iOS for background time to finish the text. The keyboard takes a
  recording or transcription whose heartbeat is more than 6 s old as over
  (`KeyboardSnapshot.isOrphanedJob`): a ZvuKey that ended, crashed or was
  suspended mid-job used to hold every keyboard in recording for good. A
  result that missed its 30 s to go in by itself stays offered as **Paste
  dictation** for 10 minutes, in the full keyboard's strip and in the dictation
  bar's top row (on an iPad it once offered nothing). A failure or note
  from ZvuKey ("Another app is using the microphone. Try again.") shows for 8 s
  after ZvuKey wrote it (`KeyboardSnapshot.messageAt`), not for as long as it
  stays in the App Group; meanwhile both keyboards dictate in the keyboard, and
  after it a warm session's next start is ZvuKey's Try again.
- An in-keyboard dictation the keyboard is dismissed from (the screen locks,
  or another app comes forward) stops its capture at once, keeps what was
  said, and finishes without the keyboard; its text is held in the App Group
  (`keyboard.heldDictation`), goes into the same field if the keyboard
  comes back there within 30 s, and is offered as Paste dictation
  anywhere else or later. A capture that goes quiet for 6 s finishes with
  what it heard, and a transcription stuck for 2 minutes is given up.
- iOS freezes a keyboard seconds after the screen locks (11 s in the
  simulator) and may end it before it has transcribed: the text then never
  came, and the recording stayed in the keyboard's temporary folder, unheard
  (simulator, the keyboard's process ended 20 s after the lock). Now the
  recording of a dictation the keyboard closed during stays on disk, recorded
  in the App Group (`keyboard.interruptedRecording`, `KeyboardInterruptedRecording`,
  one at a time), until its text is held; the next keyboard that finds one
  no process is transcribing transcribes it and holds its text as the first
  would have, for up to 24 hours, after which it is deleted unheard. A
  transcription the keyboard gave up on while it was away stays for the
  next keyboard too. Paste dictation for a dictation cut short says for 8 s
  where it stopped and why, "Stopped at 0:45" over "The screen locked or you
  left the app" (the full keyboard's strip, with Paste), or on one line in
  the dictation bar: a keyboard can't tell the screen locking from leaving
  the app, so it names both. What was said after the lock is not recorded.
- ✓, a tap on the live words or a push-to-talk release keeps what was said up to
  the tap. The capture page hands its audio over 4,096 samples (85 ms at 48 kHz)
  at a time, and its stop used to drop the part-filled buffer, so the recording
  ended 50–110 ms before the finger lifted (TestFlight build 147 and App Store
  1.0.4, Live words on or off, simulator); a tap as the last syllable still
  sounded could lose its end. The stop now waits for that buffer (at most 85 ms,
  250 ms for a context that went quiet) before it lets the microphone go, so the
  spinner shows that much later; a start meanwhile waits for it. The keyboard
  hiding still finishes at once.
- An in-keyboard capture that another sound interrupts waits for it instead
  of ending: a notification, an alarm or a call takes the audio session, and
  WebKit interrupts or suspends the capture page's `AudioContext` and mutes
  (or, if its capture fails, ends) the microphone track. The page reports each
  `mute`, `unmute` and `ended` of its track and each `statechange` of its
  context, with its time, and the keyboard writes every one to the probe log
  (`page statechange at +4.2 s: context interrupted, track muted`). Every
  250 ms the page resumes a context that isn't running, then opens the
  microphone again for a track that ended or stayed muted for 3 s (again
  after 1, 2, 4 and then every 8 s), into the same context and capture: the
  same dictation goes on, with its file, live words and Type as I speak, and
  the time away is missing audio. While the page says it's interrupted, the
  6 s quiet rule doesn't count, and quiet counts again from when it's back
  (`KeyboardCaptureWatch`). Interrupted for more than 15 s
  (`KeyboardJobWatchdog.captureInterruption`: a call, an alarm), it
  finishes with what was said, as before. In the simulator, which has no
  microphone and no interruptions, `capture-debug.js` left in the App Group
  runs once in the capture page (to stand a recording in for the microphone,
  or suspend the context, mute or stop the track by hand). TinyASR Lite and
  Rumble skip the simulator debug copy. Other recordings are kept there as
  `capture-debug.wav`. What iOS sends a capture for a
  notification on a phone, with the ringer on and on silent, is unverified.
- Phone/FaceTime/Siri audio interruptions finalize captures `>= 300 ms` so
  spoken words are not lost, cancel shorter taps cleanly out of `Listening`,
  and resume warm keepalive when iOS signals `.shouldResume` (or iOS 27’s
  `resumptionRecommendationNotification`). ZvuKey's own
  recording (the app, a warm session's keepalive and captures) is
  `playAndRecord` with `mixWithOthers` and A2DP output by default,
  so it doesn't interrupt another app's video or music, and ending a session
  deactivates with `notifyOthersOnDeactivation`. It sets no preferred sample
  rate: `playAndRecord` runs the microphone and the output at one rate, and
  the 16 kHz it used to ask for moved everything the iPhone played and
  recorded (a screen recording's audio too) to 16 kHz while ZvuKey held the
  session (48 kHz to 16 kHz in the simulator). The recorder writes 16 kHz
  itself, and the keepalive is input only (an `AVAudioEngine` input tap, no
  output node: its output element is off). A keepalive that keeps stopping by
  itself is restarted at once, then after 1 s, 2 s, … up to 30 s, not every
  100 ms. **Microphone** (`MicrophoneChoice`, `MicrophoneRoute`) picks each
  dictation's input: **Automatic** (the default) a wired or USB headset's
  microphone, the car's in CarPlay (the driver's microphone Siri uses, where
  the iPhone's hears the speakers and the road), else the iPhone's, so AirPods
  and other Bluetooth headphones keep playing at full quality and nothing
  waits for call audio; **iPhone** always the built-in one; **Bluetooth** also
  Bluetooth microphones (AirPods, Bluetooth car kits, which iOS can't tell from
  headphones) while still mixing. On iOS 26+ without Voice Isolation, Bluetooth
  records in `.default` mode with `bluetoothHighQualityRecording` alongside
  `allowBluetoothHFP` (and `setPrefersNoInterruptionsFromSystemAlerts(true)`,
  reset on teardown), so supported AirPods capture full-bandwidth bidirectional
  audio and other headsets or car kits fall back to HFP call audio (8–16 kHz);
  Voice Isolation keeps `.voiceChat`. Only Bluetooth adds `allowBluetoothHFP`,
  and the input is always set explicitly. The warm keepalive stays on the
  iPhone's microphone whatever the
  choice and uses `.measurement`, even with Voice Isolation on. Leaving a
  voice-chat or Bluetooth capture deactivates with `notifyOthersOnDeactivation`
  before restarting keepalive. A background `cannotInterruptOthers` category
  transition falls back to plain mixing on the built-in microphone. Thus a warm session never holds a car or headset in call audio between
  dictations; a dictation moves to its input as it starts (a Bluetooth
  headset's call link can take 0.5–2 s, unmeasured here). The setting replaced
  Always use iPhone microphone: left on it reads as Automatic, turned off as
  Bluetooth. In-keyboard dictation asks WebKit for the same input by name
  (`deviceId`), read from the keyboard's own session; left to itself WebKit
  takes the input of the route already playing, the iPhone's while a car or
  headphones play over A2DP. Its capture session (`playAndRecord`,
  `videoChat`, no `mixWithOthers`) no app can change: other apps' video and
  music pause while it records and WebKit ends it without telling them, so
  after track teardown the keyboard pulses its own playback session with
  `notifyOthersOnDeactivation` (`InterruptedAudio`). If audio is still playing,
  the pulse mixes, so unducking never pauses it. If it stopped, the pulse is
  non-mixable, for players that honor resume notifications. Done retains the
  final buffer; cancellation and hide skip it. Cleanup follows `.stopped` with
  a 150 ms GPU settle (300 ms teardown fallback); hide uses a 60 ms fast path. Unverified on an iPhone: the simulator has no audio
  interruptions.

## Action Button, Control Center, Back Tap & Live Activity

- `DictateWithHexIntent` (`AudioRecordingIntent` + `LiveActivityIntent`) and
  `HexDictationControl` (`ControlWidget`) start recording on first press with
  a Dynamic Island / Lock Screen Live Activity (`Stop` and `Cancel` buttons)
  and transcribe + copy to the clipboard on second press.
- Only these dictations get a Live Activity; the keyboard and the app show
  their own recording UI. It shows Copied for 2 s, and a cancel, failure, or
  empty capture ends it at once, under a background task so a suspending app
  can't leave it behind (`LiveActivityCoordinator`). Every end also ends any
  other ZvuKey activity, and launch, returning to ZvuKey, and ending the warm
  session (Keep mic warm › Off) end any no dictation owns.

### Keep mic warm and other audio

Settings › Dictation › Microphone always offers **Keep mic warm**: Off, 5m, 15m,
or 1h. The iOS 26+ default stays **Off**. With it off, in-keyboard WebKit capture
can pause music, and resumption depends on the player. With it on, keyboard
requests go through ZvuKey’s mixing app session, keeping music playing with
Automatic or iPhone microphone. iOS shows its orange microphone indicator for
the entire warm window. This setting is available only in Settings.

### Labs › Dictation › While dictating

**Do nothing** (default), **Lower audio**, and **Pause media** match desktop Hex.
The App Group stores `experiments.whileDictating`; an absent or unknown value
means Do nothing without writing a default. Simulator launch argument:
`--experiment-while-dictating do-nothing|lower-audio|pause-media`.

Active app and system-intent captures (including background Action Button and
Control Center) apply the choice in HEXMobile. For a background keyboard capture,
Lower audio instead uses the foreground keyboard's `.playback` / `.default` session
with `mixWithOthers` and `duckOthers`, leaving the app's warm recording session
unchanged. It never interrupts spoken audio. The app reports its own ducking in
the snapshot so the keyboard cannot double-duck. Pause media stays in HEXMobile;
a non-mixable keyboard session would interrupt the app's recorder. iOS chooses
the attenuation, and each player decides whether to resume.

Idle keepalive always mixes, with neither ducking nor Voice Isolation. Stop,
cancel, failure and interruption release app-owned attenuation with `notifyOthersOnDeactivation`
before keepalive restarts; interruption waits until the call ends. If background
reactivation fails, the warm session becomes cold after audio has been released.
If iOS refuses a background interrupting capture transition with
`cannotInterruptOthers` (`!int`, 560557684), capture falls back to plain mixing
on the iPhone microphone. The preference is not changed.

The keyboard releases its assertion on stop, cancel, hide, retirement, loss of
Full Access, interruption, media-services reset or host suspension, with a 65 s
watchdog if a snapshot is missed. Unchanged snapshots do no audio-session work.
Cold WebKit capture never ducks and may still pause media regardless of this
setting. There is no “Only on speakers” control.

The foreground-keyboard mechanism was demonstrated on a physical iPhone (iOS 27).
CarPlay, spoken-audio players, Bluetooth routes and suspension during capture
still need physical-device verification of this implementation.
