import Foundation
import AuthenticationServices
import UIKit

@MainActor
final class AuthService: NSObject, ObservableObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = AuthService()

    private let supabaseURL = "https://mnbzshfhuykgptphxmlk.supabase.co"
    private let callbackScheme = "orbita"

    @Published var isSignedIn: Bool = false
    @Published var errorMessage: String? = nil

    private override init() {
        super.init()
        self.isSignedIn = UserDefaults.standard.string(forKey: "orbita_access_token") != nil
    }

    func signInWithGoogle() {
        signInWithProvider("google")
    }

    func signInWithApple() {
        signInWithProvider("apple")
    }

    private func signInWithProvider(_ provider: String) {
        errorMessage = nil
        let redirect = "\(callbackScheme)://auth-callback"
        guard let encodedRedirect = redirect.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let authURL = URL(string: "\(supabaseURL)/auth/v1/authorize?provider=\(provider)&redirect_to=\(encodedRedirect)") else {
            return
        }

        let session = ASWebAuthenticationSession(url: authURL, callbackURLScheme: callbackScheme) { [weak self] callbackURL, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    if (error as NSError).code != ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        self.errorMessage = "No se pudo iniciar sesión con Google."
                    }
                    return
                }
                guard let callbackURL else { return }

                // Supabase devuelve access_token en el fragment (#access_token=...) o query
                let fragment = callbackURL.fragment ?? callbackURL.query ?? ""
                let params = fragment.split(separator: "&").reduce(into: [String: String]()) { dict, pair in
                    let parts = pair.split(separator: "=", maxSplits: 1)
                    if parts.count == 2 {
                        dict[String(parts[0])] = String(parts[1])
                    }
                }

                if let token = params["access_token"] ?? params["code"], !token.isEmpty {
                    UserDefaults.standard.set(token, forKey: "orbita_access_token")
                    self.isSignedIn = true
                } else {
                    self.errorMessage = "No se recibió el token de Google. Verificá que Google Auth esté activo en Supabase."
                }
            }
        }

        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        session.start()
    }

    func signOut() {
        UserDefaults.standard.removeObject(forKey: "orbita_access_token")
        isSignedIn = false
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows)
                .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
        }
    }
}
