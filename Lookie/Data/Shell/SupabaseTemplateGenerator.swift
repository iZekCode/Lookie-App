//
//  SupabaseTemplateGenerator.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Supabase

// Asks our `make-template` server function for a new picture; the Gemini key stays on the server.
nonisolated struct SupabaseTemplateGenerator: TemplateGenerator {
    let client: SupabaseClient
    let baseURL: URL
    let apiKey: String
    var session: URLSession = .shared

    private struct Body: Encodable {
        let photo: String?
        let words: String?
    }

    func generate(photoJPEG: Data?, words: String?) async throws -> GeneratedTemplate {
        let token = try await client.auth.session.accessToken
        var request = URLRequest(url: baseURL.appending(path: "functions/v1/make-template"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(Body(photo: photoJPEG?.base64EncodedString(), words: words))
        // Drawing from a photo can take a while; the server gives up on Gemini after 120 s.
        request.timeoutInterval = 150
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200: return try JSONDecoder().decode(GeneratedTemplate.self, from: data)
        case 429: throw TemplateGeneratorError.limitReached
        default: throw TemplateGeneratorError.failed("HTTP \(status): \(String(decoding: data.prefix(300), as: UTF8.self))")
        }
    }
}
