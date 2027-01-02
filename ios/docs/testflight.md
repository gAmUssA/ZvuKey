# ZvuKey TestFlight builds

Use one public `HEXMobile` scheme for the app, keyboard and widgets.
GigaAM Dev and Multilingual v2 are optional downloads in that same app.
A tester can install Dev alone. Neither model belongs in the archive.

## Plan a build in Beans

Each TestFlight build has one milestone. Run `beans roadmap` from the
repository root to see upcoming builds, or `beans roadmap --include-done`
for the full history. Draft build numbers are provisional.

Merge app, Fastlane and tracker changes into `main` through short-lived
pull requests. For distribution, start from a clean checkout of the
tested commit on `main`. Record the output of `git rev-parse HEAD` and
any optional build flags in the milestone so the next tester can reproduce
that build. Keep personal signing settings local and the API key outside
the checkout.

Use `beans list -t milestone` to find the target. Assign each item directly
to its build with `--parent <milestone-id>` on `beans create` or `beans update`.
Run `beans list --parent <milestone-id>` to review that build. Move unfinished
items to their next target. Mark the milestone complete once App Store
Connect shows the exact build in the intended tester groups.

## Local checks

Use a Mac with Xcode 26+, an iPhone simulator, XcodeGen 2.46+, Python 3.12+, [uv](https://docs.astral.sh/uv/)
and a separate [Ruby and Bundler installation](https://docs.fastlane.tools/getting-started/ios/setup/).
Build 24 used Xcode 27.3, Ruby 4.0.10, Bundler 4.1.0 and Fastlane 2.243.0.
After an Xcode update, finish installing its components and check the
[Metal toolchain](build-and-test.md) before starting the tests.
For Homebrew Ruby, put `$(brew --prefix ruby)/bin` first on `PATH`.

Run from the repository root, then stay in `ios/` for the rest of this guide.
Use a clean checkout with no personal settings for the simplest rehearsal.
The simulator and archive need network access on the first run for the pinned
Swift dependencies, [CPU-only keyboard decoder](build-and-test.md#check-gigaam-with-synthetic-speech),
[ONNX Runtime](russian-grammar.md#building-the-app) and the
[TinyASR runtime](build-and-test.md#build-and-check-tinyasr-lite).
The optional
[Russian grammar pack](russian-grammar.md#verification) has a separate
GitHub release. For [dictation review](russian-dictation-review.md#verification),
check the two pinned RUPunct files as well. Run the live installer tests
with `TEST_RUNNER_ZVUKEY_TEST_RUSSIAN_DOWNLOAD=1` and
`TEST_RUNNER_ZVUKEY_TEST_PUNCTUATION_DOWNLOAD=1`. Keep downloads and
unpacked weights out of the IPA.
The following steps need no Apple account.

```sh
cd ios
bundle config set --local path vendor/bundle
bundle install
bundle exec ruby fastlane/zvukey_test.rb
xcrun simctl list devices available
export SIM_UDID='<your iPhone simulator UUID>'
bundle exec fastlane ios verify
bundle exec fastlane ios archive_unsigned version:1.0.0 build:1
```

- `verify` regenerates the project, checks the public sources and privacy
  manifests, and runs the iPhone suite with deterministic hashing. Some
  tests require optional assets. Look for the pass and skip counts, log
  and `.xcresult` path in the output.
- `archive_unsigned` builds for a generic iPhone in Release with code signing
  disabled. It checks all three bundle IDs, extension types, version, build,
  keyboard URL, branding, privacy and absence of private resources. Inspect
  `build/testflight/unsigned/ZvuKey-1.0.0-1.xcarchive` locally. Installing
  or uploading requires a separate signed build.
- Both archive lanes and the exported IPA check the built keyboard’s
  `Info.plist`. The package must be `XPC!`, with keyboard service,
  `HEXKeyboard.KeyboardViewController`, multilingual `mul`, ASCII support
  and the Full Access request. The request lets users opt in. It grants
  no permission on its own.
- Both archive lanes reject a personal relay plist, local feedback override
  or private typing model. Leave these in the personal checkout and build
  the beta in a clean one. A saved personal project must use the shared
  ZvuKey identity below for either archive lane. The simulator suite can
  use other personal identifiers.

Supply a three-part numeric version and a positive integer build to the
archive and delivery commands. They override the project defaults for that
build only. Move a prior artifact aside to repeat the same version and build.
Use a new build number for each upload.

### Reproduce the optional build 12 configuration

Builds 12 through 24 include this trial. Use the [Compact Ultra preparation steps](compact-ultra.md#build-the-trial)
with the shared personal project. Set `ZVUKEY_COMPACT_ULTRA=1` for
`verify`, `build_beta` and `upload_beta` in the same shell. The lanes
check both bundle notices and reject packaged encoder weights. Set
`TEST_RUNNER_ZVUKEY_EXPECT_COMPACT=1` for the simulator checks. The
normal project does not expose the trial, even after a previous trial
install. Leave these variables unset for ordinary builds.

### Exercise GigaAM Dev alone

Check for the Russian Milena system voice with `say -v '?'`. With the same
`SIM_UDID`, run the optional download check.

```sh
bundle exec fastlane ios gigaam_dev
```

The lane synthesizes a Russian sentence with GitHub and Docker to a file,
downloads and verifies Dev (255 MB) through the app installer in an empty
test directory, and sends Stop through the keyboard bridge. It checks that
the app delivers one result and removes the recording. It then exercises
the optional keyboard decoder with a verified copy in a temporary folder,
turns the experiment back off and checks that the app still has Dev.
Multilingual stays absent. The check requires one pass and zero skips. It uses a
simulated microphone and plays no sound. See [both-model tests](build-and-test.md#check-gigaam-with-synthetic-speech)
to compare the recognizers.

## Configure Fastlane for TestFlight

Use the App Store Connect API through Fastlane for TestFlight delivery.
Local builds and signing can run without an API key. If the key is missing
or access fails, ask the owner to complete the setup below and confirm when
ready. Keep credentials out of chat, logs and Git.

1. Create or reuse an [App Store Connect API key](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/)
   with access to ZvuKey. Developer access covers upload. For tester groups
   and release notes, use [App Manager access](https://docs.fastlane.tools/actions/pilot/#role-for-app-store-connect-user).
   An individual key inherits the user’s app access. A team key applies across the team’s apps.
2. Save a [Fastlane API key JSON file](https://docs.fastlane.tools/app-store-connect-api/#using-fastlane-api-key-json-file)
   outside the checkout with owner-only permissions. Set `key_id` and put
   the contents of the downloaded `.p8` in `key`. Include `issuer_id` for a
   team key. Omit it for an individual key.
3. Export `ZVUKEY_ASC_KEY_JSON` as the absolute path to that file in the
   environment running Fastlane. This is the only API variable the lane reads.
   From `ios/`, verify access and check the build numbers without uploading.

   ```sh
   bundle exec fastlane pilot builds --app_identifier io.gamov.zvukey \
     --api_key_path "${ZVUKEY_ASC_KEY_JSON:?Set the path to the private Fastlane JSON file}"
   ```

## Sign a beta

The ZvuKey team has registered the three bundle IDs and the App Group below.
The handoff scheme is local to the app. For a separate fork, follow
[personal signing](../Signing/README.md) with your own prefix. It creates
a separate installation and data container.

| Item | Identifier |
| --- | --- |
| App | `io.gamov.zvukey` |
| Keyboard | `io.gamov.zvukey.keyboard` |
| Widgets | `io.gamov.zvukey.widgets` |
| App Group for app and keyboard | `group.io.gamov.zvukey` |
| Handoff scheme | `io.gamov.zvukey.dictation` |

1. Open the existing **ZvuKey** iOS app in App Store Connect. Its bundle ID
   and SKU are both `io.gamov.zvukey`. TestFlight builds go to this one
   record. The keyboard and widgets ship with the app. Only the app and
   keyboard share the App Group.
2. Generate the shared project with your actual Team ID. Keep the ignored
   `.jex-personal/` directory private.

   ```sh
   python3 scripts/personal-project.py --team YOURTEAMID --bundle-id io.gamov.zvukey
   ```

3. Open `HEXMobile.xcodeproj` and check Signing & Capabilities for all three
   targets. Use Xcode to prepare the development and App Store distribution
   signing identities and profiles first. The lanes omit `-allowProvisioningUpdates`
   and cannot register identifiers or repair missing profiles for you.
4. Check the build list above. Apple has already received 1.0.0 builds
   1 through 24. Confirm the next unused number before signing and keep
   the same shell for the upload. Set the [Compact Ultra flags](#reproduce-the-optional-build-12-configuration)
   first to keep the trial available to testers.

   ```sh
   export ZVUKEY_BUILD=25
   bundle exec fastlane ios build_beta version:1.0.0 build:"$ZVUKEY_BUILD"
   ```

   This signs a new archive and exports it locally using
   [ExportOptions.plist](../fastlane/ExportOptions.plist). Check for
   `build/testflight/signed/ZvuKey-1.0.0-25.ipa`. The export must have valid
   signatures, matching team and application identifiers, the app's
   [beta entitlement](https://developer.apple.com/library/archive/qa/qa1830/_index.html)
   and the shared App Group. Keep the archive for symbolication.

## Upload to TestFlight

Check [automatic tester access](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)
before sending a build. If an upload times out, repeat the API build list
above and check the exact version and build before retrying.

Xcode can create an `AWAITING_UPLOAD` record during local export.
For build 22, the record matched the local export and had no upload date or
files. Fastlane then filled that same record. If you see this state, compare
the upload ID with Xcode's private delivery log and check the [upload files](https://developer.apple.com/documentation/appstoreconnectapi/get-v1-builduploads-_id_-builduploadfiles)
and the uploaded date. If delivery has started, check its status and the
processed builds before sending anything again. For build 11, the build
list showed `VALID` before the upload record linked to the build. Wait for
the existing upload to show `COMPLETE` and confirm the link to the expected
version and build before assigning testers.

### Fastlane with an API key

Only `upload_beta` calls [Fastlane's TestFlight uploader](https://docs.fastlane.tools/actions/upload_to_testflight/).
Use the API configuration verified above.

```sh
bundle exec fastlane ios upload_beta version:1.0.0 build:"${ZVUKEY_BUILD:?Use the verified build number}"
```

The command rechecks the named signed IPA, uploads it and returns before
processing finishes. It requests no tester distribution or beta review.

### Optional Xcode fallback

Use this only if the owner chooses Xcode for the upload. Xcode exports
again from the verified archive. Fastlane sends the exact IPA file.
Sign in to the owning team in Xcode, verify the app ID and build number
in the archive, and keep the checked-in export settings unchanged.

```sh
release="build/testflight/signed/ZvuKey-1.0.0-${ZVUKEY_BUILD:?Use the verified build number}"
archive="$release.xcarchive"
upload_plist="$release-upload.plist"
plutil -replace destination -string upload -o "$upload_plist" fastlane/ExportOptions.plist &&
  plutil -insert testFlightInternalTestingOnly -bool NO "$upload_plist" &&
  xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$upload_plist" \
    -exportPath "$release-delivery" -allowProvisioningUpdates
```

The last command contacts Apple and can update signing profiles. It
keeps the archive’s build number and allows external testing.

### Assign testers

Confirm [processing](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)
with the API build list. For an authorized distribution, use the same API
key with [Fastlane Pilot](https://docs.fastlane.tools/actions/pilot/) or the
App Store Connect API. Pin both `--app_version` and `--build_number` when
using `pilot distribute`. Check existing assignments first.

Set **What to Test** in English and Russian. Use “tap the checkmark” and
«нажмите на галочку» because Apple rejected the checkmark symbol in the
build 4 notes. Read both localizations back from Apple and verify that
**ZvuKey Internal** has access.

For the public beta, add the same build to **ZvuKey Public Beta** if needed
and submit it for Beta App Review if required. Check the notification
setting. Verify that the exact build is **Testing** in both groups before
announcing it. Check the [public link and 1,000-tester limit](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/).
Open the invitation after approval to confirm that new testers can join.

Keep the archive and its dSYMs. The prebuilt CTranscribe framework in
[transcribe.cpp v0.6.0](https://github.com/handy-computer/transcribe.cpp/releases/tag/v0.6.0)
has no matching dSYM. Apple accepted builds 1 through 3 with a symbol warning
for that framework. Check the app, keyboard and widget dSYMs separately.
The upstream [Hex release scripts](releasing.md) belong to a separate team.

## Check on an iPhone

### What to Test in build 24

English

> Build 24 brings speech models, downloads and storage together in Dictation → Models and downloads. You can check the new menu without downloading anything.
>
> 1. After updating, open Dictation. Check which model appears for the app and which appears for the keyboard. Open Models and downloads, look at Model files and go back. Your choices and cellular download setting should stay the same.
>
> 2. If you already use TinyASR Lite or Rumble 2 Flash, switch between an installed GigaAM model and Standard speech models. Your keyboard choice should stay selected. With the app’s mic session off, try dictating in Notes. Compact Ultra is still optional.
>
> 3. With GigaAM selected, try French in Language and translation. Open Standard speech models and look for the Parakeet controls on supported iPhones. Switch back to Russian and check that GigaAM is still selected.
>
> 4. Find Keep mic warm under Microphone and Custom vocabulary under Vocabulary and cleanup. Try Test dictation from the main Dictation screen.
>
> Please report the iPhone model, iOS version, language and steps if anything changes unexpectedly. Leave out private text and recordings.

Русский

> В сборке 24 речевые модели, загрузки и сведения о занятом месте собраны в разделе «Диктовка» → «Модели и загрузки». Чтобы проверить новое меню, скачивать ничего не нужно.
>
> 1. После обновления откройте «Диктовку». Посмотрите, какие модели указаны для приложения и клавиатуры. В разделе «Модели и загрузки» откройте «Файлы моделей» и вернитесь назад. Выбор моделей и настройка загрузок по сотовой сети должны сохраниться.
>
> 2. Если вы уже пользуетесь TinyASR Lite или Rumble 2 Flash, переключитесь с установленной модели GigaAM на стандартные модели речи. Выбор модели для клавиатуры должен сохраниться. Завершите сеанс микрофона в приложении и попробуйте продиктовать фразу в «Заметках». Compact Ultra по-прежнему можно включить по желанию.
>
> 3. Выберите GigaAM, затем французский язык в разделе «Язык и перевод». На поддерживаемых iPhone в разделе «Стандартные модели речи» должны быть доступны настройки Parakeet. Вернитесь к русскому языку и проверьте, что по-прежнему выбрана GigaAM.
>
> 4. Найдите «Не выключать микрофон» в разделе «Микрофон» и «Свой словарь» в разделе «Словарь и очистка текста». Нажмите «Проверить диктовку» на главном экране раздела «Диктовка».
>
> Если настройки неожиданно изменились, укажите модель iPhone, версию iOS, язык и шаги для повтора. Не прикладывайте личные сообщения и записи.

### What to Test in build 23

English

> Build 23 adds an on-device dictation test, Stats on Home and a choice of Wi-Fi or mobile data for speech downloads.
>
> 1. Open Dictation → Test dictation. Tap Record, say “Meet me at the station at six” or “Встретимся у станции в шесть”, then tap Stop. Check the model and After Stop time. Try Play, Pause and Record again. If Before formatting appears, compare the original words with the final text. Close the test and check that the recording is gone when you reopen it.
>
> 2. On Home, tap Dictate, speak, then tap Done. Open Stats under the text. Check that there’s no replay here and that Clear text also removes Stats. The app and keyboard can use different models.
>
> 3. In Dictation → Models and downloads, check that Allow cellular downloads starts off. On a GigaAM, TinyASR Lite, Rumble or Compact Ultra download, Use mobile data once should leave the switch off. Turn the switch on, reopen the app and try Wi-Fi only for one download. Check the size first. Skip cellular transfers if data charges are a concern.
>
> Please report your iPhone model, iOS version, speech model and what went wrong. Leave out private text and recordings.

Русский

> В сборке 23 можно проверить диктовку на iPhone, посмотреть статистику на главном экране и выбрать сеть для загрузки речевых моделей.
>
> 1. Откройте «Диктовка» → «Проверить диктовку». Нажмите «Записать», скажите «Встретимся у станции в шесть» или «Meet me at the station at six» и нажмите «Стоп». Проверьте название модели и время после остановки. Попробуйте «Слушать», «Пауза» и «Новая запись». Если есть раздел «До форматирования», сравните исходный текст с итоговым. Закройте тест и откройте снова. Записи уже не должно быть.
>
> 2. На главном экране нажмите «Диктовать», произнесите фразу и нажмите «Готово». Откройте «Статистика» под текстом. Здесь нет кнопки воспроизведения. Нажмите «Очистить» и проверьте, что статистика тоже исчезла. Приложение и клавиатура могут использовать разные модели.
>
> 3. В разделе «Диктовка» → «Модели и загрузки» проверьте, что «Разрешить загрузки по сотовой сети» по умолчанию выключено. Для GigaAM, TinyASR Lite, Rumble или Compact Ultra выберите «Загрузить по сотовой сети один раз». Переключатель должен остаться выключенным. Включите его, перезапустите приложение и попробуйте «Только Wi-Fi» для одной загрузки. Сначала проверьте размер файла. Если трафик платный, этот шаг можно пропустить.
>
> Если что-то не работает, укажите модель iPhone, версию iOS, речевую модель и шаги для повтора. Не прикладывайте личные сообщения и записи.

### What to Test in build 22

English

> Build 22 lets you hide English corner hints and fixes a Backspace problem on iPhone Duo.
>
> - In What’s new, tap Try ZvuKey. Hold the English e key until the preview shows 3, then lift. Flick down on e and lift again. Look for 33 and two checkmarks. With Number row on, use a for @.
> - In Keyboard → Full → Placement, turn off Show corner hints. Try both shortcuts again in Notes. English keys should look plain. Russian and Транслит should keep their hints.
> - With Key flicks on, flick down on Russian ю for an em dash. Hold е to choose ё. Turn off Key flicks and check that English holds still work.
> - On iPhone Duo, turn off One keyboard when unfolded in ZvuKey. Type abcdefghmm on the cover. Open the phone wide. Check for two space bars and tap Backspace three times. You should see abcdefg. Rotate and repeat. If Backspace types m, tell us the app, keyboard layout and iOS version. Leave out private text.

Русский

> В сборке 22 можно скрыть подсказки в углах английских клавиш. Ещё мы исправили ошибку с клавишей удаления на iPhone Duo.
>
> - Откройте «Что нового» → «Уроки ZvuKey». Удерживайте английскую e, пока не появится подсказка о вводе цифры 3, и отпустите. Затем смахните по e вниз. Должны появиться 33 и две галочки. Если включён «Ряд цифр», попробуйте оба жеста на клавише a для ввода @.
> - В разделе «Клавиатура» → «Полная» → «Расположение» выключите «Показывать подсказки в углу». Повторите оба жеста в «Заметках». На английской раскладке подсказки должны исчезнуть, а на русских раскладках и в режиме «Транслит» остаться.
> - Включите «Смахивание по клавише». Смахните вниз по ю, чтобы ввести длинное тире. Удерживайте е, чтобы выбрать ё. Выключите смахивание и проверьте, что удержание английской клавиши по-прежнему работает.
> - На iPhone Duo отключите «Цельная клавиатура в раскрытом виде». Наберите abcdefghmm на внешнем экране. Раскройте телефон и держите его широким краем вниз. Проверьте, что появились две клавиши пробела. Трижды нажмите клавишу удаления. Должно остаться abcdefg. Поверните телефон и повторите проверку. Если появляется буква m, укажите приложение, раскладку и версию iOS. Не присылайте личные сообщения.

### Check download progress in build 21

Upgrade over build 20. Keep existing model files and language choices.
Use a model you have not installed. Compare the first download on a
clean installation with adding a model while another is selected.

1. Watch the Connecting, size and percentage, and Verifying states. Use
   both English and Russian. With VoiceOver, read the progress value and
   find Cancel without waiting for a percentage announcement.
2. Cancel a partial download, then start it again. Check that the previous
   transfer cannot update the new one. A canceled model must stay out of
   Installed. An installed model must remain selected until you choose Use.
3. Try a slower connection. Check that a timeout explains how to retry
   and that Wi-Fi only does not silently switch to cellular.
4. Try a two-file download such as Russian punctuation or TinyASR Lite.
   Progress should cover both files. The same downloader serves GigaAM,
   Russian grammar, Compact Ultra and Rumble 2 Flash. Check that a failed
   verification leaves no new model available for use.

### What to Test in build 21

English

> Build 21 fixes model downloads that appeared stuck at 0%.
>
> - On Wi-Fi, open ZvuKey → Dictation → Russian and English. Pick a model you haven’t installed, such as GigaAM Multilingual v2 (827.5 MB) or GigaAM Dev (255.1 MB). Keep ZvuKey open.
> - Watch for Connecting, the downloaded size and percentage, then Verifying. Fast downloads may pass through these steps quickly.
> - Cancel partway through and start again. When the model appears under Installed, tap Use to switch. Your current model should stay selected until then.
> - If progress stops, tell us your iPhone model, iOS version, connection type, last percentage and how long you waited. Leave out private messages and recordings.

Русский

> В сборке 21 исправили индикатор загрузки моделей. Раньше он мог показывать 0%, даже если файл уже загружался.
>
> - Подключитесь к Wi-Fi и откройте ZvuKey → Диктовка → Русский и английский. Выберите модель, которой у вас ещё нет, например GigaAM Multilingual v2 (827,5 МБ) или GigaAM Dev (255,1 МБ). Оставьте ZvuKey открытым.
> - Сначала появится «Подключение», затем объём загруженных данных и процент, а в конце пройдёт проверка. На быстром соединении некоторые этапы можно не заметить.
> - Отмените загрузку на середине и начните заново. Когда модель появится в разделе «Установлено», нажмите «Выбрать». До этого должна оставаться выбранной прежняя модель.
> - Если загрузка остановится, укажите модель iPhone, версию iOS, тип подключения, последний процент и время ожидания. Не присылайте личные сообщения и записи.

### Compare GigaAM Dev recordings in build 20

1. Upgrade over build 19. Confirm saved layouts, model choices and
   [diagnostics consent](dictation.md#keyboard-diagnostics) survive.
   With reporting off, check that no timings are saved.
2. On iOS 26 or later, [enable Dev in the keyboard](dictation.md#russian-and-english-on-device).
   End the app mic session. Turn on reports for this test. Open the
   [guided test](dictation.md#guided-dictation-test) and use a blank
   note for both attempts.
3. Compare two successful **Keyboard** runs with **GigaAM Dev**. After
   preparing a new copy, look for **Full** then **Reused** if the same
   keyboard process survives. A later full check can indicate a restart.
   The decoder still loads on each turn. Compare **Stop to result**
   separately from verification, loading and speech recognition.
4. Cancel a recording and check that neither the field nor the last
   report changes. Disable and re-enable Dev in the keyboard. Expect
   another full check. Try a fan alone, quiet speech and a longer phrase
   with pauses. Check that **Clear report** removes the timings.
5. Record the phone model, iOS version, timings, memory warnings,
   restarts and heat. Leave out text and audio. The [simulator
   comparison](../benchmark/dictation/older-iphones.md#zvukey-before-and-after)
   used synthetic recordings. Measure actual keyboard latency on a phone.

### What to Test in build 20

English

> - Build 20 can speed up repeat dictation with GigaAM Dev. The keyboard checks the whole model on first use and can reuse that check while the file stays unchanged.
> - On iOS 26 or later, allow Full Access for ZvuKey and microphone access for the app. Turn off English only and remote dictation. In ZvuKey → Dictation → Russian and English, select GigaAM Dev. Enable GigaAM Dev in keyboard (experimental). The keyboard copy needs up to 255 MB extra. End the app’s mic session.
> - In Dictation → Keyboard diagnostics, turn on Keep the latest report. Open Guided dictation test and choose Russian. Follow the prompts to read the same sentence twice in Notes. Tap the waveform to start and tap the checkmark to finish.
> - Check that both reports show Keyboard and GigaAM Dev. Compare Stop to result and File verification. Full means the keyboard checked the entire file. Reused means it recognized the same verified copy. A keyboard restart can cause another full check.
> - Try “Открой GitHub и проверь логи на сервере” and a longer message with pauses. Check that Cancel leaves the field unchanged. If you switch the keyboard experiment off and on again, the first recording should show Full.
> - Please report your iPhone model, iOS version, both timings and any restarts or missing words. Leave out recordings and private messages. Turn off reporting to delete the latest report.

Русский

> - В сборке 20 повторная диктовка с GigaAM Dev может работать быстрее. При первом запуске клавиатура проверяет весь файл модели. Пока файл не меняется, можно использовать результат предыдущей проверки.
> - На iOS 26 или новее разрешите клавиатуре ZvuKey полный доступ, а приложению — доступ к микрофону. Выключите «Только английский» и удалённую диктовку. В ZvuKey откройте «Диктовка» → «Русский и английский», выберите GigaAM Dev и включите «GigaAM Dev в клавиатуре (эксперимент)». Для копии модели нужно ещё до 255 МБ. Завершите сеанс микрофона в приложении.
> - Откройте «Диктовка» → «Диагностика клавиатуры» и включите «Сохранять последний отчёт». В разделе «Проверка диктовки» выберите русский язык. Следуйте подсказкам и дважды продиктуйте одну и ту же фразу в «Заметках». Для начала нажмите на значок волны, в конце нажмите на галочку.
> - В обоих отчётах проверьте, что распознавание выполняла клавиатура с GigaAM Dev. Сравните строки «От остановки до результата» и «Проверка файла». «Полная» означает, что проверен весь файл. «Из кэша» означает, что использован результат прошлой проверки. После перезапуска клавиатуры возможна новая полная проверка.
> - Попробуйте фразу «Открой GitHub и проверь логи на сервере» и длинное сообщение с паузами. При отмене текст в поле должен остаться прежним. Если выключить и снова включить эксперимент, в первом отчёте должна появиться отметка «Полная».
> - Сообщите модель iPhone, версию iOS и время обеих попыток. Отметьте перезапуски клавиатуры и пропуски слов. Не присылайте записи и личные сообщения. Чтобы удалить последний отчёт, выключите его сохранение.

### Try Rumble and GigaAM Dev in build 19

1. Upgrade over build 18. Verify the keyboard language, model files,
   TinyASR Lite selection, saved app model and diagnostics consent. Leave
   Rumble off and confirm that it needs no download for normal use.
2. Follow [Rumble setup](dictation.md#rumble-2-flash). Use a short message
   in Notes with the app mic session off. Test English and Russian, then
   repeat offline. Check **Keyboard diagnostics** after each recording.
3. Compare the same English phrase with Lite. Try an eight-second clip
   and a longer one. Check both ends of the text on Apple fallback.
   Check cancellation, changing fields, interruptions, the compact bar
   and an active app session. Verify that removal restores the usual route
   and typing still works. Test a protected field without entering secrets.
4. Turn Rumble off and select GigaAM Dev for the keyboard. End the app mic
   session. Try a running fan alone, then a quiet “да” and “нет”.
   Check an English sentence spoken with a Russian accent.
5. Report the iPhone model, iOS version, recognizer, fallback reason,
   time after Stop, memory warnings and any restarts or unusual heating.
   Leave out recordings, private text and screenshots of messages.

### What to Test in build 19

English

> - Build 19 adds Rumble 2 Flash for keyboard dictation on iOS 26 or later. It’s optional and off by default. In ZvuKey, open Dictation → Change model → Rumble 2 Flash (Experimental). The download is 440 MB. Allow 1.5 GB free for setup.
> - Allow Full Access for the keyboard and microphone access for ZvuKey. Turn off English only and remote dictation. Choose English to enable Rumble. TinyASR Lite turns off and keeps its files. End the mic session in ZvuKey.
> - In Notes, tap the waveform, say “Can you check the build before the meeting?” in English and tap the checkmark. Slide from the waveform, tap Language and choose Русский. Try “Привет, как у тебя дела?” offline. On the compact bar, tap the language name.
> - Use one language per recording, up to 8 seconds including pauses. For longer clips or low memory, ZvuKey may try an installed Apple model in the same language. The keyboard may close on some phones. Choose Off to return to your usual keyboard model.
> - With Rumble off, select GigaAM Dev for the keyboard. Record a running fan alone. In a second recording, quietly say “да” or “нет”. The fan alone should leave the field empty.
> - In Dictation → Keyboard diagnostics, check which model ran. Please report your iPhone model, iOS version, time after Stop and any fallback or keyboard restart. Leave out recordings and private messages.

Русский

> - В сборке 19 появилась Rumble 2 Flash. Эта модель работает в клавиатуре на iOS 26 и новее. По умолчанию она выключена. В ZvuKey откройте «Диктовка» → «Сменить модель» → «Rumble 2 Flash (эксперимент)». Размер загрузки 440 МБ. Для установки нужно 1,5 ГБ свободного места.
> - Разрешите полный доступ для клавиатуры и доступ к микрофону для ZvuKey. Отключите «Только английский» и удалённую диктовку. Выберите «Русский», чтобы включить Rumble. TinyASR Lite отключится, но её файлы останутся. Завершите сеанс микрофона в ZvuKey.
> - В «Заметках» нажмите на значок волны, скажите «Привет, как у тебя дела?» и нажмите на галочку. Проведите пальцем от значка волны и выберите «Язык» → English. Без интернета продиктуйте «Can you check the build before the meeting?». На компактной панели нажмите на название языка.
> - Говорите на одном языке до 8 секунд, включая паузы. Если запись длиннее или не хватает памяти, ZvuKey может использовать установленную модель Apple для того же языка. На некоторых iPhone клавиатура может закрыться. Пункт «Выкл.» вернёт обычную модель клавиатуры.
> - Выключите Rumble и выберите GigaAM Dev для клавиатуры. Запишите только шум вентилятора. Поле должно остаться пустым. Во второй записи тихо скажите «да» или «нет».
> - В разделе «Диктовка» → «Диагностика клавиатуры» проверьте, какая модель сработала. Сообщите модель iPhone, версию iOS, время после остановки, случаи смены модели или перезапуска клавиатуры. Не отправляйте записи и личные сообщения.

### Upgrade from build 17 to build 18

Run the [synthetic tests](../benchmark/dictation/README.md#tinyasr-lite)
before distribution. On an iPhone, install build 18 over build 17 and
verify that typing settings, model choices and diagnostics consent survive.
[TinyASR Lite](dictation.md#tinyasr-lite) should stay off until you select
a language. Check that no files appear before you request a download.
Try cancelling the download, removing the pack and reinstalling it. End
the app’s mic session and dictate offline in Notes. Try a phone with little
available memory. Check that switching fields while talking never inserts
text elsewhere.

On both keyboard sizes try Done during local startup, then Cancel on a
second attempt. The app-assisted path should wait for recording. With
VoiceOver, check the compact bar in both languages. Only the current
status and open menu should be reachable. Check that the Full Access
warning appears only with Full Access off and the recording timer
starts only after the first audio. Close the language and style menus
and check that the keys are reachable again. Verify
the [Delete slider](keyboard.md#delete-slider) starts off, including on an
upgrade. Test release, reversal and switching fields in Notes, then repeat
with Russian phonetic keys, transliteration and a split landscape layout.
Check that Incognito, email and code fields show no preview.

### What to Test in build 18

English

> - On iOS 26 or later, open ZvuKey → Dictation → TinyASR Lite (Experimental). Download the 35 MB pack and choose Russian, English or Ukrainian. End the mic session in ZvuKey.
> - In Notes, tap the waveform and say a short sentence. Tap the checkmark to insert it. On the full keyboard, slide from the waveform and tap Language to try a different language.
> - For a short phrase, tap Done or the checkmark as soon as you finish speaking. Try Cancel during startup too.
> - Try again offline. Check names, punctuation and pauses. For mixed Russian and English, keep using GigaAM. Choose Off to restore your usual keyboard model.
> - In Ukrainian, repeat «Привіт, як у тебе справи?» with pauses. Check whether «Привіт» changes to «Привід».
> - In Labs → Typing, enable Delete slider. Type “one two three” in Notes. Slide left from Delete until “two three” is crossed out. Slide back to cancel, then try again and lift to delete.
> - On older iPhones, try Dictation → Keyboard diagnostics → Guided dictation test. Please report your iPhone model, iOS version, recognizer and time after Stop. Leave out recordings and personal messages.

Русский

> - В iOS 26 и новее откройте ZvuKey → Диктовка → TinyASR Lite (эксперимент). Скачайте пакет (35 МБ) и выберите русский, английский или украинский язык. Завершите сеанс микрофона в ZvuKey.
> - В «Заметках» нажмите на значок звуковой волны и произнесите короткую фразу. Нажмите галочку для вставки. На полной клавиатуре проведите пальцем от значка волны и нажмите «Язык», чтобы сменить язык диктовки.
> - Произнесите короткую фразу и сразу нажмите «Готово» или галочку. Затем попробуйте отменить диктовку во время запуска микрофона.
> - Повторите без интернета. Проверьте имена, пунктуацию и паузы. Для фраз на русском и английском одновременно лучше оставить GigaAM. Пункт «Выкл.» вернёт обычную модель клавиатуры.
> - На украинском несколько раз произнесите «Привіт, як у тебе справи?» с паузами. Проверьте, не заменяет ли клавиатура «Привіт» на «Привід».
> - В разделе «Эксперименты» → «Ввод текста» включите «Удаление ползунком». В «Заметках» наберите «раз два три». Ведите палец от клавиши удаления влево, пока слова «два три» не станут зачёркнутыми. Вернитесь к клавише для отмены. Повторите жест и отпустите палец, чтобы удалить слова.
> - На старом iPhone попробуйте тест в разделе «Диктовка» → «Диагностика клавиатуры». Сообщите модель iPhone, версию iOS, название модели распознавания и время после остановки. Не отправляйте записи и личные сообщения.

### Upgrade from build 16 to build 17

Install over build 16. Open the app normally. Check that **What's new** appears
once and that keyboard layouts, placement, Incognito, report consent, speech
models and installed packs are unchanged. These five changes need no download.

1. In Notes, select `Ghbdtn`. In [Fix Layout](keyboard.md#fix-a-keyboard-layout),
   preview `Привет` on ЙЦУКЕН. Go back, apply it and undo it. Try
   `руддщ` in reverse. For phonetic layouts, try `Privet` on ЯШЕРТЫ and
   `Priwet` on ЯВЕРТЫ. Check the compact bar too. A changed selection,
   password field, mixed alphabet or Incognito must prevent the layout edit.
2. With autocorrection on, tap `спасибл` and Space on ЙЦУКЕН. Look for
   `спасибо`. Repeat after switching apps. Try undoing it and check that a
   rejected change stays rejected. Check the same keys with autocorrection off.
3. Try [Russian Quick Fix](russian-grammar.md) in a chat and in the practice
   field, with and without Proofbird. Check that `Всё хорошо. письмо была
   отправлена вчера` changes only the last sentence after Apply. Check
   `Его письма не было.` and `Дверь открыл сосед.` for unwanted changes.
4. With [VoiceOver](keyboard.md#typing-with-voiceover), explore English and Russian,
   joined and split. Type on each side, try the actions on е, ь, Shift and
   Space, then switch to numbers, symbols and the keypad. In Транслит,
   type s and listen to h. Check that each activation inserts text only once.
5. On an older phone, run the [guided test](dictation.md#guided-dictation-test)
   in Notes. Try one sample twice, then repeat in the other language with
   a supported model. Record the actual model and any fallback. Check that a
   canceled attempt cannot count twice and a failed result can be retried.
   Check that turning reports off removes the latest entry.

### What to Test in build 17

English

> - Wrong keyboard? Type Ghbdtn, tap Quick Fix, then Fix Layout. Choose ЙЦУКЕН to preview Привет. Try Apply and Undo.
> - On the Russian keyboard, type спасибл and press Space. With autocorrect on, look for спасибо.
> - Try Quick Fix on письмо была отправлена вчера. Look for письмо было отправлено вчера. Try it in a chat without downloading a pack.
> - With VoiceOver, type on both sides of the split keyboard. Try the actions on е and ь for ё and ъ.
> - On an older iPhone, open Dictation → Keyboard diagnostics → Guided dictation test. If you opt in, read the same sample twice in Notes. Check the model, memory and time after Stop.
>
> Please include your iPhone model, iOS version and layout in feedback. Use only sample text in screenshots.

Russian

> - Забыли сменить раскладку? Наберите Ghbdtn, нажмите «Проверить», затем «Раскладка». Выберите ЙЦУКЕН. Должно появиться «Привет». Примените и отмените замену.
> - С включённой автокоррекцией наберите «спасибл» на ЙЦУКЕН и нажмите пробел. Получилось «спасибо»?
> - В чате наберите «письмо была отправлена вчера» и нажмите «Проверить». Ожидаем «письмо было отправлено вчера». Пакет скачивать не нужно.
> - С VoiceOver попробуйте обе половины разделённой клавиатуры. Найдите «ё» и «ъ» в действиях клавиш «е» и «ь».
> - На старом iPhone откройте «Диктовка» → «Диагностика клавиатуры» → «Проверка диктовки». По желанию включите отчёты и дважды продиктуйте одну фразу в «Заметках». Сравните модель, доступную память и время ожидания после нажатия «Стоп».
>
> В отзыве укажите модель iPhone, версию iOS и раскладку. Для скриншотов используйте только тестовые фразы.

### Upgrade from build 15 to build 16

Install build 16 over build 15. Keep the existing keyboard, model selection,
Russian packs and [Compact Ultra trial](compact-ultra.md) settings. Open the
app normally and check that **What's new** appears once. This update
requires no model download.

1. Open **Dictation → Russian and English** or **Change model → Download
   or remove models**. Check the collapsed total below the active model.
   Tap **Model files**. With no files on this page, expect **No downloads**.
2. Compare the breakdown with the installed rows. Dev plus both Russian
   packs totals about 446 MB. On iOS 26 or later with a shared container,
   enabling the keyboard copy brings that example to about 701 MB. Turn
   the switch off and confirm the app still has Dev. Restore the original
   setting. These are file sizes. The copies can share space on disk.
3. If testing a new download, cancel it before verification and check that
   the total excludes it. Let it finish on a second try and check the new
   total. Switch apps and return. Expand the card again after relaunching.
4. Check the labels in English and Russian, including with Larger Text
   and VoiceOver. Each entry should read its name and size together.
   Check the keyboard in Notes and confirm your usual dictation still works.

### What to Test in build 16

English

> - Open ZvuKey → Dictation → Russian and English. Tap Model files. Do the names and sizes match the models and packs you installed? This update requires no new downloads.
> - If you use GigaAM Dev in the keyboard, turn that switch off. The keyboard copy should disappear from the list. Dev should still work in the app. Turn the switch back on to restore the copy.
> - If you download or remove a pack, check that the total updates. Try larger text or VoiceOver. The numbers show file sizes. Copies can share space on disk.
>
> If something looks wrong, tell us your iPhone model, iOS version and which item changed. Please keep private messages out of screenshots.

Russian

> - Откройте ZvuKey → «Диктовка» → «Русский и английский». Нажмите «Файлы моделей». Совпадает ли список с тем, что вы установили? Для обновления ничего скачивать не нужно.
> - Если вы используете GigaAM Dev в клавиатуре, выключите эту настройку. Из списка должна исчезнуть только копия для клавиатуры. Проверьте, что в приложении по-прежнему можно диктовать с помощью Dev. Включите настройку снова, чтобы вернуть копию.
> - Если вы загрузите или удалите пакет, проверьте, изменился ли общий размер. Попробуйте крупный шрифт или VoiceOver. На экране указаны размеры файлов. Копии могут занимать меньше места за счёт общих данных.
>
> Если заметите ошибку, укажите модель iPhone, версию iOS и с каким пунктом возникла проблема. Не присылайте скриншоты личной переписки.

### Upgrade from build 14 to build 15

Install build 15 over 14 without deleting ZvuKey. Confirm that the keyboard,
dictation model, language and installed downloads are unchanged. The
[Compact Ultra trial](compact-ultra.md) remains optional. No additional
download is required for this update. Check that **What's new** appears once
and **Keep the latest report** is off.

1. With Full Access and installed English speech, try
   [English once](dictation.md#english-once) in Notes. Test with and without
   an active mic session on iOS 26 or later. On earlier systems use a mic
   session. Try both keyboard sizes. Dictate in Russian before and after,
   then repeat with Cancel. Check the model and language after each attempt.
   With no installed English engine, check the setup message.
2. If you already have Dev, try an English sentence in a regular field.
   An audible empty result can offer a new recording. If it does, try ×,
   changing fields and waiting eight seconds. Try silence and cancellation
   separately. A nonempty transcript should never offer this retry.
3. Turn on [Keyboard diagnostics](dictation.md#keyboard-diagnostics).
   Check the model, timing and available memory on an older phone. Compare
   direct keyboard recognition with a mic session. Inspect the sharing
   preview, cancel, clear the report and turn reporting off. Confirm
   Incognito and relay requests leave no new report.
4. Check that holding Delete stops when you cancel the touch. With live
   dictation, check the first words for omissions or repeats.
   Cancel an optional model download and try again after removal.

### What to Test in build 15

English

> - With Full Access on, open Notes. Slide from the waveform to English once. Say “Please send me the meeting notes by Friday” and tap Done. Tap the waveform normally and speak Russian. Did it return to your usual language and model? On the compact bar, tap the language to find English once.
> - If GigaAM Dev hears sound but returns no words, tap “Try again in English” and repeat the sentence. You can also dismiss the offer. The offer should stay hidden after silence or Cancel.
> - Optional, especially on older iPhones. In ZvuKey → Dictation → Keyboard diagnostics, turn on Keep the latest report before dictating. Check the model, response time and memory. You can share the report or clear it. It contains no audio or message text.
>
> Please include your iPhone model, iOS version and whether a mic session was active. Use sample sentences and keep private messages out of screenshots.

Russian

> - Включите полный доступ и откройте «Заметки». Проведите пальцем от кнопки с волной до «Один раз на английском». Скажите «Please send me the meeting notes by Friday» и нажмите «Готово». Теперь нажмите на волну как обычно и скажите фразу по-русски. Вернулись ли прежний язык и модель? На компактной панели нажмите на название языка, чтобы найти эту команду.
> - Если в записи есть звук, но GigaAM Dev не распознала слова, нажмите «Повторить на английском» и произнесите фразу заново. Подсказку можно закрыть. При тишине и после отмены она появляться не должна.
> - По желанию, особенно на старых iPhone. В ZvuKey откройте «Диктовка» → «Диагностика клавиатуры» и включите «Сохранять последний отчёт». Продиктуйте фразу, затем проверьте модель, время ответа и доступную память. Отчёт можно отправить или удалить. В нём нет аудио и текста сообщений.
>
> Укажите модель iPhone, версию iOS и был ли активен сеанс микрофона. Используйте тестовые фразы. Не присылайте скриншоты личной переписки.

### Upgrade from build 13 to build 14

Install build 14 over build 13 without deleting the app. Check your keyboard
layouts, dictation style, installed models and Compact Ultra switch before
making changes. If you saw the build 13 **What's new** sheet, it should stay
dismissed. Open **Try ZvuKey** from Home to find the new lesson.

**Speech models**

1. Home should name the model and where it runs under **Dictation**. The Dictation
   page should start with the same model and the one in the keyboard.
2. With GigaAM Dev selected and Parakeet Ultra downloaded, tap **Change model**.
   Read the keyboard behavior under each choice. Close the list without choosing.
   Check that the model stayed the same. Choose **Standard speech models**, then
   Dev again while Ultra loads. The card should name the model and its step.
   Neither change should download anything.
3. Repeat with **Speech model in keyboard** on and off, then right after a restart, when
   loading is slowest. Start a dictation and check that the page says why the model can't
   be changed until it ends.
4. Lock the phone during a load, and try once in Airplane Mode. The page should recover
   or offer a retry. In **Download or remove models**, check the installed and
   available groups. Start an optional pack on Wi-Fi, cancel and retry. Watch for
   verification before the pack appears under **Installed**. Check that the same
   status appears on the pack’s settings page.

**Corner symbols**

5. In **Try ZvuKey › Pull down for symbols**, tap and hold English `e` separately.
   Neither should pass. Pull `e` down a little to type `3` without dragging the sheet.
   Switch to Russian and pull `ю` for `—`. Repeat with left hints and the number
   row on. English should now teach `a` for `@`. Repeat the pulls in Notes. Check
   the symbol in the pop-up before you let go. Hold `е` for `ё` and `ь` for `ъ`.
6. Type and swipe for a few minutes as usual, in both languages, with one thumb and with
   two. Count symbols you didn't mean and pulls that typed the letter. Swipe "in", "um",
   "он" and "от".
7. Turn **Key flicks** off in Settings › Keyboard. The Russian symbols should disappear and
   English holds should still work. In the lesson, use the button to insert the
   symbol and check that the setting stays off.

**Keypad**

8. In a text field tap **123**, then the dotted key beside the space bar. Type `12.50`, a
   space and a hyphen, then tap **ABC**. The same letters should return.
9. Open the keypad, switch to another app and tap a text field. It should start on letters.
   Check that number and decimal fields still show their own pad, with no ABC.
10. On an unfolded iPhone Duo held upright, turn on **Keypad on both sides**. Type with both
    thumbs at once, hold each delete key, and fold and unfold it with a digit held down.

**VoiceOver**

11. Check that model changes are announced once, that download controls name the
    pack, and that you can switch lesson languages and insert a symbol without
    flicking. A number field's pad should read 1, 2, 3 across. With both pads on,
    the left one comes first. The extension's letter keys have no VoiceOver elements yet.

### What to Test in build 14

English

> - Open Try ZvuKey and choose Pull down for symbols. Try the English example, then switch to Russian and pull ю down to type a dash. Repeat in Notes. Did you type any symbols by accident while swiping?
> - In Settings, open Dictation and tap Change model. Close the list without choosing. Your model should stay selected. With Full Access on and the mic session off, does tapping the waveform in Notes do what the description says?
> - Open Download or remove models. Check that your installed packs are still there. On Wi-Fi, try cancelling an optional download and starting it again. Can you tell when ZvuKey is checking the files?
>
> Please include your iPhone model, iOS version and keyboard layout in feedback. Use sample text and keep private messages out of screenshots.

Russian

> - Откройте «Уроки ZvuKey» и выберите «Символы движением вниз». Попробуйте пример на английском, затем переключитесь на русский и потяните «ю» вниз, чтобы ввести тире. Повторите в «Заметках». Не появляются ли лишние символы при вводе свайпом?
> - В настройках откройте «Диктовку» и нажмите «Сменить модель». Закройте список без выбора. Модель должна остаться прежней. Если включён полный доступ, а сеанс микрофона выключен, нажмите кнопку с волной в «Заметках». Совпало ли поведение с описанием?
> - Откройте «Загрузить или удалить модели». Проверьте, все ли установленные пакеты на месте. По Wi-Fi запустите загрузку пакета, отмените её и начните снова. Понятно ли, когда ZvuKey проверяет файлы?
>
> В отзыве укажите модель iPhone, версию iOS и раскладку. Используйте тестовый текст. Не присылайте скриншоты личной переписки.

### Upgrade from build 12 to build 13

Install build 13 over build 12 without deleting the app. **Pull down for symbols**
should appear once in **What's new**. Before changing anything, check that the models, keyboard layouts, dictation style and Compact Ultra
switch are as you left them. Build 13 needs the [optional build 12
configuration](#reproduce-the-optional-build-12-configuration) to keep that experiment.

For the original **Models and downloads** screen, keypad and symbol checks,
see the [build 13 phone checklist](https://github.com/gAmUssA/ZvuKey/blob/a0faef624e759a69390fce8b6ebfd4ff0b1aff2d/ios/docs/testflight.md#upgrade-from-build-12-to-build-13).
The model comparison and practice lesson arrived in build 14.

### What to Test in build 13

English

> - Pull a letter down a little to type the small symbol in its corner. Russian layouts now have symbols too. Did you ever get a symbol by accident while typing or swiping? You can turn this off in Settings, Keyboard, Key flicks.
> - Need to type many digits? Tap 123, then the key with dots. ABC takes you back.
> - iPhone Duo: turn on Keypad on both sides in Settings, Keyboard, and type with both thumbs.
> - Settings, Dictation now starts with the model in use and where it runs. If a model can’t be changed yet, the page says why.
> - Your settings and downloaded models should be the same after the update.
>
> In your feedback, include your iPhone model, iOS version and keyboard layout. Please use sample text, not private messages.

Russian

> - Чуть потяните букву вниз, чтобы ввести маленький символ из её угла. Теперь символы есть и в русских раскладках. Появлялись ли они случайно, когда вы печатали или вели пальцем по буквам? Это можно выключить: «Настройки», «Клавиатура», «Смахивание по клавише».
> - Нужно ввести много цифр? Нажмите 123, затем клавишу с точками. Клавиша ABC вернёт буквы.
> - iPhone Duo: включите «Цифры с двух сторон» в настройках клавиатуры и печатайте двумя большими пальцами.
> - Раздел «Диктовка» теперь начинается с текущей модели и показывает, где она работает. Если модель пока нельзя сменить, там написано почему.
> - После обновления настройки и загруженные модели должны остаться прежними.
>
> В отзыве укажите модель iPhone, версию iOS и раскладку. Используйте примеры текста, а не личные сообщения.

### Upgrade from build 11 to build 12

Open ZvuKey. **Try Compact Ultra** should appear once in **What's new**.
Check the current model before changing any switches. The upgrade should
leave the encoder absent, the experiment off and your old settings intact.
Follow the [phone checklist and rollback](compact-ultra.md). Ask testers
for the recognizer shown after Stop and their device model. A successful
transcript alone could be an Apple Speech fallback.

### Upgrade from build 10 to build 11

After completing onboarding on build 10, install build 11 and open ZvuKey
from the Home Screen. Look for **Shorten a message**, **Russian chat
messages** and **Questions and requests** in **What’s new**. Close the
sheet and relaunch. It should appear only once. Check that layouts,
downloaded packs and review settings are intact.

In Notes, use the ZvuKey keyboard with Incognito off. Leave Full Access
off for these typing checks. Use a blank note for each example.

1. Type `вчера дети гулял в парк` with no period and tap **Quick Fix**.
   Expect `вчера дети гуляли в парке` even without a grammar pack.
   Apply, then undo. Check that `Дети идут в парк` stays unchanged.
2. Type `В данный момент я проверяю GitHub.` Tap **Quick Fix**, then
   **Rewrite**. Look for `Сейчас я проверяю GitHub.` and a word count
   of six becoming four. Scroll the preview to see the count. **Back**
   should restore the grammar review without changing the note. On a
   narrow screen, tap the blue checkmark to apply a suggestion.
3. [Try Rewrite on a selection](build-and-test.md#check-rewrite-in-another-app).
   Check the source label, meaning, surrounding sentences and Undo.
   A limited set of built-in phrases works when the device or language
   lacks Apple’s model. Some sentences have no shorter suggestion.

To [test punctuation after dictation](build-and-test.md#check-dictation-review),
turn on **Review after dictation** and keep remote dictation off.
Say “Когда закончишь напиши в Slack”. If the comma is missing, tap
**Review** and look for one after “закончишь”. For feedback, include the
iPhone model, iOS version, step and suggestion label. Use the sample text
and keep recordings private.

### Earlier builds and regression checks

When upgrading from build 9 to build 10, open ZvuKey from the Home
Screen. Check that **What’s new** appears once with **English spelling
suggestions**, **Turn off the mic during startup** and **Long GigaAM
recordings**. The update should preserve keyboard layouts, downloaded
packs and review settings. On a fresh install, **English spelling**
starts off.

[Compare builds 9 and 10](build-and-test.md#compare-builds-9-and-10-on-a-phone)
using a blank draft and the same sample sentences. Check that dismissing
a suggestion leaves the dictated text intact. Test **Apply** and **Undo**
on a second suggestion. Cancel a warm start and check that the mic stays
off. Compare long Russian recordings with and without pauses.

For an upgrade from build 8, also check the language shortcut.

1. With remote dictation off, use Notes to dictate “Please send me the
   meeting notes by Friday.” Tap the model name beside **Undo**. Check
   whether any words came out in Cyrillic. Tap **Undo**.
2. Turn on [English only](dictation.md#english-only) in **Dictation**.
   On iOS 26 or later with Full Access, also test it by sliding from
   the waveform to **Language**. Repeat the sentence. Look for a ready
   Parakeet V2 or Apple Speech and check the spelling again.
3. Turn the shortcut off. Check the previous model, language and keyboard
   layout. With GigaAM selected, try “Отправь ссылку на GitHub завтра.”
   Record the iPhone model, iOS version, recognizer and sample words that
   changed. Keep private messages and recordings out of feedback.

On a fresh install, open **Try ZvuKey** before granting any permissions.
On ЯШЕРТЫ and ЯВЕРТЫ, tap the Cyrillic keys for `привет`. Look for в on
the bottom row of ЯШЕРТЫ and the top row of ЯВЕРТЫ. On Транслит, type
`shchuka` for `щука` and swipe across
`s-h-k-o-l-a` for `школа`. Add the layouts and repeat in Notes with
Full Access off.

In **Keyboard → Quick Fix**, tap `малако` and check it on the ZvuKey
keyboard. Choose `молоко`, apply and undo. Select `чесный` inside a
sentence in Notes. Look for `честный` and check that the original and all
the alternatives fit on a narrow screen. Move the cursor before applying
and check that the stale preview cannot overwrite the new selection.

In an unsent draft outside ZvuKey, try `Дети играет в парк` with no
period. The built-in check should offer `Дети играют в парке` without a
download or Full Access. Apply and undo it. Check that `Дети идут в парк`
stays unchanged. Try `Мне нужно три билет.` for `Мне нужно три билета.`

Download [Russian grammar](russian-grammar.md) in the app. Turn off the
network and check that the suggestion preserves the original case and
final punctuation. Try both a chat draft and a selection in Notes.

| Example | Expected suggestion | Label |
| --- | --- | --- |
| `мама купил хлеб` | `мама купила хлеб` | Russian grammar · Proofbird |
| `Я купил красивая машина.` | `Я купил красивую машину.` | Russian word forms |

Report the device model, iOS version and exact fallback label if the
keyboard is short on memory. Remove the pack, confirm that spelling still
works and check that the download button returns.

Try [Quick Fix](build-and-test.md#check-quick-fix-in-a-text-editor) in Notes.
Select `Они идет домой.` in a longer message and tap **Quick Fix** or the
checkmark beside the waveform. The preview should suggest `Они идут домой.`
Apply the correction, then tap **Undo** within 20 seconds. Verify that the
surrounding words stay intact and the microphone stays off. Repeat with
`My old phone have a scratched screen.` where the English model is available.
Record whether the preview says **On-device model** or **Basic check on
this device**. Use only made-up examples in feedback.

In **Keyboard**, select **Full**. Under **Placement**, set **Dictation key**
to **Left**. Try opposite sides for **Corner hints** and **Word suggestions**.
Check persistence across app switches, portrait and split landscape.

For optional dictation, allow Full Access for the ZvuKey keyboard and
grant microphone access to the app. Keep remote dictation off. In **Dictation
→ Russian and English**, download only **GigaAM Dev** and tap **Use**.
Switch to airplane mode. In Notes, try English, ЙЦУКЕН and both phonetic
layouts. Enable the landscape split, dictate a short Russian sentence, and
check for a responsive meter and one insertion on Stop. Cancel a second
recording and confirm nothing is inserted. Repeat after opening the host
app from a cold keyboard and returning to Notes. Check that the microphone
stops when the session ends. Repeat with Multilingual if comparing accuracy.

In **Dictation → [Dictation review](russian-dictation-review.md)**, turn
on **Review after dictation** and **English spelling**. Check the example
before trying the keyboard in Notes. Say “I need this by Friday” in
your normal voice. If some or all words come out in Cyrillic, look for
a blue checkmark. For `Ай нид зис бай фрайдей.`, expect a preview of
`I need this by Friday.` Tap **Review** within 20 seconds. Try **×** to keep
the original. Repeat with **Apply**, then **Undo**. An accurate English
transcript needs no spelling suggestion. Uncertain spellings can stay
unchanged. Try `В пятницу будет митинг.` and check that the Russian words
stay in Cyrillic. Compare both GigaAM models and report the model and
a made-up example if you see a problem.

Switch **English spelling** off and **Developer terms** on. Dictate
`Я думаю что пора обновить докер` from the keyboard. If the transcript
needs a comma or the English spelling of Docker, tap **Review** within
20 seconds. Check that dismissal leaves the transcript unchanged.
Try **Apply**, then **Undo**. Disable review and confirm that manual
Quick Fix still works.

On iOS 26 or later, turn on **GigaAM Dev in keyboard (experimental)**.
The shared copy can use another 255 MB. End the mic session and return to
Notes. With enough memory, the waveform starts recording in place.
Say “Открой GitHub и проверь логи на сервере” and tap ✓. Check for one
insertion, then record again and cancel with ×. Check that no partial
text appears after a failure, and that the next attempt offers the app.
Turning the experiment off should remove just the keyboard copy. On
iOS 18 or with Multilingual, expect the usual app handoff.

For the waveform key, start with **Keep mic warm** set to **Off**.
The five bars should have no outline. Choose **15m** and start a recording.
After finishing it, check for the red tile with white bars and the orange
iOS microphone indicator. Switch languages and immediately dictate again in
a different app that allows ZvuKey. End the session from the timer. Check
that the tile and the iOS indicator disappear and the five bars remain.
