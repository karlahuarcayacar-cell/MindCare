import Foundation
import Security
import UIKit

final class APIService {

    static let shared = APIService()
    static let unauthorizedNotification = Notification.Name("MindCareUnauthorized")

    private let baseURL = URL(string: "http://localhost:8080")!
    private let session: URLSession
    private let encoder = JSONEncoder()

    private init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        session = URLSession(configuration: configuration)
    }

    var hasSession: Bool {
        KeychainStore.readToken() != nil
    }

    func logout() {
        KeychainStore.deleteToken()
    }

    struct UserDTO: Codable {
        let id: String
        let name: String
        let email: String
        let role: String
        let createdAt: Date
    }

    struct AuthResponseDTO: Codable {
        let token: String
        let tokenType: String
        let expiresIn: Int
        let user: UserDTO
    }

    struct MoodDTO: Codable {
        let id: String
        let rating: Int
        let note: String?
        let createdAt: Date
    }

    struct NoteDTO: Codable {
        let id: String
        let text: String
        let createdAt: Date
        let updatedAt: Date
    }

    struct TaskDTO: Codable {
        let id: String
        let title: String
        let doneToday: Bool
        let lastDone: Date?
        let createdAt: Date
    }

    struct StatsDTO: Codable {
        let moodCount: Int
        let averageRating: Double
        let notesCount: Int
        let tasksTotal: Int
        let tasksDoneToday: Int
    }

    struct ErrorDTO: Codable {
        let status: Int?
        let error: String?
        let message: String?
        let fieldErrors: [String: String]?

        var displayMessage: String {
            if let fieldErrors = fieldErrors, !fieldErrors.isEmpty {
                return fieldErrors.values.joined(separator: "\n")
            }
            return message ?? error ?? "Error del servidor."
        }
    }

    struct EmptyResponse: Decodable {}

    enum APIError: LocalizedError {
        case invalidResponse
        case unauthorized
        case transport(Error)
        case decoding(Error)
        case server(status: Int, message: String)

        var errorDescription: String? {
            switch self {
            case .invalidResponse:
                return "El servidor devolvió una respuesta inválida."
            case .unauthorized:
                return "Tu sesión expiró. Inicia sesión de nuevo."
            case .transport:
                return "No se pudo conectar con el servidor. Verifica que el backend esté corriendo."
            case .decoding:
                return "No se pudo leer la respuesta del servidor."
            case .server(_, let message):
                return message
            }
        }
    }

    func register(
        name: String,
        email: String,
        password: String,
        completion: @escaping (Result<AuthResponseDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let name: String
            let email: String
            let password: String
        }

        request(
            path: "/api/auth/register",
            method: "POST",
            body: try? encoder.encode(Body(name: name, email: email, password: password)),
            auth: false
        ) { (result: Result<AuthResponseDTO, APIError>) in
            if case .success(let response) = result {
                KeychainStore.saveToken(response.token)
            }
            completion(result)
        }
    }

    func login(
        email: String,
        password: String,
        completion: @escaping (Result<AuthResponseDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let email: String
            let password: String
        }

        request(
            path: "/api/auth/login",
            method: "POST",
            body: try? encoder.encode(Body(email: email, password: password)),
            auth: false
        ) { (result: Result<AuthResponseDTO, APIError>) in
            if case .success(let response) = result {
                KeychainStore.saveToken(response.token)
            }
            completion(result)
        }
    }

    func fetchProfile(completion: @escaping (Result<UserDTO, APIError>) -> Void) {
        request(path: "/api/users/me", method: "GET", completion: completion)
    }

    func updateProfile(
        name: String,
        completion: @escaping (Result<UserDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let name: String
        }

        request(
            path: "/api/users/me",
            method: "PUT",
            body: try? encoder.encode(Body(name: name)),
            completion: completion
        )
    }

    func fetchStats(completion: @escaping (Result<StatsDTO, APIError>) -> Void) {
        request(path: "/api/users/me/stats", method: "GET", completion: completion)
    }

    func fetchMoods(completion: @escaping (Result<[MoodDTO], APIError>) -> Void) {
        request(path: "/api/moods", method: "GET", completion: completion)
    }

    func createMood(
        rating: Int,
        note: String?,
        completion: @escaping (Result<MoodDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let rating: Int
            let note: String?
        }

        request(
            path: "/api/moods",
            method: "POST",
            body: try? encoder.encode(Body(rating: rating, note: note)),
            completion: completion
        )
    }

    func deleteMood(id: String, completion: @escaping (Result<Void, APIError>) -> Void) {
        request(path: "/api/moods/\(id)", method: "DELETE") { (result: Result<EmptyResponse, APIError>) in
            completion(result.map { _ in () })
        }
    }

    func deleteAllMoods(completion: @escaping (Result<Void, APIError>) -> Void) {
        fetchMoods { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .failure(let error):
                completion(.failure(error))
            case .success(let moods):
                guard !moods.isEmpty else {
                    completion(.success(()))
                    return
                }

                let group = DispatchGroup()
                var firstError: APIError?

                for mood in moods {
                    group.enter()
                    self.deleteMood(id: mood.id) { result in
                        if case .failure(let error) = result, firstError == nil {
                            firstError = error
                        }
                        group.leave()
                    }
                }

                group.notify(queue: .main) {
                    if let error = firstError {
                        completion(.failure(error))
                    } else {
                        completion(.success(()))
                    }
                }
            }
        }
    }

    func fetchNotes(completion: @escaping (Result<[NoteDTO], APIError>) -> Void) {
        request(path: "/api/notes", method: "GET", completion: completion)
    }

    func createNote(
        text: String,
        completion: @escaping (Result<NoteDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let text: String
        }

        request(
            path: "/api/notes",
            method: "POST",
            body: try? encoder.encode(Body(text: text)),
            completion: completion
        )
    }

    func updateNote(
        id: String,
        text: String,
        completion: @escaping (Result<NoteDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let text: String
        }

        request(
            path: "/api/notes/\(id)",
            method: "PUT",
            body: try? encoder.encode(Body(text: text)),
            completion: completion
        )
    }

    func deleteNote(id: String, completion: @escaping (Result<Void, APIError>) -> Void) {
        request(path: "/api/notes/\(id)", method: "DELETE") { (result: Result<EmptyResponse, APIError>) in
            completion(result.map { _ in () })
        }
    }

    func fetchTasks(completion: @escaping (Result<[TaskDTO], APIError>) -> Void) {
        request(path: "/api/tasks", method: "GET", completion: completion)
    }

    func createTask(
        title: String,
        completion: @escaping (Result<TaskDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let title: String
        }

        request(
            path: "/api/tasks",
            method: "POST",
            body: try? encoder.encode(Body(title: title)),
            completion: completion
        )
    }

    func updateTask(
        id: String,
        title: String,
        completion: @escaping (Result<TaskDTO, APIError>) -> Void
    ) {
        struct Body: Encodable {
            let title: String
        }

        request(
            path: "/api/tasks/\(id)",
            method: "PUT",
            body: try? encoder.encode(Body(title: title)),
            completion: completion
        )
    }

    func toggleTask(
        id: String,
        completion: @escaping (Result<TaskDTO, APIError>) -> Void
    ) {
        request(path: "/api/tasks/\(id)/toggle", method: "PATCH", completion: completion)
    }

    func deleteTask(id: String, completion: @escaping (Result<Void, APIError>) -> Void) {
        request(path: "/api/tasks/\(id)", method: "DELETE") { (result: Result<EmptyResponse, APIError>) in
            completion(result.map { _ in () })
        }
    }

    private func request<T: Decodable>(
        path: String,
        method: String,
        body: Data? = nil,
        auth: Bool = true,
        completion: @escaping (Result<T, APIError>) -> Void
    ) {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            finish(.failure(.invalidResponse), completion)
            return
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        if body != nil {
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
            urlRequest.httpBody = body
        }

        if auth {
            guard let token = KeychainStore.readToken() else {
                finish(.failure(.unauthorized), completion)
                return
            }
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        session.dataTask(with: urlRequest) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                self.finish(.failure(.transport(error)), completion)
                return
            }

            guard let http = response as? HTTPURLResponse else {
                self.finish(.failure(.invalidResponse), completion)
                return
            }

            let payload = data ?? Data()

            if (200...299).contains(http.statusCode) {
                if payload.isEmpty {
                    if let empty = EmptyResponse() as? T {
                        self.finish(.success(empty), completion)
                    } else {
                        self.finish(.failure(.invalidResponse), completion)
                    }
                    return
                }

                do {
                    let value = try self.makeDecoder().decode(T.self, from: payload)
                    self.finish(.success(value), completion)
                } catch {
                    self.finish(.failure(.decoding(error)), completion)
                }
                return
            }

            if http.statusCode == 401 && auth {
                KeychainStore.deleteToken()
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: APIService.unauthorizedNotification, object: nil)
                }
            }

            if let apiError = try? self.makeDecoder().decode(ErrorDTO.self, from: payload) {
                self.finish(.failure(.server(status: http.statusCode, message: apiError.displayMessage)), completion)
            } else {
                let message = HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
                self.finish(.failure(.server(status: http.statusCode, message: message)), completion)
            }
        }.resume()
    }

    private func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)

            if let date = APIService.parseDate(value) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Fecha inválida: \(value)"
            )
        }
        return decoder
    }

    private func finish<T>(
        _ result: Result<T, APIError>,
        _ completion: @escaping (Result<T, APIError>) -> Void
    ) {
        DispatchQueue.main.async {
            completion(result)
        }
    }

    private static func parseDate(_ value: String) -> Date? {
        let normalized = normalizeFractionalSeconds(value)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        if let date = formatter.date(from: normalized) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }

    private static func normalizeFractionalSeconds(_ value: String) -> String {
        guard
            let dot = value.firstIndex(of: "."),
            let end = value.lastIndex(of: "Z"),
            dot < end
        else {
            return value
        }

        let fractionStart = value.index(after: dot)
        let fraction = value[fractionStart..<end]

        guard fraction.count > 3 else {
            return value
        }

        return String(value[..<fractionStart]) + String(fraction.prefix(3)) + "Z"
    }
}

extension UIViewController {
    func presentAPIError(_ error: Error) {
        guard presentedViewController == nil else { return }

        let alert = UIAlertController(
            title: "Ocurrió un problema",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Entendido", style: .default))
        present(alert, animated: true)
    }
}

private enum KeychainStore {

    private static let service = "com.MindCare.session"
    private static let account = "jwt"

    static func saveToken(_ token: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        SecItemDelete(query as CFDictionary)

        var attributes = query
        attributes[kSecValueData as String] = Data(token.utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func readToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }

        return String(data: data, encoding: .utf8)
    }

    static func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        SecItemDelete(query as CFDictionary)
    }
}
