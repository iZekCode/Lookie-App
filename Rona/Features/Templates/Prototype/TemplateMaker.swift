//
//  TemplateMaker.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

// PROTOTYPE (branch prototype/custom-template-lab): not production code yet. The API key ships inside the app; move the call behind a Supabase Edge Function before any public release.

import Foundation
import CoreGraphics
import UIKit
import simd

// PROTOTYPE: asks Gemini for a new picture to trace, from a photo (described first, then drawn) or from a child's idea.
enum TemplateMaker {
    static let model = "gemini-4-hydrogen"

    enum Failure: LocalizedError {
        case noKey
        case server(Int, String)
        case notDrawable(String)

        var errorDescription: String? {
            switch self {
            case .noKey: "No Gemini key: add Rona/Resources/GeminiKey.plist with a GeminiAPIKey string."
            case .server(let status, let body): "Gemini HTTP \(status): \(body)"
            case .notDrawable(let reply): "The reply could not be drawn: \(reply.prefix(300))"
            }
        }
    }

    // Read from a plist that is kept out of git (see .gitignore).
    static var apiKey: String? {
        guard let url = Bundle.main.url(forResource: "GeminiKey", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let key = plist["GeminiAPIKey"] as? String,
              !key.isEmpty, !key.hasPrefix("PASTE") else { return nil }
        return key
    }

    // A photo: describe it, then draw from the description. An idea alone: draw straight away.
    static func make(photo: CGImage?, words: String?) async throws -> TemplateDesign {
        guard let key = apiKey else { throw Failure.noKey }
        let words = words?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        let request: String
        if let photo {
            let description = try await call(key: key, system: TemplateMakerPrompt.describeRules,
                                             text: TemplateMakerPrompt.describeRequest(hint: words), photo: photo, json: false)
            request = TemplateMakerPrompt.drawRequest(description: description)
        } else {
            request = TemplateMakerPrompt.drawRequest(idea: words ?? "")
        }
        let reply = try await call(key: key, system: TemplateMakerPrompt.drawRules, text: request, photo: nil, json: true)
        return try design(fromJSON: reply)
    }

    // The model's JSON reply as a template, or an error when nothing drawable is in it.
    static func design(fromJSON text: String) throws -> TemplateDesign {
        let trimmed = text.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
        guard let start = trimmed.firstIndex(of: "{"), let end = trimmed.lastIndex(of: "}"),
              let data = String(trimmed[start...end]).data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            throw Failure.notDrawable(text)
        }
        let title = (object["title"] as? String)?.nilIfEmpty ?? "Gambarku"
        let paths = (object["paths"] as? [String] ?? []).compactMap(TemplateMakerPath.normalize)
        let eyes = (object["eyes"] as? [[Double]] ?? []).compactMap { $0.count == 2 ? SIMD2(Float($0[0]), Float($0[1])) : nil }
        guard !paths.isEmpty, TemplateMakerPath.isDrawable(paths, eyes: eyes) else { throw Failure.notDrawable(text) }
        return TemplateDesign(id: "made-\(UUID().uuidString.prefix(8).lowercased())", title: title, level: 1,
                              art: OutlineArt(paths: paths, eyes: eyes, color: Paint.colors[0]))
    }

    private static func call(key: String, system: String, text: String, photo: CGImage?, json: Bool) async throws -> String {
        var parts: [[String: Any]] = [["text": text]]
        if let photo, let data = UIImage(cgImage: photo).jpegData(compressionQuality: 0.8) {
            parts.append(["inlineData": ["mimeType": "image/jpeg", "data": data.base64EncodedString()]])
        }
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": system]]],
            "contents": [["role": "user", "parts": parts]],
            "generationConfig": ["responseMimeType": json ? "application/json" : "text/plain", "temperature": 0.4],
        ]
        var request = URLRequest(url: URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 300
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw Failure.server(status, String(decoding: data, as: UTF8.self).prefix(300).description) }
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let candidate = (object?["candidates"] as? [[String: Any]])?.first
        let replyParts = (candidate?["content"] as? [String: Any])?["parts"] as? [[String: Any]] ?? []
        return replyParts.filter { $0["thought"] as? Bool != true }.compactMap { $0["text"] as? String }.joined()
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
