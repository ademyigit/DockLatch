import DockLatchCore
import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case english
    case turkish
    case simplifiedChinese
    case french

    var id: String { rawValue }

    enum Resolved: Sendable {
        case english
        case turkish
        case simplifiedChinese
        case french
    }

    var resolved: Resolved {
        switch self {
        case .english:
            return .english
        case .turkish:
            return .turkish
        case .simplifiedChinese:
            return .simplifiedChinese
        case .french:
            return .french
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            if preferred.hasPrefix("tr") {
                return .turkish
            }
            if preferred.hasPrefix("zh") {
                return .simplifiedChinese
            }
            if preferred.hasPrefix("fr") {
                return .french
            }
            return .english
        }
    }
}

struct AppStrings: Sendable {
    let lang: AppLanguage.Resolved

    init(language: AppLanguage) {
        self.lang = language.resolved
    }

    private func localized(en: String, tr: String, zh: String, fr: String) -> String {
        switch lang {
        case .english: return en
        case .turkish: return tr
        case .simplifiedChinese: return zh
        case .french: return fr
        }
    }

    var appName: String { "DockLatch" }

    var statusLockedPrefix: String {
        localized(en: "Locked:", tr: "Kilitli:", zh: "已锁定：", fr: "Verrouillé :")
    }

    var statusPaused: String {
        localized(en: "Paused", tr: "Duraklatıldı", zh: "已暂停", fr: "En pause")
    }

    var statusPermissionNeeded: String {
        localized(en: "Permission Required", tr: "İzin Gerekli", zh: "需要权限", fr: "Autorisation requise")
    }

    var statusSingleDisplay: String {
        localized(en: "Single display detected", tr: "Tek ekran algılandı", zh: "检测到单个显示器", fr: "Un seul écran détecté")
    }

    var permissionTitle: String {
        localized(
            en: "Accessibility Permission Required",
            tr: "Erişilebilirlik İzni Gerekli",
            zh: "需要辅助功能权限",
            fr: "Autorisation d’accessibilité requise"
        )
    }

    var permissionBody: String {
        localized(
            en: "To stop the Dock from moving, enable DockLatch in System Settings → Privacy & Security → Device Control and Data Access (or Accessibility). On macOS 27+, allow all required items and click \"Allow System & App Protection Override\" — DockLatch still never accesses photos, files, or other apps.",
            tr: "Dock'un kaymasını engellemek için Sistem Ayarları → Gizlilik ve Güvenlik → Aygıt Denetimi ve Veri Erişimi (veya Erişilebilirlik) altından DockLatch'e izin verin. macOS 27+'ta gerekli maddeleri onaylayıp \"Allow System & App Protection Override\" seçilmelidir — DockLatch fotoğraf, dosya veya diğer uygulamalara asla erişmez.",
            zh: "为防止 Dock 跑到其他屏幕，请在 系统设置 → 隐私与安全性 → 设备控制与数据访问（或 辅助功能）中允许 DockLatch。在 macOS 27+ 上需要勾选所需选项并点击“允许系统和应用保护覆盖”——DockLatch 仍绝不会访问您的照片、文件或其他应用。",
            fr: "Pour empêcher le Dock de changer d’écran, activez DockLatch dans Réglages Système → Confidentialité et sécurité → Contrôle de l’appareil et accès aux données (ou Accessibilité). Sur macOS 27+, validez les éléments requis puis cliquez sur « Allow System & App Protection Override » — DockLatch n’accède jamais à vos photos, fichiers ou autres apps."
        )
    }

    var grantPermissionButton: String {
        localized(en: "Request Access", tr: "İzin İste", zh: "请求权限", fr: "Demander l’accès")
    }

    var openSettingsButton: String {
        localized(en: "Open Settings", tr: "Sistem Ayarlarını Aç", zh: "打开系统设置", fr: "Ouvrir les Réglages")
    }

    var retryButton: String {
        localized(en: "Retry", tr: "Tekrar Dene", zh: "重试", fr: "Réessayer")
    }

    var eventTapBlockedTitle: String {
        localized(
            en: "Edge Guard Could Not Start",
            tr: "Kenar Koruyucu Başlatılamadı",
            zh: "无法启动边缘保护",
            fr: "Impossible de démarrer le garde-bord"
        )
    }

