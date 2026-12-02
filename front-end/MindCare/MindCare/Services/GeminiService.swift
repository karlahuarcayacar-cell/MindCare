
import Foundation

struct ChatMessage {

    enum Role: String {
        case user
        case model
    }

    let role: Role
    let text: String
}

final class GeminiService {

    static let shared = GeminiService()

    // Pega aquí tu NUEVA API Key, sin compartirla.
    private let apiKey = "" 

    private let model = "gemini-3.8-flash"

    private let systemPrompt = """
    Eres el acompañante de bienestar emocional de la app MindCare.

    Responde en español, con calidez, empatía y brevedad
    (máximo 4 o 5 frases).

    Escucha primero y luego sugiere, por ejemplo,
    un ejercicio de respiración de la app.

    No diagnostiques ni reemplaces a un profesional.

    Si la persona expresa que está en peligro o necesita
    ayuda urgente, responde con empatía y anímala a buscar
    apoyo de una persona de confianza y servicios profesionales.
    """

    func send(
        history: [ChatMessage],
        completion: @escaping (Result<String, Error>) -> Void
    ) {

        print("INICIO SEND GEMINI")
        print("API KEY CONFIGURADA: \(!apiKey.isEmpty && !apiKey.contains("PEGA_AQUI"))")

        // MARK: Validar historial

        guard !history.isEmpty else {
            finish(completion, .failure(
                makeError(-2, "El historial está vacío.")
            ))
            return
        }

        // MARK: Validar API Key

        let cleanKey = apiKey.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanKey.isEmpty,
              !cleanKey.contains("PEGA_AQUI") else {

            finish(completion, .failure(
                makeError(-3, "Falta configurar la API Key.")
            ))
            return
        }

        // MARK: Crear URL

        let urlString =
        "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"

        guard let url = URL(string: urlString) else {
            finish(completion, .failure(
                makeError(-4, "La URL de Gemini no es válida.")
            ))
            return
        }

        // MARK: Crear petición

        var request = URLRequest(url: url)

        request.httpMethod = "POST"
        request.timeoutInterval = 45

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            cleanKey,
            forHTTPHeaderField: "x-goog-api-key"
        )

        // MARK: Preparar historial

        let contents: [[String: Any]] = history.map { message in

            return [
                "role": message.role.rawValue,
                "parts": [
                    ["text": message.text]
                ]
            ]
        }

        let body: [String: Any] = [

            "system_instruction": [
                "parts": [
                    ["text": systemPrompt]
                ]
            ],

            "contents": contents
        ]

        do {

            request.httpBody = try JSONSerialization.data(
                withJSONObject: body
            )

        } catch {

            finish(completion, .failure(error))
            return
        }

        // MARK: Enviar petición

        URLSession.shared.dataTask(with: request) {
            data, response, error in

            // Error de conexión

            if let error = error {

                print("ERROR DE CONEXIÓN: \(error.localizedDescription)")

                self.finish(
                    completion,
                    .failure(error)
                )

                return
            }

            // Comprobar respuesta HTTP

            guard let http = response as? HTTPURLResponse else {

                self.finish(
                    completion,
                    .failure(
                        self.makeError(
                            -5,
                            "No se recibió una respuesta HTTP."
                        )
                    )
                )

                return
            }

            let responseText = data.flatMap {
                String(data: $0, encoding: .utf8)
            } ?? "Sin detalles del servidor."

            // Mostrar información de diagnóstico

            print("CÓDIGO HTTP GEMINI: \(http.statusCode)")
            print("RESPUESTA GEMINI: \(responseText)")

            // Comprobar código HTTP

            guard (200...299).contains(http.statusCode) else {

                self.finish(
                    completion,
                    .failure(
                        self.makeError(
                            http.statusCode,
                            responseText
                        )
                    )
                )

                return
            }

            // MARK: Interpretar respuesta

            guard
                let data = data,
                let json = try? JSONSerialization.jsonObject(
                    with: data
                ) as? [String: Any],
                let candidates = json["candidates"] as? [[String: Any]],
                let candidate = candidates.first,
                let content = candidate["content"] as? [String: Any],
                let parts = content["parts"] as? [[String: Any]]
            else {

                print("RESPUESTA NO RECONOCIDA: \(responseText)")

                self.finish(
                    completion,
                    .failure(
                        self.makeError(
                            -6,
                            "No se pudo interpretar la respuesta de Gemini."
                        )
                    )
                )

                return
            }

            let reply = parts.compactMap {
                $0["text"] as? String
            }.joined(separator: "\n")

            guard !reply.isEmpty else {

                self.finish(
                    completion,
                    .failure(
                        self.makeError(
                            -7,
                            "Gemini devolvió una respuesta vacía."
                        )
                    )
                )

                return
            }

            print("GEMINI RESPONDIÓ CORRECTAMENTE")

            self.finish(
                completion,
                .success(reply)
            )

        }.resume()
    }

    // MARK: - Utilidades

    private func makeError(
        _ code: Int,
        _ message: String
    ) -> NSError {

        return NSError(
            domain: "Gemini",
            code: code,
            userInfo: [
                NSLocalizedDescriptionKey: message
            ]
        )
    }

    private func finish(
        _ completion: @escaping (Result<String, Error>) -> Void,
        _ result: Result<String, Error>
    ) {

        DispatchQueue.main.async {
            completion(result)
        }
    }
}
