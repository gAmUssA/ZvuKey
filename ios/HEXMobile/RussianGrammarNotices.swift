import SwiftUI

extension AcknowledgementsView {
    static let mitTerms = """
        Permission is hereby granted, free of charge, to any person obtaining a copy \
        of this software and associated documentation files (the "Software"), to deal \
        in the Software without restriction, including without limitation the rights \
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell \
        copies of the Software, and to permit persons to whom the Software is \
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all \
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR \
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, \
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE \
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER \
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, \
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE \
        SOFTWARE.
        """

    static let punctuationNotice = Entry(
        title: "RUPunct Small",
        body: """
        The optional punctuation pack uses RUPunct Small and the INT8 ONNX export by ekhodzitsky. \
        ZvuKey indexes the vocabulary and stores the embedding separately for memory-mapped access.

        https://huggingface.co/RUPunct/RUPunct_small
        https://huggingface.co/ekhodzitsky/rupunct-small-onnx

        MIT License

        \(mitTerms)
        """
    )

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
    var resource = "ONNXRuntimeNotices"
    var fallback = "https://github.com/microsoft/onnxruntime/tree/v1.30.0"

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.adjustsFontForContentSizeCategory = true
        view.font = .preferredFont(forTextStyle: .body)
        view.textContainerInset = .init(top: 12, left: 16, bottom: 12, right: 16)
        view.text = Bundle.main.url(forResource: resource, withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            ?? fallback
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {}
}
