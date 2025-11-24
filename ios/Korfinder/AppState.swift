import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {
    enum Phase { case splash, auth, main }

    @Published var phase: Phase = .splash
    @Published var token: String?
    @Published var role: UserRole = .student
    @Published var onboardingDone = false
    @Published var needsOnboarding = false
    @Published var justRegistered = false

    init() {
        // 1. Восстанавливаем роль
        if let raw = UserDefaults.standard.string(forKey: "user.role"),
           let r = UserRole(rawValue: raw) {
            self.role = r
        }
        
        // 2. ВАЖНО: Восстанавливаем токен!
        if let savedToken = UserDefaults.standard.string(forKey: "user.token") {
            print("🔄 Token restored form UserDefaults")
            self.token = savedToken
            APIClient.shared.authToken = savedToken
            // Проверяем сессию (валиден ли токен и был ли пройден онбординг)
            Task { await checkSession() }
        } else {
            // Нет токена — идем на логин
            self.phase = .auth
        }
    }

    func signIn(token: String, newUser: Bool) {
        self.token = token
        APIClient.shared.authToken = token
        // Сохраняем токен, чтобы не вылетало при перезапуске
        UserDefaults.standard.set(token, forKey: "user.token")
        
        self.justRegistered = newUser

        if newUser {
            self.onboardingDone = false
            self.needsOnboarding = true
            self.phase = .main
        } else {
            // Если старый юзер — проверяем его статус (может он не доделал онбординг)
            Task { await checkSession() }
        }
    }

    func finishOnboarding() {
        onboardingDone = true
        needsOnboarding = false
        // Можно принудительно обновить фазу, если вдруг что-то зависло
        objectWillChange.send()
    }

    func signOut() {
        token = nil
        APIClient.shared.authToken = nil
        UserDefaults.standard.removeObject(forKey: "user.token") // Удаляем токен
        
        onboardingDone = false
        needsOnboarding = false
        role = .student
        phase = .auth
    }
    
    // Проверка: кто я и прошел ли я онбординг?
    func checkSession() async {
        do {
            let me = try await APIClient.shared.me()
            self.onboardingDone = me.onboarding_done
            self.needsOnboarding = !me.onboarding_done
            if let r = UserRole(rawValue: me.role) { self.role = r }
            print("Session valid. Onboarding done: \(me.onboarding_done)")
            self.phase = .main
        } catch {
            print("Session invalid: \(error)")
            self.signOut()
        }
    }
}
