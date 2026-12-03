import DockLatchCore
import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case turkish
    case english

    var id: String { rawValue }

    var resolvedIsTurkish: Bool {
        switch self {
        case .turkish:
            return true
        case .english:
            return false
        case .system:
            return Locale.preferredLanguages.first?.lowercased().hasPrefix("tr") ?? false
        }
    }
}

struct AppStrings: Sendable {
    let isTurkish: Bool

    init(language: AppLanguage) {
        self.isTurkish = language.resolvedIsTurkish
    }

    var appName: String { "DockLatch" }

    var statusLockedPrefix: String { isTurkish ? "Kilitli:" : "Locked:" }
    var statusPaused: String { isTurkish ? "Duraklatıldı" : "Paused" }
    var statusPermissionNeeded: String { isTurkish ? "İzin Gerekli" : "Permission Required" }
    var statusSingleDisplay: String { isTurkish ? "Tek ekran algılandı" : "Single display detected" }

    var permissionTitle: String {
        isTurkish
            ? "Erişilebilirlik İzni Gerekli"
            : "Accessibility Permission Required"
    }

    var permissionBody: String {
        isTurkish
            ? "Dock'un kaymasını engellemek için Sistem Ayarları → Gizlilik ve Güvenlik → Aygıt Denetimi ve Veri Erişimi (veya Erişilebilirlik) altından DockLatch'e izin verin."
            : "To stop the Dock from moving, enable DockLatch in System Settings → Privacy & Security → Device Control and Data Access (or Accessibility)."
    }

    var grantPermissionButton: String { isTurkish ? "İzin İste" : "Request Access" }
    var openSettingsButton: String { isTurkish ? "Sistem Ayarlarını Aç" : "Open Settings" }

    var separateSpacesWarningTitle: String {
        isTurkish
            ? "\"Ekranlar ayrı Alanlara sahip\" kapalı"
            : "\"Displays have separate Spaces\" is off"
    }

    var separateSpacesWarningBody: String {
        isTurkish
            ? "Bu ayar kapalıyken macOS Dock'u yalnızca Ana Ekranda tutar. İkincil bir ekrana kilitlemek için Sistem Ayarları → Masaüstü ve Dock → Mission Control altından bu ayarı açın."
            : "While disabled, macOS keeps the Dock on the Primary Display only. Enable it in System Settings → Desktop & Dock → Mission Control to lock to a secondary display."
    }

    func waitingForDisplay(_ name: String) -> String {
        isTurkish
            ? "Bağlantı bekleniyor: \(name)"
            : "Waiting for reconnect: \(name)"
    }

    var obstructedEdgeWarning: String {
        isTurkish
            ? "Seçili ekranın Dock kenarı başka bir ekranla tamamen kapalı; macOS Dock'u bu kenara yerleştiremeyebilir."
            : "The Dock edge of the selected display is completely bordered by another display; macOS may not place the Dock there."
    }

    var displaysSectionTitle: String { isTurkish ? "Ekranlar" : "Displays" }
    var displayMapHint: String {
        isTurkish
            ? "Dock'u kilitlemek istediğiniz ekrana tıklayın"
            : "Click a display to lock the Dock there"
    }

    var mainBadge: String { isTurkish ? "Ana" : "Main" }
    var dockHereBadge: String { "Dock" }
    var lockedBadge: String { isTurkish ? "Kilitli" : "Locked" }

    var bringDockNowButton: String {
        isTurkish ? "Dock'u Kilitli Ekrana Getir" : "Move Dock to Locked Display"
    }

    var settingsSectionTitle: String { isTurkish ? "Ayarlar" : "Settings" }

    var protectionModeLabel: String { isTurkish ? "Koruma Modu" : "Protection Mode" }
    var modeHybrid: String { isTurkish ? "Hibrit (Önerilen)" : "Hybrid (Recommended)" }
    var modeReactive: String { isTurkish ? "Sadece Geri Çekme" : "Reactive Only" }

    var guardThicknessLabel: String { isTurkish ? "Kenar Hassasiyeti" : "Edge Buffer" }

    var bypassKeyLabel: String { isTurkish ? "Geçici İzin Tuşu" : "Temporary Bypass Key" }
    var bypassKeyHint: String {
        isTurkish
            ? "Bu tuşa basılı tutarken Dock'u başka ekrana çekebilirsiniz."
            : "Hold this key while pushing an edge to temporarily move the Dock."
    }

    func bypassModifierLabel(_ modifier: BypassModifier) -> String {
        switch modifier {
        case .none:
            return isTurkish ? "Kapalı" : "Off"
        case .option:
            return "⌥ Option"
        case .control:
            return "⌃ Control"
        case .shift:
            return "⇧ Shift"
        case .command:
            return "⌘ Command"
        }
    }

    var globalHotKeyLabel: String {
        isTurkish ? "Global kısayol (⌃⌥L ile kilitle/aç)" : "Global shortcut (⌃⌥L toggle lock)"
    }

    var languageLabel: String { isTurkish ? "Dil / Language" : "Language" }
    func languageOptionLabel(_ lang: AppLanguage) -> String {
        switch lang {
        case .system: return isTurkish ? "Sistem" : "System"
        case .turkish: return "Türkçe"
        case .english: return "English"
        }
    }

    var launchAtLoginLabel: String { isTurkish ? "Oturum açıldığında başlat" : "Launch at login" }
    var loginApprovalNeeded: String {
        isTurkish ? "Sistem Ayarları'nda onay gerekli" : "Approval needed in System Settings"
    }

    var quitButton: String { isTurkish ? "Çıkış" : "Quit" }

    func orientationLabel(_ orientation: DockOrientation) -> String {
        switch orientation {
        case .bottom: return isTurkish ? "Alt" : "Bottom"
        case .left: return isTurkish ? "Sol" : "Left"
        case .right: return isTurkish ? "Sağ" : "Right"
        }
    }
}
