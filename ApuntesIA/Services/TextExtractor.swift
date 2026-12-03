import Foundation
import PDFKit
import Vision
import UIKit
import UniformTypeIdentifiers

enum TextExtractionError: LocalizedError {
    case unreadableFile
    case noTextFound
    case unsupportedFile

    var errorDescription: String? {
        switch self {
        case .unreadableFile: return "No se pudo abrir el archivo."
        case .noTextFound: return "No se encontró suficiente texto. Prueba con una foto más nítida o un documento con más contenido."
        case .unsupportedFile: return "Este tipo de archivo no es compatible. Usa PDF, texto o imagen."
        }
    }
}

/// Saca el texto de PDFs, imágenes (OCR) y archivos de texto.
enum TextExtractor {

    // MARK: Archivos

    static func text(fromFileAt url: URL) async throws -> String {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }

        let type = UTType(filenameExtension: url.pathExtension.lowercased())

        if type?.conforms(to: .pdf) == true {
            return try await pdfText(at: url)
        }

        if type?.conforms(to: .image) == true {
            guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else {
                throw TextExtractionError.unreadableFile
            }
            return try await text(from: [image])
        }

        if type?.conforms(to: .rtf) == true {
            let attributed = try? NSAttributedString(
                url: url,
                options: [.documentType: NSAttributedString.DocumentType.rtf],
                documentAttributes: nil
            )
            guard let string = attributed?.string else { throw TextExtractionError.unreadableFile }
            return string
        }

        if type == nil || type?.conforms(to: .text) == true {
            guard let data = try? Data(contentsOf: url) else { throw TextExtractionError.unreadableFile }
            if let string = String(data: data, encoding: .utf8) { return string }
            if let string = String(data: data, encoding: .isoLatin1) { return string }
            throw TextExtractionError.unreadableFile
        }

        throw TextExtractionError.unsupportedFile
    }

    // MARK: PDF

    static func pdfText(at url: URL) async throws -> String {
        guard let document = PDFDocument(url: url) else { throw TextExtractionError.unreadableFile }

        var pages: [String] = []
        for index in 0..<document.pageCount {
            if let pageText = document.page(at: index)?.string,
               !pageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                pages.append(pageText)
            }
        }
        let joined = pages.joined(separator: "\n\n")
        if joined.trimmingCharacters(in: .whitespacesAndNewlines).count >= 80 {
            return joined
        }

        // PDF escaneado (solo imágenes): se renderizan las páginas y se pasa OCR.
        var images: [UIImage] = []
        for index in 0..<min(document.pageCount, 20) {
            guard let page = document.page(at: index) else { continue }
            let bounds = page.bounds(for: .mediaBox)
            let scale = 2000 / max(bounds.width, bounds.height, 1)
            let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
            images.append(page.thumbnail(of: size, for: .mediaBox))
        }
        return try await text(from: images)
    }

    // MARK: Imágenes (OCR con Vision)

    static func text(from images: [UIImage]) async throws -> String {
        var pages: [String] = []
        for image in images {
            let pageText = try await recognizeText(in: image)
            if !pageText.isEmpty { pages.append(pageText) }
        }
        let joined = pages.joined(separator: "\n\n")
        guard joined.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20 else {
            throw TextExtractionError.noTextFound
        }
        return joined
    }

    static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else { throw TextExtractionError.unreadableFile }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["es-ES", "en-US", "fr-FR", "pt-BR"]

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            try handler.perform([request])

            let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            return lines.joined(separator: "\n")
        }.value
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
