import Foundation
import Combine
import LocalAuthentication
import Security

/// 解锁系统：Face ID / Touch ID、6 位 PIN、3×3 图案、假密码（诱饵相册）、后台自动锁定。
@MainActor
final class AppLockManager: ObservableObject {
    enum UnlockMethod: String, CaseIterable, Codable { case biometric, pin, pattern }

    @Published private(set) var isUnlocked = false
    @Published private(set) var isDecoy = false
    @Published private(set) var needsSetup = false
    @Published var method: UnlockMethod = .biometric
    @Published var errorMessage: String?

    private var backgroundDate: Date?
    private let lockDelay: TimeInterval = 30

    init() {
        needsSetup = storedValue(for: "pin").isEmpty && storedValue(for: "pattern").isEmpty
    }

    // MARK: - 首次设置

    /// 首次启动：设置 6 位 PIN 后直接解锁进入。
    func completeSetup(pin: String) {
        guard pin.count == 6 else { errorMessage = "请输入 6 位 PIN"; return }
        setPIN(pin)
        needsSetup = false
        errorMessage = nil
        completeUnlock(decoy: false)
    }

    /// 设置图案（设置页/首次设置用）。
    func completePatternSetup(_ pattern: [Int]) {
        guard pattern.count >= 4 else { errorMessage = "图案至少连接 4 个点"; return }
        setPattern(pattern)
        if storedValue(for: "pin").isEmpty && !needsSetup {
            // 有图案即可解锁
        }
        needsSetup = storedValue(for: "pin").isEmpty && storedValue(for: "pattern").isEmpty
    }

    // MARK: - 解锁

    func unlockWithBiometrics() async {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            errorMessage = "设备暂不支持生物识别，请用 PIN 或图案解锁"
            return
        }
        do {
            let success = try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "解锁私密相册")
            if success { completeUnlock(decoy: false) }
        } catch {
            errorMessage = "验证未通过，请使用 PIN 或图案解锁"
        }
    }

    func unlock(pin: String) {
        guard pin.count == 6 else { errorMessage = "请输入 6 位 PIN"; return }
        if secureCompare(pin, storedValue(for: "pin")) { completeUnlock(decoy: false) }
        else if secureCompare(pin, storedValue(for: "decoy")) { completeUnlock(decoy: true) }
        else { errorMessage = "PIN 不正确" }
    }

    func unlock(pattern: [Int]) {
        guard pattern.count >= 4 else { errorMessage = "图案至少连接 4 个点"; return }
        let value = pattern.map(String.init).joined(separator: ".")
        if secureCompare(value, storedValue(for: "pattern")) { completeUnlock(decoy: false) }
        else if secureCompare(value, storedValue(for: "decoyPattern")) { completeUnlock(decoy: true) }
        else { errorMessage = "图案不正确" }
    }

    // MARK: - 设置

    func setPIN(_ pin: String) { save(pin, for: "pin") }
    func setDecoyPIN(_ pin: String) { save(pin, for: "decoy") }
    func setPattern(_ pattern: [Int]) { save(pattern.map(String.init).joined(separator: "."), for: "pattern") }
    func setDecoyPattern(_ pattern: [Int]) { save(pattern.map(String.init).joined(separator: "."), for: "decoyPattern") }
    func hasPIN() -> Bool { !storedValue(for: "pin").isEmpty }
    func hasDecoyPIN() -> Bool { !storedValue(for: "decoy").isEmpty }
    func hasPattern() -> Bool { !storedValue(for: "pattern").isEmpty }

    // MARK: - 自动锁定

    func sceneDidEnterBackground() { backgroundDate = Date() }
    func sceneDidBecomeActive() {
        if let date = backgroundDate, Date().timeIntervalSince(date) >= lockDelay { lock() }
        backgroundDate = nil
    }
    func lock() {
        isUnlocked = false
        isDecoy = false
        errorMessage = nil
        VaultStore.shared.setDecoy(false)
    }

    // MARK: - 私有

    private func completeUnlock(decoy: Bool) {
        isDecoy = decoy
        isUnlocked = true
        errorMessage = nil
        VaultStore.shared.setDecoy(decoy)
    }

    private func secureCompare(_ lhs: String, _ rhs: String) -> Bool { !rhs.isEmpty && lhs == rhs }

    private func save(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "VaultCam.\(key)",
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    private func storedValue(for key: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "VaultCam.\(key)",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }
}