    var eventTapBlockedBody: String {
        localized(
            en: "macOS blocked the pointer Event Tap. In System Settings → Privacy & Security → Device Control and Data Access, allow all required items and click \"Allow System & App Protection Override\" (scoping only to Dock.app blocks CGEventTap).",
            tr: "macOS fare Event Tap erişimini engelledi. Sistem Ayarları → Gizlilik ve Güvenlik → Aygıt Denetimi ve Veri Erişimi altında gerekli maddeleri onaylayıp \"Allow System & App Protection Override\" seçin (yalnızca Dock.app ile sınırlamak CGEventTap'i engeller).",
            zh: "macOS 阻止了指针 Event Tap。请在 系统设置 → 隐私与安全性 → 设备控制与数据访问 中勾选所需项并点击“允许系统和应用保护覆盖”（仅限 Dock.app 会阻止 CGEventTap）。",
            fr: "macOS a bloqué l’Event Tap du pointeur. Dans Réglages Système → Confidentialité et sécurité → Contrôle de l’appareil et accès aux données, validez les éléments requis puis cliquez sur « Allow System & App Protection Override » (limiter à Dock.app bloque CGEventTap)."
        )
    }

    var separateSpacesWarningTitle: String {
        localized(
            en: "\"Displays have separate Spaces\" is off",
            tr: "\"Ekranlar ayrı Alanlara sahip\" kapalı",
            zh: "“显示器具有单独的空间”已关闭",
            fr: "« Les écrans disposent d’espaces distincts » désactivé"
        )
    }

    var separateSpacesWarningBody: String {
        localized(
            en: "While disabled, macOS keeps the Dock on the Primary Display only. Enable it in System Settings → Desktop & Dock → Mission Control to lock to a secondary display.",
            tr: "Bu ayar kapalıyken macOS Dock'u yalnızca Ana Ekranda tutar. İkincil bir ekrana kilitlemek için Sistem Ayarları → Masaüstü ve Dock → Mission Control altından bu ayarı açın.",
            zh: "关闭此项时，macOS 仅在主显示器上显示 Dock。如需锁定到副屏，请在 系统设置 → 桌面与程序坞 → 调度中心 中开启此选项。",
            fr: "Lorsque cette option est désactivée, macOS garde le Dock uniquement sur l’écran principal. Activez-la dans Réglages Système → Bureau et Dock → Mission Control pour verrouiller le Dock sur un écran secondaire."
        )
    }

    func waitingForDisplay(_ name: String) -> String {
        localized(
            en: "Waiting for reconnect: \(name)",
            tr: "Bağlantı bekleniyor: \(name)",
            zh: "等待重新连接：\(name)",
            fr: "En attente de reconnexion : \(name)"
        )
    }

    var obstructedEdgeWarning: String {
        localized(
            en: "The Dock edge of the selected display is completely bordered by another display; macOS may not place the Dock there.",
            tr: "Seçili ekranın Dock kenarı başka bir ekranla tamamen kapalı; macOS Dock'u bu kenara yerleştiremeyebilir.",
            zh: "所选显示器的 Dock 边缘完全与另一台显示器相邻，macOS 可能无法将 Dock 放置在该边缘。",
            fr: "Le bord du Dock de l’écran sélectionné est entièrement adjacent à un autre écran ; macOS risque de ne pas pouvoir y placer le Dock."
        )
    }

    var displaysSectionTitle: String {
        localized(en: "Displays", tr: "Ekranlar", zh: "显示器", fr: "Écrans")
    }

    var displayMapHint: String {
        localized(
            en: "Click a display to lock the Dock there",
            tr: "Dock'u kilitlemek istediğiniz ekrana tıklayın",
            zh: "点击显示器以锁定 Dock",
            fr: "Cliquez sur un écran pour y verrouiller le Dock"
        )
    }

    var mainBadge: String {
        localized(en: "Main", tr: "Ana", zh: "主屏", fr: "Principal")
    }

    var dockHereBadge: String { "Dock" }

    var lockedBadge: String {
        localized(en: "Locked", tr: "Kilitli", zh: "已锁定", fr: "Verrouillé")
    }

    var bringDockNowButton: String {
        localized(
            en: "Move Dock to Locked Display",
            tr: "Dock'u Kilitli Ekrana Getir",
            zh: "将 Dock 移至锁定显示器",
            fr: "Déplacer le Dock vers l’écran verrouillé"
        )
    }

