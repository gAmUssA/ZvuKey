import SwiftUI

extension AcknowledgementsView {
    static let russianNotice = Entry(
        title: "Proofbird · OpenCorpora",
        body: """
        The optional Russian grammar pack contains a modified Proofbird GECToR model \
        © 2026 Patrick Andrew Hartnett (Apache 2.0). ZvuKey quantized its embeddings and \
        transformer, indexed the tokenizer and converted its edit labels. The indexed verb \
        pairs and word analyses use OpenCorpora 0.92 revision 417150 under CC BY-SA 3.0. \
        The pack includes the licences, credits and changes in NOTICE.txt.

        https://huggingface.co/proofbird/gector-bert-ru
        https://opencorpora.org
        https://creativecommons.org/licenses/by-sa/3.0/
        https://github.com/gAmUssA/ZvuKey/releases/tag/ru-grammar-v1
        """
    )
}

/// Lay out the runtime's long list of third-party licences only when the reader opens it.
struct RuntimeNotices: UIViewRepresentable {
    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.adjustsFontForContentSizeCategory = true
        view.font = .preferredFont(forTextStyle: .body)
        view.textContainerInset = .init(top: 12, left: 16, bottom: 12, right: 16)
        view.text = Bundle.main.url(forResource: "ONNXRuntimeNotices", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            ?? "https://github.com/microsoft/onnxruntime/tree/v1.30.0"
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {}
}
