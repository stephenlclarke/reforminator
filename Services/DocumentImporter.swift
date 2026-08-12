import AppKit
import Foundation

enum DocumentImportError: LocalizedError {
    case noReadableText

    var errorDescription: String? {
        "This file could not be read as text. Export Pages files as RTF or plain text, then import the exported file."
    }
}

enum DocumentImporter {
    static func readText(from url: URL) throws -> String {
        let data = try Data(contentsOf: url)

        if let text = String(data: data, encoding: .utf8), containsReadableText(text) {
            return text
        }

        let documentTypes: [NSAttributedString.DocumentType] = [.rtf, .docFormat, .officeOpenXML, .html]
        for documentType in documentTypes {
            let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [.documentType: documentType]
            if let attributed = try? NSAttributedString(data: data, options: options, documentAttributes: nil),
               containsReadableText(attributed.string) {
                return attributed.string
            }
        }

        throw DocumentImportError.noReadableText
    }

    private static func containsReadableText(_ text: String) -> Bool {
        text.rangeOfCharacter(from: .letters) != nil
    }
}