    var settingsSectionTitle: String {
        localized(en: "Settings", tr: "Ayarlar", zh: "设置", fr: "Réglages")
    }

    var protectionModeLabel: String {
        localized(en: "Protection Mode", tr: "Koruma Modu", zh: "保护模式", fr: "Mode de protection")
    }

    var modeHybrid: String {
        localized(en: "Hybrid (Recommended)", tr: "Hibrit (Önerilen)", zh: "混合模式（推荐）", fr: "Hybride (Recommandé)")
    }

    var modeReactive: String {
        localized(en: "Reactive Only", tr: "Sadece Geri Çekme", zh: "仅自动拉回", fr: "Réactif uniquement")
    }

    var guardThicknessLabel: String {
        localized(en: "Edge Buffer", tr: "Kenar Hassasiyeti", zh: "边缘缓冲", fr: "Marge de bord")
    }

    var bypassKeyLabel: String {
        localized(en: "Temporary Bypass Key", tr: "Geçici İzin Tuşu", zh: "临时放行按键", fr: "Touche de contournement")
    }

    var bypassKeyHint: String {
        localized(
            en: "Hold this key while pushing an edge to temporarily move the Dock.",
            tr: "Bu tuşa basılı tutarken Dock'u başka ekrana çekebilirsiniz.",
            zh: "按住此键并推向屏幕边缘即可临时移动 Dock。",
            fr: "Maintenez cette touche contre un bord pour déplacer temporairement le Dock."
        )
    }

    func bypassModifierLabel(_ modifier: BypassModifier) -> String {
        switch modifier {
        case .none:
            return localized(en: "Off", tr: "Kapalı", zh: "关闭", fr: "Désactivée")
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
        localized(
            en: "Global shortcut (⌃⌥L toggle lock)",
            tr: "Global kısayol (⌃⌥L ile kilitle/aç)",
            zh: "全局快捷键（⌃⌥L 切换锁定）",
            fr: "Raccourci global (⌃⌥L verrouiller/déverrouiller)"
        )
    }

    var languageLabel: String {
        localized(en: "Language", tr: "Dil / Language", zh: "语言 / Language", fr: "Langue")
    }

    func languageOptionLabel(_ language: AppLanguage) -> String {
        switch language {
        case .system:
            return localized(en: "System", tr: "Sistem", zh: "跟随系统", fr: "Système")
        case .english:
            return "English"
        case .turkish:
            return "Türkçe"
        case .simplifiedChinese:
            return "简体中文"
        case .french:
            return "Français"
        }
    }

    var launchAtLoginLabel: String {
        localized(en: "Launch at login", tr: "Oturum açıldığında başlat", zh: "登录时启动", fr: "Ouvrir au démarrage")
    }

    var loginApprovalNeeded: String {
        localized(
            en: "Approval needed in System Settings",
            tr: "Sistem Ayarları'nda onay gerekli",
            zh: "需要在系统设置中批准",
            fr: "Validation requise dans Réglages Système"
        )
    }

    var checkForUpdatesButton: String {
        localized(en: "Check for Updates", tr: "Güncellemeler", zh: "检查更新", fr: "Mises à jour")
    }

    var checkForUpdatesTooltip: String {
        localized(
            en: "Opens GitHub Releases in your browser (DockLatch makes zero network calls)",
            tr: "Tarayıcınızda GitHub Releases sayfasını açar (DockLatch sıfır ağ çağrısı yapar)",
            zh: "在浏览器中打开 GitHub Releases（DockLatch 不进行任何网络请求）",
            fr: "Ouvre GitHub Releases dans votre navigateur (aucune requête réseau depuis DockLatch)"
        )
    }

    var quitButton: String {
        localized(en: "Quit", tr: "Çıkış", zh: "退出", fr: "Quitter")
    }

    func orientationLabel(_ orientation: DockOrientation) -> String {
        switch orientation {
        case .bottom:
            return localized(en: "Bottom", tr: "Alt", zh: "底部", fr: "Bas")
        case .left:
            return localized(en: "Left", tr: "Sol", zh: "左侧", fr: "Gauche")
        case .right:
            return localized(en: "Right", tr: "Sağ", zh: "右侧", fr: "Droite")
        }
    }
}
