import SwiftUI

struct SpeechModelOptions: View {
    let dictation: DictationController
    let downloads: GigaAMDownloads
    let routes: KeyboardSpeechRoute.State
    let openModels: () -> Void
    let close: () -> Void

    private var allowsSelection: Bool {
        dictation.speechModelActivity(verifyingCopy: downloads.preparingKeyboard).allowsSelection
    }

    var body: some View {
        SettingsDivider()
        VStack(alignment: .leading, spacing: 6) {
            Text("When Full Access is on and the mic session is off")
                .font(.subheadline.weight(.medium))
            if dictation.englishOnly {
                Text("Choosing a model turns off English only.")
            }
            if !downloads.installed.isEmpty {
                Text("GigaAM applies to Russian and English. Other languages use the standard models.")
            }
        }
        .font(.footnote)
        .foregroundStyle(HexTheme.textMuted)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        SettingsDivider()
        KeyboardPackRow(dictation: dictation, download: .tiny, identifier: "dictation-model-tinyasr")
        SettingsDivider()
        KeyboardPackRow(dictation: dictation, download: .rumble, identifier: "dictation-model-rumble")
        option(nil, title: String(localized: "Standard speech models"))
        ForEach(GigaAMModel.allCases.filter(downloads.installed.contains), id: \.self) { model in
            option(model, title: model.name)
        }
        SettingsDivider()
        Button(action: openModels) {
            Label("Download or remove models", systemImage: "arrow.down.circle")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("dictation-manage-models")
    }

    @ViewBuilder
    private func option(_ model: GigaAMModel?, title: String) -> some View {
        let selected = routes.pack == nil && !dictation.englishOnly && dictation.selectedGigaAM == model
        let detail = routes.detail(for: model, canShareDev: downloads.canShareDev)
        SettingsDivider()
        Button {
            guard allowsSelection else { return }
            KeyboardPackDownload.tiny.select(nil)
            KeyboardPackDownload.rumble.select(nil)
            dictation.selectGigaAM(model)
            close()
        } label: {
            HStack(spacing: 12) {
                SettingsRowLabel(title: title, detail: detail)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(HexTheme.success)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!allowsSelection)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("dictation-model-\(model?.rawValue ?? "standard")")
    }
}

extension KeyboardSpeechRoute.State {
    func detail(for model: GigaAMModel?, canShareDev: Bool) -> String {
        let route = preview(for: model)
        switch route {
        case .inKeyboard:
            if model == .developer { return String(localized: "In the keyboard if memory allows") }
            return String(localized: "In the keyboard")
        case .opensApp where model == .developer && osMajorVersion >= KeyboardSelfDictation.firstVersion
            && canShareDev && !hasDevCopy && !captureUnavailable:
            return String(localized: "Opens ZvuKey. To stay in your text field, enable GigaAM Dev in keyboard.")
        case .opensApp, .languageUnavailable, .warmSession, .verifyingCopy:
            return route.label
        }
    }
}
