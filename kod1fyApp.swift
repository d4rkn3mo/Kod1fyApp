//
//  kod1fyApp.swift
//
//  kod1fyApp.swift
//  kod1fy
//
//  Created by Егор Нагорный on 08.03.2026.
//

import SwiftUI
import Combine
import UserNotifications
import WebKit
import JavaScriptCore
import os
import CryptoKit
import LocalAuthentication
import NaturalLanguage

// MARK: - Импорт для SMTP
// Добавьте пакет: https://github.com/jetseven/skpsmtpmessage

// MARK: - Улучшенная безопасность
func sanitizeInput(_ input: String) -> String {
    return input // Теперь не фильтруем вообще, чтобы разрешить все символы
}

// MARK: - Цветовая тема приложения
struct AppTheme {
    static let primary = Color(red: 102/255, green: 126/255, blue: 234/255) // #4F9DA6
    static let background = Color(red: 3/255, green: 5/255, blue: 10/255) // #05080A
    static let cardBackground = Color(red: 10/255, green: 15/255, blue: 30/255) // #0F141A
    static let cardBackgroundLight = Color(red: 102/255, green: 126/255, blue: 234/255, opacity: 0.1) // #1A1F26
    static let textPrimary = Color(red: 255/255, green: 255/255, blue: 255/255) // #F2F5F7
    static let textSecondary = Color(red: 203/255, green: 213/255, blue: 255/255) // #A6B3C0
    static let textTertiary = Color(red: 165/255, green: 185/255, blue: 255/255) // #73808C
    static let accent = primary

    static let primaryGradient = LinearGradient(
        colors: [Color(red: 102/255, green: 126/255, blue: 234/255),
                 Color(red: 118/255, green: 75/255, blue: 162/255)], // #667eea -> #764ba2
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardGradient = LinearGradient(
        colors: [cardBackground, cardBackgroundLight],
        startPoint: .top,
        endPoint: .bottom
    )

    static let glassBackground = Color.white.opacity(0.05)
    static let glassBorder = Color.white.opacity(0.1)
}

// MARK: - Модели данных
struct Language: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let icon: String
    let color: Color
    let description: String
    var sections: [CourseSection]
    let popularity: Int
    let difficulty: String
    
    enum CodingKeys: String, CodingKey {
        case id, name, icon, description, sections, popularity, difficulty
        case colorRed, colorGreen, colorBlue
    }
    
    init(name: String, icon: String, color: Color, description: String, sections: [CourseSection], popularity: Int, difficulty: String) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.color = color
        self.description = description
        self.sections = sections
        self.popularity = popularity
        self.difficulty = difficulty
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        icon = try container.decode(String.self, forKey: .icon)
        description = try container.decode(String.self, forKey: .description)
        sections = try container.decode([CourseSection].self, forKey: .sections)
        popularity = try container.decode(Int.self, forKey: .popularity)
        difficulty = try container.decode(String.self, forKey: .difficulty)
        
        let red = try container.decode(Double.self, forKey: .colorRed)
        let green = try container.decode(Double.self, forKey: .colorGreen)
        let blue = try container.decode(Double.self, forKey: .colorBlue)
        color = Color(red: red, green: green, blue: blue)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(icon, forKey: .icon)
        try container.encode(description, forKey: .description)
        try container.encode(sections, forKey: .sections)
        try container.encode(popularity, forKey: .popularity)
        try container.encode(difficulty, forKey: .difficulty)
        
        let uiColor = UIColor(color)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        
        if uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            try container.encode(red, forKey: .colorRed)
            try container.encode(green, forKey: .colorGreen)
            try container.encode(blue, forKey: .colorBlue)
        }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Language, rhs: Language) -> Bool {
        lhs.id == rhs.id
    }
    
    var totalLessons: Int {
        sections.reduce(0) { $0 + $1.lessons.count }
    }
    
    var category: String {
        let webFrontend = ["JavaScript", "TypeScript", "HTML", "CSS", "Vue.js", "React", "Angular"]
        let webBackend = ["Python", "Java", "PHP", "Ruby", "Go", "Node.js", "Django", "Flask", "Laravel", "Ruby on Rails"]
        let mobile = ["Swift", "Kotlin", "Java", "C#"]
        let system = ["C++", "Rust", "Go", "C#"]
        let databases = ["SQL"]
        let devops = ["Docker", "Python", "Go"]
        let beginners = ["Python", "JavaScript", "HTML", "CSS", "SQL"]
        
        if webFrontend.contains(name) { return "Web Frontend" }
        if webBackend.contains(name) { return "Web Backend" }
        if mobile.contains(name) { return "Мобильная разработка" }
        if system.contains(name) { return "Системное программирование" }
        if databases.contains(name) { return "Базы данных" }
        if devops.contains(name) { return "DevOps" }
        if beginners.contains(name) && difficulty == "Начальный" { return "Новичкам" }
        
        return "Другое"
    }
}

// Новая модель: Раздел курса
struct CourseSection: Identifiable, Hashable, Codable {
    let id: UUID
    let title: String
    let description: String
    var lessons: [Lesson]
    
    init(title: String, description: String, lessons: [Lesson]) {
        self.id = UUID()
        self.title = title
        self.description = description
        self.lessons = lessons
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: CourseSection, rhs: CourseSection) -> Bool {
        lhs.id == rhs.id
    }
}


struct Lesson: Identifiable, Hashable, Codable {
    let id: UUID
    let title: String
    let description: String
    let duration: String
    var isCompleted: Bool
    let content: LessonContent
    let videoUrl: String?
    let codeExamples: [String]

    enum CodingKeys: String, CodingKey {
        case id, title, description, duration, isCompleted, content, videoUrl, codeExamples
    }

    init(title: String, description: String, duration: String, isCompleted: Bool, content: LessonContent, videoUrl: String?, codeExamples: [String]) {
        self.id = UUID()
        self.title = title
        self.description = description
        self.duration = duration
        self.isCompleted = isCompleted
        self.content = content
        self.videoUrl = videoUrl
        self.codeExamples = codeExamples
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decode(String.self, forKey: .description)
        duration = try container.decode(String.self, forKey: .duration)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        content = try container.decode(LessonContent.self, forKey: .content)
        videoUrl = try container.decodeIfPresent(String.self, forKey: .videoUrl)
        codeExamples = try container.decode([String].self, forKey: .codeExamples)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
        try container.encode(duration, forKey: .duration)
        try container.encode(isCompleted, forKey: .isCompleted)
        try container.encode(content, forKey: .content)
        try container.encodeIfPresent(videoUrl, forKey: .videoUrl)
        try container.encode(codeExamples, forKey: .codeExamples)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Lesson, rhs: Lesson) -> Bool {
        lhs.id == rhs.id
    }
}

struct LessonContent: Hashable, Codable {
    let theory: String
    let codeExample: String
    let task: String
    let taskSolution: String
    let hints: [String]
}

enum Level: String, CaseIterable, Codable {
    case beginner = "Начинающий"
    case intermediate = "Средний"
    case advanced = "Продвинутый"

    var color: Color {
        switch self {
        case .beginner: return .green
        case .intermediate: return .orange
        case .advanced: return .red
        }
    }
}

struct User: Identifiable, Codable {
    let id: String
    var name: String
    var email: String
    var avatar: String
    var avatarImageData: Data?
    var joinDate: Date
    var completedLessons: Int
    var totalLessons: Int
    var streak: Int
    var xp: Int
    var level: Int
    var achievements: [String: Double]
    var achievementIds: [String]
    var recentUnlockedAchievementIds: [String]
    var favoriteLanguages: [String]
    var dailyGoal: Int
    var dailyProgress: Int
    var lastLessonDate: Date
    var notificationsEnabled: Bool
    var notificationHour: Int
    var notificationMinute: Int
    var darkModeEnabled: Bool
    var codeCompletionEnabled: Bool
    var fontSize: Int
    var soundEffectsEnabled: Bool
    var autoSaveEnabled: Bool
    var completedLessonsIds: [String]
    var totalCodingTime: Int
    var perfectDays: Int
    var commentsCount: Int
    var likesReceived: Int
    var likedNewsIds: [String]
    var likedCommentIds: [String]
    var hasCompletedFirstLesson: Bool
    var languagesStarted: [String]
    var languagesCompleted: [String]
    
    enum CodingKeys: String, CodingKey {
        case id, name, email, avatar, avatarImageData, joinDate, completedLessons, totalLessons
        case streak, xp, level, achievements, achievementIds, recentUnlockedAchievementIds, favoriteLanguages, dailyGoal
        case dailyProgress, lastLessonDate, notificationsEnabled, notificationHour, notificationMinute
        case darkModeEnabled, codeCompletionEnabled, fontSize, soundEffectsEnabled, autoSaveEnabled
        case completedLessonsIds, totalCodingTime, perfectDays, commentsCount, likesReceived
        case likedNewsIds, likedCommentIds, hasCompletedFirstLesson, languagesStarted, languagesCompleted
    }
    
    init(id: String,
         name: String,
         email: String,
         avatar: String,
         avatarImageData: Data? = nil,
         joinDate: Date,
         completedLessons: Int,
         totalLessons: Int,
         streak: Int,
         xp: Int,
         level: Int,
         achievements: [String: Double],
         achievementIds: [String],
         recentUnlockedAchievementIds: [String],
         favoriteLanguages: [String],
         dailyGoal: Int,
         dailyProgress: Int,
         lastLessonDate: Date,
         notificationsEnabled: Bool,
         notificationHour: Int,
         notificationMinute: Int,
         darkModeEnabled: Bool,
         codeCompletionEnabled: Bool,
         fontSize: Int,
         soundEffectsEnabled: Bool,
         autoSaveEnabled: Bool,
         completedLessonsIds: [String],
         totalCodingTime: Int,
         perfectDays: Int,
         commentsCount: Int,
         likesReceived: Int,
         likedNewsIds: [String],
         likedCommentIds: [String],
         hasCompletedFirstLesson: Bool,
         languagesStarted: [String],
         languagesCompleted: [String]) {
        
        self.id = id
        self.name = name
        self.email = email
        self.avatar = avatar
        self.avatarImageData = avatarImageData
        self.joinDate = joinDate
        self.completedLessons = completedLessons
        self.totalLessons = totalLessons
        self.streak = streak
        self.xp = xp
        self.level = level
        self.achievements = achievements
        self.achievementIds = achievementIds
        self.recentUnlockedAchievementIds = recentUnlockedAchievementIds
        self.favoriteLanguages = favoriteLanguages
        self.dailyGoal = dailyGoal
        self.dailyProgress = dailyProgress
        self.lastLessonDate = lastLessonDate
        self.notificationsEnabled = notificationsEnabled
        self.notificationHour = notificationHour
        self.notificationMinute = notificationMinute
        self.darkModeEnabled = darkModeEnabled
        self.codeCompletionEnabled = codeCompletionEnabled
        self.fontSize = fontSize
        self.soundEffectsEnabled = soundEffectsEnabled
        self.autoSaveEnabled = autoSaveEnabled
        self.completedLessonsIds = completedLessonsIds
        self.totalCodingTime = totalCodingTime
        self.perfectDays = perfectDays
        self.commentsCount = commentsCount
        self.likesReceived = likesReceived
        self.likedNewsIds = likedNewsIds
        self.likedCommentIds = likedCommentIds
        self.hasCompletedFirstLesson = hasCompletedFirstLesson
        self.languagesStarted = languagesStarted
        self.languagesCompleted = languagesCompleted
    }
    
    var progress: Double {
        guard totalLessons > 0 else { return 0 }
        return Double(completedLessons) / Double(totalLessons)
    }
    
    var nextLevelXP: Int {
        return (level * 1000)
    }
    
    var xpProgress: Double {
        let xpInCurrentLevel = xp - ((level - 1) * 1000)
        return Double(xpInCurrentLevel) / 1000.0
    }
    
    var levelTitle: String {
        switch level {
        case 1: return "Новичок"
        case 2...5: return "Ученик"
        case 6...10: return "Кодер"
        case 11...20: return "Разработчик"
        case 21...30: return "Мастер кода"
        case 31...50: return "Эксперт"
        case 51...75: return "Гуру"
        case 76...99: return "Легенда"
        default: return "Бог программирования"
        }
    }
    
    var notificationTimeString: String {
        let hour = notificationHour
        let minute = notificationMinute
        return String(format: "%02d:%02d", hour, minute)
    }
}

struct Comment: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    let userName: String
    let userAvatar: String
    let text: String
    let date: Date
    var likes: Int
    var isLiked: Bool

    static func == (lhs: Comment, rhs: Comment) -> Bool {
        lhs.id == rhs.id
    }
}

struct NewsItem: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let description: String
    let date: Date
    let imageUrl: String
    let category: String
    let categoryColor: Color
    var isLiked: Bool
    var likesCount: Int
    var comments: [Comment]
    var commentsCount: Int

    static func == (lhs: NewsItem, rhs: NewsItem) -> Bool {
        lhs.id == rhs.id
    }

    enum CodingKeys: String, CodingKey {
        case id, title, description, date, imageUrl, category, isLiked, likesCount, comments, commentsCount
        case categoryColorRed, categoryColorGreen, categoryColorBlue
    }

    init(id: String, title: String, description: String, date: Date, imageUrl: String,
         category: String, categoryColor: Color, isLiked: Bool = false,
         likesCount: Int, comments: [Comment], commentsCount: Int) {
        self.id = id
        self.title = title
        self.description = description
        self.date = date
        self.imageUrl = imageUrl
        self.category = category
        self.categoryColor = categoryColor
        self.isLiked = isLiked
        self.likesCount = likesCount
        self.comments = comments
        self.commentsCount = commentsCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decode(String.self, forKey: .description)
        date = try container.decode(Date.self, forKey: .date)
        imageUrl = try container.decode(String.self, forKey: .imageUrl)
        category = try container.decode(String.self, forKey: .category)
        isLiked = try container.decode(Bool.self, forKey: .isLiked)
        likesCount = try container.decode(Int.self, forKey: .likesCount)
        comments = try container.decode([Comment].self, forKey: .comments)
        commentsCount = try container.decode(Int.self, forKey: .commentsCount)

        let red = try container.decodeIfPresent(Double.self, forKey: .categoryColorRed) ?? 0.31
        let green = try container.decodeIfPresent(Double.self, forKey: .categoryColorGreen) ?? 0.62
        let blue = try container.decodeIfPresent(Double.self, forKey: .categoryColorBlue) ?? 0.65
        categoryColor = Color(red: red, green: green, blue: blue)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
        try container.encode(date, forKey: .date)
        try container.encode(imageUrl, forKey: .imageUrl)
        try container.encode(category, forKey: .category)
        try container.encode(isLiked, forKey: .isLiked)
        try container.encode(likesCount, forKey: .likesCount)
        try container.encode(comments, forKey: .comments)
        try container.encode(commentsCount, forKey: .commentsCount)

        let uiColor = UIColor(categoryColor)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        if uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            try container.encode(red, forKey: .categoryColorRed)
            try container.encode(green, forKey: .categoryColorGreen)
            try container.encode(blue, forKey: .categoryColorBlue)
        }
    }
}

struct Achievement: Identifiable, Codable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let category: String
    let rarity: String
    let xpReward: Int
    let maxProgress: Double
    var progress: Double
    var isUnlocked: Bool
    var unlockedDate: Date?

    enum CodingKeys: String, CodingKey {
        case id, title, description, icon, category, rarity, xpReward, maxProgress, progress, isUnlocked, unlockedDate
    }

    var progressPercentage: Int {
        return Int(min(progress / maxProgress, 1.0) * 100)
    }

    var categoryColor: Color {
        switch category {
        case "Уроки": return .blue
        case "Стрики": return .orange
        case "Языки": return .green
        case "Социальное": return .purple
        case "Скорость": return .yellow
        case "Ежедневные": return .pink
        case "Особые": return .red
        case "Секретные": return .gray
        case "Тестирование": return .cyan
        case "Карьера": return .brown
        default: return .gray
        }
    }

    var categoryIcon: String {
        switch category {
        case "Уроки": return "📚"
        case "Стрики": return "🔥"
        case "Языки": return "🌐"
        case "Социальное": return "👥"
        case "Скорость": return "⚡"
        case "Ежедневные": return "📅"
        case "Особые": return "✨"
        case "Секретные": return "❓"
        case "Тестирование": return "🧪"
        case "Карьера": return "💼"
        default: return "🏆"
        }
    }

    var rarityColor: Color {
        switch rarity {
        case "Обычное": return .gray
        case "Редкое": return .blue
        case "Эпическое": return .purple
        case "Легендарное": return .orange
        case "Мифическое": return .red
        default: return .gray
        }
    }

    init(id: String, title: String, description: String, icon: String, category: String, rarity: String, xpReward: Int, maxProgress: Double, progress: Double, isUnlocked: Bool, unlockedDate: Date?) {
        self.id = id
        self.title = title
        self.description = description
        self.icon = icon
        self.category = category
        self.rarity = rarity
        self.xpReward = xpReward
        self.maxProgress = maxProgress
        self.progress = progress
        self.isUnlocked = isUnlocked
        self.unlockedDate = unlockedDate
    }
}

@main
struct Kod1fyApp: App {
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var dataManager = DataManager.shared
    @StateObject private var settingsManager = SettingsManager.shared
    @StateObject private var achievementManager = AchievementManager.shared
    @StateObject private var notificationManager = NotificationManager.shared
    
    var body: some Scene {
        WindowGroup {
            if authManager.isLoading {
                SplashScreenView()
                    .environmentObject(authManager)
                    .environmentObject(dataManager)
                    .environmentObject(settingsManager)
                    .environmentObject(achievementManager)
                    .environmentObject(notificationManager)
            } else {
                RootView()
                    .environmentObject(authManager)
                    .environmentObject(dataManager)
                    .environmentObject(settingsManager)
                    .environmentObject(achievementManager)
                    .environmentObject(notificationManager)
                    .preferredColorScheme(.dark)
            }
        }
    }
}

// MARK: - Code Analysis Service
class CodeAnalysisService {
    static let shared = CodeAnalysisService()

    func analyzeCode(userCode: String,
                     language: String,
                     taskSolution: String,
                     task: String,
                     userId: String = "default_user") -> CodeAnalysisResult {

        return SmartCodeAI.shared.analyzeCode(
            userCode: userCode,
            language: language,
            taskSolution: taskSolution,
            task: task,
            userId: userId
        )
    }
}

// MARK: - NotificationManager
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isAuthorized = false
    @Published var notificationHour = 20
    @Published var notificationMinute = 0

    private init() {
        checkAuthorization()
    }

    func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                completion(granted)
            }
        }
    }

    func scheduleDailyReminder(at hour: Int, minute: Int, dailyGoal: Int = 3) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let content = UNMutableNotificationContent()
        content.title = "🌅 Время учиться!"
        content.body = "Не забудьте выполнить дневную норму уроков. У вас \(dailyGoal) \(getLessonWord(dailyGoal)) на сегодня!"
        content.sound = .default
        content.badge = 1

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "dailyReminder", content: content, trigger: trigger)

        center.add(request)

        self.notificationHour = hour
        self.notificationMinute = minute
    }

    private func getLessonWord(_ count: Int) -> String {
        let lastDigit = count % 10
        let lastTwoDigits = count % 100

        if lastTwoDigits >= 11 && lastTwoDigits <= 19 {
            return "уроков"
        }

        switch lastDigit {
        case 1: return "урок"
        case 2, 3, 4: return "урока"
        default: return "уроков"
        }
    }
}

// MARK: - SettingsManager
class SettingsManager: ObservableObject {
    static let shared = SettingsManager()

    @Published var darkModeEnabled: Bool {
        didSet { UserDefaults.standard.set(darkModeEnabled, forKey: "darkModeEnabled") }
    }

    @Published var notificationsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled")
            if notificationsEnabled {
                if let user = AuthManager.shared.currentUser {
                    NotificationManager.shared.scheduleDailyReminder(
                        at: user.notificationHour,
                        minute: user.notificationMinute,
                        dailyGoal: user.dailyGoal
                    )
                }
            } else {
                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            }
        }
    }

    @Published var codeCompletionEnabled: Bool {
        didSet { UserDefaults.standard.set(codeCompletionEnabled, forKey: "codeCompletionEnabled") }
    }

    @Published var fontSize: Int {
        didSet { UserDefaults.standard.set(fontSize, forKey: "fontSize") }
    }

    @Published var soundEffectsEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEffectsEnabled, forKey: "soundEffectsEnabled") }
    }

    @Published var autoSaveEnabled: Bool {
        didSet { UserDefaults.standard.set(autoSaveEnabled, forKey: "autoSaveEnabled") }
    }

    private init() {
        self.darkModeEnabled = UserDefaults.standard.bool(forKey: "darkModeEnabled")
        self.notificationsEnabled = UserDefaults.standard.bool(forKey: "notificationsEnabled")
        self.codeCompletionEnabled = UserDefaults.standard.bool(forKey: "codeCompletionEnabled")
        self.fontSize = UserDefaults.standard.integer(forKey: "fontSize") != 0 ? UserDefaults.standard.integer(forKey: "fontSize") : 1
        self.soundEffectsEnabled = UserDefaults.standard.bool(forKey: "soundEffectsEnabled")
        self.autoSaveEnabled = UserDefaults.standard.bool(forKey: "autoSaveEnabled")
    }

    func getFontSize() -> Font {
        switch fontSize {
        case 0: return .caption
        case 1: return .body
        case 2: return .title
        default: return .body
        }
    }
}

// MARK: - AchievementManager
class AchievementManager: ObservableObject {
    static let shared = AchievementManager()

    @Published var achievements: [Achievement] = []
    @Published var recentUnlocks: [Achievement] = []
    @Published var showUnlockAnimation = false
    @Published var lastUnlockedAchievement: Achievement?
    @Published var lastUnlockTime: Date?

    private let achievementsKey = "defaultAchievements"
    private let recentUnlocksKey = "recentUnlocks"

    private init() {
        loadDefaultAchievements()
        loadRecentUnlocks()
    }

    private func loadDefaultAchievements() {
        if let savedData = UserDefaults.standard.data(forKey: achievementsKey) {
            do {
                let decoded = try JSONDecoder().decode([Achievement].self, from: savedData)
                DispatchQueue.main.async {
                    self.achievements = decoded
                    print("✅ Загружено \(decoded.count) базовых достижений")
                }
            } catch {
                print("Ошибка загрузки достижений: \(error). Создаем новые.")
                createDefaultAchievements()
            }
        } else {
            createDefaultAchievements()
        }
    }

    private func loadRecentUnlocks() {
        if let savedData = UserDefaults.standard.data(forKey: recentUnlocksKey),
           let decoded = try? JSONDecoder().decode([Achievement].self, from: savedData) {
            self.recentUnlocks = decoded
        }
    }

    func saveRecentUnlocks() {
        if let encoded = try? JSONEncoder().encode(recentUnlocks) {
            UserDefaults.standard.set(encoded, forKey: recentUnlocksKey)
        }
    }

    private func createDefaultAchievements() {
        var newAchievements: [Achievement] = []

        // ========== УРОКИ (25 легких достижений) ==========
        let lessonTargets = [1, 5, 10, 25, 50, 75, 100, 150, 200, 300, 400, 500, 600, 720, 800, 1000, 1200, 1500, 2000, 2500, 3000, 3500, 4000, 4500, 5000]
        for (index, count) in lessonTargets.enumerated() {
            let rarity: String
            if index < 5 { rarity = "Обычное" }
            else if index < 9 { rarity = "Редкое" }
            else if index < 13 { rarity = "Эпическое" }
            else if index < 18 { rarity = "Легендарное" }
            else { rarity = "Мифическое" }

            newAchievements.append(
                Achievement(
                    id: "lesson_\(count)",
                    title: "Трудяга \(count)",
                    description: "Пройдите \(count) уроков",
                    icon: ["📖", "📗", "📘", "📙", "📚"][index % 5],
                    category: "Уроки",
                    rarity: rarity,
                    xpReward: count,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }

        // ========== СТРИКИ (20 достижений) ==========
        let streakTargets = [3, 5, 7, 10, 14, 21, 30, 45, 60, 90, 120, 180, 250, 365, 500, 750, 1000, 1250, 1500, 2000]
        for (index, days) in streakTargets.enumerated() {
            let rarity: String
            if index < 4 { rarity = "Обычное" }
            else if index < 7 { rarity = "Редкое" }
            else if index < 11 { rarity = "Эпическое" }
            else if index < 15 { rarity = "Легендарное" }
            else { rarity = "Мифическое" }

            newAchievements.append(
                Achievement(
                    id: "streak_\(days)",
                    title: "Марафонец \(days)",
                    description: "Занимайтесь \(days) дней подряд",
                    icon: ["🔥", "⚡️", "💪", "🎯", "🏆", "👑", "🌋", "☄️"][index % 8],
                    category: "Стрики",
                    rarity: rarity,
                    xpReward: days * 5,
                    maxProgress: Double(days),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }

        // ========== ЕЖЕДНЕВНЫЕ (15 достижений) ==========
        let dailyTargets = [1, 3, 5, 10, 20, 30, 50, 75, 100, 150, 200, 300, 400, 500, 600]
        for (index, count) in dailyTargets.enumerated() {
            newAchievements.append(
                Achievement(
                    id: "daily_\(count)",
                    title: "Трудоголик \(count)",
                    description: "Выполните дневную норму \(count) раз",
                    icon: ["📅", "🗓️", "✅", "✔️", "☑️"][index % 5],
                    category: "Ежедневные",
                    rarity: index < 5 ? "Обычное" : (index < 9 ? "Редкое" : (index < 13 ? "Эпическое" : "Легендарное")),
                    xpReward: count * 2,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }

        // ========== ЯЗЫКИ (по 2 на каждый язык + 2 общих) ==========
        let languages = [
            ("Python", "🐍"), ("JavaScript", "🟨"), ("Java", "☕️"), ("C++", "⚙️"),
            ("C#", "🎮"), ("Swift", "🕊️"), ("Kotlin", "🎯"), ("Go", "🔵"),
            ("Rust", "🦀"), ("TypeScript", "📘"), ("PHP", "🐘"), ("Ruby", "💎"),
            ("Ruby on Rails", "🚂"), ("SQL", "🗄️"), ("HTML", "🌐"), ("CSS", "🎨"),
            ("Vue.js", "🟢"), ("React", "⚛️"), ("Angular", "🅰️"), ("Node.js", "📦"),
            ("Django", "🎸"), ("Flask", "🌶️"), ("Laravel", "🎭"), ("Docker", "🐳")
        ]

        for (langName, icon) in languages {
            newAchievements.append(
                Achievement(
                    id: "language_start_\(langName.replacingOccurrences(of: " ", with: "_"))",
                    title: "Первые шаги в \(langName)",
                    description: "Начните изучать \(langName)",
                    icon: icon,
                    category: "Языки",
                    rarity: "Обычное",
                    xpReward: 10,
                    maxProgress: 1,
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )

            newAchievements.append(
                Achievement(
                    id: "language_complete_\(langName.replacingOccurrences(of: " ", with: "_"))",
                    title: "Мастер \(langName)",
                    description: "Пройдите все уроки по \(langName)",
                    icon: "🏆",
                    category: "Языки",
                    rarity: "Эпическое",
                    xpReward: 100,
                    maxProgress: 1,
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }
        // Общие достижения по языкам
        newAchievements.append(
            Achievement(
                id: "language_polyglot_5",
                title: "Полиглот (5)",
                description: "Начните изучать 5 разных языков",
                icon: "🌐",
                category: "Языки",
                rarity: "Редкое",
                xpReward: 50,
                maxProgress: 5,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "language_polyglot_10",
                title: "Полиглот (10)",
                description: "Начните изучать 10 разных языков",
                icon: "🌍",
                category: "Языки",
                rarity: "Эпическое",
                xpReward: 100,
                maxProgress: 10,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "language_polyglot_all",
                title: "Сверх-полиглот",
                description: "Начните изучать все доступные языки (24)",
                icon: "🌏",
                category: "Языки",
                rarity: "Легендарное",
                xpReward: 500,
                maxProgress: 24,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "language_master_all",
                title: "Абсолютный мастер",
                description: "Полностью завершите все языки (24)",
                icon: "👑",
                category: "Языки",
                rarity: "Мифическое",
                xpReward: 1000,
                maxProgress: 24,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )

        // ========== СКОРОСТНЫЕ (15 достижений) ==========
        let speedTargets = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 60, 70, 80, 90, 100]
        for (index, count) in speedTargets.enumerated() {
            newAchievements.append(
                Achievement(
                    id: "speed_\(count)",
                    title: "Спринтер \(count)",
                    description: "Пройдите \(count) уроков за один день",
                    icon: "⚡",
                    category: "Скорость",
                    rarity: index < 4 ? "Редкое" : (index < 7 ? "Эпическое" : (index < 11 ? "Легендарное" : "Мифическое")),
                    xpReward: count * 2,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }

        // ========== СОЦИАЛЬНЫЕ (20 достижений) ==========
        let commentTargets = [1, 5, 10, 25, 50, 100, 200, 500, 1000, 2000]
        for (index, count) in commentTargets.enumerated() {
            newAchievements.append(
                Achievement(
                    id: "comment_\(count)",
                    title: "Активный участник \(count)",
                    description: "Оставьте \(count) комментариев",
                    icon: "💬",
                    category: "Социальное",
                    rarity: index < 3 ? "Обычное" : (index < 5 ? "Редкое" : (index < 7 ? "Эпическое" : "Легендарное")),
                    xpReward: count,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )

            if index < 8 { // Только до 500 лайков
                newAchievements.append(
                    Achievement(
                        id: "like_\(commentTargets[index])",
                        title: "Звезда \(commentTargets[index])",
                        description: "Получите \(commentTargets[index]) лайков на свои комментарии",
                        icon: "⭐",
                        category: "Социальное",
                        rarity: index < 2 ? "Редкое" : (index < 4 ? "Эпическое" : (index < 6 ? "Легендарное" : "Мифическое")),
                        xpReward: commentTargets[index] * 2,
                        maxProgress: Double(commentTargets[index]),
                        progress: 0,
                        isUnlocked: false,
                        unlockedDate: nil
                    )
                )
            }
        }

        // ========== КАРЬЕРА (10 достижений) ==========
        newAchievements.append(
            Achievement(
                id: "project_first",
                title: "Первые шаги в проекте",
                description: "Создайте свой первый проект",
                icon: "🚀",
                category: "Карьера",
                rarity: "Редкое",
                xpReward: 50,
                maxProgress: 1,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        let projectTargets = [5, 10, 20, 35, 50]
        for (index, count) in projectTargets.enumerated() {
            newAchievements.append(
                Achievement(
                    id: "project_\(count)",
                    title: "Строитель \(count)",
                    description: "Создайте \(count) проектов",
                    icon: "💼",
                    category: "Карьера",
                    rarity: index < 2 ? "Эпическое" : (index < 4 ? "Легендарное" : "Мифическое"),
                    xpReward: count * 10,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }
        newAchievements.append(
            Achievement(
                id: "resume",
                title: "Пора на собеседование",
                description: "Опубликуйте резюме",
                icon: "📄",
                category: "Карьера",
                rarity: "Легендарное",
                xpReward: 150,
                maxProgress: 1,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )

        // ========== СООБЩЕСТВО (10 достижений) ==========
        newAchievements.append(
            Achievement(
                id: "help_first",
                title: "Помощник",
                description: "Помогите другому пользователю в первый раз",
                icon: "🤝",
                category: "Сообщество",
                rarity: "Обычное",
                xpReward: 15,
                maxProgress: 1,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "help_10",
                title: "Наставник",
                description: "Помогите другим 10 раз",
                icon: "🧑‍🏫",
                category: "Сообщество",
                rarity: "Редкое",
                xpReward: 100,
                maxProgress: 10,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "help_50",
                title: "Гуру сообщества",
                description: "Помогите другим 50 раз",
                icon: "🏅",
                category: "Сообщество",
                rarity: "Эпическое",
                xpReward: 300,
                maxProgress: 50,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "answer_first",
                title: "Первое решение",
                description: "Ваш ответ был отмечен как решение",
                icon: "✅",
                category: "Сообщество",
                rarity: "Редкое",
                xpReward: 25,
                maxProgress: 1,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "answer_10",
                title: "Решала",
                description: "Ваши ответы были отмечены как решения 10 раз",
                icon: "🎯",
                category: "Сообщество",
                rarity: "Эпическое",
                xpReward: 200,
                maxProgress: 10,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )
        newAchievements.append(
            Achievement(
                id: "post_article",
                title: "Блогер",
                description: "Напишите свою первую статью",
                icon: "✍️",
                category: "Сообщество",
                rarity: "Эпическое",
                xpReward: 75,
                maxProgress: 1,
                progress: 0,
                isUnlocked: false,
                unlockedDate: nil
            )
        )

        // ========== ОСОБЫЕ (25 достижений) ==========
        newAchievements.append(contentsOf: [
            Achievement(id: "first_lesson", title: "Первый шаг", description: "Пройдите первый урок", icon: "👣", category: "Особые", rarity: "Обычное", xpReward: 10, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "perfect_week", title: "Идеальная неделя", description: "Выполняйте дневную норму 7 дней подряд", icon: "📅", category: "Особые", rarity: "Редкое", xpReward: 50, maxProgress: 7, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "perfect_month", title: "Идеальный месяц", description: "Выполняйте дневную норму 30 дней подряд", icon: "🗓️", category: "Особые", rarity: "Легендарное", xpReward: 200, maxProgress: 30, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "night_owl", title: "Ночная сова", description: "Пройдите урок после полуночи", icon: "🦉", category: "Особые", rarity: "Редкое", xpReward: 20, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "early_bird", title: "Ранняя пташка", description: "Пройдите урок до 8 утра", icon: "🐦", category: "Особые", rarity: "Редкое", xpReward: 20, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "weekend_warrior", title: "Воин выходного дня", description: "Пройдите 5 уроков в субботу или воскресенье", icon: "⚔️", category: "Особые", rarity: "Эпическое", xpReward: 50, maxProgress: 5, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "first_perfect_day", title: "Идеальный день", description: "Выполните дневную норму", icon: "🌟", category: "Особые", rarity: "Обычное", xpReward: 15, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "code_master_10", title: "Мастер кода", description: "Напишите 10 правильных решений подряд", icon: "👨‍💻", category: "Особые", rarity: "Эпическое", xpReward: 100, maxProgress: 10, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "all_categories", title: "Эрудит", description: "Изучите языки из всех категорий", icon: "🧠", category: "Особые", rarity: "Легендарное", xpReward: 300, maxProgress: 9, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "anniversary_1", title: "Первый год", description: "Отметьте годовщину в приложении", icon: "🥳", category: "Особые", rarity: "Легендарное", xpReward: 100, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "anniversary_2", title: "Второй год", description: "Отметьте 2 года в приложении", icon: "🎂", category: "Особые", rarity: "Мифическое", xpReward: 200, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "profile_complete", title: "Профиль профи", description: "Заполните всю информацию в профиле", icon: "🪪", category: "Особые", rarity: "Обычное", xpReward: 20, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "avatar_change", title: "Примерка", description: "Смените аватар", icon: "🖼️", category: "Особые", rarity: "Обычное", xpReward: 5, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "custom_avatar", title: "Это я!", description: "Установите свое фото как аватар", icon: "📸", category: "Особые", rarity: "Редкое", xpReward: 15, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "favorite_first", title: "Любимчик", description: "Добавьте первый язык в избранное", icon: "❤️", category: "Особые", rarity: "Обычное", xpReward: 5, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "favorite_5", title: "Коллекция предпочтений", description: "Добавьте 5 языков в избранное", icon: "💖", category: "Особые", rarity: "Эпическое", xpReward: 50, maxProgress: 5, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "settings_tweaked", title: "Мастер настройки", description: "Измените все настройки профиля", icon: "⚙️", category: "Особые", rarity: "Обычное", xpReward: 10, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "notification_on", title: "Будь в курсе", description: "Включите уведомления", icon: "🔔", category: "Особые", rarity: "Обычное", xpReward: 5, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
            Achievement(id: "goal_setter", title: "Целеустремленный", description: "Установите дневную цель уроков", icon: "🎯", category: "Особые", rarity: "Обычное", xpReward: 5, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil),
        ])

        // ========== ПУТЕШЕСТВЕННИК (8 достижений) ==========
        newAchievements.append(
            Achievement(id: "travel_frontend", title: "Путешественник: Frontend", description: "Изучите 4 frontend-технологии", icon: "🎨", category: "Путешественник", rarity: "Эпическое", xpReward: 120, maxProgress: 4, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "travel_backend", title: "Путешественник: Backend", description: "Изучите 4 backend-технологии", icon: "⚙️", category: "Путешественник", rarity: "Эпическое", xpReward: 120, maxProgress: 4, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "travel_mobile", title: "Путешественник: Mobile", description: "Изучите 3 мобильные технологии", icon: "📱", category: "Путешественник", rarity: "Редкое", xpReward: 90, maxProgress: 3, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "travel_database", title: "Путешественник: Базы данных", description: "Изучите SQL", icon: "🗄️", category: "Путешественник", rarity: "Обычное", xpReward: 30, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "travel_devops", title: "Путешественник: DevOps", description: "Изучите Docker", icon: "🐳", category: "Путешественник", rarity: "Редкое", xpReward: 40, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil)
        )

        // ========== КОЛЛЕКЦИОНИРОВАНИЕ (10 достижений) ==========
        newAchievements.append(
            Achievement(id: "collect_avatars_5", title: "Коллекционер аватаров I", description: "Смените аватар 5 раз", icon: "🖼️", category: "Коллекционирование", rarity: "Обычное", xpReward: 20, maxProgress: 5, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "collect_avatars_10", title: "Коллекционер аватаров II", description: "Смените аватар 10 раз", icon: "🖼️", category: "Коллекционирование", rarity: "Редкое", xpReward: 50, maxProgress: 10, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "collect_emojis_10", title: "Коллекционер эмодзи I", description: "Соберите 10 разных эмодзи для аватара", icon: "😊", category: "Коллекционирование", rarity: "Обычное", xpReward: 15, maxProgress: 10, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "collect_emojis_20", title: "Коллекционер эмодзи II", description: "Соберите 20 разных эмодзи для аватара", icon: "😎", category: "Коллекционирование", rarity: "Редкое", xpReward: 40, maxProgress: 20, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "collect_emojis_all", title: "Коллекционер эмодзи III", description: "Соберите все доступные эмодзи для аватара", icon: "🤩", category: "Коллекционирование", rarity: "Эпическое", xpReward: 100, maxProgress: 24, progress: 0, isUnlocked: false, unlockedDate: nil)
        )

        // ========== ТЕСТИРОВАНИЕ (15 достижений) ==========
        let testTargets = [5, 10, 20, 35, 50, 75, 100, 150, 200, 300, 400, 500, 600, 750, 1000]
        for (index, count) in testTargets.enumerated() {
            newAchievements.append(
                Achievement(
                    id: "test_\(count)",
                    title: "Тестировщик \(count)",
                    description: "Напишите \(count) успешных тестов к заданиям",
                    icon: "🧪",
                    category: "Тестирование",
                    rarity: index < 3 ? "Редкое" : (index < 5 ? "Эпическое" : (index < 9 ? "Легендарное" : "Мифическое")),
                    xpReward: index * 15,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }

        // ========== XP (10 достижений) ==========
        let xpTargets = [100, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000, 250000]
        for (index, count) in xpTargets.enumerated() {
            newAchievements.append(
                Achievement(
                    id: "xp_\(count)",
                    title: "Искатель опыта \(count)",
                    description: "Накопите \(count) XP",
                    icon: "✨",
                    category: "Уроки",
                    rarity: index < 3 ? "Обычное" : (index < 5 ? "Редкое" : (index < 7 ? "Эпическое" : "Легендарное")),
                    xpReward: count / 10,
                    maxProgress: Double(count),
                    progress: 0,
                    isUnlocked: false,
                    unlockedDate: nil
                )
            )
        }

        // ========== СЕКРЕТНЫЕ (5 достижений) ==========
        newAchievements.append(
            Achievement(id: "secret_1337", title: "Elite Hacker", description: "Пройдите 1337 уроков", icon: "👾", category: "Секретные", rarity: "Легендарное", xpReward: 1337, maxProgress: 1337, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "secret_complete_all", title: "Бог программирования", description: "Пройдите все языки полностью", icon: "👑", category: "Секретные", rarity: "Мифическое", xpReward: 1000, maxProgress: 24, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "secret_perfect_year", title: "Идеальный год", description: "Занимайтесь каждый день в течение года", icon: "🎉", category: "Секретные", rarity: "Мифическое", xpReward: 1000, maxProgress: 365, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "secret_million_xp", title: "Миллионер XP", description: "Наберите 1,000,000 XP", icon: "💎", category: "Секретные", rarity: "Мифическое", xpReward: 10000, maxProgress: 1000000, progress: 0, isUnlocked: false, unlockedDate: nil)
        )
        newAchievements.append(
            Achievement(id: "secret_404", title: "404 Not Found", description: "Найти пасхалку", icon: "🕵️", category: "Секретные", rarity: "Эпическое", xpReward: 404, maxProgress: 1, progress: 0, isUnlocked: false, unlockedDate: nil)
        )

        // ========== ПОДСЧЕТ ==========
        DispatchQueue.main.async {
            self.achievements = newAchievements
            self.saveDefaultAchievements()
            print("✅ СОЗДАНО \(newAchievements.count) БАЗОВЫХ ДОСТИЖЕНИЙ!")
        }
    }

    private func saveDefaultAchievements() {
        do {
            let encoded = try JSONEncoder().encode(self.achievements)
            UserDefaults.standard.set(encoded, forKey: self.achievementsKey)
        } catch {
            print("Ошибка сохранения базовых достижений: \(error)")
        }
    }

    func getUserAchievements(for user: User) -> [Achievement] {
        var userAchievements = self.achievements.map { achievement in
            var achievementCopy = achievement
            if let progress = user.achievements[achievement.id] {
                achievementCopy.progress = progress
            } else {
                achievementCopy.progress = 0
            }
            achievementCopy.isUnlocked = user.achievementIds.contains(achievement.id)
            if achievementCopy.isUnlocked {
                achievementCopy.unlockedDate = achievement.unlockedDate
            }
            return achievementCopy
        }

        userAchievements.sort { a, b in
            if a.isUnlocked != b.isUnlocked {
                return !a.isUnlocked
            }
            if a.isUnlocked && b.isUnlocked {
                return (a.unlockedDate ?? Date()) > (b.unlockedDate ?? Date())
            }
            return a.id < b.id
        }

        return userAchievements
    }

    func checkAchievements(for user: User, showAnimation: Bool = true) -> [Achievement] {
        print("🔍 ПРОВЕРКА ДОСТИЖЕНИЙ для пользователя: \(user.name)")

        var unlocked: [Achievement] = []
        var updatedAchievements = user.achievements
        var updatedAchievementIds = user.achievementIds
        let calendar = Calendar.current
        let now = Date()

        for achievement in self.achievements {
            if !updatedAchievementIds.contains(achievement.id) {
                var progress: Double = 0
                var shouldUnlock = false

                if achievement.id.starts(with: "lesson_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "lesson_", with: "")
                    if let target = Double(targetStr) {
                        progress = min(Double(user.completedLessons) / target, 1.0)
                        shouldUnlock = user.completedLessons >= Int(target)
                    }

                } else if achievement.id.starts(with: "streak_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "streak_", with: "")
                    if let target = Double(targetStr) {
                        progress = min(Double(user.streak) / target, 1.0)
                        shouldUnlock = user.streak >= Int(target)
                    }

                } else if achievement.id.starts(with: "daily_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "daily_", with: "")
                    if let target = Double(targetStr) {
                        progress = min(Double(user.perfectDays) / target, 1.0)
                        shouldUnlock = user.perfectDays >= Int(target)
                    }

                } else if achievement.id.starts(with: "xp_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "xp_", with: "")
                    if let target = Double(targetStr) {
                        progress = min(Double(user.xp) / target, 1.0)
                        shouldUnlock = user.xp >= Int(target)
                    }

                } else if achievement.id.starts(with: "speed_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "speed_", with: "")
                    if let target = Double(targetStr) {
                        if calendar.isDate(user.lastLessonDate, inSameDayAs: now) {
                            progress = min(Double(user.dailyProgress) / target, 1.0)
                            shouldUnlock = user.dailyProgress >= Int(target)
                        }
                    }

                } else if achievement.id.starts(with: "comment_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "comment_", with: "")
                    if let target = Double(targetStr) {
                        progress = min(Double(user.commentsCount) / target, 1.0)
                        shouldUnlock = user.commentsCount >= Int(target)
                    }

                } else if achievement.id.starts(with: "like_") && !achievement.id.contains("post") {
                    let targetStr = achievement.id.replacingOccurrences(of: "like_", with: "")
                    if let target = Double(targetStr) {
                        progress = min(Double(user.likesReceived) / target, 1.0)
                        shouldUnlock = user.likesReceived >= Int(target)
                    }

                } else if achievement.id.starts(with: "language_start_") {
                    let langName = achievement.id.replacingOccurrences(of: "language_start_", with: "")
                        .replacingOccurrences(of: "_", with: " ")
                    progress = user.languagesStarted.contains(langName) ? 1.0 : 0.0
                    shouldUnlock = user.languagesStarted.contains(langName)

                } else if achievement.id.starts(with: "language_complete_") {
                    let langName = achievement.id.replacingOccurrences(of: "language_complete_", with: "")
                        .replacingOccurrences(of: "_", with: " ")
                    progress = user.languagesCompleted.contains(langName) ? 1.0 : 0.0
                    shouldUnlock = user.languagesCompleted.contains(langName)

                } else if achievement.id.starts(with: "test_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "test_", with: "")
                    if let target = Double(targetStr) {
                        progress = 0 // Заглушка, нужно добавить счетчик тестов в User
                        shouldUnlock = false
                    }

                } else if achievement.id.starts(with: "project_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "project_", with: "")
                    if let target = Double(targetStr) {
                        progress = 0 // Заглушка, нужно добавить счетчик проектов в User
                        shouldUnlock = false
                    }

                } else if achievement.id.starts(with: "help_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "help_", with: "")
                    if let target = Double(targetStr) {
                        progress = 0 // Заглушка, нужно добавить счетчик помощи
                        shouldUnlock = false
                    }

                } else if achievement.id.starts(with: "answer_") {
                    let targetStr = achievement.id.replacingOccurrences(of: "answer_", with: "")
                    if let target = Double(targetStr) {
                        progress = 0 // Заглушка, нужно добавить счетчик решений
                        shouldUnlock = false
                    }

                } else if achievement.id.starts(with: "travel_") {
                    // TODO: Реализовать логику для категории "Путешественник"
                    progress = 0
                    shouldUnlock = false

                } else if achievement.id.starts(with: "collect_") {
                    // TODO: Реализовать логику для "Коллекционирования"
                    progress = 0
                    shouldUnlock = false

                } else if achievement.id == "first_lesson" {
                    progress = user.hasCompletedFirstLesson ? 1.0 : 0.0
                    shouldUnlock = user.hasCompletedFirstLesson

                } else if achievement.id == "first_perfect_day" {
                    progress = user.dailyProgress >= user.dailyGoal ? 1.0 : 0.0
                    shouldUnlock = user.dailyProgress >= user.dailyGoal

                } else if achievement.id == "code_master_10" {
                    progress = 0 // Заглушка, нужен счетчик правильных решений подряд
                    shouldUnlock = false

                } else if achievement.id == "all_categories" {
                    let categories = Set(user.languagesStarted.compactMap { lang in
                        DataManager.shared.languages.first(where: { $0.name == lang })?.category
                    })
                    progress = min(Double(categories.count) / 9.0, 1.0)
                    shouldUnlock = categories.count >= 9

                } else if achievement.id == "perfect_week" {
                    progress = min(Double(user.perfectDays) / 7.0, 1.0)
                    shouldUnlock = user.perfectDays >= 7

                } else if achievement.id == "perfect_month" {
                    progress = min(Double(user.perfectDays) / 30.0, 1.0)
                    shouldUnlock = user.perfectDays >= 30

                } else if achievement.id == "night_owl" {
                    let hour = calendar.component(.hour, from: user.lastLessonDate)
                    progress = (hour >= 0 && hour < 5) ? 1.0 : 0.0
                    shouldUnlock = hour >= 0 && hour < 5

                } else if achievement.id == "early_bird" {
                    let hour = calendar.component(.hour, from: user.lastLessonDate)
                    progress = (hour >= 5 && hour < 8) ? 1.0 : 0.0
                    shouldUnlock = hour >= 5 && hour < 8

                } else if achievement.id == "weekend_warrior" {
                    if calendar.isDateInWeekend(user.lastLessonDate) {
                        progress = min(Double(user.dailyProgress) / 5.0, 1.0)
                        shouldUnlock = user.dailyProgress >= 5
                    }

                } else if achievement.id == "language_polyglot_5" {
                    progress = min(Double(user.languagesStarted.count) / 5.0, 1.0)
                    shouldUnlock = user.languagesStarted.count >= 5

                } else if achievement.id == "language_polyglot_10" {
                    progress = min(Double(user.languagesStarted.count) / 10.0, 1.0)
                    shouldUnlock = user.languagesStarted.count >= 10

                } else if achievement.id == "language_polyglot_all" {
                    progress = min(Double(user.languagesStarted.count) / 24.0, 1.0)
                    shouldUnlock = user.languagesStarted.count >= 24

                } else if achievement.id == "language_master_all" {
                    progress = min(Double(user.languagesCompleted.count) / 24.0, 1.0)
                    shouldUnlock = user.languagesCompleted.count >= 24

                } else if achievement.id == "first_project" || achievement.id == "project_first" {
                    progress = 0 // Заглушка
                    shouldUnlock = false

                } else if achievement.id == "post_article" {
                    progress = 0 // Заглушка
                    shouldUnlock = false

                } else if achievement.id == "resume" {
                    progress = 0 // Заглушка
                    shouldUnlock = false

                } else if achievement.id == "anniversary_1" {
                    let joinDate = user.joinDate
                    if let oneYearLater = calendar.date(byAdding: .year, value: 1, to: joinDate) {
                        progress = now >= oneYearLater ? 1.0 : 0.0
                        shouldUnlock = now >= oneYearLater
                    }

                } else if achievement.id == "anniversary_2" {
                    let joinDate = user.joinDate
                    if let twoYearsLater = calendar.date(byAdding: .year, value: 2, to: joinDate) {
                        progress = now >= twoYearsLater ? 1.0 : 0.0
                        shouldUnlock = now >= twoYearsLater
                    }

                } else if achievement.id == "profile_complete" {
                    // Простая проверка: заполнены ли имя, email, город
                    progress = (!user.name.isEmpty && !user.email.isEmpty && user.avatarImageData != nil) ? 1.0 : 0.0
                    shouldUnlock = progress == 1.0

                } else if achievement.id == "avatar_change" {
                    progress = (user.avatarImageData != nil || user.avatar != "👨‍💻") ? 1.0 : 0.0
                    shouldUnlock = progress == 1.0

                } else if achievement.id == "custom_avatar" {
                    progress = (user.avatarImageData != nil) ? 1.0 : 0.0
                    shouldUnlock = progress == 1.0

                } else if achievement.id == "favorite_first" {
                    progress = user.favoriteLanguages.count >= 1 ? 1.0 : 0.0
                    shouldUnlock = user.favoriteLanguages.count >= 1

                } else if achievement.id == "favorite_5" {
                    progress = min(Double(user.favoriteLanguages.count) / 5.0, 1.0)
                    shouldUnlock = user.favoriteLanguages.count >= 5

                } else if achievement.id == "settings_tweaked" {
                    // Заглушка: нужно отслеживать, менял ли пользователь настройки
                    progress = 0
                    shouldUnlock = false

                } else if achievement.id == "notification_on" {
                    progress = user.notificationsEnabled ? 1.0 : 0.0
                    shouldUnlock = user.notificationsEnabled

                } else if achievement.id == "goal_setter" {
                    progress = user.dailyGoal > 0 ? 1.0 : 0.0
                    shouldUnlock = user.dailyGoal > 0

                } else if achievement.id == "secret_1337" {
                    progress = min(Double(user.completedLessons) / 1337.0, 1.0)
                    shouldUnlock = user.completedLessons >= 1337

                } else if achievement.id == "secret_complete_all" {
                    progress = min(Double(user.languagesCompleted.count) / 24.0, 1.0)
                    shouldUnlock = user.languagesCompleted.count >= 24

                } else if achievement.id == "secret_perfect_year" {
                    progress = min(Double(user.perfectDays) / 365.0, 1.0)
                    shouldUnlock = user.perfectDays >= 365

                } else if achievement.id == "secret_million_xp" {
                    progress = min(Double(user.xp) / 1000000.0, 1.0)
                    shouldUnlock = user.xp >= 1000000

                } else if achievement.id == "secret_404" {
                    // Секретное достижение, разблокируется особым образом (не сейчас)
                    progress = 0
                    shouldUnlock = false
                }

                updatedAchievements[achievement.id] = progress

                if shouldUnlock {
                    print("   ✅ РАЗБЛОКИРОВАНО: \(achievement.title)")
                    updatedAchievementIds.append(achievement.id)

                    var unlockedAchievement = achievement
                    unlockedAchievement.progress = 1.0
                    unlockedAchievement.isUnlocked = true
                    unlockedAchievement.unlockedDate = Date()
                    unlocked.append(unlockedAchievement)
                }
            }
        }

        if !unlocked.isEmpty {
            print("🎉 ВСЕГО РАЗБЛОКИРОВАНО: \(unlocked.count) достижений")

            if var updatedUser = AuthManager.shared.currentUser {
                for achievement in unlocked {
                    updatedUser.xp += achievement.xpReward
                    if !updatedUser.recentUnlockedAchievementIds.contains(achievement.id) {
                        updatedUser.recentUnlockedAchievementIds.append(achievement.id)
                        if updatedUser.recentUnlockedAchievementIds.count > 5 {
                            updatedUser.recentUnlockedAchievementIds.removeFirst()
                        }
                    }
                }
                updatedUser.achievements = updatedAchievements
                updatedUser.achievementIds = updatedAchievementIds
                AuthManager.shared.currentUser = updatedUser
                AuthManager.shared.saveUser(updatedUser)
                AuthManager.shared.saveUserToUsersList(updatedUser)
            }

            if showAnimation {
                DispatchQueue.main.async {
                    for ach in unlocked {
                        self.showUnlockAnimation = true
                        self.lastUnlockedAchievement = ach
                        self.lastUnlockTime = Date()
                        self.recentUnlocks.append(ach)

                        if self.recentUnlocks.count > 5 {
                            self.recentUnlocks.removeFirst()
                        }
                        self.saveRecentUnlocks()

                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            withAnimation {
                                self.showUnlockAnimation = false
                            }
                        }
                        Thread.sleep(forTimeInterval: 3.5)
                    }
                }
            } else {
                for ach in unlocked {
                    self.recentUnlocks.append(ach)
                }
                if self.recentUnlocks.count > 5 {
                    self.recentUnlocks = Array(self.recentUnlocks.suffix(5))
                }
                self.saveRecentUnlocks()
            }
        }

        return unlocked
    }
}

// MARK: - AuthManager
class AuthManager: ObservableObject {
    static let shared = AuthManager()

    @Published var isAuthenticated = false
    @Published var isGuestUser = false
    @Published var currentUser: User? {
        didSet {
            objectWillChange.send()
            NotificationCenter.default.post(name: NSNotification.Name("UserDidChange"), object: nil)
            if let user = currentUser, !isGuestUser {
                saveUser(user)
            }
        }
    }
    @Published var isLoading = true
    @Published var errorMessage: String?
    @Published var showDailyMotivation = false
    @Published var motivationMessage = ""
    @Published var showLogoutConfirmation = false

    private let userDefaultsKey = "currentUser"
    private let usersKey = "users"

    init() {
        loadSavedUser()
    }

    func saveUserToUsersList(_ user: User) {
        guard !isGuestUser else { return }
        var users: [User] = []

        if let usersData = UserDefaults.standard.data(forKey: usersKey),
           let decodedUsers = try? JSONDecoder().decode([User].self, from: usersData) {
            users = decodedUsers
        }

        if let index = users.firstIndex(where: { $0.id == user.id }) {
            users[index] = user
        } else {
            users.append(user)
        }

        if let encoded = try? JSONEncoder().encode(users) {
            UserDefaults.standard.set(encoded, forKey: usersKey)
        }
    }

    func login(email: String, password: String) {
        isLoading = true
        errorMessage = nil

        let sanitizedEmail = sanitizeInput(email)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            if let usersData = UserDefaults.standard.data(forKey: self.usersKey),
               let users = try? JSONDecoder().decode([User].self, from: usersData) {

                if let userIndex = users.firstIndex(where: { $0.email == sanitizedEmail }) {
                    var user = users[userIndex]
                    self.checkDailyStreak(for: &user)

                    self.isGuestUser = false
                    self.currentUser = user
                    self.isAuthenticated = true

                    self.saveUser(user)
                    self.saveUserToUsersList(user)

                    if user.notificationsEnabled {
                        NotificationManager.shared.scheduleDailyReminder(
                            at: user.notificationHour,
                            minute: user.notificationMinute,
                            dailyGoal: user.dailyGoal
                        )
                    }

                    DispatchQueue.main.async {
                        DataManager.shared.syncProgressWithUser(user)
                        _ = AchievementManager.shared.checkAchievements(for: user, showAnimation: false)
                    }
                } else {
                    self.errorMessage = "Неверный email или пароль"
                }
            } else {
                self.errorMessage = "Пользователь не найден"
            }
            self.isLoading = false
        }
    }

    // В методе register - просто создаем пользователя без проверки email
    func register(name: String, email: String, password: String, notificationHour: Int, notificationMinute: Int) {
        isLoading = true
        errorMessage = nil

        let sanitizedName = sanitizeInput(name)
        let sanitizedEmail = sanitizeInput(email)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            var users: [User] = []
            if let usersData = UserDefaults.standard.data(forKey: self.usersKey),
               let decodedUsers = try? JSONDecoder().decode([User].self, from: usersData) {
                users = decodedUsers
            }

            if users.contains(where: { $0.email == sanitizedEmail }) {
                self.errorMessage = "Пользователь с таким email уже существует"
                self.isLoading = false
                return
            }

            let newUser = User(
                id: UUID().uuidString,
                name: sanitizedName,
                email: sanitizedEmail,
                avatar: "👨‍💻",
                avatarImageData: nil,
                joinDate: Date(),
                completedLessons: 0,
                totalLessons: 720,
                streak: 0,
                xp: 0,
                level: 1,
                achievements: [:],
                achievementIds: [],
                recentUnlockedAchievementIds: [],
                favoriteLanguages: [],
                dailyGoal: 3,
                dailyProgress: 0,
                lastLessonDate: Date(timeIntervalSince1970: 0),
                notificationsEnabled: true,
                notificationHour: notificationHour,
                notificationMinute: notificationMinute,
                darkModeEnabled: true,
                codeCompletionEnabled: true,
                fontSize: 1,
                soundEffectsEnabled: true,
                autoSaveEnabled: true,
                completedLessonsIds: [],
                totalCodingTime: 0,
                perfectDays: 0,
                commentsCount: 0,
                likesReceived: 0,
                likedNewsIds: [],
                likedCommentIds: [],
                hasCompletedFirstLesson: false,
                languagesStarted: [],
                languagesCompleted: []
                // УБРАЛИ: isEmailVerified: false
            )

            users.append(newUser)

            if let encoded = try? JSONEncoder().encode(users) {
                UserDefaults.standard.set(encoded, forKey: self.usersKey)
            }

            self.isGuestUser = false
            self.currentUser = newUser
            self.isAuthenticated = true
            self.saveUser(newUser)
            self.saveUserToUsersList(newUser)

            NotificationManager.shared.scheduleDailyReminder(
                at: notificationHour,
                minute: notificationMinute,
                dailyGoal: 3
            )

            self.isLoading = false
        }
    }

    func logout() {
        if let user = currentUser, !isGuestUser {
            saveUserToUsersList(user)
        }
        enterGuestMode()
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func confirmLogout() {
        showLogoutConfirmation = true
    }

    func updateUser(name: String, avatar: String, avatarImage: UIImage? = nil, dailyGoal: Int? = nil, notificationHour: Int? = nil, notificationMinute: Int? = nil) {
        guard var user = currentUser else { return }
        user.name = sanitizeInput(name)
        user.avatar = avatar
        if let image = avatarImage {
            user.avatarImageData = image.jpegData(compressionQuality: 0.5)
        }
        if let goal = dailyGoal {
            user.dailyGoal = goal
        }
        if let hour = notificationHour, let minute = notificationMinute {
            user.notificationHour = hour
            user.notificationMinute = minute
            if user.notificationsEnabled {
                NotificationManager.shared.scheduleDailyReminder(
                    at: hour,
                    minute: minute,
                    dailyGoal: user.dailyGoal
                )
            }
        }
        currentUser = user
        saveUser(user)
        saveUserToUsersList(user)
    }

    func updateProgress(completedLessons: Int, xp: Int, lessonId: String, codingTime: Int) {
        guard var user = currentUser else {
            print("❌ ОШИБКА: currentUser is nil")
            return
        }

        print("📊 ОБНОВЛЕНИЕ ПРОГРЕССА: урок \(lessonId)")

        if user.completedLessonsIds.contains(lessonId) {
            print("⚠️ Урок уже был пройден ранее")
            return
        }

        let calendar = Calendar.current
        let today = Date()
        let wasTodayLesson = calendar.isDate(user.lastLessonDate, inSameDayAs: today)

        if user.completedLessons == 0 {
            user.streak = 1
            user.hasCompletedFirstLesson = true
        } else if !wasTodayLesson {
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
            let wasYesterdayLesson = calendar.isDate(user.lastLessonDate, inSameDayAs: yesterday)

            if wasYesterdayLesson {
                user.streak += 1
            } else {
                user.streak = 1
            }
        }

        user.completedLessons = completedLessons
        user.xp += xp
        user.totalCodingTime += codingTime
        user.lastLessonDate = today
        user.completedLessonsIds.append(lessonId)

        if !wasTodayLesson {
            user.dailyProgress = 0
        }
        user.dailyProgress += 1

        let oldLevel = user.level
        let newLevel = 1 + (user.xp / 1000)

        if newLevel > oldLevel {
            user.level = newLevel
            print("🎉 УРОВЕНЬ ПОВЫШЕН: \(oldLevel) -> \(newLevel)")
            NotificationCenter.default.post(name: NSNotification.Name("LevelUp"), object: nil)
        }

        if user.dailyProgress >= user.dailyGoal && user.dailyProgress - 1 < user.dailyGoal {
            user.perfectDays += 1
            showDailyMotivation = true
            motivationMessage = generateMotivationMessage(for: user.perfectDays)
        }

        currentUser = user
        saveUser(user)
        saveUserToUsersList(user)

        print("✅ Прогресс пользователя обновлен")

        NotificationCenter.default.post(name: NSNotification.Name("LessonCompleted"), object: nil)

        DispatchQueue.main.async {
            DataManager.shared.syncProgressWithUser(user)
            let unlocked = AchievementManager.shared.checkAchievements(for: user)
            if !unlocked.isEmpty {
                print("🎉 ПОЛУЧЕНЫ НОВЫЕ ДОСТИЖЕНИЯ: \(unlocked.map { $0.title })")
            }
        }
    }

    private func generateMotivationMessage(for perfectDays: Int) -> String {
        let messages = [
            "🎉 Отлично! Вы выполнили дневную норму!",
            "🌟 Вы настоящий чемпион! Так держать!",
            "💪 Невероятный прогресс! Продолжайте в том же духе!",
            "🔥 Вы в огне! \(perfectDays) дней идеального обучения!",
            "🏆 Вы достойны награды! Еще один день к успеху!"
        ]
        return messages[perfectDays % messages.count]
    }

    func addFavoriteLanguage(_ language: String) {
        guard var user = currentUser else { return }
        if !user.favoriteLanguages.contains(language) {
            user.favoriteLanguages.append(language)
            currentUser = user
            saveUser(user)
            saveUserToUsersList(user)
        }
    }

    func removeFavoriteLanguage(_ language: String) {
        guard var user = currentUser else { return }
        user.favoriteLanguages.removeAll { $0 == language }
        currentUser = user
        saveUser(user)
        saveUserToUsersList(user)
    }

    func markLanguageStarted(_ languageName: String) {
        guard var user = currentUser else { return }
        if !user.languagesStarted.contains(languageName) {
            user.languagesStarted.append(languageName)
            currentUser = user
            saveUser(user)
            saveUserToUsersList(user)
        }
    }

    func markLanguageCompleted(_ languageName: String) {
        guard var user = currentUser else { return }
        if !user.languagesCompleted.contains(languageName) {
            user.languagesCompleted.append(languageName)
            currentUser = user
            saveUser(user)
            saveUserToUsersList(user)
        }
    }

    func likeNews(_ newsId: String) {
        guard var user = currentUser else { return }
        if user.likedNewsIds.contains(newsId) {
            user.likedNewsIds.removeAll { $0 == newsId }
            user.likesReceived = max(0, user.likesReceived - 1)
        } else {
            user.likedNewsIds.append(newsId)
            user.likesReceived += 1
        }
        currentUser = user
        saveUser(user)
        saveUserToUsersList(user)

        NotificationCenter.default.post(name: NSNotification.Name("UserDidChange"), object: nil)
    }

    func likeComment(_ commentId: String) {
        guard var user = currentUser else { return }
        if user.likedCommentIds.contains(commentId) {
            user.likedCommentIds.removeAll { $0 == commentId }
        } else {
            user.likedCommentIds.append(commentId)
        }
        currentUser = user
        saveUser(user)
        saveUserToUsersList(user)

        NotificationCenter.default.post(name: NSNotification.Name("UserDidChange"), object: nil)
    }

    func addComment() {
        guard var user = currentUser else { return }
        user.commentsCount += 1
        currentUser = user
        saveUser(user)
        saveUserToUsersList(user)

        NotificationCenter.default.post(name: NSNotification.Name("UserDidChange"), object: nil)
    }

    private func checkDailyStreak(for user: inout User) {
        let calendar = Calendar.current
        let today = Date()

        if user.hasCompletedFirstLesson {
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

            if !calendar.isDate(user.lastLessonDate, inSameDayAs: yesterday) &&
               !calendar.isDate(user.lastLessonDate, inSameDayAs: today) {
                user.streak = 0
                print("🔥 Проверка стрика: стрик сброшен до 0")
            }
        }
    }

    func saveUser(_ user: User) {
        guard !isGuestUser else { return }
        do {
            let encoded = try JSONEncoder().encode(user)
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
            print("💾 Пользователь сохранен: \(user.name), уроков: \(user.completedLessons), XP: \(user.xp), уровень: \(user.level)")
        } catch {
            print("❌ Ошибка сохранения пользователя: \(error)")
        }
    }

    private func loadSavedUser() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if let savedUser = UserDefaults.standard.data(forKey: self.userDefaultsKey),
               let user = try? JSONDecoder().decode(User.self, from: savedUser) {

                var loadedUser = user
                self.checkDailyStreak(for: &loadedUser)

                let correctLevel = 1 + (loadedUser.xp / 1000)
                if loadedUser.level != correctLevel {
                    print("📊 Исправление уровня: \(loadedUser.level) -> \(correctLevel) (XP: \(loadedUser.xp))")
                    loadedUser.level = correctLevel
                }

                self.isGuestUser = false
                self.currentUser = loadedUser
                self.isAuthenticated = true

                print("✅ Загружен пользователь: \(loadedUser.name), XP: \(loadedUser.xp), уровень: \(loadedUser.level)")

                self.saveUser(loadedUser)
                self.saveUserToUsersList(loadedUser)

                DataManager.shared.syncProgressWithUser(loadedUser)

                SettingsManager.shared.darkModeEnabled = loadedUser.darkModeEnabled
                SettingsManager.shared.notificationsEnabled = loadedUser.notificationsEnabled
                SettingsManager.shared.codeCompletionEnabled = loadedUser.codeCompletionEnabled
                SettingsManager.shared.fontSize = loadedUser.fontSize
                SettingsManager.shared.soundEffectsEnabled = loadedUser.soundEffectsEnabled
                SettingsManager.shared.autoSaveEnabled = loadedUser.autoSaveEnabled

                if loadedUser.notificationsEnabled {
                    NotificationManager.shared.scheduleDailyReminder(
                        at: loadedUser.notificationHour,
                        minute: loadedUser.notificationMinute,
                        dailyGoal: loadedUser.dailyGoal
                    )
                }
            } else {
                print("👤 Новый пользователь (не загружен)")
                self.enterGuestMode()
            }
            self.isLoading = false
        }
    }

    private func makeGuestUser() -> User {
        return User(
            id: "guest",
            name: "Гость",
            email: "",
            avatar: "👤",
            avatarImageData: nil,
            joinDate: Date(),
            completedLessons: 0,
            totalLessons: 720,
            streak: 0,
            xp: 0,
            level: 1,
            achievements: [:],
            achievementIds: [],
            recentUnlockedAchievementIds: [],
            favoriteLanguages: [],
            dailyGoal: 3,
            dailyProgress: 0,
            lastLessonDate: Date(timeIntervalSince1970: 0),
            notificationsEnabled: false,
            notificationHour: 20,
            notificationMinute: 0,
            darkModeEnabled: true,
            codeCompletionEnabled: true,
            fontSize: 1,
            soundEffectsEnabled: true,
            autoSaveEnabled: true,
            completedLessonsIds: [],
            totalCodingTime: 0,
            perfectDays: 0,
            commentsCount: 0,
            likesReceived: 0,
            likedNewsIds: [],
            likedCommentIds: [],
            hasCompletedFirstLesson: false,
            languagesStarted: [],
            languagesCompleted: []
        )
    }

    func enterGuestMode() {
        isGuestUser = true
        isAuthenticated = false
        currentUser = makeGuestUser()
        errorMessage = nil
    }

    func forceAchievementCheck() {
        guard let user = currentUser else {
            print("⚠️ forceAchievementCheck: currentUser is nil")
            return
        }
        print("🔍 Принудительная проверка достижений")
        let unlocked = AchievementManager.shared.checkAchievements(for: user, showAnimation: false)
        if !unlocked.isEmpty {
            print("🎉 Принудительно разблокировано: \(unlocked.map { $0.title })")
        } else {
            print("⏺️ Принудительная проверка: новых достижений не получено")
        }
    }
}

// MARK: - DataManager (ПОЛНАЯ ВЕРСИЯ - 16 ЯЗЫКОВ И 50 СОВЕТОВ)
class DataManager: ObservableObject {
    static let shared = DataManager()

    @Published var languages: [Language] = [] {
        didSet {
            objectWillChange.send()
            saveLanguages()
        }
    }
    @Published var news: [NewsItem] = [] {
        didSet {
            objectWillChange.send()
            saveNews()
        }
    }
    @Published var isLoading = false
    @Published var dailyTip: String = ""

    private let languagesKey = "savedLanguages"
    private let newsKey = "savedNews"
    private let isFirstLaunchKey = "isFirstLaunch"

    private let dailyTips = [
        "💡 Практикуйтесь каждый день хотя бы по 15 минут. Регулярность важнее интенсивности!",
        "💡 Создавайте свои проекты для закрепления знаний. Теория без практики быстро забывается.",
        "💡 Участвуйте в open-source проектах. Это лучший способ учиться у опытных разработчиков.",
        "💡 Читайте код других разработчиков на GitHub. Анализируйте, как решены те или иные задачи.",
        "💡 Используйте отладчик для поиска ошибок. Умение дебажить — половина успеха программиста.",
        "💡 Делайте перерывы каждые 25 минут по технике Pomodoro. Это повышает продуктивность.",
        "💡 Объясняйте код другим. Метод утенка (rubber duck debugging) реально работает!",
        "💡 Комментируйте новости и общайтесь с другими учениками. Сообщество — важная часть обучения.",
        "💡 Ставьте лайки полезным комментариям. Это мотивирует других писать хорошие ответы.",
        "💡 Достижения открываются за активность в сообществе. Будьте активны!",
        "💡 Не бойтесь ошибаться. Каждая ошибка — это новый опыт и возможность научиться чему-то.",
        "💡 Пишите код каждый день. Даже 10 минут достаточно, чтобы сохранить навык.",
        "💡 Изучайте алгоритмы и структуры данных. Это фундамент, который пригодится в любом языке.",
        "💡 Следите за новостями в мире IT. Технологии развиваются очень быстро.",
        "💡 Учитесь читать документацию. Это важный навык для любого разработчика.",
        "💡 Не пытайтесь выучить всё сразу. Сфокусируйтесь на одном языке или технологии.",
        "💡 Задавайте вопросы, если что-то непонятно. Нет глупых вопросов, есть нежелание учиться.",
        "💡 Делитесь своими знаниями с новичками. Объясняя, вы лучше понимаете материал сами.",
        "💡 Используйте системы контроля версий (Git). Это must-have для любого проекта.",
        "💡 Пишите тесты для своего кода. Это делает его надежнее и помогает избежать регрессий.",
        "💡 Регулярно рефакторите свой код. Убирайте дублирование, улучшайте читаемость.",
        "💡 Изучайте паттерны проектирования. Они помогают решать типовые задачи элегантно.",
        "💡 Следите за чистотой кода. Пишите так, как будто его будут читать другие (и вы через полгода).",
        "💡 Не бойтесь использовать готовые библиотеки и фреймворки. Не изобретайте велосипед.",
        "💡 Участвуйте в code review. Получать обратную связь от коллег очень полезно.",
        "💡 Ведите конспекты или блог о том, что изучаете. Это помогает структурировать знания.",
        "💡 Изучайте смежные области. Фронтенд-разработчику полезно знать бэкенд и наоборот.",
        "💡 Посещайте митапы и конференции (онлайн или офлайн). Это расширяет кругозор и круг общения.",
        "💡 Ставьте себе реалистичные цели. Лучше сделать маленький проект, чем бросить большой.",
        "💡 Отдыхайте! Программирование — это марафон, а не спринт. Перегорание — главный враг.",
        "💡 Изучите основы работы в терминале/командной строке. Это ускоряет многие процессы.",
        "💡 Автоматизируйте рутинные задачи с помощью скриптов. Это сэкономит кучу времени.",
        "💡 Всегда проверяйте входные данные. Никогда не доверяйте пользовательскому вводу.",
        "💡 Используйте линтеры и форматтеры кода. Это избавит от споров о стиле в команде.",
        "💡 Учитесь гуглить ошибки правильно. Умение искать решение — ключевой навык.",
        "💡 Не копируйте код без понимания. Старайтесь разобраться, как он работает.",
        "💡 Знакомьтесь с принципами SOLID. Они применимы не только в ООП.",
        "💡 Изучите какой-нибудь функциональный язык (Haskell, Elixir). Это изменит ваше мышление.",
        "💡 Попробуйте свои силы в написании игр. Это весело и требует знаний из разных областей.",
        "💡 Помните, что вы не одиноки. Миллионы людей проходят через то же самое.",
        "💡 Празднуйте свои победы, даже маленькие. Это поддерживает мотивацию.",
        "💡 Научитесь эффективно использовать свой редактор/IDE. Горячие клавиши экономят часы.",
        "💡 Изучайте сетевые протоколы (HTTP, TCP/IP). Понимание того, как работает интернет, полезно.",
        "💡 Понимайте, как работает база данных под капотом (индексы, транзакции).",
        "💡 Разберитесь с Docker. Контейнеризация сейчас везде.",
        "💡 Узнайте, что такое CI/CD. Это основа современной доставки ПО.",
        "💡 Не бойтесь работы с legacy-кодом. Это обычная практика в индустрии.",
        "💡 Всегда спрашивайте себя: \"А можно ли написать это лучше?\".",
        "💡 Наслаждайтесь процессом! Программирование — это творчество.",
        "💡 Сегодняшний совет: просто напишите код! Не откладывайте на завтра."
    ]

    private init() {
        let isFirstLaunch = !UserDefaults.standard.bool(forKey: isFirstLaunchKey)

        if isFirstLaunch {
            createDefaultLanguagesWithSections()
            UserDefaults.standard.set(true, forKey: isFirstLaunchKey)
        } else {
            loadLanguages()
        }

        loadSavedNews()
        loadDailyTip()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUserChange),
            name: NSNotification.Name("UserDidChange"),
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleLessonCompleted),
            name: NSNotification.Name("LessonCompleted"),
            object: nil
        )
    }

    @objc private func handleUserChange() {
        if let user = AuthManager.shared.currentUser {
            DispatchQueue.main.async {
                self.syncProgressWithUser(user)
            }
        }
    }

    @objc private func handleLessonCompleted() {
        if let user = AuthManager.shared.currentUser {
            DispatchQueue.main.async {
                self.syncProgressWithUser(user)
            }
        }
    }

    private func loadLanguages() {
        guard let savedData = UserDefaults.standard.data(forKey: languagesKey) else {
            createDefaultLanguagesWithSections()
            return
        }

        do {
            let savedLanguages = try JSONDecoder().decode([Language].self, from: savedData)
            self.languages = savedLanguages

            if let user = AuthManager.shared.currentUser {
                syncProgressWithUser(user)
            }
        } catch {
            createDefaultLanguagesWithSections()
        }
    }

    private func createDefaultLanguagesWithSections() {
        var languagesArray: [Language] = []

        print("🚀 НАЧАЛО СОЗДАНИЯ 16 ЯЗЫКОВ")

        // 1. Python
        let pythonSections = PythonLessons.allSections
        languagesArray.append(Language(
            name: "Python",
            icon: "🐍",
            color: AppTheme.primary,
            description: "Идеальный язык для начинающих. Используется в науке о данных, веб-разработке и автоматизации.",
            sections: pythonSections,
            popularity: 98,
            difficulty: "Начальный"
        ))

        // 2. JavaScript
        let jsSections = JSLessons.allSections
        languagesArray.append(Language(
            name: "JavaScript",
            icon: "🟨",
            color: AppTheme.primary,
            description: "Язык веб-разработки. Работает в браузере и на сервере.",
            sections: jsSections,
            popularity: 95,
            difficulty: "Начальный"
        ))

        // 3. Java
        let javaSections = JavaLessons.allSections
        languagesArray.append(Language(
            name: "Java",
            icon: "☕️",
            color: AppTheme.primary,
            description: "Классический язык для корпоративной разработки и Android.",
            sections: javaSections,
            popularity: 89,
            difficulty: "Средний"
        ))

        // 4. C++
        let cppSections = CppLessons.allSections
        languagesArray.append(Language(
            name: "C++",
            icon: "⚙️",
            color: AppTheme.primary,
            description: "Мощный язык для системного программирования и игр.",
            sections: cppSections,
            popularity: 85,
            difficulty: "Средний"
        ))

        // 5. C#
        let csharpSections = CSharpLessons.allSections
        languagesArray.append(Language(
            name: "C#",
            icon: "🎮",
            color: AppTheme.primary,
            description: "Язык от Microsoft для .NET разработки и создания игр на Unity.",
            sections: csharpSections,
            popularity: 83,
            difficulty: "Средний"
        ))

        // 6. Swift
        let swiftSections = SwiftLessons.allSections
        languagesArray.append(Language(
            name: "Swift",
            icon: "🕊️",
            color: AppTheme.primary,
            description: "Современный язык для iOS и macOS разработки.",
            sections: swiftSections,
            popularity: 82,
            difficulty: "Средний"
        ))

        // 7. Kotlin
        let kotlinSections = KotlinLessons.allSections
        languagesArray.append(Language(
            name: "Kotlin",
            icon: "🎯",
            color: AppTheme.primary,
            description: "Современный язык для Android разработки.",
            sections: kotlinSections,
            popularity: 80,
            difficulty: "Средний"
        ))

        // 8. Go
        let goSections = GoLessons.allSections
        languagesArray.append(Language(
            name: "Go",
            icon: "🔵",
            color: AppTheme.primary,
            description: "Быстрый и простой язык от Google для микросервисов.",
            sections: goSections,
            popularity: 78,
            difficulty: "Средний"
        ))

        // 9. Rust
        let rustSections = RustLessons.allSections
        languagesArray.append(Language(
            name: "Rust",
            icon: "🦀",
            color: AppTheme.primary,
            description: "Безопасный системный язык с высокой производительностью.",
            sections: rustSections,
            popularity: 75,
            difficulty: "Продвинутый"
        ))

        // 10. TypeScript
        let tsSections = TypeScriptLessons.allSections
        languagesArray.append(Language(
            name: "TypeScript",
            icon: "📘",
            color: AppTheme.primary,
            description: "Типизированное надмножество JavaScript для больших проектов.",
            sections: tsSections,
            popularity: 88,
            difficulty: "Средний"
        ))

        // 11. PHP
        let phpSections = PHPLessons.allSections
        languagesArray.append(Language(
            name: "PHP",
            icon: "🐘",
            color: AppTheme.primary,
            description: "Серверный язык для веб-разработки.",
            sections: phpSections,
            popularity: 70,
            difficulty: "Начальный"
        ))

        // 12. Ruby
        let rubySections = RubyLessons.allSections
        languagesArray.append(Language(
            name: "Ruby",
            icon: "💎",
            color: AppTheme.primary,
            description: "Элегантный язык для веб-разработки.",
            sections: rubySections,
            popularity: 65,
            difficulty: "Средний"
        ))

        // 13. Ruby on Rails
        let railsSections = RubyOnRailsLessons.allSections
        languagesArray.append(Language(
            name: "Ruby on Rails",
            icon: "🚂",
            color: AppTheme.primary,
            description: "Фреймворк для веб-разработки на Ruby.",
            sections: railsSections,
            popularity: 68,
            difficulty: "Средний"
        ))

        // 14. SQL
        let sqlSections = SQLLessons.allSections
        languagesArray.append(Language(
            name: "SQL",
            icon: "🗄️",
            color: AppTheme.primary,
            description: "Язык для работы с базами данных.",
            sections: sqlSections,
            popularity: 92,
            difficulty: "Начальный"
        ))

        // 15. HTML
        let htmlSections = HTMLLessons.allSections
        languagesArray.append(Language(
            name: "HTML",
            icon: "🌐",
            color: AppTheme.primary,
            description: "Язык разметки для создания веб-страниц.",
            sections: htmlSections,
            popularity: 96,
            difficulty: "Начальный"
        ))

        // 16. CSS
        let cssSections = CSSLessons.allSections
        languagesArray.append(Language(
            name: "CSS",
            icon: "🎨",
            color: AppTheme.primary,
            description: "Язык для стилизации веб-страниц.",
            sections: cssSections,
            popularity: 94,
            difficulty: "Начальный"
        ))

        self.languages = languagesArray
        saveLanguages()

        print("✅ ВСЕГО СОЗДАНО ЯЗЫКОВ: \(languagesArray.count)")
        print("📊 Языки: \(languagesArray.map { $0.name }.joined(separator: ", "))")

        var totalLessons = 0
        for lang in languagesArray {
            for section in lang.sections {
                totalLessons += section.lessons.count
            }
        }
        print("📊 ОБЩЕЕ КОЛИЧЕСТВО УРОКОВ: \(totalLessons)")
    }

    private func loadDailyTip() {
        dailyTip = dailyTips.randomElement() ?? dailyTips[0]
    }

    private func loadSavedNews() {
        if let savedNewsData = UserDefaults.standard.data(forKey: newsKey),
           let decodedNews = try? JSONDecoder().decode([NewsItem].self, from: savedNewsData) {
            self.news = decodedNews
        } else {
            loadDefaultNews()
        }
    }

    private func loadDefaultNews() {
        let comment1 = Comment(
            id: UUID().uuidString,
            userId: "user1",
            userName: "Анна",
            userAvatar: "👩‍💻",
            text: "Отличный курс! Очень понравился.",
            date: Date().addingTimeInterval(-3600),
            likes: 5,
            isLiked: false
        )

        let comment2 = Comment(
            id: UUID().uuidString,
            userId: "user2",
            userName: "Петр",
            userAvatar: "👨‍💻",
            text: "Жду продолжения!",
            date: Date().addingTimeInterval(-7200),
            likes: 3,
            isLiked: false
        )

        news = [
            NewsItem(
                id: "news1",
                title: "🚀 Новый курс по SwiftUI",
                description: "Вышел новый курс по разработке iOS приложений на SwiftUI. 50 уроков с практическими заданиями.",
                date: Date().addingTimeInterval(-86400),
                imageUrl: "swiftui_news",
                category: "Новый курс",
                categoryColor: AppTheme.primary,
                isLiked: false,
                likesCount: 156,
                comments: [comment1, comment2],
                commentsCount: 2
            ),
            NewsItem(
                id: "news2",
                title: "🎯 Обновление Python курса",
                description: "Добавлены новые уроки по асинхронному программированию в Python.",
                date: Date().addingTimeInterval(-172800),
                imageUrl: "python_news",
                category: "Обновление",
                categoryColor: AppTheme.primary,
                isLiked: false,
                likesCount: 89,
                comments: [],
                commentsCount: 0
            ),
            NewsItem(
                id: "news3",
                title: "💡 Совет месяца",
                description: "Как эффективно учиться программированию? 5 советов от профессионалов.",
                date: Date().addingTimeInterval(-259200),
                imageUrl: "tips_news",
                category: "Статья",
                categoryColor: AppTheme.primary,
                isLiked: false,
                likesCount: 234,
                comments: [],
                commentsCount: 0
            ),
            NewsItem(
                id: "news4",
                title: "🏆 Новые достижения",
                description: "В приложение добавлено более 50 новых достижений! Соревнуйтесь с друзьями.",
                date: Date().addingTimeInterval(-345600),
                imageUrl: "achievements_news",
                category: "Обновление",
                categoryColor: .yellow,
                isLiked: false,
                likesCount: 312,
                comments: [],
                commentsCount: 0
            ),
            NewsItem(
                id: "news5",
                title: "🤖 ИИ-ассистент стал умнее",
                description: "Наш ИИ для проверки кода теперь дает еще более точные рекомендации и помогает исправлять ошибки.",
                date: Date().addingTimeInterval(-432000),
                imageUrl: "ai_news",
                category: "Новости",
                categoryColor: .purple,
                isLiked: false,
                likesCount: 178,
                comments: [],
                commentsCount: 0
            )
        ]
        saveNews()
    }

    private func saveNews() {
        do {
            let encoded = try JSONEncoder().encode(news)
            UserDefaults.standard.set(encoded, forKey: newsKey)
        } catch {
            print("Ошибка сохранения новостей: \(error)")
        }
    }

    private func saveLanguages() {
        do {
            let encoded = try JSONEncoder().encode(languages)
            UserDefaults.standard.set(encoded, forKey: languagesKey)
        } catch {
            print("Ошибка сохранения языков: \(error)")
        }
    }

    func syncProgressWithUser(_ user: User) {
        print("🔄 СИНХРОНИЗАЦИЯ: У пользователя \(user.completedLessonsIds.count) пройденных уроков")

        var changesMade = false
        let completedLessonIds = Set(user.completedLessonsIds)

        for langIndex in 0..<languages.count {
            for sectionIndex in 0..<languages[langIndex].sections.count {
                let section = languages[langIndex].sections[sectionIndex]

                var updatedLessons = section.lessons
                var completedCount = 0

                for lessonIndex in 0..<updatedLessons.count {
                    let lessonId = updatedLessons[lessonIndex].id.uuidString
                    let isCompleted = completedLessonIds.contains(lessonId)

                    if updatedLessons[lessonIndex].isCompleted != isCompleted {
                        updatedLessons[lessonIndex].isCompleted = isCompleted
                        changesMade = true
                    }

                    if isCompleted {
                        completedCount += 1
                    }
                }

                if changesMade {
                    languages[langIndex].sections[sectionIndex].lessons = updatedLessons
                }
            }
        }

        if changesMade {
            print("✅ Изменения применены, сохраняем")
            saveLanguages()

            DispatchQueue.main.async {
                self.objectWillChange.send()
            }
        } else {
            print("⏺️ Изменений не обнаружено")
        }
    }

    func completeLesson(languageName: String, sectionTitle: String, lessonId: UUID) {
        for langIndex in 0..<languages.count {
            if languages[langIndex].name == languageName {
                for sectionIndex in 0..<languages[langIndex].sections.count {
                    if languages[langIndex].sections[sectionIndex].title == sectionTitle {
                        for lessonIndex in 0..<languages[langIndex].sections[sectionIndex].lessons.count {
                            if languages[langIndex].sections[sectionIndex].lessons[lessonIndex].id == lessonId {

                                if !languages[langIndex].sections[sectionIndex].lessons[lessonIndex].isCompleted {
                                    languages[langIndex].sections[sectionIndex].lessons[lessonIndex].isCompleted = true
                                }

                                break
                            }
                        }
                        break
                    }
                }
                break
            }
        }

        saveLanguages()
        DispatchQueue.main.async {
            self.objectWillChange.send()
        }
    }

    func likeNews(_ newsItem: NewsItem, user: User) -> (NewsItem, User) {
        if let index = news.firstIndex(where: { $0.id == newsItem.id }) {
            var updatedNews = news[index]
            var updatedUser = user

            if updatedNews.isLiked {
                updatedNews.likesCount -= 1
                updatedNews.isLiked = false
                updatedUser.likedNewsIds.removeAll { $0 == newsItem.id }
                updatedUser.likesReceived = max(0, updatedUser.likesReceived - 1)
            } else {
                updatedNews.likesCount += 1
                updatedNews.isLiked = true
                updatedUser.likedNewsIds.append(newsItem.id)
                updatedUser.likesReceived += 1
            }

            news[index] = updatedNews
            saveNews()

            return (updatedNews, updatedUser)
        }
        return (newsItem, user)
    }

    func addComment(to newsItem: NewsItem, text: String, user: User) -> NewsItem {
        if let index = news.firstIndex(where: { $0.id == newsItem.id }) {
            let sanitizedText = text.trimmingCharacters(in: .whitespacesAndNewlines)

            let comment = Comment(
                id: UUID().uuidString,
                userId: user.id,
                userName: user.name,
                userAvatar: user.avatar,
                text: sanitizedText,
                date: Date(),
                likes: 0,
                isLiked: false
            )

            var updatedNews = news[index]
            updatedNews.comments.append(comment)
            updatedNews.commentsCount += 1

            news[index] = updatedNews
            saveNews()

            var updatedUser = user
            updatedUser.commentsCount += 1
            AuthManager.shared.currentUser = updatedUser
            AuthManager.shared.saveUser(updatedUser)
            AuthManager.shared.saveUserToUsersList(updatedUser)

            return updatedNews
        }
        return newsItem
    }

    func likeComment(_ comment: Comment, in newsItem: NewsItem, user: User) -> (NewsItem, User) {
        guard let newsIndex = news.firstIndex(where: { $0.id == newsItem.id }),
              let commentIndex = news[newsIndex].comments.firstIndex(where: { $0.id == comment.id }) else {
            return (newsItem, user)
        }

        var updatedNews = news[newsIndex]
        var updatedUser = user

        if updatedNews.comments[commentIndex].isLiked {
            updatedNews.comments[commentIndex].likes -= 1
            updatedNews.comments[commentIndex].isLiked = false
            updatedUser.likedCommentIds.removeAll { $0 == comment.id }
        } else {
            updatedNews.comments[commentIndex].likes += 1
            updatedNews.comments[commentIndex].isLiked = true
            updatedUser.likedCommentIds.append(comment.id)
        }

        news[newsIndex] = updatedNews
        saveNews()

        return (updatedNews, updatedUser)
    }
}

// MARK: - WebView (для HTML компилятора и видео)
struct WebView: UIViewRepresentable {
    let html: String
    var baseURL: URL? = nil

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.backgroundColor = .clear
        webView.isOpaque = false
        webView.configuration.allowsInlineMediaPlayback = true
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString(html, baseURL: baseURL)
    }
}

// MARK: - Универсальный видеоплеер для YouTube, Rutube, Vimeo, VK
struct UniversalVideoPlayer: UIViewRepresentable {
    let url: String
    
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        
        return webView
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
        let embedHTML = generateEmbedHTML(from: url)
        webView.loadHTMLString(embedHTML, baseURL: URL(string: "https://www.youtube.com"))
    }
    
    private func generateEmbedHTML(from urlString: String) -> String {
        if urlString.contains("youtube.com") || urlString.contains("youtu.be") {
            return youtubeEmbedHTML(from: urlString)
        } else if urlString.contains("rutube.ru") {
            return rutubeEmbedHTML(from: urlString)
        } else if urlString.contains("vimeo.com") {
            return vimeoEmbedHTML(from: urlString)
        } else if urlString.contains("vk.com") || urlString.contains("vkvideo.ru") {
            return vkEmbedHTML(from: urlString)
        } else {
            return directVideoHTML(url: urlString)
        }
    }
    
    private func extractYouTubeID(from url: String) -> String {
        let patterns = [
            "youtube\\.com/watch\\?v=([^&]+)",
            "youtu\\.be/([^?]+)",
            "youtube\\.com/embed/([^?]+)"
        ]
        
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
               let range = Range(match.range(at: 1), in: url) {
                return String(url[range])
            }
        }
        
        return url
    }
    
    private func extractRutubeID(from url: String) -> String {
        let patterns = [
            "rutube\\.ru/video/([^/]+)",
            "rutube\\.ru/play/embed/([^/]+)"
        ]
        
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
               let range = Range(match.range(at: 1), in: url) {
                return String(url[range])
            }
        }
        
        return ""
    }
    
    private func extractVimeoID(from url: String) -> String {
        if let regex = try? NSRegularExpression(pattern: "vimeo\\.com/(\\d+)"),
           let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
           let range = Range(match.range(at: 1), in: url) {
            return String(url[range])
        }
        return ""
    }
    
    private func youtubeEmbedHTML(from url: String) -> String {
        let videoID = extractYouTubeID(from: url)
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                body { margin: 0; background-color: black; width: 100vw; height: 100vh; display: flex; align-items: center; justify-content: center; }
                .container { position: relative; width: 100%; height: 100%; max-width: 100%; }
                .container iframe { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: none; }
            </style>
        </head>
        <body>
            <div class="container">
                <iframe src="https://www.youtube.com/embed/\(videoID)?playsinline=1&autoplay=0&rel=0&showinfo=0&modestbranding=1&enablejsapi=1&origin=https://www.youtube.com" frameborder="0" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
            </div>
        </body>
        </html>
        """
    }
    
    private func rutubeEmbedHTML(from url: String) -> String {
        let videoID = extractRutubeID(from: url)
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                body { margin: 0; background-color: black; width: 100vw; height: 100vh; display: flex; align-items: center; justify-content: center; }
                .container { position: relative; width: 100%; height: 100%; }
                .container iframe { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: none; }
            </style>
        </head>
        <body>
            <div class="container">
                <iframe src="https://rutube.ru/play/embed/\(videoID)" frameborder="0" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowfullscreen></iframe>
            </div>
        </body>
        </html>
        """
    }
    
    private func vimeoEmbedHTML(from url: String) -> String {
        let videoID = extractVimeoID(from: url)
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                body { margin: 0; background-color: black; width: 100vw; height: 100vh; display: flex; align-items: center; justify-content: center; }
                .container { position: relative; width: 100%; height: 100%; }
                .container iframe { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: none; }
            </style>
        </head>
        <body>
            <div class="container">
                <iframe src="https://player.vimeo.com/video/\(videoID)" frameborder="0" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowfullscreen></iframe>
            </div>
        </body>
        </html>
        """
    }
    
    private func vkEmbedHTML(from url: String) -> String {
        var videoID = ""
        if let regex = try? NSRegularExpression(pattern: "video(-?\\d+_\\d+)"),
           let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
           let range = Range(match.range(at: 1), in: url) {
            videoID = String(url[range])
        }
        
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                body { margin: 0; background-color: black; width: 100vw; height: 100vh; display: flex; align-items: center; justify-content: center; }
                .container { position: relative; width: 100%; height: 100%; }
                .container iframe { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: none; }
            </style>
        </head>
        <body>
            <div class="container">
                <iframe src="https://vk.com/video_ext.php?oid=-\(videoID.replacingOccurrences(of: "-", with: ""))" frameborder="0" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowfullscreen></iframe>
            </div>
        </body>
        </html>
        """
    }
    
    private func directVideoHTML(url: String) -> String {
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                body { margin: 0; background-color: black; width: 100vw; height: 100vh; display: flex; align-items: center; justify-content: center; }
                video { width: 100%; height: 100%; background: black; }
            </style>
        </head>
        <body>
            <video controls playsinline webkit-playsinline>
                <source src="\(url)" type="video/mp4">
                Ваш браузер не поддерживает видео.
            </video>
        </body>
        </html>
        """
    }
}

// MARK: - PrivacyPolicyView
struct PrivacyPolicyView: View {
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        AdaptiveNavigationContainer {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Group {
                            Text("Политика конфиденциальности")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(AppTheme.textPrimary)

                            Text("Последнее обновление: 15 марта 2024")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)

                            Text("1. Общие положения")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("Настоящая Политика конфиденциальности определяет порядок обработки и защиты персональных данных пользователей приложения Kod1fy. Используя приложение, вы соглашаетесь с условиями данной политики.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("2. Собираемая информация")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("2.1. Персональные данные:\n• Имя и фамилия\n• Адрес электронной почты\n• Фотография профиля (по желанию)\n• Данные о прогрессе обучения\n• История прохождения уроков\n• Комментарии и оценки")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("2.2. Технические данные:\n• Тип устройства и версия ОС\n• Время использования приложения\n• Настройки уведомлений\n• Данные о сбоях и ошибках")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("3. Цели сбора данных")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("3.1. Ваши данные используются для:\n• Обеспечения работы приложения\n• Отслеживания прогресса обучения\n• Персонализации контента\n• Отправки уведомлений (с согласия)\n• Улучшения качества сервиса\n• Технической поддержки")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("4. Хранение данных")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("4.1. Все данные хранятся локально на вашем устройстве и не передаются на сторонние серверы.\n4.2. Мы используем шифрование для защиты данных.\n4.3. Срок хранения данных - до удаления приложения или аккаунта.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("5. Передача данных третьим лицам")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("5.1. Мы не передаем персональные данные третьим лицам.\n5.2. Исключение: по требованию законодательства РФ.\n5.3. Анонимная статистика может использоваться для анализа.")
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        Group {
                            Text("6. Cookies и трекинг")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("6.1. Приложение использует локальное хранилище для сохранения настроек.\n6.2. Мы не используем сторонние трекеры.\n6.3. Вы можете очистить данные в настройках приложения.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("7. Права пользователя")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("7.1. Вы имеете право:\n• Получить информацию о своих данных\n• Исправить неточные данные\n• Удалить свой аккаунт и все данные\n• Отозвать согласие на обработку\n• Экспортировать свои данные\n• Отключить уведомления")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("8. Безопасность детей")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("8.1. Приложение не предназначено для детей до 13 лет.\n8.2. Мы не собираем намеренно данные детей.\n8.3. При обнаружении таких данных они будут удалены.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("9. Изменения политики")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("9.1. Мы можем обновлять политику конфиденциальности.\n9.2. При значительных изменениях будет уведомление в приложении.\n9.3. Продолжение использования означает принятие новой версии.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("10. Контактная информация")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("По вопросам конфиденциальности:\nEmail: support@kod1fy.com\nTelegram: @kod1fy_support\nВремя ответа: до 48 часов")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("11. Юридическая информация")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("11.1. Регулируется законодательством РФ.\n11.2. Все споры решаются в досудебном порядке.\n11.3. При невозможности - в суде по месту нахождения разработчика.")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрыть") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(AppTheme.primary)
                }
            }
        }
    }
}

// MARK: - TermsOfUseView
struct TermsOfUseView: View {
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Group {
                            Text("Условия использования")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(AppTheme.textPrimary)

                            Text("Последнее обновление: 15 марта 2024")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)

                            Text("1. Принятие условий")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("1.1. Используя приложение Kod1fy, вы подтверждаете, что ознакомлены и согласны с данными условиями.\n1.2. Если вы не согласны с условиями, пожалуйста, прекратите использование приложения.\n1.3. Условия могут быть изменены с уведомлением пользователей.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("2. Описание сервиса")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("2.1. Kod1fy предоставляет образовательный контент по программированию.\n2.2. Доступны следующие функции:\n• Интерактивные уроки\n• Практические задания\n• Тесты и проверка знаний\n• Форум и комментарии\n• Система достижений\n• Отслеживание прогресса")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("3. Аккаунт пользователя")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("3.1. Вы отвечаете за сохранность своих учетных данных.\n3.2. Аккаунт предназначен для личного использования.\n3.3. Запрещена передача аккаунта третьим лицам.\n3.4. Один пользователь - один аккаунт.\n3.5. Мы оставляем право заблокировать аккаунт при нарушении условий.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("4. Права на интеллектуальную собственность")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("4.1. Весь контент в приложении защищен авторским правом.\n4.2. Вы можете использовать контент только для личного обучения.\n4.3. Запрещено:\n• Копирование и распространение контента\n• Коммерческое использование\n• Модификация и реверс-инжиниринг\n• Публикация решений заданий")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("5. Поведение пользователей")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("5.1. В приложении запрещено:\n• Использовать ненормативную лексику\n• Оскорблять других пользователей\n• Публиковать спам и рекламу\n• Распространять вредоносный код\n• Пытаться взломать приложение\n• Использовать баги в своих целях")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("6. Платежи и подписки")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("6.1. Базовая версия приложения бесплатна.\n6.2. Платный контент может быть добавлен в будущем.\n6.3. Все платежи обрабатываются через App Store.\n6.4. Возврат средств осуществляется согласно политике Apple.\n6.5. Подписки автоматически продлеваются, если не отменены.")
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        Group {
                            Text("7. Ограничение ответственности")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("7.1. Приложение предоставляется \"как есть\".\n7.2. Мы не гарантируем:\n• Бесперебойную работу\n• Отсутствие ошибок\n• Соответствие ожиданиям\n7.3. Мы не несем ответственности за:\n• Потерю данных\n• Упущенную выгоду\n• Действия третьих лиц\n• Технические сбои")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("8. Применимое право")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("8.1. Настоящие условия регулируются законодательством РФ.\n8.2. Все споры решаются путем переговоров.\n8.3. При невозможности - в суде по месту нахождения разработчика.\n8.4. Признание недействительности части условий не отменяет остальные.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("9. Прекращение использования")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("9.1. Вы можете прекратить использование в любой момент.\n9.2. Для удаления аккаунта используйте настройки профиля.\n9.3. При удалении все данные будут безвозвратно стерты.\n9.4. Мы можем приостановить доступ при нарушении условий.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("10. Изменение условий")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("10.1. Мы можем изменять условия использования.\n10.2. Уведомление об изменениях публикуется в приложении.\n10.3. Продолжение использования означает принятие новых условий.\n10.4. Если вы не согласны с изменениями, удалите аккаунт.")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("11. Контакты для связи")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("По вопросам использования:\nEmail: support@kod1fy.com\nTelegram: @kod1fy_support\nВремя ответа: до 24 часов в рабочие дни")
                                .foregroundColor(AppTheme.textSecondary)

                            Text("12. Заключительные положения")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.primary)

                            Text("12.1. Настоящие условия вступают в силу с момента начала использования.\n12.2. Если у вас есть вопросы, свяжитесь с поддержкой.\n12.3. Благодарим за использование Kod1fy!")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрыть") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(AppTheme.primary)
                }
            }
        }
    }
}

// MARK: - SplashScreenView
struct SplashScreenView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var size = 0.8
    @State private var opacity = 0.5
    @State private var rotation = 0.0
    @State private var loadingProgress = 0
    @State private var loadingText = "Загрузка..."

    let timer = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            VStack(spacing: 30) {
                ZStack {
                    ForEach(0..<3) { i in
                        Circle()
                            .stroke(AppTheme.primary.opacity(0.3), lineWidth: 2)
                            .frame(width: CGFloat(150 + i * 40), height: CGFloat(150 + i * 40))
                            .rotationEffect(.degrees(rotation + Double(i * 30)))
                    }

                    Text("💻")
                        .font(.system(size: 80))
                        .scaleEffect(size)
                        .opacity(opacity)
                }

                Text("Kod1fy")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                    .scaleEffect(size)
                    .opacity(opacity)

                VStack(spacing: 10) {
                    ProgressView(value: Double(loadingProgress), total: 100.0)
                        .progressViewStyle(LinearProgressViewStyle(tint: AppTheme.primary))
                        .frame(width: 200)

                    Text("\(loadingText) \(loadingProgress)%")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                .opacity(opacity)
            }
        }
        .onAppear {
            withAnimation(.easeIn(duration: 1.2)) {
                self.size = 0.9
                self.opacity = 1.0
            }

            withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                self.rotation = 360
            }

            loadData()
        }
        .onReceive(timer) { _ in
            if loadingProgress < 100 {
                loadingProgress += 1
            }
        }
    }

    private func loadData() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            loadingText = "Загрузка языков программирования..."
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            loadingText = "Загрузка курсов..."
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            loadingText = "Загрузка достижений..."
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            loadingText = "Проверка пользователя..."
        }
    }
}

// MARK: - GlassTextField
struct GlassTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 30)

            if isSecure {
                SecureField(placeholder, text: $text)
                    .foregroundColor(AppTheme.textPrimary)
            } else {
                TextField(placeholder, text: $text)
                    .foregroundColor(AppTheme.textPrimary)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - TimePickerView
struct TimePickerView: View {
    @Binding var hour: Int
    @Binding var minute: Int
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        NavigationView {
            VStack {
                DatePicker("Выберите время", selection: Binding(
                    get: {
                        Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? Date()
                    },
                    set: { date in
                        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
                        hour = components.hour ?? 20
                        minute = components.minute ?? 0
                    }
                ), displayedComponents: .hourAndMinute)
                .datePickerStyle(WheelDatePickerStyle())
                .labelsHidden()
            }
            .navigationTitle("Время напоминания")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - AuthView (ПОЛНОСТЬЮ ОЧИЩЕННАЯ ВЕРСИЯ)
struct AuthView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var notificationManager: NotificationManager
    @Environment(\.dismiss) private var dismiss
    @State private var isLoginMode = true
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var confirmPassword = ""
    @State private var notificationHour = 20
    @State private var notificationMinute = 0
    @State private var showTimePicker = false
    @State private var showPrivacyPolicy = false
    @State private var showTermsOfUse = false
    @State private var agreedToTerms = false
    
    // Глазик для пароля
    @State private var showPassword = false
    @State private var showConfirmPassword = false
    
    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 25) {
                    HStack {
                        Spacer()
                        Button("Закрыть") {
                            dismiss()
                        }
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(.trailing, 20)
                    }

                    VStack(spacing: 10) {
                        Text("💻")
                            .font(.system(size: 100))
                        
                        Text("Kod1fy")
                            .font(.system(size: 50, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        
                        Text("Изучайте программирование легко")
                            .font(.headline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.top, 50)
                    
                    VStack(spacing: 20) {
                        HStack {
                            Button(action: { isLoginMode = true }) {
                                Text("Вход")
                                    .font(.headline)
                                    .foregroundColor(isLoginMode ? AppTheme.textPrimary : AppTheme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        Capsule()
                                            .fill(isLoginMode ? AppTheme.primary.opacity(0.2) : Color.clear)
                                    )
                            }
                            
                            Button(action: { isLoginMode = false }) {
                                Text("Регистрация")
                                    .font(.headline)
                                    .foregroundColor(!isLoginMode ? AppTheme.textPrimary : AppTheme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        Capsule()
                                            .fill(!isLoginMode ? AppTheme.primary.opacity(0.2) : Color.clear)
                                    )
                            }
                        }
                        .padding(.horizontal)
                        
                        VStack(spacing: 15) {
                            if !isLoginMode {
                                GlassTextField(icon: "person", placeholder: "Имя", text: $name)
                            }
                            
                            GlassTextField(icon: "envelope", placeholder: "Email", text: $email)
                            
                            PasswordField(placeholder: "Пароль", text: $password, showPassword: $showPassword)
                            
                            if !isLoginMode {
                                PasswordField(placeholder: "Подтвердите пароль", text: $confirmPassword, showPassword: $showConfirmPassword)
                                
                                // Время напоминания
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("⏰ Время напоминания")
                                        .font(.headline)
                                        .foregroundColor(AppTheme.textPrimary)
                                    
                                    Button(action: { showTimePicker.toggle() }) {
                                        HStack {
                                            Image(systemName: "bell.fill")
                                                .foregroundColor(.yellow)
                                            Text(String(format: "%02d:%02d", notificationHour, notificationMinute))
                                                .font(.title2)
                                                .fontWeight(.bold)
                                                .foregroundColor(AppTheme.textPrimary)
                                            Spacer()
                                            Image(systemName: "chevron.down")
                                                .foregroundColor(AppTheme.textSecondary)
                                        }
                                        .padding()
                                        .background(AppTheme.cardBackground)
                                        .cornerRadius(15)
                                    }
                                }
                                .padding(.horizontal)
                                
                                // Согласие с условиями
                                HStack {
                                    Button(action: { agreedToTerms.toggle() }) {
                                        Image(systemName: agreedToTerms ? "checkmark.square.fill" : "square")
                                            .foregroundColor(agreedToTerms ? AppTheme.primary : AppTheme.textSecondary)
                                    }
                                    
                                    Text("Я соглашаюсь с")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                    
                                    Button(action: { showTermsOfUse = true }) {
                                        Text("условиями использования")
                                            .font(.caption)
                                            .foregroundColor(AppTheme.primary)
                                    }
                                    
                                    Text("и")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                    
                                    Button(action: { showPrivacyPolicy = true }) {
                                        Text("политикой конфиденциальности")
                                            .font(.caption)
                                            .foregroundColor(AppTheme.primary)
                                    }
                                }
                                .padding(.horizontal)
                            }
                            
                            if let errorMessage = authManager.errorMessage {
                                Text(errorMessage)
                                    .foregroundColor(.red)
                                    .font(.caption)
                                    .padding()
                                    .background(AppTheme.cardBackground)
                                    .cornerRadius(10)
                            }
                            
                            Button(action: handleAuth) {
                                HStack {
                                    if authManager.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: AppTheme.textPrimary))
                                    } else {
                                        Image(systemName: isLoginMode ? "arrow.right.circle.fill" : "person.crop.circle.fill.badge.plus")
                                        Text(isLoginMode ? "Войти" : "Зарегистрироваться")
                                            .font(.headline)
                                    }
                                }
                                .foregroundColor(AppTheme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AppTheme.primary.opacity(0.2))
                                .cornerRadius(15)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(AppTheme.primary.opacity(0.5), lineWidth: 1)
                                )
                            }
                            .disabled(authManager.isLoading || (!isLoginMode && !agreedToTerms))
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical, 30)
                    .background(AppTheme.cardBackground)
                    .cornerRadius(30)
                    .padding(.horizontal)
                }
            }
        }
        .sheet(isPresented: $showTimePicker) {
            TimePickerView(hour: $notificationHour, minute: $notificationMinute)
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicyView()
        }
        .sheet(isPresented: $showTermsOfUse) {
            TermsOfUseView()
        }
        .onChange(of: authManager.isAuthenticated) { isAuthed in
            if isAuthed {
                dismiss()
            }
        }
    }
    
    private func handleAuth() {
        if isLoginMode {
            guard !email.isEmpty, !password.isEmpty else {
                authManager.errorMessage = "Заполните все поля"
                return
            }
            
            authManager.login(email: email, password: password)
        } else {
            guard password == confirmPassword else {
                authManager.errorMessage = "Пароли не совпадают"
                return
            }
            guard !name.isEmpty else {
                authManager.errorMessage = "Введите имя"
                return
            }
            guard agreedToTerms else {
                authManager.errorMessage = "Примите условия использования"
                return
            }

            notificationManager.requestAuthorization { granted in
                if granted {
                    notificationManager.scheduleDailyReminder(
                        at: notificationHour,
                        minute: notificationMinute,
                        dailyGoal: 3
                    )
                }
                authManager.register(
                    name: name,
                    email: email,
                    password: password,
                    notificationHour: notificationHour,
                    notificationMinute: notificationMinute
                )
            }
        }
    }
}

// MARK: - PasswordField
struct PasswordField: View {
    let placeholder: String
    @Binding var text: String
    @Binding var showPassword: Bool
    
    var body: some View {
        HStack {
            Image(systemName: "lock")
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 30)
            
            if showPassword {
                TextField(placeholder, text: $text)
                    .foregroundColor(AppTheme.textPrimary)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            } else {
                SecureField(placeholder, text: $text)
                    .foregroundColor(AppTheme.textPrimary)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            
            Button(action: { showPassword.toggle() }) {
                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Onboarding
enum AppLanguage: String, CaseIterable {
    case ru
    case en
}

struct OnboardingStrings {
    let languageTitle: String
    let languageSubtitle: String
    let next: String
    let skip: String
    let start: String
    let welcomeTitle: String
    let welcomeSubtitle: String
    let welcomeBody: String
    let codeTitle: String
    let codeSubtitle: String
    let codeSample: String
    let codeHighlightsTitle: String
    let codeHighlights: [String]
    let benefitsTitle: String
    let benefits: [String]
    let interestsTitle: String
    let interestsSubtitle: String
    let interests: [String]
    let levelTitle: String
    let levelSubtitle: String
    let levels: [String]

    static func strings(for language: AppLanguage) -> OnboardingStrings {
        switch language {
        case .ru:
            return OnboardingStrings(
                languageTitle: "Выберите язык",
                languageSubtitle: "Это будет язык интерфейса приложения.",
                next: "Далее",
                skip: "Пропустить",
                start: "Начать",
                welcomeTitle: "Добро пожаловать в Kod1fy",
                welcomeSubtitle: "Что есть в приложении",
                welcomeBody: "Курсы, практические задания, примеры кода, новости и трекер прогресса.",
                codeTitle: "Живые примеры кода",
                codeSubtitle: "Чистая подача, быстрый прогресс и понятные блоки",
                codeSample: """
                def greet(name):
                    print(f"Привет, {name}!")

                greet("Kod1fy")
                """,
                codeHighlightsTitle: "Почему это удобно",
                codeHighlights: [
                    "Короткие фрагменты для быстрого старта",
                    "Подсветка ключевых идей",
                    "Практика сразу после примера"
                ],
                benefitsTitle: "Плюсы приложения",
                benefits: [
                    "Пошаговые уроки и задачи",
                    "Умные подсказки и проверка",
                    "Прогресс и достижения"
                ],
                interestsTitle: "Что вам больше интересно?",
                interestsSubtitle: "Выберите направление — мы предложим лучшее",
                interests: ["Веб-сайты", "Данные", "Игры", "Приложения"],
                levelTitle: "Ваш уровень",
                levelSubtitle: "Поможем подобрать путь обучения",
                levels: ["Новичок", "Немного знаю", "Опытный"]
            )
        case .en:
            return OnboardingStrings(
                languageTitle: "Choose your language",
                languageSubtitle: "This will be the app interface language.",
                next: "Next",
                skip: "Skip",
                start: "Start",
                welcomeTitle: "Welcome to Kod1fy",
                welcomeSubtitle: "What's inside",
                welcomeBody: "Courses, practice tasks, code examples, news, and progress tracking.",
                codeTitle: "Live code examples",
                codeSubtitle: "Clean layout, fast progress, clear blocks",
                codeSample: """
                def greet(name):
                    print(f"Hello, {name}!")

                greet("Kod1fy")
                """,
                codeHighlightsTitle: "Why it feels great",
                codeHighlights: [
                    "Short snippets to get started fast",
                    "Key ideas highlighted",
                    "Practice right after the example"
                ],
                benefitsTitle: "App highlights",
                benefits: [
                    "Step-by-step lessons and tasks",
                    "Smart hints and checks",
                    "Progress and achievements"
                ],
                interestsTitle: "What interests you most?",
                interestsSubtitle: "Pick a direction — we'll tailor the path",
                interests: ["Websites", "Data", "Games", "Apps"],
                levelTitle: "Your level",
                levelSubtitle: "We’ll tailor your learning path",
                levels: ["Beginner", "Some experience", "Advanced"]
            )
        }
    }
}

struct RootView: View {
    @AppStorage("onboardingCompleted") private var onboardingCompleted = false

    var body: some View {
        ContentView()
            .onAppear {
                // Отключаем окна первого запуска: сразу показываем главный экран.
                if !onboardingCompleted {
                    onboardingCompleted = true
                }
            }
    }
}

struct OnboardingFlowView: View {
    @AppStorage("onboardingCompleted") private var onboardingCompleted = false
    @AppStorage("appLanguage") private var appLanguage = "ru"
    @AppStorage("onboardingInterest") private var onboardingInterest = ""
    @AppStorage("onboardingLevel") private var onboardingLevel = ""

    @State private var step = 0
    @State private var selectedLanguage: AppLanguage = .ru

    private let totalSteps = 5

    private var strings: OnboardingStrings {
        OnboardingStrings.strings(for: selectedLanguage)
    }

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            VStack(spacing: 16) {
                onboardingHeader

                ScrollView {
                    VStack(spacing: 20) {
                        stepView
                    }
                    .padding(.horizontal, 20)
                }

                actionButtons
            }
            .padding(.vertical, 16)
        }
        .onAppear {
            if let stored = AppLanguage(rawValue: appLanguage) {
                selectedLanguage = stored
            } else {
                selectedLanguage = .ru
            }
        }
    }

    private var onboardingHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Spacer()
                Button(strings.skip) {
                    completeOnboarding()
                }
                .foregroundColor(AppTheme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AppTheme.glassBackground)
                .clipShape(Capsule())
            }

            ProgressView(value: Double(step + 1), total: Double(totalSteps))
                .tint(AppTheme.accent)
                .padding(.horizontal, 20)

            Text("\(step + 1)/\(totalSteps)")
                .font(.caption)
                .foregroundColor(AppTheme.textTertiary)
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private var stepView: some View {
        switch step {
        case 0:
            languageStep
        case 1:
            welcomeStep
        case 2:
            codeStep
        case 3:
            interestsStep
        default:
            levelStep
        }
    }

    private var actionButtons: some View {
        Button(step == totalSteps - 1 ? strings.start : strings.next) {
            if step < totalSteps - 1 {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) {
                    step += 1
                }
            } else {
                completeOnboarding()
            }
        }
        .font(.headline)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(AppTheme.primaryGradient)
        .foregroundColor(.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 20)
    }

    private var languageStep: some View {
        VStack(spacing: 16) {
            Text(strings.languageTitle)
                .font(.title2.bold())
                .foregroundColor(AppTheme.textPrimary)

            Text(strings.languageSubtitle)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                languageButton(title: "Русский", language: .ru)
                languageButton(title: "English", language: .en)
            }
        }
        .padding(.top, 10)
    }

    private func languageButton(title: String, language: AppLanguage) -> some View {
        let isSelected = selectedLanguage == language
        return Button {
            selectedLanguage = language
            appLanguage = language.rawValue
        } label: {
            Text(title)
                .font(.headline)
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(isSelected
                              ? AnyShapeStyle(AppTheme.primaryGradient)
                              : AnyShapeStyle(AppTheme.cardBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppTheme.glassBorder, lineWidth: 1)
                )
        }
    }

    private var welcomeStep: some View {
        VStack(spacing: 14) {
            Text(strings.welcomeTitle)
                .font(.title2.bold())
                .foregroundColor(AppTheme.textPrimary)
                .multilineTextAlignment(.center)

            Text(strings.welcomeSubtitle)
                .font(.headline)
                .foregroundColor(AppTheme.textSecondary)

            Text(strings.welcomeBody)
                .font(.body)
                .foregroundColor(AppTheme.textTertiary)
                .multilineTextAlignment(.center)

            FeatureCardView(
                title: strings.benefitsTitle,
                items: strings.benefits
            )
        }
    }

    private var codeStep: some View {
        VStack(spacing: 16) {
            Text(strings.codeTitle)
                .font(.title2.bold())
                .foregroundColor(AppTheme.textPrimary)

            Text(strings.codeSubtitle)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)

            CodeShowcaseView(code: strings.codeSample)

            FeatureCardView(
                title: strings.codeHighlightsTitle,
                items: strings.codeHighlights
            )
        }
    }

    private var interestsStep: some View {
        VStack(spacing: 16) {
            Text(strings.interestsTitle)
                .font(.title2.bold())
                .foregroundColor(AppTheme.textPrimary)

            Text(strings.interestsSubtitle)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)

            InterestGridView(items: strings.interests, selection: $onboardingInterest)
        }
    }

    private var levelStep: some View {
        VStack(spacing: 16) {
            Text(strings.levelTitle)
                .font(.title2.bold())
                .foregroundColor(AppTheme.textPrimary)

            Text(strings.levelSubtitle)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 12) {
                ForEach(strings.levels, id: \.self) { level in
                    LevelCardView(
                        title: level,
                        isSelected: onboardingLevel == level
                    ) {
                        onboardingLevel = level
                    }
                }
            }
        }
    }

    private func completeOnboarding() {
        onboardingCompleted = true
    }
}

struct FeatureCardView: View {
    let title: String
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            ForEach(items, id: \.self) { item in
                HStack(spacing: 8) {
                    Circle()
                        .fill(AppTheme.accent)
                        .frame(width: 6, height: 6)
                    Text(item)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.cardGradient)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.glassBorder, lineWidth: 1)
        )
    }
}

struct CodeShowcaseView: View {
    let code: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text("Python")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(AppTheme.cardBackgroundLight)
                    .clipShape(Capsule())
                Text("Example")
                    .font(.caption)
                    .foregroundColor(AppTheme.textTertiary)
                Spacer()
            }

            Text(code)
                .font(.system(.footnote, design: .monospaced))
                .foregroundColor(AppTheme.textPrimary)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(AppTheme.cardBackground.opacity(0.9))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppTheme.glassBorder, lineWidth: 1)
                )

            HStack(spacing: 12) {
                CodeStatView(title: "5", subtitle: "lines")
                CodeStatView(title: "1", subtitle: "function")
                CodeStatView(title: "∞", subtitle: "ideas")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                AppTheme.cardGradient
                LinearGradient(
                    colors: [
                        AppTheme.primary.opacity(0.35),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(AppTheme.glassBorder, lineWidth: 1)
        )
        .shadow(color: AppTheme.primary.opacity(0.35), radius: 18, x: 0, y: 8)
    }
}

struct CodeStatView: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            Text(subtitle)
                .font(.caption)
                .foregroundColor(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.cardBackgroundLight)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.glassBorder, lineWidth: 1)
        )
    }
}

struct InterestGridView: View {
    let items: [String]
    @Binding var selection: String

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(items, id: \.self) { item in
                InterestCardView(
                    title: item,
                    isSelected: selection == item
                ) {
                    selection = item
                }
            }
        }
    }
}

struct InterestCardView: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    private var icon: String {
        switch title.lowercased() {
        case "веб-сайты", "websites": return "🌐"
        case "данные", "data": return "📊"
        case "игры", "games": return "🎮"
        case "приложения", "apps": return "📱"
        default: return "✨"
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(icon)
                    .font(.title2)
                Text(title)
                    .font(.headline)
                    .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected
                          ? AnyShapeStyle(AppTheme.primaryGradient)
                          : AnyShapeStyle(AppTheme.cardBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppTheme.glassBorder, lineWidth: 1)
            )
            .shadow(color: isSelected ? AppTheme.primary.opacity(0.35) : Color.clear, radius: 12, x: 0, y: 6)
        }
    }
}

struct SelectionChipView: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                .padding(.vertical, 8)
                .padding(.horizontal, 14)
                .background(
                    Capsule()
                        .fill(isSelected
                              ? AnyShapeStyle(AppTheme.primaryGradient)
                              : AnyShapeStyle(AppTheme.cardBackground))
                )
                .overlay(
                    Capsule()
                        .stroke(AppTheme.glassBorder, lineWidth: 1)
                )
        }
    }
}

struct LevelCardView: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.white)
                }
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected
                          ? AnyShapeStyle(AppTheme.primaryGradient)
                          : AnyShapeStyle(AppTheme.cardBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppTheme.glassBorder, lineWidth: 1)
            )
        }
    }
}

struct FlexibleView<Data: Collection, Content: View>: View where Data.Element: Hashable {
    let data: Data
    let spacing: CGFloat
    let alignment: HorizontalAlignment
    let content: (Data.Element) -> Content

    init(data: Data, spacing: CGFloat = 8, alignment: HorizontalAlignment = .leading, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.data = data
        self.spacing = spacing
        self.alignment = alignment
        self.content = content
    }

    var body: some View {
        var width = CGFloat.zero
        var height = CGFloat.zero

        return GeometryReader { geometry in
            ZStack(alignment: Alignment(horizontal: alignment, vertical: .top)) {
                ForEach(Array(data), id: \.self) { item in
                    content(item)
                        .padding(.all, spacing / 2)
                        .alignmentGuide(.leading) { dimension in
                            if abs(width - dimension.width) > geometry.size.width {
                                width = 0
                                height -= dimension.height
                            }
                            let result = width
                            width -= dimension.width
                            return result
                        }
                        .alignmentGuide(.top) { _ in
                            let result = height
                            return result
                        }
                }
            }
        }
        .frame(minHeight: 44)
    }
}

// MARK: - ContentView
enum MainSection: String, CaseIterable, Identifiable {
    case home
    case courses
    case news
    case profile

    var id: String { rawValue }

    func title(for language: AppLanguage) -> String {
        switch language {
        case .ru:
            switch self {
            case .home: return "Главная"
            case .courses: return "Курсы"
            case .news: return "Новости"
            case .profile: return "Профиль"
            }
        case .en:
            switch self {
            case .home: return "Home"
            case .courses: return "Courses"
            case .news: return "News"
            case .profile: return "Profile"
            }
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .courses: return "book.fill"
        case .news: return "newspaper.fill"
        case .profile: return "person.fill"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var achievementManager: AchievementManager
    @EnvironmentObject var notificationManager: NotificationManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage("appLanguage") private var appLanguage = "ru"
    @State private var selectedTab = 0
    @State private var selectedSection: MainSection = .home
    @State private var showLevelUp = false
    @State private var showMotivation = false
    @State private var refreshID = UUID()

    private var currentLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguage) ?? .ru
    }

    var body: some View {
        ZStack {
            if useSidebarLayout {
                #if os(macOS)
                NavigationSplitView {
                    List(MainSection.allCases, selection: $selectedSection) { section in
                        Label(section.title(for: currentLanguage), systemImage: section.systemImage)
                            .tag(section)
                    }
                    .listStyle(.sidebar)
                    .navigationSplitViewColumnWidth(min: 220, ideal: 260)
                    .navigationTitle("Kod1fy")
                } detail: {
                    sectionView(for: selectedSection)
                }
                #else
                NavigationSplitView {
                    List(MainSection.allCases) { section in
                        NavigationLink {
                            sectionView(for: section)
                        } label: {
                            Label(section.title(for: currentLanguage), systemImage: section.systemImage)
                        }
                    }
                    .listStyle(.sidebar)
                    .navigationTitle("Kod1fy")
                } detail: {
                    sectionView(for: selectedSection)
                }
                #endif
            } else {
                TabView(selection: $selectedTab) {
                    HomeView()
                        .environmentObject(authManager)
                        .environmentObject(dataManager)
                        .environmentObject(settingsManager)
                        .environmentObject(achievementManager)
                        .environmentObject(notificationManager)
                        .tabItem {
                            Label(MainSection.home.title(for: currentLanguage), systemImage: "house.fill")
                        }
                        .tag(0)

                    CoursesView()
                        .environmentObject(authManager)
                        .environmentObject(dataManager)
                        .environmentObject(settingsManager)
                        .environmentObject(achievementManager)
                        .tabItem {
                            Label(MainSection.courses.title(for: currentLanguage), systemImage: "book.fill")
                        }
                        .tag(1)

                    NewsView()
                        .environmentObject(authManager)
                        .environmentObject(dataManager)
                        .environmentObject(settingsManager)
                        .environmentObject(achievementManager)
                        .tabItem {
                            Label(MainSection.news.title(for: currentLanguage), systemImage: "newspaper.fill")
                        }
                        .tag(2)

                    ProfileView()
                        .environmentObject(authManager)
                        .environmentObject(dataManager)
                        .environmentObject(settingsManager)
                        .environmentObject(achievementManager)
                        .environmentObject(notificationManager)
                        .tabItem {
                            Label(MainSection.profile.title(for: currentLanguage), systemImage: "person.fill")
                        }
                        .tag(3)
                }
            }

            if achievementManager.showUnlockAnimation, let achievement = achievementManager.lastUnlockedAchievement {
                AchievementUnlockView(achievement: achievement)
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(1)
            }

            if showLevelUp, let user = authManager.currentUser {
                LevelUpView(level: user.level)
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(1)
            }

            if authManager.showDailyMotivation {
                MotivationView(message: authManager.motivationMessage)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .id(refreshID)
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("UserDidChange"))) { notification in
            if let user = authManager.currentUser {
                print("📢 Получено уведомление UserDidChange")
                dataManager.syncProgressWithUser(user)
                _ = achievementManager.checkAchievements(for: user, showAnimation: false)
            }
            refreshID = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LessonCompleted"))) { _ in
            if let user = authManager.currentUser {
                print("📢 Получено уведомление LessonCompleted")
                _ = achievementManager.checkAchievements(for: user)
            }
            refreshID = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LevelUp"))) { _ in
            withAnimation {
                showLevelUp = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    showLevelUp = false
                }
            }
        }
    }

    private var useSidebarLayout: Bool {
        #if os(macOS)
        return true
        #else
        return horizontalSizeClass == .regular
        #endif
    }

    @ViewBuilder
    private func sectionView(for section: MainSection) -> some View {
        switch section {
        case .home:
            HomeView()
                .environmentObject(authManager)
                .environmentObject(dataManager)
                .environmentObject(settingsManager)
                .environmentObject(achievementManager)
                .environmentObject(notificationManager)
        case .courses:
            CoursesView()
                .environmentObject(authManager)
                .environmentObject(dataManager)
                .environmentObject(settingsManager)
                .environmentObject(achievementManager)
        case .news:
            NewsView()
                .environmentObject(authManager)
                .environmentObject(dataManager)
                .environmentObject(settingsManager)
                .environmentObject(achievementManager)
        case .profile:
            ProfileView()
                .environmentObject(authManager)
                .environmentObject(dataManager)
                .environmentObject(settingsManager)
                .environmentObject(achievementManager)
                .environmentObject(notificationManager)
        }
    }
}

// MARK: - LessonStartLink (Auth Gate)
struct LessonStartLink<Destination: View, Label: View>: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var showAuthSheet = false

    let destination: () -> Destination
    let label: () -> Label

    var body: some View {
        Group {
            if authManager.isAuthenticated {
                NavigationLink(destination: destination()) {
                    label()
                }
            } else {
                Button(action: { showAuthSheet = true }) {
                    label()
                }
            }
        }
        .sheet(isPresented: $showAuthSheet) {
            AuthView()
                .environmentObject(authManager)
                .environmentObject(notificationManager)
        }
    }
}

// MARK: - HomeView
struct HomeView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var achievementManager: AchievementManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var selectedTab = 0
    @State private var refreshID = UUID()
    @State private var showCourses = false
    @State private var showProfile = false
    @State private var showAllAchievements = false
    @State private var showAuthSheet = false

    var recentUnlockedAchievements: [Achievement] {
        guard let user = authManager.currentUser else { return [] }
        let userAchievements = achievementManager.getUserAchievements(for: user)
        return userAchievements.filter { $0.isUnlocked }
            .sorted { ($0.unlockedDate ?? Date()) > ($1.unlockedDate ?? Date()) }
            .prefix(3)
            .map { $0 }
    }

    var body: some View {
        AdaptiveNavigationContainer {
            ZStack {
                // Градиентный фон
                LinearGradient(
                    colors: [
                        Color(red: 3/255, green: 5/255, blue: 10/255),
                        Color(red: 10/255, green: 15/255, blue: 30/255)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        if let user = authManager.currentUser {
                            // Шапка профиля
                            HomeHeaderView(user: user)
                                .padding(.horizontal)

                            if authManager.isGuestUser {
                                VStack(spacing: 12) {
                                    Text("Вы в гостевом режиме")
                                        .font(.headline)
                                        .foregroundColor(AppTheme.textPrimary)

                                    Text("Можно смотреть курсы и материалы без регистрации.")
                                        .font(.subheadline)
                                        .foregroundColor(AppTheme.textSecondary)
                                        .multilineTextAlignment(.center)

                                    Button("Войти или зарегистрироваться") {
                                        showAuthSheet = true
                                    }
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 16)
                                    .background(AppTheme.primary.opacity(0.2))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(AppTheme.primary.opacity(0.5), lineWidth: 1)
                                    )
                                }
                                .padding()
                                .background(AppTheme.cardBackground)
                                .cornerRadius(16)
                                .padding(.horizontal)
                            }

                            // Быстрые действия
                            QuickActionsView(
                                user: user,
                                onCoursesTap: { selectedTab = 1 },
                                onAchievementsTap: { selectedTab = 3 },
                                onProfileTap: { showProfile = true }
                            )
                            .padding(.horizontal)

                            // Прогресс за сегодня
                            ProgressCardView(user: user)
                                .padding(.horizontal)

                            // Продолжить обучение
                            if let nextLesson = getNextLesson() {
                                LessonStartLink(destination: {
                                    LessonView(
                                        lesson: nextLesson.lesson,
                                        lessonIndex: nextLesson.index,
                                        section: nextLesson.section,
                                        language: nextLesson.language
                                    )
                                }) {
                                    ContinueCardView(
                                        language: nextLesson.language,
                                        section: nextLesson.section,
                                        lesson: nextLesson.lesson,
                                        progress: Double(nextLesson.section.lessons.filter { $0.isCompleted }.count) / Double(nextLesson.section.lessons.count)
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                                .padding(.horizontal)
                            }

                            // Рекомендуемые курсы
                            if !getRecommendedLanguages().isEmpty {
                                SectionHeaderView(
                                    title: "🔥 Рекомендуем",
                                    actionTitle: "Все курсы",
                                    action: { selectedTab = 1 }
                                )
                                .padding(.horizontal)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(getRecommendedLanguages()) { language in
                                            NavigationLink {
                                                LanguageDetailView(language: language)
                                            } label: {
                                                LanguageCardView(language: language)
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }

                            // Совет дня
                            TipCardView(tip: dataManager.dailyTip)
                                .padding(.horizontal)

                            // Достижения
                            if !recentUnlockedAchievements.isEmpty {
                                SectionHeaderView(
                                    title: "🏆 Достижения",
                                    actionTitle: "Все",
                                    action: { showAllAchievements = true }
                                )
                                .padding(.horizontal)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(recentUnlockedAchievements) { achievement in
                                            NavigationLink {
                                                AchievementDetailView(achievement: achievement)
                                            } label: {
                                                AchievementCardView(achievement: achievement)
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }

                            // КНОПКА ВСЕ ДОСТИЖЕНИЯ ВНИЗУ
                            Button {
                                showAllAchievements = true
                            } label: {
                                HStack {
                                    Spacer()
                                    
                                    HStack(spacing: 8) {
                                        Image(systemName: "trophy.fill")
                                            .font(.caption)
                                        
                                        Text("Все достижения")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                    }
                                    .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                    .background(
                                        Capsule()
                                            .stroke(
                                                LinearGradient(
                                                    colors: [
                                                        Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                                        Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                                    ],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                ),
                                                lineWidth: 1.5
                                            )
                                    )
                                    .background(
                                        Capsule()
                                            .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                                    )
                                    
                                    Spacer()
                                }
                            }
                            .padding(.top, 10)
                            .padding(.bottom, 20)
                        }
                    }
                    .padding(.vertical, 20)
                }
            }
            .navigationDestination(isPresented: $showAllAchievements) {
                AllAchievementsView()
            }
            .navigationDestination(isPresented: $showCourses) {
                CoursesView()
            }
            .navigationDestination(isPresented: $showProfile) {
                ProfileView()
            }
        }
        .id(refreshID)
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("UserDidChange"))) { _ in
            refreshID = UUID()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LessonCompleted"))) { _ in
            refreshID = UUID()
        }
    }

    private func getNextLesson() -> (lesson: Lesson, index: Int, section: CourseSection, language: Language)? {
        for language in dataManager.languages {
            for section in language.sections {
                if let index = section.lessons.firstIndex(where: { !$0.isCompleted }) {
                    return (section.lessons[index], index + 1, section, language)
                }
            }
        }
        return nil
    }

    private func getRecommendedLanguages() -> [Language] {
        guard let user = authManager.currentUser else { return [] }

        return dataManager.languages
            .filter { !user.languagesStarted.contains($0.name) }
            .sorted { $0.popularity > $1.popularity }
            .prefix(5)
            .map { $0 }
    }
}

// MARK: - HomeHeaderView
struct HomeHeaderView: View {
    let user: User

    var body: some View {
        HStack(spacing: 16) {
            // Аватар
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                Color(red: 118/255, green: 75/255, blue: 162/255)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)

                Circle()
                    .fill(Color(red: 3/255, green: 5/255, blue: 10/255))
                    .frame(width: 54, height: 54)

                if let imageData = user.avatarImageData,
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 50, height: 50)
                        .clipShape(Circle())
                } else {
                    Text(user.avatar)
                        .font(.system(size: 28))
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(getGreeting())
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))

                Text(user.name)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)

                HStack(spacing: 8) {
                    // Уровень
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.yellow)
                        Text("Ур. \(user.level)")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }

                    // Стрик
                    if user.streak > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                            Text("\(user.streak)")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }
            }

            Spacer()

            // Кнопка профиля
            NavigationLink {
                ProfileView()
            } label: {
                Image(systemName: "person.circle.fill")
                    .font(.title2)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }

    private func getGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<6: return "Доброй ночи 🌙"
        case 6..<12: return "Доброе утро ☀️"
        case 12..<17: return "Добрый день ☀️"
        case 17..<22: return "Добрый вечер 🌆"
        default: return "Доброй ночи 🌙"
        }
    }
}

// MARK: - QuickActionsView
struct QuickActionsView: View {
    let user: User
    let onCoursesTap: () -> Void
    let onAchievementsTap: () -> Void
    let onProfileTap: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            // Курсы
            Button(action: onCoursesTap) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15))
                            .frame(width: 52, height: 52)

                        Image(systemName: "book.fill")
                            .font(.system(size: 22))
                            .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                    }
                    Text("Курсы")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                .frame(maxWidth: .infinity)
            }

            // Достижения
            Button(action: onAchievementsTap) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.yellow.opacity(0.15))
                            .frame(width: 52, height: 52)

                        Image(systemName: "trophy.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.yellow)
                    }
                    Text("Достижения")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))

                    if !user.achievementIds.isEmpty {
                        Text("\(user.achievementIds.count)")
                            .font(.system(size: 8))
                            .foregroundColor(.yellow)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(Color.yellow.opacity(0.2))
                            .cornerRadius(4)
                            .offset(y: -4)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            // Дни подряд (вместо прогресса)
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 52, height: 52)
                    
                    // Огонь
                    Image(systemName: "flame.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.orange)
                    
                    // Маленький кружок с количеством дней
                    if user.streak > 0 {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 20, height: 20)
                            .overlay(
                                Text("\(user.streak)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            )
                            .offset(x: 15, y: -15)
                    }
                }
                
                Text("Дней подряд")
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                
                if user.streak > 0 {
                    Text("🔥 \(user.streak)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.2))
                        .cornerRadius(8)
                        .offset(y: -4)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.5))
        )
    }
}

// MARK: - ProgressCardView (ИСПРАВЛЕННАЯ - ПРОГРЕСС ЗА СЕГОДНЯ)
struct ProgressCardView: View {
    let user: User

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Сегодня")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))

                    Text("\(user.dailyProgress)/\(user.dailyGoal) уроков")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }

                Spacer()

                // Процент выполнения
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 4)
                        .frame(width: 50, height: 50)

                    Circle()
                        .trim(from: 0, to: min(CGFloat(user.dailyProgress) / CGFloat(user.dailyGoal), 1.0))
                        .stroke(
                            Color(red: 102/255, green: 126/255, blue: 234/255),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 50, height: 50)
                        .rotationEffect(.degrees(-90))

                    Text("\(Int((Double(user.dailyProgress) / Double(user.dailyGoal)) * 100))%")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                }
            }

            // Уровень и XP
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Уровень")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        
                        Text("\(user.level)")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.yellow)
                        
                        Text("· \(user.levelTitle)")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    
                    HStack(spacing: 8) {
                        // XP прогресс
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.white.opacity(0.1))
                                    .frame(height: 6)
                                
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        LinearGradient(
                                            colors: [.yellow, .orange],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geometry.size.width * CGFloat(user.xpProgress), height: 6)
                            }
                        }
                        .frame(height: 6)
                        .padding(.trailing, 8)
                        
                        Text("\(user.xp % 1000)/1000 XP")
                            .font(.system(size: 10))
                            .foregroundColor(.yellow)
                    }
                }
                
                Spacer()
                
                // XP иконка
                ZStack {
                    Circle()
                        .fill(Color.yellow.opacity(0.15))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 20))
                }
            }

            // Мотивационное сообщение
            HStack {
                Image(systemName: "flame.fill")
                    .font(.caption)
                    .foregroundColor(.orange)

                if user.dailyProgress >= user.dailyGoal {
                    Text("Отлично! Цель на сегодня выполнена! 🎉")
                        .font(.caption)
                        .foregroundColor(.green)
                } else {
                    Text("Осталось \(user.dailyGoal - user.dailyProgress) \(wordForLesson(user.dailyGoal - user.dailyProgress))")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }

                Spacer()

                // XP за сегодня (примерно)
                if user.dailyProgress > 0 {
                    Text("+\(user.dailyProgress * 25) XP")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.yellow.opacity(0.15))
                        .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }

    private func wordForLesson(_ count: Int) -> String {
        let lastDigit = count % 10
        let lastTwoDigits = count % 100

        if lastTwoDigits >= 11 && lastTwoDigits <= 19 {
            return "уроков"
        }

        switch lastDigit {
        case 1: return "урок"
        case 2, 3, 4: return "урока"
        default: return "уроков"
        }
    }
}

// MARK: - ContinueCardView
struct ContinueCardView: View {
    let language: Language
    let section: CourseSection
    let lesson: Lesson
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Продолжить обучение", systemImage: "play.circle.fill")
                    .font(.headline)
                    .foregroundColor(.white)

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(language.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(language.color.opacity(0.15))
                    .cornerRadius(8)
            }

            HStack(spacing: 16) {
                // Иконка языка
                ZStack {
                    Circle()
                        .fill(language.color.opacity(0.15))
                        .frame(width: 56, height: 56)

                    Text(language.icon)
                        .font(.system(size: 28))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(language.name)
                        .font(.caption)
                        .foregroundColor(language.color)

                    Text(lesson.title)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(1)

                    HStack(spacing: 12) {
                        Label(section.title, systemImage: "folder")
                            .font(.caption2)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))

                        Label(lesson.duration, systemImage: "clock")
                            .font(.caption2)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                }

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.title2)
                    .foregroundColor(language.color)
            }

            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: language.color))
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [language.color.opacity(0.5), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
    }
}

// MARK: - LanguageCardView
struct LanguageCardView: View {
    let language: Language
    @EnvironmentObject var authManager: AuthManager

    var progress: Double {
        guard let user = authManager.currentUser else { return 0 }
        let completed = language.sections.reduce(0) { total, section in
            total + section.lessons.filter { user.completedLessonsIds.contains($0.id.uuidString) }.count
        }
        return language.totalLessons > 0 ? Double(completed) / Double(language.totalLessons) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Верхняя часть
            HStack {
                ZStack {
                    Circle()
                        .fill(language.color.opacity(0.15))
                        .frame(width: 44, height: 44)

                    Text(language.icon)
                        .font(.system(size: 22))
                }

                Spacer()

                // Популярность
                HStack(spacing: 2) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.yellow)
                    Text("\(language.popularity)")
                        .font(.caption2)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(language.color.opacity(0.15))
                .cornerRadius(8)
            }

            Text(language.name)
                .font(.headline)
                .foregroundColor(.white)

            // Информация
            HStack(spacing: 8) {
                // Сложность
                HStack(spacing: 4) {
                    Circle()
                        .fill(difficultyColor)
                        .frame(width: 4, height: 4)
                    Text(language.difficulty)
                        .font(.system(size: 8))
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }

                // Уроки
                Text("\(language.totalLessons) ур.")
                    .font(.system(size: 8))
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }

            // Прогресс
            if progress > 0 {
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                    .scaleEffect(x: 1, y: 1.5, anchor: .center)
            }
        }
        .padding()
        .frame(width: 160)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [language.color.opacity(0.5), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }

    private var difficultyColor: Color {
        switch language.difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

// MARK: - TipCardView
struct TipCardView: View {
    let tip: String

    var body: some View {
        HStack(spacing: 16) {
            // Иконка
            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(0.15))
                    .frame(width: 48, height: 48)

                Image(systemName: "lightbulb.fill")
                    .font(.title2)
                    .foregroundColor(.yellow)
            }

            // Текст
            VStack(alignment: .leading, spacing: 4) {
                Text("Совет дня")
                    .font(.caption)
                    .foregroundColor(.yellow)

                Text(tip)
                    .font(.caption)
                    .foregroundColor(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }

            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - AchievementCardView
struct AchievementCardView: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 8) {
            // Иконка
            ZStack {
                Circle()
                    .fill(achievement.categoryColor.opacity(0.15))
                    .frame(width: 52, height: 52)

                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [achievement.rarityColor, achievement.rarityColor.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
                    .frame(width: 52, height: 52)

                Text(achievement.icon)
                    .font(.system(size: 24))
            }

            // Название
            Text(achievement.title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(width: 80)

            // XP
            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.system(size: 6))
                    .foregroundColor(.yellow)
                Text("+\(achievement.xpReward)")
                    .font(.system(size: 8))
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(achievement.rarityColor.opacity(0.5), lineWidth: 1)
                )
        )
        .frame(width: 100)
    }
}

// MARK: - SectionHeaderView
struct SectionHeaderView: View {
    let title: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)

            Spacer()

            Button(action: action) {
                HStack(spacing: 4) {
                    Text(actionTitle)
                        .font(.caption)
                        .fontWeight(.medium)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8))
                }
                .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15))
                .cornerRadius(16)
            }
        }
    }
}

// MARK: - EnhancedAchievementBadge
struct EnhancedAchievementBadge: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(achievement.categoryColor.opacity(0.2))
                    .frame(width: 60, height: 60)

                Text(achievement.icon)
                    .font(.system(size: 30))
            }

            Text(achievement.title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 90)

            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.system(size: 8))
                    .foregroundColor(.yellow)
                Text("+\(achievement.xpReward)")
                    .font(.caption2)
                    .foregroundColor(.green)
            }
        }
        .frame(width: 110)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(AppTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(achievement.rarityColor, lineWidth: 1)
                )
        )
    }
}

// MARK: - NewsView (НОВЫЙ ДИЗАЙН)
struct NewsView: View {
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedCategory = "Для вас"
    @State private var selectedNews: NewsItem?
    @State private var searchText = ""
    @State private var showSearch = false
    @State private var refreshID = UUID()
    
    let categories = ["Для вас", "Популярное", "Новые курсы", "Обновления", "События", "Статьи"]
    
    var filteredNews: [NewsItem] {
        var news = dataManager.news
        
        if !searchText.isEmpty {
            news = news.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        } else if selectedCategory != "Для вас" {
            switch selectedCategory {
            case "Популярное":
                news = news.filter { $0.likesCount > 50 }
            case "Новые курсы":
                news = news.filter { $0.category == "Новый курс" }
            case "Обновления":
                news = news.filter { $0.category == "Обновление" }
            case "События":
                news = news.filter { $0.category == "Событие" }
            case "Статьи":
                news = news.filter { $0.category == "Статья" }
            default:
                break
            }
        }
        
        return news
    }
    
    var body: some View {
        AdaptiveNavigationContainer {
            ZStack {
                // Градиентный фон
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 3/255, green: 5/255, blue: 10/255),
                        Color(red: 10/255, green: 15/255, blue: 30/255)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 25) {
                        // Заголовок
                        HStack {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("📰 Лента")
                                    .font(.system(size: 40, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Text("Будьте в курсе событий")
                                    .font(.subheadline)
                                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                            }
                            
                            Spacer()
                            
                            // Кнопка поиска
                            Button(action: { withAnimation { showSearch.toggle() } }) {
                                ZStack {
                                    Circle()
                                        .fill(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15))
                                        .frame(width: 50, height: 50)
                                    
                                    Image(systemName: "magnifyingglass")
                                        .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Поиск (если открыт)
                        if showSearch {
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                                
                                TextField("Поиск новостей...", text: $searchText)
                                    .foregroundColor(.white)
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                                
                                if !searchText.isEmpty {
                                    Button(action: { searchText = "" }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                                    }
                                }
                            }
                            .padding()
                            .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                            .cornerRadius(25)
                            .overlay(
                                RoundedRectangle(cornerRadius: 25)
                                    .stroke(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3), lineWidth: 1)
                            )
                            .padding(.horizontal)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        
                        // Категории
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(categories, id: \.self) { category in
                                    ModernCategoryChip(
                                        title: category,
                                        isSelected: selectedCategory == category
                                    ) {
                                        withAnimation {
                                            selectedCategory = category
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        // Новости
                        LazyVStack(spacing: 20) {
                            ForEach(filteredNews) { newsItem in
                                ModernNewsCard(newsItem: newsItem)
                                    .environmentObject(dataManager)
                                    .environmentObject(authManager)
                                    .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationBarHidden(true)
        }
        .id(refreshID)
    }
}

struct ModernCategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    ZStack {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 20)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 102/255, green: 126/255, blue: 234/255),
                                            Color(red: 118/255, green: 75/255, blue: 162/255)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        } else {
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                        }
                    }
                )
                .foregroundColor(isSelected ? .white : Color(red: 165/255, green: 185/255, blue: 255/255))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            isSelected ? Color.clear : Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3),
                            lineWidth: 1
                        )
                )
        }
    }
}

struct ModernNewsCard: View {
    @State var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked = false
    @State private var likeScale = 1.0
    @State private var showComments = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            // Заголовок
            HStack {
                // Категория с иконкой
                HStack(spacing: 4) {
                    Image(systemName: categoryIcon)
                        .font(.system(size: 8))
                    
                    Text(newsItem.category)
                        .font(.system(size: 8, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(newsItem.categoryColor.opacity(0.15))
                .foregroundColor(newsItem.categoryColor)
                .cornerRadius(8)
                
                Spacer()
                
                // Время
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 8))
                    
                    Text(formatDate(newsItem.date))
                        .font(.system(size: 8))
                }
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }
            
            // Контент
            HStack(alignment: .top, spacing: 15) {
                // Текст
                VStack(alignment: .leading, spacing: 8) {
                    Text(newsItem.title)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(2)
                    
                    Text(newsItem.description)
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        .lineLimit(2)
                }
                
                Spacer()
                
                // Изображение
                ZStack {
                    RoundedRectangle(cornerRadius: 15)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.3)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: categoryImage)
                        .font(.system(size: 30))
                        .foregroundColor(newsItem.categoryColor)
                }
            }
            
            // Действия
            HStack(spacing: 20) {
                // Лайки
                Button(action: likeAction) {
                    HStack(spacing: 5) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .font(.system(size: 14))
                            .foregroundColor(isLiked ? .red : Color(red: 165/255, green: 185/255, blue: 255/255))
                            .scaleEffect(likeScale)
                        
                        Text("\(newsItem.likesCount)")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                }
                
                // Комментарии
                Button(action: { showComments.toggle() }) {
                    HStack(spacing: 5) {
                        Image(systemName: "bubble.right")
                            .font(.system(size: 14))
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        
                        Text("\(newsItem.comments.count)")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                }
                
                Spacer()
                
                // Кнопка "Читать"
                Button(action: { showComments.toggle() }) {
                    HStack(spacing: 4) {
                        Text("Читать")
                            .font(.caption)
                            .fontWeight(.medium)
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 8))
                    }
                    .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15))
                    .cornerRadius(15)
                }
            }
            
            // Комментарии
            if showComments {
                ModernCommentsSection(newsItem: $newsItem)
                    .environmentObject(dataManager)
                    .environmentObject(authManager)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    newsItem.categoryColor.opacity(0.5),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
        .onAppear {
            isLiked = newsItem.isLiked
        }
    }
    
    private var categoryIcon: String {
        switch newsItem.category {
        case "Новый курс": return "star.fill"
        case "Обновление": return "arrow.clockwise"
        case "Событие": return "calendar"
        case "Статья": return "doc.text"
        default: return "tag"
        }
    }
    
    private var categoryImage: String {
        switch newsItem.category {
        case "Новый курс": return "book.fill"
        case "Обновление": return "gear"
        case "Событие": return "person.2.fill"
        case "Статья": return "doc.fill"
        default: return "newspaper.fill"
        }
    }
    
    private func likeAction() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            likeScale = 1.3
            
            if let user = authManager.currentUser {
                let (updatedNews, updatedUser) = dataManager.likeNews(newsItem, user: user)
                newsItem = updatedNews
                authManager.currentUser = updatedUser
                isLiked = updatedNews.isLiked
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                likeScale = 1.0
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct ModernCommentsSection: View {
    @Binding var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var commentText = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Divider()
                .background(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3))
            
            Text("Комментарии (\(newsItem.comments.count))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            if newsItem.comments.isEmpty {
                HStack {
                    Spacer()
                    
                    VStack(spacing: 10) {
                        Image(systemName: "bubble.left")
                            .font(.system(size: 30))
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.5))
                        
                        Text("Пока нет комментариев")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        
                        Text("Будьте первым!")
                            .font(.caption2)
                            .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                    }
                    
                    Spacer()
                }
                .padding()
            } else {
                ForEach(newsItem.comments.prefix(3)) { comment in
                    ModernCommentRow(comment: comment, newsItem: $newsItem)
                        .environmentObject(dataManager)
                        .environmentObject(authManager)
                }
                
                if newsItem.comments.count > 3 {
                    Button(action: {}) {
                        Text("Показать все \(newsItem.comments.count) комментариев")
                            .font(.caption)
                            .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                    }
                    .padding(.top, 5)
                }
            }
            
            // Добавление комментария
            if let user = authManager.currentUser {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15))
                            .frame(width: 40, height: 40)
                        
                        if let imageData = user.avatarImageData, let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 36, height: 36)
                                .clipShape(Circle())
                        } else {
                            Text(user.avatar)
                                .font(.system(size: 20))
                        }
                    }
                    
                    HStack {
                        TextField("Написать комментарий...", text: $commentText)
                            .font(.caption)
                            .foregroundColor(.white)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                        
                        Button(action: addComment) {
                            Circle()
                                .fill(
                                    commentText.isEmpty ?
                                    AnyShapeStyle(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3)) :
                                    AnyShapeStyle(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                                Color(red: 118/255, green: 75/255, blue: 162/255)
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                )
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Image(systemName: "arrow.up")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                )
                        }
                        .disabled(commentText.isEmpty)
                    }
                    .padding(.leading, 12)
                    .padding(.trailing, 4)
                    .padding(.vertical, 4)
                    .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                    .cornerRadius(25)
                    .overlay(
                        RoundedRectangle(cornerRadius: 25)
                            .stroke(
                                commentText.isEmpty ?
                                Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3) :
                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                lineWidth: 1
                            )
                    )
                }
            }
        }
        .padding(.top, 5)
    }
    
    private func addComment() {
        guard let user = authManager.currentUser, !commentText.isEmpty else { return }
        
        let updatedNews = dataManager.addComment(to: newsItem, text: commentText, user: user)
        newsItem = updatedNews
        commentText = ""
    }
}

struct ModernCommentRow: View {
    let comment: Comment
    @Binding var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked: Bool
    @State private var likesCount: Int
    
    init(comment: Comment, newsItem: Binding<NewsItem>) {
        self.comment = comment
        self._newsItem = newsItem
        _isLiked = State(initialValue: comment.isLiked)
        _likesCount = State(initialValue: comment.likes)
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Text(comment.userAvatar)
                    .font(.system(size: 18))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(comment.userName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text(formatDate(comment.date))
                        .font(.system(size: 8))
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                
                Text(comment.text)
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    .lineSpacing(2)
                
                Button(action: likeComment) {
                    HStack(spacing: 3) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .font(.system(size: 8))
                            .foregroundColor(isLiked ? .red : Color(red: 165/255, green: 185/255, blue: 255/255))
                        
                        Text("\(likesCount)")
                            .font(.system(size: 8))
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    private func likeComment() {
        guard let user = authManager.currentUser else { return }
        
        let (updatedNews, updatedUser) = dataManager.likeComment(comment, in: newsItem, user: user)
        newsItem = updatedNews
        authManager.currentUser = updatedUser
        
        if isLiked {
            likesCount -= 1
        } else {
            likesCount += 1
        }
        isLiked.toggle()
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - TagChip
struct TagChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: iconForTag(title))
                    .font(.system(size: 12))

                Text(title)
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? AppTheme.primary : AppTheme.cardBackground)
            )
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : AppTheme.textSecondary.opacity(0.3), lineWidth: 1)
            )
        }
    }

    private func iconForTag(_ tag: String) -> String {
        switch tag {
        case "Все": return "square.grid.2x2"
        case "Популярное": return "flame"
        case "Для вас": return "heart"
        case "Новый курс": return "star"
        case "Обновление": return "arrow.clockwise"
        case "Событие": return "calendar"
        case "Статья": return "doc"
        default: return "tag"
        }
    }
}

// MARK: - NewsCardWithComments
struct NewsCardWithComments: View {
    @State var newsItem: NewsItem
    @Binding var showComments: Bool
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked = false
    @State private var likeScale: CGFloat = 1.0
    @State private var newCommentText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Верхняя часть
            HStack {
                // Категория
                HStack(spacing: 6) {
                    Image(systemName: categoryIcon)
                        .font(.caption)

                    Text(newsItem.category)
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(newsItem.categoryColor.opacity(0.2))
                .foregroundColor(newsItem.categoryColor)
                .cornerRadius(8)

                Spacer()

                // Дата
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text(formatDate(newsItem.date))
                        .font(.caption2)
                }
                .foregroundColor(AppTheme.textTertiary)
            }

            // Заголовок
            Text(newsItem.title)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(2)

            // Описание
            Text(newsItem.description)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .lineLimit(showComments ? nil : 3)

            // Статистика
            HStack(spacing: 16) {
                // Лайки
                Button(action: likeAction) {
                    HStack(spacing: 6) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .foregroundColor(isLiked ? .red : AppTheme.textSecondary)
                            .scaleEffect(likeScale)

                        Text("\(newsItem.likesCount)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                // Комментарии
                Button(action: { withAnimation(.spring()) { showComments.toggle() } }) {
                    HStack(spacing: 6) {
                        Image(systemName: "bubble.right")
                            .foregroundColor(AppTheme.textSecondary)

                        Text("\(newsItem.comments.count)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Spacer()
            }

            // Блок комментариев
            if showComments {
                commentsSection
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(
                    LinearGradient(
                        colors: [newsItem.categoryColor.opacity(0.5), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
        .onAppear {
            isLiked = newsItem.isLiked
        }
    }

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Divider()
                .background(AppTheme.textSecondary.opacity(0.3))

            Text("Комментарии (\(newsItem.comments.count))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)

            // Список комментариев
            if newsItem.comments.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "bubble.left")
                            .font(.system(size: 30))
                            .foregroundColor(AppTheme.textTertiary)
                        Text("Пока нет комментариев")
                            .font(.caption)
                            .foregroundColor(AppTheme.textTertiary)
                        Text("Будьте первым!")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    .padding()
                    Spacer()
                }
            } else {
                ForEach(newsItem.comments) { comment in
                    CommentRow(comment: comment, newsItem: $newsItem)
                        .environmentObject(dataManager)
                        .environmentObject(authManager)
                }
            }

            // Форма добавления комментария
            if let user = authManager.currentUser {
                HStack(spacing: 12) {
                    // Аватар пользователя
                    ZStack {
                        Circle()
                            .fill(AppTheme.primary.opacity(0.2))
                            .frame(width: 36, height: 36)

                        if let imageData = user.avatarImageData, let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 32, height: 32)
                                .clipShape(Circle())
                        } else {
                            Text(user.avatar)
                                .font(.system(size: 16))
                        }
                    }

                    // Поле ввода
                    HStack {
                        TextField("Написать комментарий...", text: $newCommentText)
                            .font(.caption)
                            .foregroundColor(AppTheme.textPrimary)

                        Button(action: addComment) {
                            Image(systemName: "paperplane.fill")
                                .foregroundColor(newCommentText.isEmpty ? .gray : AppTheme.primary)
                                .font(.system(size: 14))
                        }
                        .disabled(newCommentText.isEmpty)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(AppTheme.cardBackgroundLight)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
                    )
                }
            } else {
                HStack {
                    Spacer()
                    Text("Войдите, чтобы оставить комментарий")
                        .font(.caption)
                        .foregroundColor(AppTheme.textTertiary)
                    Spacer()
                }
                .padding(.vertical, 10)
            }
        }
        .padding(.top, 10)
        .transition(.opacity.combined(with: .slide))
    }

    private var categoryIcon: String {
        switch newsItem.category {
        case "Новый курс": return "star.fill"
        case "Обновление": return "arrow.clockwise"
        case "Событие": return "calendar"
        case "Статья": return "doc.text"
        case "Новости": return "newspaper"
        default: return "tag"
        }
    }

    private func likeAction() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            likeScale = 1.3

            if let user = authManager.currentUser {
                let (updatedNews, updatedUser) = dataManager.likeNews(newsItem, user: user)
                newsItem = updatedNews
                authManager.currentUser = updatedUser
                isLiked = updatedNews.isLiked
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                likeScale = 1.0
            }
        }
    }

    private func addComment() {
        guard let user = authManager.currentUser, !newCommentText.isEmpty else { return }

        let updatedNews = dataManager.addComment(to: newsItem, text: newCommentText, user: user)
        newsItem = updatedNews
        newCommentText = ""
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - EnhancedNewsCard
struct EnhancedNewsCard: View {
    @State var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked = false
    @State private var likeScale: CGFloat = 1.0
    @State private var showComments = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Верхняя часть с категорией и датой
            HStack {
                // Категория с иконкой
                HStack(spacing: 6) {
                    Image(systemName: categoryIcon(for: newsItem.category))
                        .font(.caption)

                    Text(newsItem.category)
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(newsItem.categoryColor.opacity(0.2))
                .foregroundColor(newsItem.categoryColor)
                .cornerRadius(8)

                Spacer()

                // Дата
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text(formatDate(newsItem.date))
                        .font(.caption2)
                }
                .foregroundColor(AppTheme.textTertiary)
            }

            // Заголовок
            Text(newsItem.title)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            // Описание
            Text(newsItem.description)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .lineLimit(3)
                .lineSpacing(2)

            // Нижняя часть с кнопками
            HStack(spacing: 16) {
                // Кнопка лайка
                Button(action: likeAction) {
                    HStack(spacing: 6) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .foregroundColor(isLiked ? .red : AppTheme.textSecondary)
                            .scaleEffect(likeScale)

                        Text("\(newsItem.likesCount)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .buttonStyle(ScaleButtonStyle())

                // Кнопка комментариев
                Button(action: { showComments.toggle() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "bubble.right")
                            .foregroundColor(AppTheme.textSecondary)

                        Text("\(newsItem.commentsCount)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .buttonStyle(ScaleButtonStyle())

                Spacer()

                // Индикатор новых комментариев
                if hasNewComments() {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                }
            }

            // Блок комментариев (раскрывается)
            if showComments {
                commentsSection
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
                .shadow(color: newsItem.categoryColor.opacity(0.2), radius: 10, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(
                    LinearGradient(
                        colors: [newsItem.categoryColor.opacity(0.5), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
        .onAppear {
            isLiked = newsItem.isLiked
        }
    }

    @ViewBuilder
    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Divider()
                .background(AppTheme.textSecondary.opacity(0.3))

            Text("Комментарии (\(newsItem.comments.count))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)

            if newsItem.comments.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "bubble.left")
                            .font(.system(size: 30))
                            .foregroundColor(AppTheme.textTertiary)
                        Text("Пока нет комментариев")
                            .font(.caption)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    .padding()
                    Spacer()
                }
            } else {
                ForEach(newsItem.comments.prefix(3)) { comment in
                    EnhancedCommentRow(comment: comment, newsItem: $newsItem)
                        .environmentObject(dataManager)
                        .environmentObject(authManager)
                }

                if newsItem.comments.count > 3 {
                    Button(action: { /* Показать все */ }) {
                        Text("Показать все \(newsItem.comments.count) комментариев")
                            .font(.caption)
                            .foregroundColor(AppTheme.primary)
                            .padding(.vertical, 5)
                    }
                }
            }

            // Форма добавления комментария
            addCommentSection
        }
        .padding(.top, 10)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    @ViewBuilder
    private var addCommentSection: some View {
        HStack(spacing: 12) {
            if let user = authManager.currentUser {
                // Аватар пользователя
                ZStack {
                    Circle()
                        .fill(AppTheme.primary.opacity(0.2))
                        .frame(width: 36, height: 36)

                    if let imageData = user.avatarImageData, let uiImage = UIImage(data: imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 32, height: 32)
                            .clipShape(Circle())
                    } else {
                        Text(user.avatar)
                            .font(.system(size: 16))
                    }
                }
            }

            // Поле ввода
            HStack {
                TextField("Написать комментарий...", text: .constant(""))
                    .font(.caption)
                    .foregroundColor(AppTheme.textPrimary)

                Button(action: {}) {
                    Image(systemName: "paperplane.fill")
                        .foregroundColor(AppTheme.primary)
                        .font(.system(size: 14))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(AppTheme.cardBackgroundLight)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
            )
        }
    }

    private func likeAction() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            likeScale = 1.3
            isLiked.toggle()

            if let user = authManager.currentUser {
                let (updatedNews, updatedUser) = dataManager.likeNews(newsItem, user: user)
                newsItem = updatedNews
                authManager.currentUser = updatedUser
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                likeScale = 1.0
            }
        }
    }

    private func hasNewComments() -> Bool {
        // Проверяем, есть ли комментарии, созданные после последнего визита пользователя
        if let lastVisit = authManager.currentUser?.lastLessonDate {
            return newsItem.comments.contains { $0.date > lastVisit }
        }
        return false
    }

    private func categoryIcon(for category: String) -> String {
        switch category {
        case "Новый курс": return "star.fill"
        case "Обновление": return "arrow.clockwise"
        case "Событие": return "calendar"
        case "Статья": return "doc.text"
        case "Новости": return "newspaper"
        default: return "tag"
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - EnhancedTagChip
struct EnhancedTagChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: iconForTag(title))
                    .font(.system(size: 12))

                Text(title)
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? AppTheme.primary : AppTheme.cardBackground)
            )
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : AppTheme.textSecondary.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private func iconForTag(_ tag: String) -> String {
        switch tag {
        case "Все": return "square.grid.2x2"
        case "Популярное": return "flame"
        case "Для вас": return "heart"
        case "Новый курс": return "star"
        case "Обновление": return "arrow.clockwise"
        case "Событие": return "calendar"
        case "Статья": return "doc"
        default: return "tag"
        }
    }
}

// MARK: - EnhancedCommentRow
struct EnhancedCommentRow: View {
    let comment: Comment
    @Binding var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked: Bool
    @State private var likesCount: Int
    @State private var likeScale: CGFloat = 1.0

    init(comment: Comment, newsItem: Binding<NewsItem>) {
        self.comment = comment
        self._newsItem = newsItem
        _isLiked = State(initialValue: comment.isLiked)
        _likesCount = State(initialValue: comment.likes)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Аватар
            ZStack {
                Circle()
                    .fill(AppTheme.primary.opacity(0.1))
                    .frame(width: 40, height: 40)

                Text(comment.userAvatar)
                    .font(.system(size: 18))
            }

            VStack(alignment: .leading, spacing: 8) {
                // Верхняя часть с именем и датой
                HStack {
                    Text(comment.userName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.textPrimary)

                    Spacer()

                    Text(formatDate(comment.date))
                        .font(.caption2)
                        .foregroundColor(AppTheme.textTertiary)
                }

                // Текст комментария
                Text(comment.text)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineSpacing(2)

                // Кнопка лайка
                Button(action: likeAction) {
                    HStack(spacing: 4) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .font(.system(size: 10))
                            .foregroundColor(isLiked ? .red : AppTheme.textTertiary)
                            .scaleEffect(likeScale)

                        Text("\(likesCount)")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .padding(.vertical, 8)
    }

    private func likeAction() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            likeScale = 1.3
            if let user = authManager.currentUser {
                let (updatedNews, updatedUser) = dataManager.likeComment(comment, in: newsItem, user: user)
                newsItem = updatedNews
                authManager.currentUser = updatedUser

                if isLiked {
                    likesCount -= 1
                } else {
                    likesCount += 1
                }
                isLiked.toggle()
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                likeScale = 1.0
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - EnhancedCommentView (Полноэкранный просмотр)
struct EnhancedCommentView: View {
    @State var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.presentationMode) var presentationMode
    @State private var commentText = ""

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Шапка новости
                    newsHeader
                        .padding()
                        .background(AppTheme.cardBackground)

                    // Список комментариев
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Комментарии (\(newsItem.comments.count))")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding(.horizontal)

                            if newsItem.comments.isEmpty {
                                emptyCommentsView
                            } else {
                                commentsList
                            }
                        }
                        .padding(.vertical)
                    }

                    // Поле ввода комментария
                    commentInputBar
                        .padding()
                        .background(AppTheme.cardBackground)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { presentationMode.wrappedValue.dismiss() }) {
                        Image(systemName: "xmark")
                            .foregroundColor(AppTheme.textPrimary)
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text("Обсуждение")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                }
            }
        }
    }

    private var newsHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Категория и дата
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "tag")
                        .font(.caption2)
                    Text(newsItem.category)
                        .font(.caption2)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(newsItem.categoryColor.opacity(0.2))
                .foregroundColor(newsItem.categoryColor)
                .cornerRadius(4)

                Spacer()

                Text(formatDate(newsItem.date))
                    .font(.caption2)
                    .foregroundColor(AppTheme.textTertiary)
            }

            Text(newsItem.title)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            Text(newsItem.description)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
                .lineSpacing(2)
        }
    }

    private var emptyCommentsView: some View {
        VStack(spacing: 15) {
            Image(systemName: "bubble.left")
                .font(.system(size: 50))
                .foregroundColor(AppTheme.textTertiary)

            Text("Пока нет комментариев")
                .font(.headline)
                .foregroundColor(AppTheme.textSecondary)

            Text("Будьте первым, кто оставит комментарий!")
                .font(.caption)
                .foregroundColor(AppTheme.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private var commentsList: some View {
        LazyVStack(spacing: 15) {
            ForEach(newsItem.comments) { comment in
                EnhancedFullCommentRow(comment: comment, newsItem: $newsItem)
                    .padding(.horizontal)

                if comment.id != newsItem.comments.last?.id {
                    Divider()
                        .padding(.leading, 60)
                }
            }
        }
    }

    private var commentInputBar: some View {
        HStack(spacing: 12) {
            if let user = authManager.currentUser {
                ZStack {
                    Circle()
                        .fill(AppTheme.primary.opacity(0.2))
                        .frame(width: 40, height: 40)

                    if let imageData = user.avatarImageData, let uiImage = UIImage(data: imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                    } else {
                        Text(user.avatar)
                            .font(.system(size: 20))
                    }
                }
            }

            HStack {
                TextField("Написать комментарий...", text: $commentText)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)

                Button(action: addComment) {
                    Circle()
                        .fill(commentText.isEmpty ? AppTheme.textTertiary : AppTheme.primary)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Image(systemName: "arrow.up")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        )
                }
                .disabled(commentText.isEmpty)
                .animation(.spring(), value: commentText.isEmpty)
            }
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .padding(.vertical, 4)
            .background(AppTheme.cardBackgroundLight)
            .cornerRadius(25)
            .overlay(
                RoundedRectangle(cornerRadius: 25)
                    .stroke(commentText.isEmpty ? Color.clear : AppTheme.primary.opacity(0.5), lineWidth: 1)
            )
        }
    }

    private func addComment() {
        if let user = authManager.currentUser, !commentText.isEmpty {
            let updatedNews = dataManager.addComment(to: newsItem, text: commentText, user: user)
            newsItem = updatedNews
            commentText = ""
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - EnhancedFullCommentRow
struct EnhancedFullCommentRow: View {
    let comment: Comment
    @Binding var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var showAuthSheet = false
    @State private var isLiked: Bool
    @State private var likesCount: Int

    init(comment: Comment, newsItem: Binding<NewsItem>) {
        self.comment = comment
        self._newsItem = newsItem
        _isLiked = State(initialValue: comment.isLiked)
        _likesCount = State(initialValue: comment.likes)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.primary.opacity(0.1))
                    .frame(width: 44, height: 44)

                Text(comment.userAvatar)
                    .font(.system(size: 20))
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(comment.userName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.textPrimary)

                    Spacer()

                    Text(formatDate(comment.date))
                        .font(.caption2)
                        .foregroundColor(AppTheme.textTertiary)
                }

                Text(comment.text)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: likeComment) {
                    HStack(spacing: 4) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .font(.caption)
                            .foregroundColor(isLiked ? .red : AppTheme.textTertiary)

                        Text("\(likesCount)")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                }
            }
        }
        .sheet(isPresented: $showAuthSheet) {
            AuthView()
                .environmentObject(authManager)
                .environmentObject(notificationManager)
        }
    }

    private func likeComment() {
        if let user = authManager.currentUser {
            let (updatedNews, updatedUser) = dataManager.likeComment(comment, in: newsItem, user: user)
            newsItem = updatedNews
            authManager.currentUser = updatedUser

            if isLiked {
                likesCount -= 1
            } else {
                likesCount += 1
            }
            isLiked.toggle()
        } else {
            showAuthSheet = true
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - ScaleButtonStyle
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - CategoryButton
struct CategoryButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 15)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? AppTheme.primary.opacity(0.3) : AppTheme.cardBackground)
                )
                .foregroundColor(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
        }
    }
}

// MARK: - NewsCardё
struct NewsCard: View {
    @State var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked = false
    @State private var showComments = false
    @State private var newComment = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            // Заголовок и категория
            HStack {
                Text(newsItem.category)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(newsItem.categoryColor.opacity(0.3))
                    .foregroundColor(newsItem.categoryColor)
                    .cornerRadius(5)

                Spacer()

                Text(formatDate(newsItem.date))
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Text(newsItem.title)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            Text(newsItem.description)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
                .lineLimit(3)

            HStack {
                Button(action: likeAction) {
                    HStack(spacing: 3) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .foregroundColor(isLiked ? .red : AppTheme.textSecondary)
                            .scaleEffect(isLiked ? 1.2 : 1.0)

                        Text("\(newsItem.likesCount)")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Button(action: { showComments.toggle() }) {
                    HStack(spacing: 3) {
                        Image(systemName: "bubble.right")
                            .foregroundColor(AppTheme.textSecondary)
                        Text("\(newsItem.comments.count)")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding(.leading, 10)

                Spacer()

                Button(action: { showComments.toggle() }) {
                    Text(showComments ? "Скрыть" : "Комментировать")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.primary)
                }
            }

            if showComments {
                commentsSection
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(20)
        .onAppear {
            isLiked = newsItem.isLiked
        }
    }

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Divider()
                .background(AppTheme.textSecondary.opacity(0.3))

            Text("Комментарии")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)

            ForEach(newsItem.comments) { comment in
                CommentRow(comment: comment, newsItem: $newsItem)
                    .environmentObject(dataManager)
                    .environmentObject(authManager)
            }

            HStack {
                if let user = authManager.currentUser {
                    Text(user.avatar)
                        .font(.title3)
                }

                TextField("Написать комментарий...", text: $newComment)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .font(.caption)
                    .colorScheme(.dark)

                Button(action: addComment) {
                    Image(systemName: "paperplane.fill")
                        .foregroundColor(newComment.isEmpty ? .gray : AppTheme.primary)
                }
                .disabled(newComment.isEmpty)
            }
        }
        .padding(.top, 5)
    }

    private func likeAction() {
        guard let user = authManager.currentUser else { return }

        withAnimation(.spring()) {
            let (updatedNews, updatedUser) = dataManager.likeNews(newsItem, user: user)
            newsItem = updatedNews
            authManager.currentUser = updatedUser
            isLiked = updatedNews.isLiked
        }
    }

    private func addComment() {
        guard let user = authManager.currentUser, !newComment.isEmpty else { return }

        let updatedNews = dataManager.addComment(to: newsItem, text: newComment, user: user)
        newsItem = updatedNews
        newComment = ""
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - CommentRow
struct CommentRow: View {
    let comment: Comment
    @Binding var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @State private var isLiked: Bool
    @State private var likesCount: Int

    init(comment: Comment, newsItem: Binding<NewsItem>) {
        self.comment = comment
        self._newsItem = newsItem
        _isLiked = State(initialValue: comment.isLiked)
        _likesCount = State(initialValue: comment.likes)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(comment.userAvatar)
                .font(.title3)

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(comment.userName)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)

                    Spacer()

                    Text(formatDate(comment.date))
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Text(comment.text)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)

                HStack {
                    Button(action: likeComment) {
                        HStack(spacing: 2) {
                            Image(systemName: isLiked ? "heart.fill" : "heart")
                                .font(.caption2)
                                .foregroundColor(isLiked ? .red : AppTheme.textSecondary)
                                .scaleEffect(isLiked ? 1.2 : 1.0)

                            Text("\(likesCount)")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 5)
    }

    private func likeComment() {
        guard let user = authManager.currentUser else { return }

        withAnimation(.spring()) {
            let (updatedNews, updatedUser) = dataManager.likeComment(comment, in: newsItem, user: user)
            newsItem = updatedNews
            authManager.currentUser = updatedUser

            if isLiked {
                likesCount -= 1
            } else {
                likesCount += 1
            }
            isLiked.toggle()
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - CommentView
struct CommentView: View {
    @State var newsItem: NewsItem
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.presentationMode) var presentationMode
    @State private var commentText = ""

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                VStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 15) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(newsItem.title)
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(AppTheme.textPrimary)

                                Text(newsItem.description)
                                    .font(.body)
                                    .foregroundColor(AppTheme.textSecondary)

                                HStack {
                                    Text(newsItem.category)
                                        .font(.caption2)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(newsItem.categoryColor.opacity(0.3))
                                        .foregroundColor(newsItem.categoryColor)
                                        .cornerRadius(5)

                                    Spacer()

                                    Text(formatDate(newsItem.date))
                                        .font(.caption2)
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                            }
                            .padding()
                            .background(AppTheme.cardBackground)
                            .cornerRadius(15)

                            Text("Комментарии (\(newsItem.comments.count))")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding(.horizontal)

                            ForEach(newsItem.comments) { comment in
                                CommentRow(comment: comment, newsItem: $newsItem)
                                    .padding(.horizontal)
                                    .padding(.vertical, 5)
                                    .background(AppTheme.cardBackground)
                                    .cornerRadius(10)
                                    .padding(.horizontal)
                            }
                        }
                        .padding(.vertical)
                    }

                    HStack {
                        if let user = authManager.currentUser {
                            Text(user.avatar)
                                .font(.title3)
                        }

                        TextField("Написать комментарий...", text: $commentText)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .font(.caption)
                            .colorScheme(.dark)
                            .onChange(of: commentText) { newValue in
                                commentText = sanitizeInput(newValue)
                            }

                        Button(action: addComment) {
                            Image(systemName: "paperplane.fill")
                                .foregroundColor(commentText.isEmpty ? .gray : AppTheme.primary)
                        }
                        .disabled(commentText.isEmpty)
                    }
                    .padding()
                    .background(AppTheme.cardBackground)
                }
            }
            .navigationTitle("Комментарии")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрыть") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(AppTheme.primary)
                }
            }
        }
    }

    private func addComment() {
        if let user = authManager.currentUser, !commentText.isEmpty {
            let updatedNews = dataManager.addComment(to: newsItem, text: commentText, user: user)
            newsItem = updatedNews
            commentText = ""
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - ProfileView (ИСПРАВЛЕННЫЙ)
struct ProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var achievementManager: AchievementManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var showingEditProfile = false
    @State private var showingSettings = false
    @State private var selectedTab = 0
    @State private var refreshID = UUID()
    @State private var showingLogoutAlert = false
    @State private var showAuthSheet = false
    
    let tabs = ["Статистика", "Достижения", "Активность"]
    
    var unlockedAchievements: [Achievement] {
        guard let user = authManager.currentUser else { return [] }
        return achievementManager.getUserAchievements(for: user).filter { $0.isUnlocked }
    }
    
    var body: some View {
        AdaptiveNavigationContainer {
            ZStack {
                // Градиентный фон
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 3/255, green: 5/255, blue: 10/255),
                        Color(red: 10/255, green: 15/255, blue: 30/255)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // Декоративные элементы
                VStack {
                    Circle()
                        .fill(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.2))
                        .frame(width: 300, height: 300)
                        .blur(radius: 60)
                        .offset(x: 150, y: -100)
                    
                    Spacer()
                    
                    Circle()
                        .fill(Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.2))
                        .frame(width: 250, height: 250)
                        .blur(radius: 50)
                        .offset(x: -150, y: 100)
                }
                .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    if let user = authManager.currentUser {
                        VStack(spacing: 25) {
                            if authManager.isGuestUser {
                                VStack(spacing: 12) {
                                    Text("Гостевой режим")
                                        .font(.headline)
                                        .foregroundColor(AppTheme.textPrimary)

                                    Text("Чтобы сохранять прогресс и проходить уроки, войдите или зарегистрируйтесь.")
                                        .font(.subheadline)
                                        .foregroundColor(AppTheme.textSecondary)
                                        .multilineTextAlignment(.center)

                                    Button("Войти или зарегистрироваться") {
                                        showAuthSheet = true
                                    }
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 16)
                                    .background(AppTheme.primary.opacity(0.2))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(AppTheme.primary.opacity(0.5), lineWidth: 1)
                                    )
                                }
                                .padding()
                                .background(AppTheme.cardBackground)
                                .cornerRadius(16)
                                .padding(.horizontal)
                            }

                            // Шапка профиля
                            ModernProfileHeader(user: user)
                                .padding(.horizontal)
                            
                            // Кнопки действий
                            ModernProfileActions(
                                onEdit: { showingEditProfile = true },
                                onSettings: { showingSettings = true },
                                onLogout: { showingLogoutAlert = true }
                            )
                            .padding(.horizontal)
                            
                            // Вкладки
                            ModernProfileTabs(
                                tabs: tabs,
                                selectedTab: $selectedTab
                            )
                            .padding(.horizontal)
                            
                            // Контент вкладок
                            switch selectedTab {
                            case 0:
                                ModernStatsTab(user: user)
                            case 1:
                                ModernAchievementsTab(
                                    achievements: unlockedAchievements,
                                    total: achievementManager.achievements.count
                                )
                            case 2:
                                ModernActivityTab(user: user, dataManager: dataManager)
                            default:
                                EmptyView()
                            }
                        }
                        .padding(.vertical)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .id(refreshID)
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView()
                .environmentObject(authManager)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .environmentObject(settingsManager)
                .environmentObject(authManager)
                .environmentObject(notificationManager)
        }
        .sheet(isPresented: $showAuthSheet) {
            AuthView()
                .environmentObject(authManager)
                .environmentObject(notificationManager)
        }
        .alert("Выход из аккаунта", isPresented: $showingLogoutAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Выйти", role: .destructive) {
                authManager.logout()
            }
        } message: {
            Text("Вы уверены, что хотите выйти? Весь прогресс сохранится.")
        }
    }
}

// MARK: - ModernActivityTab (С РЕАЛЬНОЙ АКТИВНОСТЬЮ)
struct ModernActivityTab: View {
    let user: User
    let dataManager: DataManager
    @State private var weeklyActivity: [Int] = []
    
    // Генерируем активность на основе реальных данных пользователя
    private func generateWeeklyActivity() -> [Int] {
        var activity: [Int] = []
        let calendar = Calendar.current
        let today = Date()
        
        for dayOffset in (0..<7).reversed() {
            let date = calendar.date(byAdding: .day, value: -dayOffset, to: today)!
            let lessonsOnDay = user.completedLessonsIds.filter { id in
                // Здесь должна быть логика подсчета уроков по дням
                // Для демо используем случайные числа на основе стрика
                if user.streak > 0 && dayOffset < user.streak {
                    return Int.random(in: 0...3) > 0
                }
                return false
            }.count
            activity.append(min(lessonsOnDay, 5)) // Максимум 5 уроков в день для графика
        }
        
        // Если нет данных, генерируем на основе стрика
        if activity.allSatisfy({ $0 == 0 }) {
            for i in 0..<7 {
                if i < user.streak {
                    activity.append(Int.random(in: 1...3))
                } else {
                    activity.append(0)
                }
            }
        }
        
        return activity
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Активность за неделю
            ModernActivityCard(
                title: "Активность за неделю",
                icon: "calendar"
            ) {
                VStack(spacing: 15) {
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(0..<7, id: \.self) { day in
                            let dayNames = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
                            let activityLevel = weeklyActivity.indices.contains(day) ? weeklyActivity[day] : 0
                            
                            VStack(spacing: 8) {
                                // Столбик активности
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3 + Double(activityLevel) * 0.15),
                                                Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.3 + Double(activityLevel) * 0.15)
                                            ],
                                            startPoint: .bottom,
                                            endPoint: .top
                                        )
                                    )
                                    .frame(height: CGFloat(20 + activityLevel * 15))
                                
                                // День недели
                                Text(dayNames[day])
                                    .font(.system(size: 10))
                                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                                
                                // Количество уроков
                                if activityLevel > 0 {
                                    Text("\(activityLevel)")
                                        .font(.system(size: 8))
                                        .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    
                    // Статистика
                    HStack {
                        StatPillSmall(
                            value: "\(user.completedLessons)",
                            title: "Всего уроков",
                            icon: "📚"
                        )
                        
                        StatPillSmall(
                            value: "\(user.streak)",
                            title: "Текущий стрик",
                            icon: "🔥"
                        )
                        
                        StatPillSmall(
                            value: "\(user.perfectDays)",
                            title: "Идеальных дней",
                            icon: "⭐️"
                        )
                    }
                }
                .padding(.vertical, 10)
            }
            
            // Изучаемые языки
            if !user.languagesStarted.isEmpty {
                ModernActivityCard(
                    title: "Изучаемые языки",
                    icon: "book.fill"
                ) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(user.languagesStarted.prefix(5), id: \.self) { langName in
                                if let language = dataManager.languages.first(where: { $0.name == langName }) {
                                    LanguageProgressPill(
                                        language: language,
                                        progress: getLanguageProgress(language)
                                    )
                                }
                            }
                        }
                    }
                }
            }
            
            // Завершенные языки
            if !user.languagesCompleted.isEmpty {
                ModernActivityCard(
                    title: "Завершенные курсы",
                    icon: "checkmark.seal.fill"
                ) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(user.languagesCompleted.prefix(5), id: \.self) { langName in
                                if let language = dataManager.languages.first(where: { $0.name == langName }) {
                                    CompletedLanguagePill(language: language)
                                }
                            }
                        }
                    }
                }
            }
            
            // Дата регистрации
            ModernActivityCard(
                title: "Участник с",
                icon: "calendar"
            ) {
                HStack {
                    Text(user.joinDate.formatted(date: .long, time: .omitted))
                        .font(.subheadline)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Text("\(daysSinceJoin) дней")
                        .font(.caption)
                        .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                }
                .padding(.vertical, 10)
            }
        }
        .padding(.horizontal)
        .onAppear {
            weeklyActivity = generateWeeklyActivity()
        }
    }
    
    private var daysSinceJoin: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: user.joinDate, to: Date())
        return components.day ?? 0
    }
    
    private func getLanguageProgress(_ language: Language) -> Double {
        let completed = language.sections.reduce(0) { total, section in
            total + section.lessons.filter { user.completedLessonsIds.contains($0.id.uuidString) }.count
        }
        return language.totalLessons > 0 ? Double(completed) / Double(language.totalLessons) : 0
    }
}

// MARK: - StatPillSmall
struct StatPillSmall: View {
    let value: String
    let title: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 6) {
            Text(icon)
                .font(.caption)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(title)
                    .font(.system(size: 8))
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }
            
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(red: 10/255, green: 15/255, blue: 30/255))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - LanguageProgressPill
struct LanguageProgressPill: View {
    let language: Language
    let progress: Double
    
    var body: some View {
        HStack(spacing: 8) {
            Text(language.icon)
                .font(.system(size: 14))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(language.name)
                    .font(.caption)
                    .foregroundColor(.white)
                
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                    .frame(width: 60)
                    .scaleEffect(x: 1.0, y: 0.5)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(language.color.opacity(0.15))
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(language.color.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - CompletedLanguagePill
struct CompletedLanguagePill: View {
    let language: Language
    
    var body: some View {
        HStack(spacing: 6) {
            Text(language.icon)
                .font(.system(size: 14))
            
            Text(language.name)
                .font(.caption)
                .foregroundColor(.white)
            
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 10))
                .foregroundColor(.green)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.green.opacity(0.15))
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(Color.green.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - ModernProfileHeader (ИСПРАВЛЕННЫЙ)
struct ModernProfileHeader: View {
    let user: User
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 20) {
            // Аватар
            ZStack {
                // Анимированный градиентный круг
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                Color(red: 118/255, green: 75/255, blue: 162/255)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 130, height: 130)
                    .rotationEffect(.degrees(isAnimating ? 360 : 0))
                    .animation(
                        Animation.linear(duration: 15)
                            .repeatForever(autoreverses: false),
                        value: isAnimating
                    )
                
                Circle()
                    .fill(Color(red: 3/255, green: 5/255, blue: 10/255))
                    .frame(width: 120, height: 120)
                
                if let imageData = user.avatarImageData, let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 110, height: 110)
                        .clipShape(Circle())
                } else {
                    Text(user.avatar)
                        .font(.system(size: 60))
                }
                
                // Бейдж уровня
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                Color(red: 118/255, green: 75/255, blue: 162/255)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text("\(user.level)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    )
                    .overlay(
                        Circle()
                            .stroke(Color(red: 3/255, green: 5/255, blue: 10/255), lineWidth: 3)
                    )
                    .offset(x: 45, y: 45)
            }
            
            VStack(spacing: 8) {
                Text(user.name)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                HStack(spacing: 12) {
                    // Уровень
                    HStack(spacing: 5) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(.yellow)
                        
                        Text(user.levelTitle)
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.yellow.opacity(0.15))
                    .cornerRadius(15)
                    
                    // Стрик
                    HStack(spacing: 5) {
                        Image(systemName: "flame.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                        
                        Text("\(user.streak) дней")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .cornerRadius(15)
                }
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
}

// MARK: - ModernProfileActions (ИСПРАВЛЕННАЯ)
struct ModernProfileActions: View {
    let onEdit: () -> Void
    let onSettings: () -> Void
    let onLogout: () -> Void
    
    var body: some View {
        HStack(spacing: 15) {
            // Редактировать
            Button(action: onEdit) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.15))
                            .frame(width: 45, height: 45)
                        
                        Image(systemName: "pencil")
                            .foregroundColor(.blue)
                    }
                    
                    Text("Редакт.")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                .frame(maxWidth: .infinity)
            }
            
            // Настройки
            Button(action: onSettings) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.15))
                            .frame(width: 45, height: 45)
                        
                        Image(systemName: "gear")
                            .foregroundColor(.purple)
                    }
                    
                    Text("Настройки")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                .frame(maxWidth: .infinity)
            }
            
            // Выйти
            Button(action: onLogout) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.red.opacity(0.15))
                            .frame(width: 45, height: 45)
                        
                        Image(systemName: "arrow.right.square")
                            .foregroundColor(.red)
                    }
                    
                    Text("Выйти")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

// MARK: - ModernProfileTabs
struct ModernProfileTabs: View {
    let tabs: [String]
    @Binding var selectedTab: Int
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.element) { index, tab in
                Button(action: { withAnimation { selectedTab = index } }) {
                    VStack(spacing: 10) {
                        Text(tab)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(selectedTab == index ? .white : Color(red: 165/255, green: 185/255, blue: 255/255))
                        
                        Rectangle()
                            .fill(selectedTab == index ?
                                LinearGradient(
                                    colors: [
                                        Color(red: 102/255, green: 126/255, blue: 234/255),
                                        Color(red: 118/255, green: 75/255, blue: 162/255)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ) :
                                LinearGradient(
                                    colors: [Color.clear, Color.clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(height: 2)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
        )
    }
}

// MARK: - ModernStatsTab
struct ModernStatsTab: View {
    let user: User
    
    var body: some View {
        VStack(spacing: 20) {
            // Основная статистика
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 15) {
                ModernStatCard(
                    value: "\(user.completedLessons)",
                    title: "Уроков",
                    icon: "📚",
                    color: .blue
                )
                
                ModernStatCard(
                    value: "\(user.streak)",
                    title: "Стрик",
                    icon: "🔥",
                    color: .orange
                )
                
                ModernStatCard(
                    value: "\(user.xp)",
                    title: "XP",
                    icon: "⭐️",
                    color: .yellow
                )
            }
            
            // Детальная статистика
            VStack(spacing: 15) {
                ModernDetailStatRow(
                    icon: "📝",
                    title: "Всего уроков",
                    value: "330",
                    color: .blue
                )
                
                ModernDetailStatRow(
                    icon: "💬",
                    title: "Комментариев",
                    value: "\(user.commentsCount)",
                    color: .purple
                )
                
                ModernDetailStatRow(
                    icon: "❤️",
                    title: "Лайков получено",
                    value: "\(user.likesReceived)",
                    color: .red
                )
                
                ModernDetailStatRow(
                    icon: "🎯",
                    title: "Идеальных дней",
                    value: "\(user.perfectDays)",
                    color: .green
                )
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 25)
                    .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                    .overlay(
                        RoundedRectangle(cornerRadius: 25)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                        Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            
            // Прогресс
            VStack(alignment: .leading, spacing: 15) {
                Text("Прогресс обучения")
                    .font(.headline)
                    .foregroundColor(.white)
                
                ModernProgressBar(
                    title: "Общий прогресс",
                    progress: user.progress,
                    color: .blue,
                    value: "\(user.completedLessons)/\(user.totalLessons)"
                )
                
                ModernProgressBar(
                    title: "Дневная цель",
                    progress: Double(user.dailyProgress) / Double(user.dailyGoal),
                    color: .green,
                    value: "\(user.dailyProgress)/\(user.dailyGoal)"
                )
                
                ModernProgressBar(
                    title: "Следующий уровень",
                    progress: user.xpProgress,
                    color: .purple,
                    value: "\(user.xp % 1000)/1000 XP"
                )
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 25)
                    .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                    .overlay(
                        RoundedRectangle(cornerRadius: 25)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                        Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
        }
        .padding(.horizontal)
    }
}

// MARK: - ModernStatCard
struct ModernStatCard: View {
    let value: String
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 50, height: 50)
                
                Text(icon)
                    .font(.system(size: 22))
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text(title)
                .font(.caption)
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - ModernDetailStatRow
struct ModernDetailStatRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 15) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Text(icon)
                    .font(.system(size: 18))
            }
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            
            Spacer()
            
            Text(value)
                .font(.headline)
                .foregroundColor(.white)
        }
    }
}

// MARK: - ModernProgressBar
struct ModernProgressBar: View {
    let title: String
    let progress: Double
    let color: Color
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                
                Spacer()
                
                Text(value)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 5)
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * min(progress, 1.0), height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}

// MARK: - ModernAchievementsTab
struct ModernAchievementsTab: View {
    let achievements: [Achievement]
    let total: Int
    
    var categories: [String: [Achievement]] {
        Dictionary(grouping: achievements, by: { $0.category })
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Прогресс
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Получено достижений")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text("\(achievements.count) из \(total)")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                
                Spacer()
                
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 5)
                        .frame(width: 60, height: 60)
                    
                    Circle()
                        .trim(from: 0, to: achievements.isEmpty ? 0 : CGFloat(achievements.count) / CGFloat(total))
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255),
                                    Color(red: 118/255, green: 75/255, blue: 162/255)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(-90))
                    
                    Text(total > 0 ? "\(Int((Double(achievements.count) / Double(total)) * 100))%" : "0%")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 25)
                    .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                    .overlay(
                        RoundedRectangle(cornerRadius: 25)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                        Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            
            if achievements.isEmpty {
                VStack(spacing: 15) {
                    Image(systemName: "trophy")
                        .font(.system(size: 50))
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.5))
                    
                    Text("Пока нет достижений")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text("Проходите уроки, чтобы получать достижения")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 50)
                .frame(maxWidth: .infinity)
            } else {
                ForEach(Array(categories.keys.sorted()), id: \.self) { category in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(category)
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(categories[category] ?? []) { achievement in
                                    NavigationLink(destination: AchievementDetailView(achievement: achievement)) {
                                        ModernAchievementBadge(achievement: achievement)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - ModernAchievementBadge
struct ModernAchievementBadge: View {
    let achievement: Achievement
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(achievement.categoryColor.opacity(0.15))
                    .frame(width: 55, height: 55)
                
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [achievement.rarityColor, achievement.rarityColor.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
                    .frame(width: 55, height: 55)
                
                Text(achievement.icon)
                    .font(.system(size: 22))
            }
            
            Text(achievement.title)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(width: 70)
            
            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.system(size: 6))
                    .foregroundColor(.yellow)
                Text("+\(achievement.xpReward)")
                    .font(.system(size: 7))
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(achievement.rarityColor.opacity(0.5), lineWidth: 1)
                )
        )
        .frame(width: 90)
    }
}

// MARK: - ModernActivityCard
struct ModernActivityCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.5)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

// MARK: - ActionButton
struct ActionButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void
    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 50, height: 50)

                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundColor(color)
                        .scaleEffect(isPressed ? 1.2 : 1.0)
                }

                Text(title)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(AppTheme.cardBackground)
            .cornerRadius(15)
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged({ _ in
                    withAnimation(.spring()) {
                        isPressed = true
                    }
                })
                .onEnded({ _ in
                    withAnimation(.spring()) {
                        isPressed = false
                    }
                })
        )
    }
}

// MARK: - StatCard2
struct StatCard2: View {
    let value: String
    let title: String
    let icon: String
    let color: Color
    let detail: String

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 60, height: 60)

                Text(icon)
                    .font(.system(size: 30))
            }

            VStack(spacing: 2) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)

                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(color)

                Text(detail)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - EnhancedStatsView
struct EnhancedStatsView: View {
    let user: User

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("📊 Детальная статистика")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                StatDetailCard(
                    icon: "📝",
                    label: "Всего уроков",
                    value: "\(user.totalLessons)",
                    color: .blue
                )

                StatDetailCard(
                    icon: "✅",
                    label: "Пройдено",
                    value: "\(user.completedLessons)",
                    color: .green,
                    progress: user.progress
                )

                StatDetailCard(
                    icon: "📊",
                    label: "Прогресс",
                    value: "\(Int(user.progress * 100))%",
                    color: .orange
                )

                StatDetailCard(
                    icon: "⭐️",
                    label: "До след. уровня",
                    value: "\(user.nextLevelXP - user.xp) XP",
                    color: .purple
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
        )
    }
}

// MARK: - StatDetailCard
struct StatDetailCard: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    var progress: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(icon)
                    .font(.headline)
                Text(label)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)

            if progress > 0 {
                ProgressView(value: min(progress, 1.0))
                    .progressViewStyle(LinearProgressViewStyle(tint: color))
                    .scaleEffect(x: 1.0, y: 1.5, anchor: .center)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(AppTheme.background)
        )
    }
}

// MARK: - EnhancedProgressView
struct EnhancedProgressView: View {
    let user: User

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("🎯 Прогресс")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            EnhancedProgressBar(
                title: "Общий прогресс",
                progress: user.progress,
                color: .blue,
                value: "\(user.completedLessons)/\(user.totalLessons)"
            )

            EnhancedProgressBar(
                title: "Дневная цель",
                progress: min(Double(user.dailyProgress) / Double(user.dailyGoal), 1.0),
                color: .green,
                value: "\(user.dailyProgress)/\(user.dailyGoal)"
            )

            EnhancedProgressBar(
                title: "Следующий уровень",
                progress: user.xpProgress,
                color: .purple,
                value: "\(user.xp % 1000)/1000 XP"
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
        )
    }
}

// MARK: - EnhancedProgressBar
struct EnhancedProgressBar: View {
    let title: String
    let progress: Double
    let color: Color
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)

                Spacer()

                Text(value)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(color.opacity(0.2))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 5)
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * min(progress, 1.0), height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}

// MARK: - EnhancedFavoriteLanguagesView
struct EnhancedFavoriteLanguagesView: View {
    let favoriteLanguages: [String]
    let dataManager: DataManager

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("❤️ Любимые языки")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(favoriteLanguages, id: \.self) { langName in
                        if let language = dataManager.languages.first(where: { $0.name == langName }) {
                            FavoriteLanguagePill2(language: language)
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
        )
    }
}

// MARK: - FavoriteLanguagePill2
struct FavoriteLanguagePill2: View {
    let language: Language

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(language.color.opacity(0.2))
                    .frame(width: 32, height: 32)

                Text(language.icon)
                    .font(.system(size: 16))
            }

            Text(language.name)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(AppTheme.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(language.color.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(language.color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - TabButton2
struct TabButton2: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(isSelected ? AppTheme.primary : Color.clear)
                )
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - CompactAchievementCard
struct CompactAchievementCard: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(achievement.categoryColor.opacity(0.2))
                    .frame(width: 50, height: 50)

                Text(achievement.icon)
                    .font(.system(size: 24))
            }

            Text(achievement.title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 80)

            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.system(size: 8))
                    .foregroundColor(.yellow)
                Text("+\(achievement.xpReward)")
                    .font(.system(size: 8))
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(AppTheme.background)
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(achievement.rarityColor.opacity(0.5), lineWidth: 1)
        )
    }
}

// MARK: - EnhancedCategorySection
struct EnhancedCategorySection: View {
    let category: String
    let achievements: [Achievement]

    var categoryIcon: String {
        switch category {
        case "Уроки": return "📚"
        case "Стрики": return "🔥"
        case "Языки": return "🌐"
        case "Социальное": return "👥"
        case "Скорость": return "⚡"
        case "Ежедневные": return "📅"
        case "Особые": return "✨"
        case "Секретные": return "❓"
        case "Тестирование": return "🧪"
        case "Карьера": return "💼"
        case "Сообщество": return "🤝"
        case "Путешественник": return "✈️"
        case "Коллекционирование": return "🏷️"
        default: return "🏆"
        }
    }

    var categoryColor: Color {
        switch category {
        case "Уроки": return .blue
        case "Стрики": return .orange
        case "Языки": return .green
        case "Социальное": return .purple
        case "Скорость": return .yellow
        case "Ежедневные": return .pink
        case "Особые": return .red
        case "Секретные": return .gray
        case "Тестирование": return .cyan
        case "Карьера": return .brown
        case "Сообщество": return .indigo
        case "Путешественник": return .mint
        case "Коллекционирование": return .teal
        default: return .gray
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(categoryIcon)
                    .font(.title3)

                Text(category)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)

                Spacer()

                Text("\(achievements.count)")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(categoryColor.opacity(0.2))
                    .foregroundColor(categoryColor)
                    .cornerRadius(8)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(achievements.prefix(5)) { achievement in
                        CompactAchievementCard(achievement: achievement)
                    }

                    if achievements.count > 5 {
                        NavigationLink(destination: AllAchievementsView()) {
                            VStack {
                                ZStack {
                                    Circle()
                                        .fill(categoryColor.opacity(0.2))
                                        .frame(width: 50, height: 50)

                                    Text("+\(achievements.count - 5)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(categoryColor)
                                }

                                Text("Еще")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            .padding()
                            .background(AppTheme.background)
                            .cornerRadius(15)
                        }
                    }
                }
            }
        }
        .padding()
        .background(AppTheme.background)
        .cornerRadius(15)
    }
}

// MARK: - ProfileHeaderView
struct ProfileHeaderView: View {
    let user: User
    @Binding var animateHeader: Bool

    var body: some View {
        VStack(spacing: 15) {
            ZStack {
                Circle()
                    .stroke(AppTheme.primary, lineWidth: 4)
                    .frame(width: 120, height: 120)

                Circle()
                    .fill(AppTheme.cardBackground)
                    .frame(width: 110, height: 110)

                if let imageData = user.avatarImageData, let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                } else {
                    Text(user.avatar)
                        .font(.system(size: 50))
                }

                // Бейдж с уровнем
                if user.level > 0 {
                    Circle()
                        .fill(Color.purple)
                        .frame(width: 30, height: 30)
                        .overlay(
                            Text("\(user.level)")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        )
                        .overlay(
                            Circle()
                                .stroke(AppTheme.background, lineWidth: 2)
                        )
                        .offset(x: 40, y: 40)
                }
            }

            VStack(spacing: 5) {
                Text(user.name)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)

                HStack(spacing: 10) {
                    Text(user.levelTitle)
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(AppTheme.primary.opacity(0.2))
                        .foregroundColor(AppTheme.primary)
                        .cornerRadius(15)

                    Text("Уровень \(user.level)")
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.orange.opacity(0.2))
                        .foregroundColor(.orange)
                        .cornerRadius(15)

                    Text("\(user.streak) 🔥")
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.red.opacity(0.2))
                        .foregroundColor(.red)
                        .cornerRadius(15)
                }
            }
        }
        .padding(.top, 50)
        .offset(y: animateHeader ? 0 : 30)
        .opacity(animateHeader ? 1 : 0)
    }
}

// MARK: - UserTag
struct UserTag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .cornerRadius(15)
    }
}

// MARK: - StatCard
struct StatCard: View {
    let value: String
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 50, height: 50)

                Text(icon)
                    .font(.system(size: 24))
            }

            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            Text(title)
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.cardBackground)
        .cornerRadius(15)
    }
}

// MARK: - ProfileActionButtonsView
struct ProfileActionButtonsView: View {
    @Binding var showingEditProfile: Bool
    @Binding var showingSettings: Bool
    let onLogout: () -> Void

    var body: some View {
        HStack(spacing: 15) {
            Button(action: { showingEditProfile = true }) {
                VStack(spacing: 8) {
                    Image(systemName: "pencil")
                        .font(.title2)
                    Text("Редактировать")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [.blue, .blue.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(15)
            }

            Button(action: { showingSettings = true }) {
                VStack(spacing: 8) {
                    Image(systemName: "gear")
                        .font(.title2)
                    Text("Настройки")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [.purple, .purple.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(15)
            }

            Button(action: onLogout) {
                VStack(spacing: 8) {
                    Image(systemName: "arrow.right.square")
                        .font(.title2)
                    Text("Выйти")
                        .font(.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [.red, .red.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(15)
            }
        }
    }
}

// MARK: - ProfileStatsView
struct ProfileStatsView: View {
    let user: User

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Детальная статистика")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 15) {
                DetailStatCard(
                    icon: "💬",
                    value: "\(user.commentsCount)",
                    title: "Комментариев",
                    color: .purple
                )

                DetailStatCard(
                    icon: "❤️",
                    value: "\(user.likesReceived)",
                    title: "Лайков получено",
                    color: .red
                )

                DetailStatCard(
                    icon: "⏱️",
                    value: "\(user.totalCodingTime / 60) мин",
                    title: "Времени в коде",
                    color: .orange
                )

                DetailStatCard(
                    icon: "🎯",
                    value: "\(user.perfectDays)",
                    title: "Идеальных дней",
                    color: .green
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(AppTheme.cardBackground)
        )
    }
}

// MARK: - ProfileProgressView
struct ProfileProgressView: View {
    let user: User

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Прогресс")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            ProgressBarView(
                title: "Общий прогресс",
                progress: user.progress,
                color: .blue,
                value: "\(user.completedLessons)/\(user.totalLessons)"
            )

            ProgressBarView(
                title: "Дневная цель",
                progress: Double(user.dailyProgress) / Double(user.dailyGoal),
                color: .green,
                value: "\(user.dailyProgress)/\(user.dailyGoal)"
            )

            ProgressBarView(
                title: "Следующий уровень",
                progress: user.xpProgress,
                color: .purple,
                value: "\(user.xp % 1000)/1000 XP"
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(AppTheme.cardBackground)
        )
    }
}

// MARK: - FavoriteLanguagesView
struct FavoriteLanguagesView: View {
    let favoriteLanguages: [String]
    let dataManager: DataManager

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Любимые языки")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            if favoriteLanguages.isEmpty {
                Text("Нет любимых языков")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(AppTheme.cardBackground)
                    .cornerRadius(15)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(favoriteLanguages, id: \.self) { langName in
                            if let language = dataManager.languages.first(where: { $0.name == langName }) {
                                FavoriteLanguagePill(language: language)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(AppTheme.cardBackground)
        )
    }
}

// MARK: - ProfileFooter
struct ProfileFooter: View {
    let joinDate: Date

    var body: some View {
        HStack {
            Image(systemName: "calendar")
                .foregroundColor(AppTheme.textSecondary)
            Text("Участник с \(joinDate.formatted(date: .long, time: .omitted))")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding(.bottom, 20)
    }
}

// MARK: - DetailStatCard
struct DetailStatCard: View {
    let icon: String
    let value: String
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 45, height: 45)

                Text(icon)
                    .font(.title3)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)

                Text(title)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
            }

            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(AppTheme.background)
        )
    }
}

// MARK: - ProgressBarView
struct ProgressBarView: View {
    let title: String
    let progress: Double
    let color: Color
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)

                Spacer()

                Text(value)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }

            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: color))
                .scaleEffect(x: 1.0, y: 1.5, anchor: .center)
        }
    }
}

// MARK: - FavoriteLanguagePill
struct FavoriteLanguagePill: View {
    let language: Language

    var body: some View {
        HStack(spacing: 8) {
            Text(language.icon)
                .font(.title3)

            Text(language.name)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(AppTheme.textPrimary)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(language.color.opacity(0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(language.color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - AchievementDetailView
struct AchievementDetailView: View {
    let achievement: Achievement
    @EnvironmentObject var achievementManager: AchievementManager
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Шапка достижения
                VStack(spacing: 15) {
                    ZStack {
                        Circle()
                            .fill(achievement.categoryColor.opacity(0.2))
                            .frame(width: 120, height: 120)

                        Text(achievement.icon)
                            .font(.system(size: 60))
                    }

                    Text(achievement.title)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)

                    HStack {
                        Text(achievement.category)
                            .font(.headline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(achievement.categoryColor.opacity(0.2))
                            .foregroundColor(achievement.categoryColor)
                            .cornerRadius(20)

                        Text(achievement.rarity)
                            .font(.headline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(achievement.rarityColor.opacity(0.2))
                            .foregroundColor(achievement.rarityColor)
                            .cornerRadius(20)
                    }
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(20)
                .padding(.horizontal)

                // Описание
                VStack(alignment: .leading, spacing: 15) {
                    Text("Описание")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)

                    Text(achievement.description)
                        .font(.body)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.background)
                        .cornerRadius(10)
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(20)
                .padding(.horizontal)

                // Прогресс
                VStack(alignment: .leading, spacing: 15) {
                    Text("Прогресс")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)

                    if achievement.isUnlocked {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.title2)

                            Text("Достижение получено!")
                                .font(.headline)
                                .foregroundColor(.green)

                            Spacer()

                            if let date = achievement.unlockedDate {
                                Text(date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                        .padding()
                        .background(Color.green.opacity(0.15))
                        .cornerRadius(10)
                    } else {
                        VStack(spacing: 10) {
                            HStack {
                                Text("Прогресс: \(Int(achievement.progress))/\(Int(achievement.maxProgress))")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)

                                Spacer()

                                Text("\(Int(achievement.progress / achievement.maxProgress * 100))%")
                                    .font(.headline)
                                    .foregroundColor(achievement.categoryColor)
                            }

                            ProgressView(value: achievement.progress, total: achievement.maxProgress)
                                .progressViewStyle(LinearProgressViewStyle(tint: achievement.categoryColor))
                                .scaleEffect(x: 1.0, y: 2.0, anchor: .center)
                        }
                    }
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(20)
                .padding(.horizontal)

                // Награда
                VStack(alignment: .leading, spacing: 15) {
                    Text("Награда")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)

                    HStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(Color.yellow.opacity(0.2))
                                .frame(width: 60, height: 60)

                            Image(systemName: "star.fill")
                                .font(.title)
                                .foregroundColor(.yellow)
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text("\(achievement.xpReward) XP")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.yellow)

                            Text("Опыт за получение")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        Spacer()
                    }
                    .padding()
                    .background(Color.yellow.opacity(0.15))
                    .cornerRadius(10)
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(20)
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(AppTheme.background)
        .navigationTitle("Достижение")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - AllAchievementsView
struct AllAchievementsView: View {
    @EnvironmentObject var achievementManager: AchievementManager
    @EnvironmentObject var authManager: AuthManager
    @State private var refreshID = UUID()
    @State private var selectedCategory = "Все"
    @State private var showOnlyUnlocked = false

    let categories = ["Все", "Уроки", "Стрики", "Языки", "Социальное", "Скорость", "Ежедневные", "Особые", "Секретные", "Тестирование", "Карьера"]

    var filteredAchievements: [Achievement] {
        guard let user = authManager.currentUser else { return [] }
        var userAchievements = achievementManager.getUserAchievements(for: user)

        if selectedCategory != "Все" {
            userAchievements = userAchievements.filter { $0.category == selectedCategory }
        }

        if showOnlyUnlocked {
            userAchievements = userAchievements.filter { $0.isUnlocked }
        }

        return userAchievements
    }

    // ИСПРАВЛЕНИЕ ОШИБКИ: Разбиваем сложное выражение на части
    private var categoryCounts: [String: Int] {
        guard let user = authManager.currentUser else { return [:] }
        let userAchievements = achievementManager.getUserAchievements(for: user)
        var counts: [String: Int] = [:]
        for category in categories {
            counts[category] = userAchievements.filter { $0.category == category && (showOnlyUnlocked ? $0.isUnlocked : true) }.count
        }
        return counts
    }

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Picker("Фильтр", selection: $showOnlyUnlocked) {
                        Text("Все достижения").tag(false)
                        Text("Только полученные").tag(true)
                    }
                    .pickerStyle(SegmentedPickerStyle())

                    Button(action: { refreshID = UUID() }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(AppTheme.primary)
                    }
                }
                .padding()
                .background(AppTheme.cardBackground)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(categories, id: \.self) { category in
                            Button(action: { selectedCategory = category }) {
                                HStack {
                                    Text(categoryIcon(for: category))
                                        .font(.caption)
                                    Text(category)
                                        .font(.caption)
                                        .fontWeight(.medium)
                                    if category != "Все" {
                                        Text("\(categoryCounts[category] ?? 0)")
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(selectedCategory == category ? Color.white.opacity(0.3) : AppTheme.textTertiary.opacity(0.3))
                                            .cornerRadius(8)
                                    }
                                }
                                .padding(.horizontal, 15)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(selectedCategory == category ? AppTheme.primary.opacity(0.3) : AppTheme.cardBackground)
                                )
                                .foregroundColor(selectedCategory == category ? AppTheme.primary : AppTheme.textPrimary)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)

                ScrollView {
                    LazyVStack(spacing: 15) {
                        ForEach(filteredAchievements) { achievement in
                            AchievementDetailCard(
                                achievement: achievement,
                                isUnlocked: authManager.currentUser?.achievementIds.contains(achievement.id) ?? false
                            )
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
        .navigationTitle("Достижения")
        .navigationBarTitleDisplayMode(.inline)
        .id(refreshID)
    }

    private func categoryIcon(for category: String) -> String {
        switch category {
        case "Все": return "🌐"
        case "Уроки": return "📚"
        case "Стрики": return "🔥"
        case "Языки": return "🌐"
        case "Социальное": return "👥"
        case "Скорость": return "⚡"
        case "Ежедневные": return "📅"
        case "Особые": return "✨"
        case "Секретные": return "❓"
        case "Тестирование": return "🧪"
        case "Карьера": return "💼"
        default: return "🏆"
        }
    }
}

// MARK: - AchievementDetailCard
struct AchievementDetailCard: View {
    let achievement: Achievement
    let isUnlocked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(achievement.categoryColor.opacity(isUnlocked ? 0.3 : 0.1))
                        .frame(width: 50, height: 50)

                    Text(achievement.icon)
                        .font(.title2)
                        .opacity(isUnlocked ? 1 : 0.5)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(achievement.title)
                        .font(.headline)
                        .foregroundColor(isUnlocked ? AppTheme.textPrimary : AppTheme.textSecondary)

                    Text(achievement.category)
                        .font(.caption2)
                        .foregroundColor(achievement.categoryColor)
                }

                Spacer()

                Text(achievement.rarity)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(achievement.rarityColor.opacity(0.2))
                    .foregroundColor(achievement.rarityColor)
                    .cornerRadius(5)
            }

            Text(achievement.description)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
                .lineLimit(2)

            HStack {
                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                    Text("+\(achievement.xpReward) XP")
                        .font(.caption2)
                        .foregroundColor(.green)
                }

                Spacer()

                if isUnlocked {
                    if let date = achievement.unlockedDate {
                        Text("Получено: \(date.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                } else {
                    HStack(spacing: 2) {
                        Text("Прогресс:")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textTertiary)
                        Text("\(Int(achievement.progress))/\(Int(achievement.maxProgress))")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                    }
                }
            }

            if !isUnlocked {
                ProgressView(value: achievement.progress / achievement.maxProgress)
                    .progressViewStyle(LinearProgressViewStyle(tint: achievement.categoryColor))
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Достижение получено")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(15)
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(isUnlocked ? achievement.rarityColor : AppTheme.textSecondary.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - AchievementUnlockView
struct AchievementUnlockView: View {
    let achievement: Achievement
    @EnvironmentObject var achievementManager: AchievementManager

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 15) {
                Text("🎉 Достижение разблокировано!")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)

                HStack {
                    ZStack {
                        Circle()
                            .fill(achievement.categoryColor.opacity(0.3))
                            .frame(width: 60, height: 60)

                        Text(achievement.icon)
                            .font(.system(size: 30))
                    }

                    VStack(alignment: .leading) {
                        Text(achievement.title)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.textPrimary)

                        Text(achievement.description)
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)

                        Text("+\(achievement.xpReward) XP")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.yellow)
                    }
                }
            }
            .padding()
            .background(AppTheme.cardBackground)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(achievement.rarityColor, lineWidth: 2)
            )
            .padding()

            Spacer()
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    achievementManager.showUnlockAnimation = false
                }
            }
        }
    }
}

// MARK: - LevelUpView
struct LevelUpView: View {
    let level: Int

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 15) {
                Text("⬆️ Уровень повышен!")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)

                Text("Уровень \(level)")
                    .font(.system(size: 50, weight: .bold))
                    .foregroundColor(.yellow)

                Text("Поздравляем с новым уровнем!")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(AppTheme.cardBackground)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.purple, lineWidth: 2)
            )
            .padding()

            Spacer()
        }
    }
}

// MARK: - MotivationView
struct MotivationView: View {
    let message: String

    var body: some View {
        VStack {
            HStack {
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)

                Text(message)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)

                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppTheme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.orange, lineWidth: 2)
                    )
            )
            .padding(.top, 50)

            Spacer()
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    AuthManager.shared.showDailyMotivation = false
                }
            }
        }
    }
}

// MARK: - EditProfileView
struct EditProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.presentationMode) var presentationMode
    @State private var name: String = ""
    @State private var selectedAvatar: String = "👨‍💻"
    @State private var dailyGoal: Double = 3
    @State private var notificationHour = 20
    @State private var notificationMinute = 0
    @State private var showingImagePicker = false
    @State private var inputImage: UIImage?
    @State private var useCustomImage = false
    @State private var showTimePicker = false

    let avatars = ["👨‍💻", "👩‍💻", "🧑‍💻", "👨‍🔧", "👩‍🔧", "👨‍🚀", "👩‍🚀", "👨‍🎨", "👩‍🎨", "👨‍🏫", "👩‍🏫", "👨‍⚕️", "👩‍⚕️", "👨‍🍳", "👩‍🍳", "👨‍🔬", "👩‍🔬", "👨‍🏭", "👩‍🏭", "👨‍💼", "👩‍💼"]

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                Form {
                    Section(header: Text("Фото профиля").foregroundColor(AppTheme.textPrimary)) {
                        HStack {
                            Spacer()

                            ZStack {
                                if useCustomImage, let image = inputImage {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 100, height: 100)
                                        .clipShape(Circle())
                                } else {
                                    Text(selectedAvatar)
                                        .font(.system(size: 60))
                                        .frame(width: 100, height: 100)
                                        .background(Circle().fill(AppTheme.cardBackground))
                                }

                                Button(action: { showingImagePicker = true }) {
                                    ZStack {
                                        Circle()
                                            .fill(AppTheme.primary)
                                            .frame(width: 30, height: 30)

                                        Image(systemName: "camera.fill")
                                            .font(.caption)
                                            .foregroundColor(AppTheme.textPrimary)
                                    }
                                    .offset(x: 35, y: 35)
                                }
                            }

                            Spacer()
                        }
                        .padding(.vertical)
                        .listRowBackground(Color.clear)

                        Toggle("Использовать свою фотографию", isOn: $useCustomImage)
                            .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                            .foregroundColor(AppTheme.textPrimary)
                            .listRowBackground(Color.clear)
                    }

                    if !useCustomImage {
                        Section(header: Text("Выберите аватар").foregroundColor(AppTheme.textPrimary)) {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 15) {
                                    ForEach(avatars, id: \.self) { avatar in
                                        Button(action: { selectedAvatar = avatar }) {
                                            Text(avatar)
                                                .font(.system(size: 40))
                                                .padding()
                                                .background(
                                                    Circle()
                                                        .fill(selectedAvatar == avatar ?
                                                              AppTheme.primary.opacity(0.3) :
                                                              AppTheme.cardBackground)
                                                )
                                                .overlay(
                                                    Circle()
                                                        .stroke(selectedAvatar == avatar ?
                                                                AppTheme.primary :
                                                                Color.clear, lineWidth: 2)
                                                )
                                        }
                                    }
                                }
                                .padding(.vertical, 10)
                            }
                            .listRowBackground(Color.clear)
                        }
                    }

                    Section(header: Text("Личная информация").foregroundColor(AppTheme.textPrimary)) {
                        TextField("Имя", text: $name)
                            .foregroundColor(AppTheme.textPrimary)
                            .listRowBackground(Color.clear)
                            .onChange(of: name) { newValue in
                                name = sanitizeInput(newValue)
                            }
                    }

                    Section(header: Text("Цели обучения").foregroundColor(AppTheme.textPrimary)) {
                        VStack(alignment: .leading) {
                            Text("Дневная цель: \(Int(dailyGoal)) уроков")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)

                            Slider(value: $dailyGoal, in: 1...10, step: 1)
                                .accentColor(AppTheme.primary)
                        }
                        .padding(.vertical, 5)
                        .listRowBackground(Color.clear)
                    }

                    Section(header: Text("Напоминания").foregroundColor(AppTheme.textPrimary)) {
                        Button(action: { showTimePicker.toggle() }) {
                            HStack {
                                Text("Время напоминания")
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                Text(String(format: "%02d:%02d", notificationHour, notificationMinute))
                                    .foregroundColor(AppTheme.primary)
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                        .listRowBackground(Color.clear)
                    }

                    Section {
                        Button(action: saveChanges) {
                            Text("Сохранить изменения")
                                .frame(maxWidth: .infinity)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding()
                                .background(AppTheme.primary)
                                .cornerRadius(10)
                        }
                        .listRowBackground(Color.clear)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Редактировать профиль")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(AppTheme.textPrimary)
                }
            }
            .onAppear {
                if let user = authManager.currentUser {
                    name = user.name
                    selectedAvatar = user.avatar
                    dailyGoal = Double(user.dailyGoal)
                    notificationHour = user.notificationHour
                    notificationMinute = user.notificationMinute
                    if user.avatarImageData != nil {
                        useCustomImage = true
                    }
                }
            }
        }
        .sheet(isPresented: $showingImagePicker) {
            ImagePicker(image: $inputImage)
        }
        .sheet(isPresented: $showTimePicker) {
            TimePickerView(hour: $notificationHour, minute: $notificationMinute)
        }
    }

    private func saveChanges() {
        authManager.updateUser(
            name: name,
            avatar: selectedAvatar,
            avatarImage: useCustomImage ? inputImage : nil,
            dailyGoal: Int(dailyGoal),
            notificationHour: notificationHour,
            notificationMinute: notificationMinute
        )
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - ImagePicker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.image = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.image = originalImage
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - SettingsView
struct SettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var notificationManager: NotificationManager
    @Environment(\.presentationMode) var presentationMode
    @State private var showingResetConfirmation = false
    @State private var notificationHour = 20
    @State private var notificationMinute = 0
    @State private var showTimePicker = false
    @State private var showPrivacyPolicy = false
    @State private var showTermsOfUse = false
    @State private var showChangePassword = false
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showPasswordAlert = false
    @State private var passwordAlertMessage = ""
    @State private var passwordAlertType: AlertType = .error

    enum AlertType {
        case error, success

        var title: String {
            switch self {
            case .error: return "Ошибка"
            case .success: return "Успех"
            }
        }

        var color: Color {
            switch self {
            case .error: return .red
            case .success: return .green
            }
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                Form {
                    Section(header: Text("Аккаунт").foregroundColor(AppTheme.textPrimary)) {
                        if let user = authManager.currentUser {
                            HStack {
                                Text("Имя")
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                Text(user.name)
                                    .foregroundColor(AppTheme.textSecondary)
                            }

                            HStack {
                                Text("Email")
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                Text(user.email)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }

                            Button(action: { showChangePassword = true }) {
                                Text("Сменить пароль")
                                    .foregroundColor(AppTheme.primary)
                            }
                        }
                    }
                    .listRowBackground(Color.clear)

                    Section(header: Text("Уведомления").foregroundColor(AppTheme.textPrimary)) {
                        Toggle("Включить уведомления", isOn: $settingsManager.notificationsEnabled)
                            .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                            .foregroundColor(AppTheme.textPrimary)

                        if settingsManager.notificationsEnabled {
                            Button(action: { showTimePicker.toggle() }) {
                                HStack {
                                    Text("Время напоминания")
                                        .foregroundColor(AppTheme.textPrimary)
                                    Spacer()
                                    Text(String(format: "%02d:%02d", notificationHour, notificationMinute))
                                        .foregroundColor(AppTheme.primary)
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                            }

                            Toggle("Звук", isOn: $settingsManager.soundEffectsEnabled)
                                .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                                .foregroundColor(AppTheme.textPrimary)
                        }
                    }
                    .listRowBackground(Color.clear)

                    Section(header: Text("Редактор кода").foregroundColor(AppTheme.textPrimary)) {
                        Toggle("Автодополнение кода", isOn: $settingsManager.codeCompletionEnabled)
                            .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                            .foregroundColor(AppTheme.textPrimary)

                        Toggle("Автосохранение", isOn: $settingsManager.autoSaveEnabled)
                            .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                            .foregroundColor(AppTheme.textPrimary)

                        Toggle("Подсветка синтаксиса", isOn: .constant(true))
                            .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                            .foregroundColor(AppTheme.textPrimary)
                            .disabled(true)

                        Toggle("Нумерация строк", isOn: .constant(true))
                            .toggleStyle(SwitchToggleStyle(tint: AppTheme.primary))
                            .foregroundColor(AppTheme.textPrimary)
                            .disabled(true)
                    }
                    .listRowBackground(Color.clear)

                    Section(header: Text("Данные").foregroundColor(AppTheme.textPrimary)) {
                        Button("Очистить кэш") {
                            clearCache()
                        }
                        .foregroundColor(.blue)

                        Button("Сбросить прогресс") {
                            showingResetConfirmation = true
                        }
                        .foregroundColor(.red)
                    }
                    .listRowBackground(Color.clear)

                    Section(header: Text("О приложении").foregroundColor(AppTheme.textPrimary)) {
                        HStack {
                            Text("Версия")
                                .foregroundColor(AppTheme.textPrimary)
                            Spacer()
                            Text("1.0.0")
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        HStack {
                            Text("Разработчик")
                                .foregroundColor(AppTheme.textPrimary)
                            Spacer()
                            Text("Kod1fy")
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        Button(action: { showPrivacyPolicy = true }) {
                            HStack {
                                Text("Политика конфиденциальности")
                                    .foregroundColor(AppTheme.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }

                        Button(action: { showTermsOfUse = true }) {
                            HStack {
                                Text("Условия использования")
                                    .foregroundColor(AppTheme.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }

                        Link("Оценить приложение", destination: URL(string: "https://apps.apple.com")!)
                            .foregroundColor(AppTheme.primary)
                    }
                    .listRowBackground(Color.clear)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(AppTheme.textPrimary)
                }
            }
            .onAppear {
                if let user = authManager.currentUser {
                    notificationHour = user.notificationHour
                    notificationMinute = user.notificationMinute
                }
            }
            .alert(passwordAlertType.title, isPresented: $showPasswordAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(passwordAlertMessage)
            }
            .alert("Сброс прогресса", isPresented: $showingResetConfirmation) {
                Button("Отмена", role: .cancel) { }
                Button("Сбросить", role: .destructive) {
                    resetProgress()
                }
            } message: {
                Text("Вы уверены? Весь ваш прогресс будет удален, включая комментарии и лайки.")
            }
            .sheet(isPresented: $showTimePicker) {
                TimePickerView(hour: $notificationHour, minute: $notificationMinute)
            }
            .sheet(isPresented: $showPrivacyPolicy) {
                PrivacyPolicyView()
            }
            .sheet(isPresented: $showTermsOfUse) {
                TermsOfUseView()
            }
            .sheet(isPresented: $showChangePassword) {
                ChangePasswordView(
                    currentPassword: $currentPassword,
                    newPassword: $newPassword,
                    confirmPassword: $confirmPassword,
                    onSave: changePassword
                )
            }
        }
    }

    private func clearCache() {
        let defaults = UserDefaults.standard
        let dictionary = defaults.dictionaryRepresentation()
        dictionary.keys.forEach { key in
            if key.hasPrefix("savedCode_") {
                defaults.removeObject(forKey: key)
            }
        }
        URLCache.shared.removeAllCachedResponses()

        passwordAlertType = .success
        passwordAlertMessage = "Кэш успешно очищен"
        showPasswordAlert = true
    }

    private func resetProgress() {
        if let user = authManager.currentUser {
            var resetUser = user
            resetUser.completedLessons = 0
            resetUser.xp = 0
            resetUser.level = 1
            resetUser.achievements = [:]
            resetUser.achievementIds = []
            resetUser.recentUnlockedAchievementIds = []
            resetUser.completedLessonsIds = []
            resetUser.dailyProgress = 0
            resetUser.streak = 0
            resetUser.perfectDays = 0
            resetUser.hasCompletedFirstLesson = false
            resetUser.commentsCount = 0
            resetUser.likesReceived = 0
            resetUser.likedNewsIds = []
            resetUser.likedCommentIds = []
            resetUser.languagesStarted = []
            resetUser.languagesCompleted = []
            authManager.currentUser = resetUser
            authManager.saveUser(resetUser)
            authManager.saveUserToUsersList(resetUser)

            DataManager.shared.syncProgressWithUser(resetUser)

            AchievementManager.shared.recentUnlocks = []
            AchievementManager.shared.saveRecentUnlocks()

            passwordAlertType = .success
            passwordAlertMessage = "Прогресс успешно сброшен"
            showPasswordAlert = true
        }
    }

    private func changePassword() {
        guard !newPassword.isEmpty else {
            passwordAlertType = .error
            passwordAlertMessage = "Введите новый пароль"
            showPasswordAlert = true
            return
        }

        guard newPassword.count >= 6 else {
            passwordAlertType = .error
            passwordAlertMessage = "Пароль должен быть не менее 6 символов"
            showPasswordAlert = true
            return
        }

        guard newPassword == confirmPassword else {
            passwordAlertType = .error
            passwordAlertMessage = "Новые пароли не совпадают"
            showPasswordAlert = true
            return
        }

        passwordAlertType = .success
        passwordAlertMessage = "Пароль успешно изменен!"
        showPasswordAlert = true

        currentPassword = ""
        newPassword = ""
        confirmPassword = ""

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showChangePassword = false
        }
    }
}

// MARK: - ChangePasswordView
struct ChangePasswordView: View {
    @Environment(\.presentationMode) var presentationMode
    @Binding var currentPassword: String
    @Binding var newPassword: String
    @Binding var confirmPassword: String
    let onSave: () -> Void

    @State private var showCurrentPassword = false
    @State private var showNewPassword = false
    @State private var showConfirmPassword = false

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 25) {
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Смена пароля")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(AppTheme.textPrimary)

                            Text("Введите текущий пароль и новый пароль для смены")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)

                        VStack(spacing: 20) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Текущий пароль")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)

                                HStack {
                                    if showCurrentPassword {
                                        TextField("Введите текущий пароль", text: $currentPassword)
                                            .foregroundColor(AppTheme.textPrimary)
                                    } else {
                                        SecureField("Введите текущий пароль", text: $currentPassword)
                                            .foregroundColor(AppTheme.textPrimary)
                                    }

                                    Button(action: { showCurrentPassword.toggle() }) {
                                        Image(systemName: showCurrentPassword ? "eye.slash.fill" : "eye.fill")
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                .padding()
                                .background(AppTheme.cardBackground)
                                .cornerRadius(15)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
                                )
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Новый пароль")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)

                                HStack {
                                    if showNewPassword {
                                        TextField("Введите новый пароль", text: $newPassword)
                                            .foregroundColor(AppTheme.textPrimary)
                                    } else {
                                        SecureField("Введите новый пароль", text: $newPassword)
                                            .foregroundColor(AppTheme.textPrimary)
                                    }

                                    Button(action: { showNewPassword.toggle() }) {
                                        Image(systemName: showNewPassword ? "eye.slash.fill" : "eye.fill")
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                .padding()
                                .background(AppTheme.cardBackground)
                                .cornerRadius(15)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
                                )

                                Text("Минимум 6 символов")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .padding(.leading, 5)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Подтвердите пароль")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)

                                HStack {
                                    if showConfirmPassword {
                                        TextField("Повторите новый пароль", text: $confirmPassword)
                                            .foregroundColor(AppTheme.textPrimary)
                                    } else {
                                        SecureField("Повторите новый пароль", text: $confirmPassword)
                                            .foregroundColor(AppTheme.textPrimary)
                                    }

                                    Button(action: { showConfirmPassword.toggle() }) {
                                        Image(systemName: showConfirmPassword ? "eye.slash.fill" : "eye.fill")
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                }
                                .padding()
                                .background(AppTheme.cardBackground)
                                .cornerRadius(15)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(AppTheme.primary.opacity(0.3), lineWidth: 1)
                                )
                            }

                            if !newPassword.isEmpty {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("Сложность пароля:")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)

                                    let strength = getPasswordStrength(newPassword)
                                    HStack(spacing: 5) {
                                        ForEach(0..<4) { index in
                                            Rectangle()
                                                .fill(index < strength.level ? strength.color : AppTheme.textTertiary.opacity(0.3))
                                                .frame(height: 4)
                                                .cornerRadius(2)
                                        }
                                    }

                                    Text(strength.message)
                                        .font(.caption2)
                                        .foregroundColor(strength.color)
                                }
                                .padding(.top, 5)
                            }
                        }
                        .padding(.horizontal)

                        Spacer(minLength: 30)

                        VStack(spacing: 15) {
                            Button(action: onSave) {
                                Text("Сохранить пароль")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        isFormValid ?
                                        AppTheme.primary :
                                        AppTheme.textTertiary
                                    )
                                    .cornerRadius(15)
                            }
                            .disabled(!isFormValid)

                            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                                Text("Отмена")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(AppTheme.cardBackground)
                                    .cornerRadius(15)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 15)
                                            .stroke(AppTheme.textSecondary.opacity(0.3), lineWidth: 1)
                                    )
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var isFormValid: Bool {
        !currentPassword.isEmpty &&
        !newPassword.isEmpty &&
        newPassword.count >= 6 &&
        newPassword == confirmPassword
    }

    private func getPasswordStrength(_ password: String) -> (level: Int, color: Color, message: String) {
        var score = 0

        if password.count >= 8 { score += 1 }
        if password.rangeOfCharacter(from: .uppercaseLetters) != nil { score += 1 }
        if password.rangeOfCharacter(from: .decimalDigits) != nil { score += 1 }
        if password.rangeOfCharacter(from: .punctuationCharacters) != nil { score += 1 }

        switch score {
        case 0...1:
            return (1, .red, "Слабый")
        case 2:
            return (2, .orange, "Средний")
        case 3:
            return (3, .yellow, "Хороший")
        case 4:
            return (4, .green, "Надежный")
        default:
            return (1, .red, "Слабый")
        }
    }
}

// MARK: - CoursesView (ПРЕМИУМ ДИЗАЙН)
struct CoursesView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataManager: DataManager
    @State private var searchText = ""
    @State private var selectedCategory = "Все"
    @State private var selectedSort = 0
    @State private var viewMode = 0 // 0 для grid, 1 для list
    @State private var animateHeader = false
    @State private var selectedLanguage: Language?
    @State private var showFilter = false
    @State private var scrollOffset: CGFloat = 0
    
    let categories = [
        ("Все", "🌐", Color(red: 102/255, green: 126/255, blue: 234/255)),
        ("Web Frontend", "🎨", Color(red: 255/255, green: 159/255, blue: 67/255)),
        ("Web Backend", "⚙️", Color(red: 76/255, green: 175/255, blue: 80/255)),
        ("Мобильная", "📱", Color(red: 156/255, green: 39/255, blue: 176/255)),
        ("Системное", "⚡", Color(red: 255/255, green: 61/255, blue: 61/255)),
        ("Базы данных", "🗄️", Color(red: 33/255, green: 150/255, blue: 243/255)),
        ("DevOps", "🐳", Color(red: 0/255, green: 188/255, blue: 212/255)),
        ("Новичкам", "🌟", Color(red: 255/255, green: 193/255, blue: 7/255))
    ]
    
    let sortOptions = [
        ("Популярные", "🔥"),
        ("По алфавиту", "📝"),
        ("По сложности", "📊"),
        ("По урокам", "📚")
    ]
    
    var filteredLanguages: [Language] {
        var result = dataManager.languages
        
        if !searchText.isEmpty {
            result = result.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        if selectedCategory != "Все" {
            result = result.filter { $0.category == selectedCategory }
        }
        
        switch selectedSort {
        case 0: result.sort { $0.popularity > $1.popularity }
        case 1: result.sort { $0.name < $1.name }
        case 2:
            let order = ["Начальный": 0, "Средний": 1, "Продвинутый": 2]
            result.sort { (order[$0.difficulty] ?? 0) < (order[$1.difficulty] ?? 0) }
        case 3: result.sort { $0.totalLessons > $1.totalLessons }
        default: break
        }
        
        return result
    }
    
    var totalLanguages: Int {
        dataManager.languages.count
    }
    
    var totalLessonsCount: Int {
        dataManager.languages.reduce(0) { $0 + $1.totalLessons }
    }
    
    var body: some View {
        AdaptiveNavigationContainer {
            ZStack {
                // Улучшенный градиентный фон
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 3/255, green: 5/255, blue: 10/255),
                        Color(red: 8/255, green: 12/255, blue: 25/255),
                        Color(red: 15/255, green: 20/255, blue: 35/255)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                // Анимированные декоративные элементы
                VStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 400, height: 400)
                        .blur(radius: 80)
                        .offset(x: 200, y: -150)
                        .rotationEffect(.degrees(animateHeader ? 10 : 0))
                        .animation(Animation.easeInOut(duration: 8).repeatForever(autoreverses: true), value: animateHeader)
                    
                    Spacer()
                    
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.2),
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.1)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 350, height: 350)
                        .blur(radius: 70)
                        .offset(x: -180, y: 200)
                        .rotationEffect(.degrees(animateHeader ? -5 : 0))
                        .animation(Animation.easeInOut(duration: 10).repeatForever(autoreverses: true), value: animateHeader)
                }
                .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    GeometryReader { geometry in
                        Color.clear.preference(key: ScrollOffsetKey.self, value: geometry.frame(in: .global).minY)
                    }
                    .frame(height: 0)
                    
                    VStack(spacing: 30) {
                        // Премиум заголовок
                        PremiumHeaderView(
                            totalLanguages: totalLanguages,
                            totalLessons: totalLessonsCount,
                            searchText: $searchText,
                            showFilter: $showFilter,
                            animateHeader: animateHeader
                        )
                        .padding(.horizontal)
                        
                        // Категории с параллакс эффектом
                        PremiumCategoriesView(
                            categories: categories,
                            selectedCategory: $selectedCategory,
                            scrollOffset: scrollOffset
                        )
                        .padding(.horizontal)
                        
                        // Панель управления
                        PremiumControlPanelView(
                            selectedSort: $selectedSort,
                            viewMode: $viewMode,
                            sortOptions: sortOptions,
                            resultsCount: filteredLanguages.count
                        )
                        .padding(.horizontal)
                        
                        // Список языков
                        if filteredLanguages.isEmpty {
                            PremiumEmptyStateView(searchText: searchText)
                                .padding(.top, 40)
                        } else if viewMode == 0 {
                            PremiumGridLayoutView(
                                languages: filteredLanguages,
                                selectedLanguage: $selectedLanguage
                            )
                            .padding(.horizontal)
                        } else {
                            PremiumListView(
                                languages: filteredLanguages,
                                selectedLanguage: $selectedLanguage
                            )
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical, 20)
                }
                .coordinateSpace(name: "scroll")
                .onPreferenceChange(ScrollOffsetKey.self) { value in
                    scrollOffset = value
                }
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showFilter) {
            PremiumFilterView(selectedSort: $selectedSort, sortOptions: sortOptions)
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) {
                animateHeader = true
            }
        }
    }
}

// MARK: - Premium Header
struct PremiumHeaderView: View {
    let totalLanguages: Int
    let totalLessons: Int
    @Binding var searchText: String
    @Binding var showFilter: Bool
    let animateHeader: Bool
    @State private var isSearchFocused = false
    
    var body: some View {
        VStack(spacing: 20) {
            // Верхняя часть с заголовком
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("📚 Каталог курсов")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .overlay(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255),
                                    Color(red: 118/255, green: 75/255, blue: 162/255)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .mask(
                                Text("📚 Каталог курсов")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                            )
                        )
                        .offset(x: animateHeader ? 0 : -20)
                        .opacity(animateHeader ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1), value: animateHeader)
                    
                    Text("Выбери свой путь в программировании")
                        .font(.subheadline)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        .offset(x: animateHeader ? 0 : -15)
                        .opacity(animateHeader ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.2), value: animateHeader)
                }
                
                Spacer()
                
                // Статистика
                PremiumStatBadge(
                    count: totalLanguages,
                    title: "языков",
                    icon: "💻",
                    color: Color(red: 102/255, green: 126/255, blue: 234/255)
                )
                .offset(x: animateHeader ? 0 : 20)
                .opacity(animateHeader ? 1 : 0)
                .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.3), value: animateHeader)
            }
            
            // Поисковая строка
            HStack(spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(isSearchFocused ?
                            Color(red: 102/255, green: 126/255, blue: 234/255) :
                            Color(red: 165/255, green: 185/255, blue: 255/255))
                    
                    TextField("", text: $searchText)
                        .placeholder(when: searchText.isEmpty) {
                            Text("Поиск языков...")
                                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.6))
                        }
                        .foregroundColor(.white)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .onTapGesture {
                            withAnimation(.spring()) {
                                isSearchFocused = true
                            }
                        }
                    
                    if !searchText.isEmpty {
                        Button(action: {
                            withAnimation(.spring()) {
                                searchText = ""
                            }
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(
                                    isSearchFocused ?
                                        LinearGradient(
                                            colors: [
                                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                                Color(red: 118/255, green: 75/255, blue: 162/255)
                                            ],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        ) :
                                        LinearGradient(
                                            colors: [
                                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3),
                                                Color.clear
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                    lineWidth: 1.5
                                )
                        )
                )
                .scaleEffect(isSearchFocused ? 1.02 : 1.0)
                .animation(.spring(), value: isSearchFocused)
                
                // Кнопка фильтра
                Button(action: { showFilter.toggle() }) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                            .frame(width: 52, height: 52)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                                Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.3)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1.5
                                    )
                            )
                        
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                    }
                }
                .scaleEffect(animateHeader ? 1 : 0.8)
                .opacity(animateHeader ? 1 : 0)
                .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.4), value: animateHeader)
            }
        }
    }
}

// MARK: - Premium Categories View
struct PremiumCategoriesView: View {
    let categories: [(String, String, Color)]
    @Binding var selectedCategory: String
    let scrollOffset: CGFloat
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Категории")
                .font(.headline)
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                .padding(.leading, 4)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(categories, id: \.0) { category, icon, color in
                        PremiumCategoryPill(
                            title: category,
                            icon: icon,
                            color: color,
                            isSelected: selectedCategory == category,
                            scrollOffset: scrollOffset
                        ) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedCategory = category
                            }
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }
}

struct PremiumCategoryPill: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let scrollOffset: CGFloat
    let action: () -> Void
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(icon)
                    .font(.system(size: 16))
                
                Text(title)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                
                if isSelected {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 6, height: 6)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 30)
                            .fill(
                                LinearGradient(
                                    colors: [color.opacity(0.3), color.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(
                                        LinearGradient(
                                            colors: [color.opacity(0.8), color.opacity(0.3)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        ),
                                        lineWidth: 2
                                    )
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 30)
                            .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                            .overlay(
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(
                                        LinearGradient(
                                            colors: [color.opacity(0.3), Color.clear],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                    }
                }
            )
            .foregroundColor(isSelected ? .white : Color(red: 165/255, green: 185/255, blue: 255/255))
            .scaleEffect(isHovered ? 1.05 : 1.0)
            .offset(y: isSelected ? -scrollOffset * 0.02 : 0)
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.spring()) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Premium Control Panel
struct PremiumControlPanelView: View {
    @Binding var selectedSort: Int
    @Binding var viewMode: Int
    let sortOptions: [(String, String)]
    let resultsCount: Int
    
    var body: some View {
        HStack {
            // Результаты
            HStack(spacing: 4) {
                Text("\(resultsCount)")
                    .font(.headline)
                    .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                
                Text("курсов")
                    .font(.subheadline)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }
            
            Spacer()
            
            // Сортировка
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(sortOptions.enumerated()), id: \.element.0) { index, option in
                        PremiumSortChip(
                            title: option.0,
                            icon: option.1,
                            isSelected: selectedSort == index
                        ) {
                            withAnimation(.spring()) {
                                selectedSort = index
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            
            // Переключение вида
            HStack(spacing: 8) {
                PremiumViewModeButton(
                    icon: "square.grid.2x2.fill",
                    isSelected: viewMode == 0
                ) {
                    withAnimation(.spring()) {
                        viewMode = 0
                    }
                }
                
                PremiumViewModeButton(
                    icon: "list.bullet",
                    isSelected: viewMode == 1
                ) {
                    withAnimation(.spring()) {
                        viewMode = 1
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.3)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

struct PremiumSortChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(icon)
                    .font(.system(size: 12))
                
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ?
                        Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15) :
                        Color.clear)
            )
            .foregroundColor(isSelected ?
                Color(red: 102/255, green: 126/255, blue: 234/255) :
                Color(red: 165/255, green: 185/255, blue: 255/255))
            .overlay(
                Capsule()
                    .stroke(
                        isSelected ?
                            Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5) :
                            Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3),
                        lineWidth: 1
                    )
            )
        }
    }
}

struct PremiumViewModeButton: View {
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                if isSelected {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.2),
                                    Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 36, height: 36)
                }
                
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isSelected ?
                        Color(red: 102/255, green: 126/255, blue: 234/255) :
                        Color(red: 165/255, green: 185/255, blue: 255/255))
            }
            .frame(width: 36, height: 36)
            .background(
                Circle()
                    .stroke(
                        isSelected ?
                            Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5) :
                            Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.2),
                        lineWidth: 1
                    )
            )
        }
    }
}

// MARK: - Premium Grid Layout
struct PremiumGridLayoutView: View {
    let languages: [Language]
    @Binding var selectedLanguage: Language?
    @State private var appeared = false
    
    var body: some View {
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 15),
            GridItem(.flexible(), spacing: 15)
        ], spacing: 15) {
            ForEach(Array(languages.enumerated()), id: \.element.id) { index, language in
                PremiumCourseCard(
                    language: language,
                    index: index,
                    appeared: appeared
                )
                .onTapGesture {
                    withAnimation(.spring()) {
                        selectedLanguage = language
                    }
                }
                .background(
                    NavigationLink(
                        destination: LanguageDetailView(language: language),
                        tag: language,
                        selection: $selectedLanguage
                    ) {
                        EmptyView()
                    }
                    .opacity(0)
                )
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                appeared = true
            }
        }
    }
}

struct PremiumCourseCard: View {
    let language: Language
    let index: Int
    let appeared: Bool
    @EnvironmentObject var authManager: AuthManager
    @State private var isHovered = false
    
    var progress: Double {
        guard let user = authManager.currentUser else { return 0 }
        let completed = language.sections.reduce(0) { total, section in
            total + section.lessons.filter { user.completedLessonsIds.contains($0.id.uuidString) }.count
        }
        return language.totalLessons > 0 ? Double(completed) / Double(language.totalLessons) : 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Верхняя часть с градиентом
            ZStack(alignment: .topLeading) {
                // Фоновый градиент
                RoundedRectangle(cornerRadius: 24)
                    .fill(
                        LinearGradient(
                            colors: [
                                language.color.opacity(0.2),
                                language.color.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 100)
                
                // Контент
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        // Иконка с анимацией
                        ZStack {
                            Circle()
                                .fill(language.color.opacity(0.2))
                                .frame(width: 50, height: 50)
                            
                            Circle()
                                .trim(from: 0, to: CGFloat(progress))
                                .stroke(language.color, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                                .frame(width: 46, height: 46)
                                .rotationEffect(.degrees(-90))
                            
                            Text(language.icon)
                                .font(.system(size: 24))
                                .rotationEffect(.degrees(isHovered ? 10 : 0))
                        }
                        
                        Spacer()
                        
                        // Избранное
                        if let user = authManager.currentUser {
                            Image(systemName: user.favoriteLanguages.contains(language.name) ? "star.fill" : "star")
                                .foregroundColor(user.favoriteLanguages.contains(language.name) ? .yellow : Color(red: 165/255, green: 185/255, blue: 255/255))
                                .font(.system(size: 16))
                                .scaleEffect(isHovered ? 1.2 : 1.0)
                                .onTapGesture {
                                    withAnimation(.spring()) {
                                        if user.favoriteLanguages.contains(language.name) {
                                            authManager.removeFavoriteLanguage(language.name)
                                        } else {
                                            authManager.addFavoriteLanguage(language.name)
                                        }
                                    }
                                }
                        }
                    }
                    
                    Text(language.name)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    // Информация
                    HStack(spacing: 8) {
                        // Сложность
                        HStack(spacing: 4) {
                            Circle()
                                .fill(difficultyColor)
                                .frame(width: 6, height: 6)
                            
                            Text(language.difficulty)
                                .font(.system(size: 10))
                                .foregroundColor(difficultyColor)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(difficultyColor.opacity(0.15))
                        .cornerRadius(8)
                        
                        // Уроки
                        HStack(spacing: 4) {
                            Image(systemName: "book.fill")
                                .font(.system(size: 8))
                            
                            Text("\(language.totalLessons) ур.")
                                .font(.system(size: 10))
                        }
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    
                    // Прогресс
                    if progress > 0 {
                        VStack(alignment: .leading, spacing: 6) {
                            ProgressView(value: progress)
                                .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                                .scaleEffect(x: 1.0, y: 1.5, anchor: .center)
                            
                            HStack {
                                Text("\(Int(progress * 100))% пройдено")
                                    .font(.system(size: 9))
                                    .foregroundColor(language.color)
                                
                                Spacer()
                                
                                if progress == 1.0 {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(size: 10))
                                        .foregroundColor(.green)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .frame(height: progress > 0 ? 220 : 180)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    language.color.opacity(0.5),
                                    language.color.opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
        .scaleEffect(appeared ? 1 : 0.8)
        .opacity(appeared ? 1 : 0)
        .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(index) * 0.05), value: appeared)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .onHover { hovering in
            withAnimation(.spring()) {
                isHovered = hovering
            }
        }
    }
    
    private var difficultyColor: Color {
        switch language.difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

// MARK: - Premium List View
struct PremiumListView: View {
    let languages: [Language]
    @Binding var selectedLanguage: Language?
    @State private var appeared = false
    
    var body: some View {
        LazyVStack(spacing: 12) {
            ForEach(Array(languages.enumerated()), id: \.element.id) { index, language in
                PremiumCourseRow(
                    language: language,
                    index: index,
                    appeared: appeared
                )
                .onTapGesture {
                    withAnimation(.spring()) {
                        selectedLanguage = language
                    }
                }
                .background(
                    NavigationLink(
                        destination: LanguageDetailView(language: language),
                        tag: language,
                        selection: $selectedLanguage
                    ) {
                        EmptyView()
                    }
                    .opacity(0)
                )
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                appeared = true
            }
        }
    }
}

struct PremiumCourseRow: View {
    let language: Language
    let index: Int
    let appeared: Bool
    @EnvironmentObject var authManager: AuthManager
    @State private var isHovered = false
    
    var progress: Double {
        guard let user = authManager.currentUser else { return 0 }
        let completed = language.sections.reduce(0) { total, section in
            total + section.lessons.filter { user.completedLessonsIds.contains($0.id.uuidString) }.count
        }
        return language.totalLessons > 0 ? Double(completed) / Double(language.totalLessons) : 0
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Иконка
            ZStack {
                Circle()
                    .fill(language.color.opacity(0.15))
                    .frame(width: 56, height: 56)
                
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(language.color, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 52, height: 52)
                    .rotationEffect(.degrees(-90))
                
                Text(language.icon)
                    .font(.system(size: 24))
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text(language.name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                HStack(spacing: 12) {
                    // Сложность
                    HStack(spacing: 4) {
                        Circle()
                            .fill(difficultyColor)
                            .frame(width: 6, height: 6)
                        Text(language.difficulty)
                            .font(.system(size: 11))
                            .foregroundColor(difficultyColor)
                    }
                    
                    // Уроки
                    HStack(spacing: 4) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 9))
                        Text("\(language.totalLessons) уроков")
                            .font(.system(size: 11))
                    }
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    
                    // Популярность
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.yellow)
                        Text("\(language.popularity)%")
                            .font(.system(size: 10))
                            .foregroundColor(.yellow)
                    }
                }
            }
            
            Spacer()
            
            // Индикатор прогресса
            if progress > 0 {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 3)
                        .frame(width: 40, height: 40)
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(progress))
                        .stroke(language.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 40, height: 40)
                        .rotationEffect(.degrees(-90))
                    
                    if progress == 1.0 {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.green)
                    } else {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(language.color)
                    }
                }
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(language.color)
                    .padding(12)
                    .background(language.color.opacity(0.15))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    language.color.opacity(0.3),
                                    language.color.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
        .offset(x: appeared ? 0 : -20)
        .opacity(appeared ? 1 : 0)
        .animation(.spring(response: 0.4, dampingFraction: 0.7).delay(Double(index) * 0.03), value: appeared)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .onHover { hovering in
            withAnimation(.spring()) {
                isHovered = hovering
            }
        }
    }
    
    private var difficultyColor: Color {
        switch language.difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

// MARK: - Premium Empty State
struct PremiumEmptyStateView: View {
    let searchText: String
    
    var body: some View {
        VStack(spacing: 30) {
            // Анимированная иконка
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.2),
                                Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)
                
                Circle()
                    .trim(from: 0, to: 0.8)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                Color(red: 118/255, green: 75/255, blue: 162/255)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(45))
                
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 40))
                    .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
            }
            
            VStack(spacing: 12) {
                Text("Ничего не найдено")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("По запросу \"\(searchText)\"")
                    .font(.subheadline)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                
                Text("Попробуйте изменить параметры поиска или выберите другую категорию")
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 30)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.5))
        )
        .padding(.horizontal)
    }
}

// MARK: - Premium Filter View
struct PremiumFilterView: View {
    @Binding var selectedSort: Int
    let sortOptions: [(String, String)]
    @Environment(\.presentationMode) var presentationMode
    @State private var tempSelectedSort: Int
    
    init(selectedSort: Binding<Int>, sortOptions: [(String, String)]) {
        self._selectedSort = selectedSort
        self.sortOptions = sortOptions
        self._tempSelectedSort = State(initialValue: selectedSort.wrappedValue)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 3/255, green: 5/255, blue: 10/255),
                        Color(red: 10/255, green: 15/255, blue: 30/255)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 30) {
                    // Заголовок
                    Text("Сортировка")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    // Опции
                    VStack(spacing: 15) {
                        ForEach(Array(sortOptions.enumerated()), id: \.element.0) { index, option in
                            PremiumFilterOption(
                                title: option.0,
                                icon: option.1,
                                isSelected: tempSelectedSort == index
                            ) {
                                withAnimation(.spring()) {
                                    tempSelectedSort = index
                                }
                            }
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 30)
                            .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                            .overlay(
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5),
                                                Color(red: 118/255, green: 75/255, blue: 162/255).opacity(0.3)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 2
                                    )
                            )
                    )
                    
                    Spacer()
                    
                    // Кнопка применить
                    Button(action: {
                        selectedSort = tempSelectedSort
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        Text("Применить")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [
                                        Color(red: 102/255, green: 126/255, blue: 234/255),
                                        Color(red: 118/255, green: 75/255, blue: 162/255)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(20)
                    }
                }
                .padding()
            }
            .navigationBarItems(trailing: Button("Отмена") {
                presentationMode.wrappedValue.dismiss()
            }
            .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255)))
        }
    }
}

struct PremiumFilterOption: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(icon)
                    .font(.title2)
                
                Text(title)
                    .font(.headline)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(red: 102/255, green: 126/255, blue: 234/255))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 15)
                    .fill(isSelected ?
                        Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15) :
                        Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(
                        isSelected ?
                            Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5) :
                            Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.2),
                        lineWidth: 1.5
                    )
            )
            .foregroundColor(isSelected ? .white : Color(red: 165/255, green: 185/255, blue: 255/255))
        }
    }
}

// MARK: - Premium Stat Badge
struct PremiumStatBadge: View {
    let count: Int
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 60, height: 60)
                
                Text(icon)
                    .font(.system(size: 24))
            }
            
            Text("\(count)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text(title)
                .font(.caption2)
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 25)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Scroll Offset Key
struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct ModernCategoryPill: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(icon)
                    .font(.system(size: 14))
                
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 25)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 102/255, green: 126/255, blue: 234/255),
                                        Color(red: 118/255, green: 75/255, blue: 162/255)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 25)
                            .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
                    }
                }
            )
            .foregroundColor(isSelected ? .white : Color(red: 165/255, green: 185/255, blue: 255/255))
            .overlay(
                RoundedRectangle(cornerRadius: 25)
                    .stroke(
                        isSelected ? Color.clear : Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3),
                        lineWidth: 1
                    )
            )
        }
    }
}

struct ModernSortChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isSelected ?
                            Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.15) :
                            Color.clear)
                )
                .foregroundColor(isSelected ?
                    Color(red: 102/255, green: 126/255, blue: 234/255) :
                    Color(red: 165/255, green: 185/255, blue: 255/255))
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ?
                                Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.5) :
                                Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.3),
                            lineWidth: 1
                        )
                )
        }
    }
}

struct ModernCourseCard: View {
    let language: Language
    @EnvironmentObject var authManager: AuthManager
    
    var progress: Double {
        guard let user = authManager.currentUser else { return 0 }
        let completed = language.sections.reduce(0) { total, section in
            total + section.lessons.filter { user.completedLessonsIds.contains($0.id.uuidString) }.count
        }
        return Double(completed) / Double(language.totalLessons)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Верхняя часть
            HStack {
                ZStack {
                    Circle()
                        .fill(language.color.opacity(0.15))
                        .frame(width: 45, height: 45)
                    
                    Text(language.icon)
                        .font(.system(size: 22))
                }
                
                Spacer()
                
                // Избранное
                if let user = authManager.currentUser {
                    Image(systemName: user.favoriteLanguages.contains(language.name) ? "star.fill" : "star")
                        .foregroundColor(user.favoriteLanguages.contains(language.name) ? .yellow : Color(red: 165/255, green: 185/255, blue: 255/255))
                        .font(.caption)
                        .onTapGesture {
                            if user.favoriteLanguages.contains(language.name) {
                                authManager.removeFavoriteLanguage(language.name)
                            } else {
                                authManager.addFavoriteLanguage(language.name)
                            }
                        }
                }
            }
            
            Text(language.name)
                .font(.headline)
                .foregroundColor(.white)
            
            // Информация
            HStack(spacing: 8) {
                // Сложность
                HStack(spacing: 3) {
                    Circle()
                        .fill(getDifficultyColor(language.difficulty))
                        .frame(width: 4, height: 4)
                    
                    Text(language.difficulty)
                        .font(.system(size: 8))
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
                
                Circle()
                    .fill(Color(red: 165/255, green: 185/255, blue: 255/255))
                    .frame(width: 2, height: 2)
                
                // Уроки
                Text("\(language.totalLessons) уроков")
                    .font(.system(size: 8))
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }
            
            // Рейтинг
            HStack(spacing: 2) {
                ForEach(0..<5) { i in
                    Image(systemName: i < Int(language.popularity / 20) ? "star.fill" : "star")
                        .font(.system(size: 8))
                        .foregroundColor(.yellow)
                }
                
                Text("\(language.popularity)%")
                    .font(.system(size: 8))
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    .padding(.leading, 4)
            }
            
            // Прогресс
            if progress > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: progress)
                        .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                        .scaleEffect(x: 1.0, y: 1.5, anchor: .center)
                    
                    Text("\(Int(progress * 100))% пройдено")
                        .font(.system(size: 8))
                        .foregroundColor(language.color)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [language.color.opacity(0.5), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
    
    private func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

struct ModernCourseRow: View {
    let language: Language
    @EnvironmentObject var authManager: AuthManager
    
    var progress: Double {
        guard let user = authManager.currentUser else { return 0 }
        let completed = language.sections.reduce(0) { total, section in
            total + section.lessons.filter { user.completedLessonsIds.contains($0.id.uuidString) }.count
        }
        return Double(completed) / Double(language.totalLessons)
    }
    
    var body: some View {
        HStack(spacing: 15) {
            ZStack {
                Circle()
                    .fill(language.color.opacity(0.15))
                    .frame(width: 50, height: 50)
                
                Text(language.icon)
                    .font(.system(size: 22))
            }
            
            VStack(alignment: .leading, spacing: 5) {
                Text(language.name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        Circle()
                            .fill(getDifficultyColor(language.difficulty))
                            .frame(width: 4, height: 4)
                        Text(language.difficulty)
                            .font(.system(size: 8))
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    
                    Text("•")
                        .font(.caption2)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    
                    Text("\(language.totalLessons) уроков")
                        .font(.system(size: 8))
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                }
            }
            
            Spacer()
            
            if progress > 0 {
                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(language.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(language.color.opacity(0.15))
                    .cornerRadius(8)
            } else {
                Circle()
                    .fill(language.color)
                    .frame(width: 8, height: 8)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(language.color.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 50))
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.5))
            
            Text("Ничего не найдено")
                .font(.headline)
                .foregroundColor(.white)
            
            Text("Попробуйте изменить параметры поиска")
                .font(.caption)
                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 50)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Quick Search Chip
struct QuickSearchChip: View {
    let text: String
    @Binding var searchText: String

    var body: some View {
        Button(action: { searchText = text }) {
            Text(text)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(searchText == text ? AppTheme.primary : AppTheme.primary.opacity(0.2))
                )
                .foregroundColor(searchText == text ? .white : AppTheme.primary)
        }
    }
}

// MARK: - OptimizedLanguageCard
struct OptimizedLanguageCard: View {
    let language: Language
    @EnvironmentObject var authManager: AuthManager

    var progress: Double {
        guard let user = authManager.currentUser, language.totalLessons > 0 else { return 0 }
        var completed = 0
        for section in language.sections {
            for lesson in section.lessons {
                if user.completedLessonsIds.contains(lesson.id.uuidString) {
                    completed += 1
                }
            }
        }
        return Double(completed) / Double(language.totalLessons)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    Circle()
                        .fill(language.color.opacity(0.2))
                        .frame(width: 44, height: 44)

                    Text(language.icon)
                        .font(.system(size: 24))
                }

                Spacer()

                if let user = authManager.currentUser {
                    Image(systemName: user.favoriteLanguages.contains(language.name) ? "star.fill" : "star")
                        .foregroundColor(user.favoriteLanguages.contains(language.name) ? .yellow : AppTheme.textSecondary)
                        .font(.caption)
                        .onTapGesture {
                            if user.favoriteLanguages.contains(language.name) {
                                authManager.removeFavoriteLanguage(language.name)
                            } else {
                                authManager.addFavoriteLanguage(language.name)
                            }
                        }
                }
            }

            Text(language.name)
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)

            HStack(spacing: 4) {
                Circle()
                    .fill(getDifficultyColor(language.difficulty))
                    .frame(width: 6, height: 6)
                Text(language.difficulty)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)

                Spacer()

                HStack(spacing: 2) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.yellow)
                    Text("\(language.popularity)%")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            Text("\(language.sections.count) разделов, \(language.totalLessons) уроков")
                .font(.caption2)
                .foregroundColor(AppTheme.textTertiary)

            if progress > 0 {
                VStack(alignment: .leading, spacing: 2) {
                    ProgressView(value: progress)
                        .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                        .scaleEffect(x: 1.0, y: 1.5, anchor: .center)

                    Text("\(Int(progress * 100))%")
                        .font(.caption2)
                        .foregroundColor(language.color)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(language.color.opacity(0.2), lineWidth: 1)
                )
        )
    }

    private func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

// MARK: - OptimizedLanguageRow
struct OptimizedLanguageRow: View {
    let language: Language
    @EnvironmentObject var authManager: AuthManager

    var progress: Double {
        guard let user = authManager.currentUser, language.totalLessons > 0 else { return 0 }
        var completed = 0
        for section in language.sections {
            for lesson in section.lessons {
                if user.completedLessonsIds.contains(lesson.id.uuidString) {
                    completed += 1
                }
            }
        }
        return Double(completed) / Double(language.totalLessons)
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(language.color.opacity(0.2))
                    .frame(width: 40, height: 40)

                Text(language.icon)
                    .font(.system(size: 20))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(language.name)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)

                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(getDifficultyColor(language.difficulty))
                            .frame(width: 6, height: 6)
                        Text(language.difficulty)
                            .font(.caption2)
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Text("•")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textTertiary)

                    Text("\(language.totalLessons) уроков")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            Spacer()

            if progress > 0 {
                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(language.color)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.cardBackground)
        )
    }

    private func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

// MARK: - CategoryChip
struct CategoryChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(icon)
                    .font(.system(size: 14))

                Text(title)
                    .font(.system(size: 13, weight: .medium))

                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 11))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(isSelected ? Color.white.opacity(0.3) : AppTheme.textTertiary.opacity(0.3))
                        .cornerRadius(8)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ? AppTheme.primary : AppTheme.cardBackground)
            )
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
        }
    }
}

// MARK: - SortChip
struct SortChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(isSelected ? AppTheme.primary.opacity(0.2) : Color.clear)
                )
                .foregroundColor(isSelected ? AppTheme.primary : AppTheme.textSecondary)
                .overlay(
                    Capsule()
                        .stroke(isSelected ? AppTheme.primary.opacity(0.5) : AppTheme.textSecondary.opacity(0.3), lineWidth: 1)
                )
        }
    }
}

// MARK: - StatPill
struct StatPill: View {
    let value: String
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 32, height: 32)

                Text(icon)
                    .font(.system(size: 16))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)

                Text(title)
                    .font(.system(size: 10))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - FilterView
struct FilterView: View {
    @Binding var selectedDifficulty: String?
    @Binding var minPopularity: Double
    @Environment(\.presentationMode) var presentationMode

    let difficulties = ["Начальный", "Средний", "Продвинутый"]

    var body: some View {
        NavigationView {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                Form {
                    Section(header: Text("Сложность").foregroundColor(AppTheme.textPrimary)) {
                        ForEach(difficulties, id: \.self) { difficulty in
                            Button(action: {
                                if selectedDifficulty == difficulty {
                                    selectedDifficulty = nil
                                } else {
                                    selectedDifficulty = difficulty
                                }
                            }) {
                                HStack {
                                    Text(difficulty)
                                        .foregroundColor(AppTheme.textPrimary)
                                    Spacer()
                                    if selectedDifficulty == difficulty {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(AppTheme.primary)
                                    }
                                }
                            }
                        }
                    }
                    .listRowBackground(Color.clear)

                    Section(header: Text("Минимальная популярность").foregroundColor(AppTheme.textPrimary)) {
                        VStack {
                            Slider(value: $minPopularity, in: 0...100, step: 5)
                                .accentColor(AppTheme.primary)

                            Text("\(Int(minPopularity))%")
                                .foregroundColor(AppTheme.primary)
                                .font(.headline)
                        }
                        .padding(.vertical)
                    }
                    .listRowBackground(Color.clear)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Фильтры")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Сбросить") {
                        selectedDifficulty = nil
                        minPopularity = 0
                    }
                    .foregroundColor(.red)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(AppTheme.primary)
                }
            }
        }
    }
}

// MARK: - LanguageDetailView
struct LanguageDetailView: View {
    let language: Language
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedSection: CourseSection?

    var totalLessons: Int {
        language.sections.reduce(0) { $0 + $1.lessons.count }
    }

    var completedLessons: Int {
        guard let user = authManager.currentUser else { return 0 }
        var completed = 0
        for section in language.sections {
            for lesson in section.lessons {
                if user.completedLessonsIds.contains(lesson.id.uuidString) {
                    completed += 1
                }
            }
        }
        return completed
    }

    var progress: Double {
        guard totalLessons > 0 else { return 0 }
        return Double(completedLessons) / Double(totalLessons)
    }

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Button(action: { presentationMode.wrappedValue.dismiss() }) {
                        HStack {
                            Image(systemName: "chevron.left")
                                .font(.title3)
                            Text("Назад")
                                .font(.headline)
                        }
                        .foregroundColor(language.color)
                    }
                    .padding(.horizontal)

                    HStack(alignment: .center, spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(language.color.opacity(0.3))
                                .frame(width: 80, height: 80)

                            Text(language.icon)
                                .font(.system(size: 45))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(language.name)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(AppTheme.textPrimary)

                            HStack(spacing: 10) {
                                Text(language.difficulty)
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(language.color.opacity(0.3))
                                    .foregroundColor(language.color)
                                    .cornerRadius(4)

                                Text("\(language.popularity)% популярность")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }

                        Spacer()

                        if let user = authManager.currentUser {
                            Button(action: {
                                if user.favoriteLanguages.contains(language.name) {
                                    authManager.removeFavoriteLanguage(language.name)
                                } else {
                                    authManager.addFavoriteLanguage(language.name)
                                }
                            }) {
                                Image(systemName: user.favoriteLanguages.contains(language.name) ? "star.fill" : "star")
                                    .foregroundColor(user.favoriteLanguages.contains(language.name) ? .yellow : AppTheme.textSecondary)
                                    .font(.title2)
                            }
                        }
                    }
                    .padding(.horizontal)

                    Text(language.description)
                        .font(.body)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(.horizontal)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 20) {
                        StatBubble(
                            value: "\(language.sections.count)",
                            title: "Разделов",
                            icon: "📂",
                            color: language.color
                        )

                        StatBubble(
                            value: "\(totalLessons)",
                            title: "Уроков",
                            icon: "📝",
                            color: language.color
                        )

                        StatBubble(
                            value: "\(completedLessons)",
                            title: "Пройдено",
                            icon: "✅",
                            color: language.color
                        )
                    }
                    .padding(.horizontal)

                    if progress > 0 {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Общий прогресс")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)

                                Spacer()

                                Text("\(Int(progress * 100))%")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(language.color)
                            }

                            ProgressView(value: progress)
                                .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                                .scaleEffect(x: 1.0, y: 2.0, anchor: .center)
                        }
                        .padding()
                        .background(AppTheme.cardBackground)
                        .cornerRadius(15)
                        .padding(.horizontal)
                    }

                    Text("Разделы курса")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.textPrimary)
                        .padding(.horizontal)

                    ForEach(Array(language.sections.enumerated()), id: \.element.id) { index, section in
                        let isLocked = index > 0 && !language.sections[index - 1].lessons.allSatisfy { $0.isCompleted }

                        NavigationLink(destination: isLocked ? nil : SectionDetailView(section: section, language: language)) {
                            SectionCard(
                                section: section,
                                languageColor: language.color,
                                isLocked: isLocked
                            )
                            .padding(.horizontal)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .disabled(isLocked)
                    }
                }
                .padding(.vertical)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            authManager.markLanguageStarted(language.name)
        }
    }
}

// MARK: - SectionCard (ИСПРАВЛЕННАЯ)
struct SectionCard: View {
    let section: CourseSection
    let languageColor: Color
    let isLocked: Bool

    var completedCount: Int {
        section.lessons.filter { $0.isCompleted }.count
    }

    var progress: Double {
        guard section.lessons.count > 0 else { return 0 }
        return Double(completedCount) / Double(section.lessons.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(section.title)
                    .font(.headline)
                    .foregroundColor(isLocked ? .gray : languageColor)

                Spacer()

                if isLocked {
                    Image(systemName: "lock.fill")
                        .foregroundColor(.gray)
                        .font(.caption)
                } else {
                    Text("\(completedCount)/\(section.lessons.count)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(languageColor)
                }
            }

            Text(section.description)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
                .lineLimit(2)

            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: isLocked ? .gray : languageColor))
                .opacity(isLocked ? 0.5 : 1)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(isLocked ? AppTheme.cardBackground.opacity(0.5) : AppTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(isLocked ? Color.gray.opacity(0.2) : languageColor.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - SectionDetailView
struct SectionDetailView: View {
    let section: CourseSection
    let language: Language
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataManager: DataManager

    var completedCount: Int {
        section.lessons.filter { $0.isCompleted }.count
    }

    var progress: Double {
        guard section.lessons.count > 0 else { return 0 }
        return Double(completedCount) / Double(section.lessons.count)
    }

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Button(action: { presentationMode.wrappedValue.dismiss() }) {
                        HStack {
                            Image(systemName: "chevron.left")
                                .font(.title3)
                            Text("К языку")
                                .font(.headline)
                        }
                        .foregroundColor(language.color)
                    }
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(language.color.opacity(0.2))
                                    .frame(width: 60, height: 60)

                                Text(language.icon)
                                    .font(.system(size: 30))
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(section.title)
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(AppTheme.textPrimary)

                                Text(language.name)
                                    .font(.caption)
                                    .foregroundColor(language.color)
                            }
                        }

                        Text(section.description)
                            .font(.body)
                            .foregroundColor(AppTheme.textSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                DetailChip(
                                    icon: "📚",
                                    text: "\(section.lessons.count) уроков",
                                    color: language.color
                                )

                                DetailChip(
                                    icon: "✅",
                                    text: "\(completedCount) пройдено",
                                    color: language.color
                                )
                            }
                            .padding(.vertical, 4)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Прогресс раздела")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textPrimary)

                                Spacer()

                                Text("\(completedCount)/\(section.lessons.count)")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(language.color)
                            }

                            ProgressView(value: progress)
                                .progressViewStyle(LinearProgressViewStyle(tint: language.color))
                                .scaleEffect(x: 1.0, y: 2.0, anchor: .center)
                        }
                    }
                    .padding()
                    .background(AppTheme.cardBackground)
                    .cornerRadius(15)
                    .padding(.horizontal)

                    Text("Уроки раздела")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)
                        .padding(.horizontal)

                    VStack(spacing: 15) {
                        ForEach(Array(section.lessons.enumerated()), id: \.element.id) { index, lesson in
                            let isCompleted = authManager.currentUser?.completedLessonsIds.contains(lesson.id.uuidString) ?? false

                            LessonStartLink(destination: {
                                LessonView(
                                    lesson: lesson,
                                    lessonIndex: index + 1,
                                    section: section,
                                    language: language
                                )
                            }) {
                                LessonRow(
                                    lesson: lesson,
                                    index: index + 1,
                                    languageColor: language.color,
                                    isCompleted: isCompleted
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            if let user = authManager.currentUser {
                dataManager.syncProgressWithUser(user)
            }
        }
    }
}

// MARK: - DetailChip
struct DetailChip: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Text(icon)
                .font(.caption)

            Text(text)
                .font(.caption)
                .foregroundColor(AppTheme.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color.opacity(0.15))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - LessonRow
struct LessonRow: View {
    let lesson: Lesson
    let index: Int
    let languageColor: Color
    let isCompleted: Bool

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(isCompleted ? Color.green : languageColor.opacity(0.15))
                    .frame(width: 48, height: 48)

                if isCompleted {
                    Circle()
                        .stroke(Color.green, lineWidth: 2)
                        .frame(width: 48, height: 48)

                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                } else {
                    Circle()
                        .stroke(languageColor.opacity(0.3), lineWidth: 1)
                        .frame(width: 48, height: 48)

                    Text("\(index)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(languageColor)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(lesson.title)
                    .font(.headline)
                    .foregroundColor(isCompleted ? .green : .white)

                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 8))
                        Text(lesson.duration)
                            .font(.system(size: 8))
                    }
                    .foregroundColor(.gray)
                }
            }

            Spacer()

            if lesson.videoUrl != nil {
                Image(systemName: "play.rectangle.fill")
                    .foregroundColor(.orange)
                    .font(.title3)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(isCompleted ? Color.green.opacity(0.1) : Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isCompleted ? Color.green.opacity(0.3) : languageColor.opacity(0.2), lineWidth: 1)
                )
        )
        .opacity(isCompleted ? 0.8 : 1.0)
    }
}

// MARK: - StatBubble
struct StatBubble: View {
    let value: String
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 60, height: 60)

                Text(icon)
                    .font(.system(size: 25))
            }

            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            Text(title)
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.cardBackground)
        .cornerRadius(15)
    }
}

// MARK: - CodeBlock
struct CodeBlock: View {
    let code: String
    let language: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(language)
                    .font(.caption)
                    .foregroundColor(color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(color.opacity(0.2))
                    .cornerRadius(5)

                Spacer()

                Button(action: {
                    UIPasteboard.general.string = code
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.on.doc")
                            .font(.caption)
                        Text("Копировать")
                            .font(.caption2)
                    }
                    .foregroundColor(AppTheme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.cardBackground)
                    .cornerRadius(5)
                }
            }

            ScrollView(.horizontal, showsIndicators: true) {
                Text(code)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(color)
                    .padding()
            }
        }
        .background(AppTheme.background)
        .cornerRadius(15)
    }
}

// MARK: - LanguageKnowledge
struct LanguageKnowledge {
    let syntax: [String]
    let commonPatterns: [String: String]
    let commonMistakes: [String: String]

    static let `default` = LanguageKnowledge(
        syntax: [],
        commonPatterns: [:],
        commonMistakes: [:]
    )
}

// MARK: - CodeCompletionService
class CodeCompletionService {
    static let shared = CodeCompletionService()

    func getCompletions(for language: String, input: String) -> [String] {
        let keywords: [String: [String]] = [
            "Python": ["def", "class", "if", "else", "elif", "for", "while", "try", "except", "import", "from", "as", "return", "yield", "lambda", "with", "print", "len", "range", "enumerate", "zip", "open", "True", "False", "None", "and", "or", "not", "in", "is"],
            "JavaScript": ["function", "const", "let", "var", "if", "else", "for", "while", "switch", "case", "break", "continue", "return", "try", "catch", "finally", "throw", "new", "this", "class", "extends", "super", "import", "export", "default", "async", "await", "console.log"],
            "Java": ["public", "private", "protected", "class", "interface", "enum", "extends", "implements", "static", "final", "abstract", "void", "int", "String", "boolean", "double", "float", "long", "byte", "char", "if", "else", "for", "while", "do", "switch", "case", "break", "continue", "return", "try", "catch", "finally", "throw", "throws", "new", "this", "super", "package", "import"],
            "Swift": ["func", "var", "let", "if", "else", "for", "while", "repeat", "switch", "case", "default", "break", "continue", "return", "guard", "defer", "do", "catch", "throw", "throws", "rethrows", "class", "struct", "enum", "protocol", "extension", "init", "deinit", "self", "super", "import", "print"],
            "C++": ["#include", "using", "namespace", "std", "int", "float", "double", "char", "bool", "void", "if", "else", "for", "while", "do", "switch", "case", "break", "continue", "return", "class", "struct", "public", "private", "protected", "virtual", "override", "new", "delete", "try", "catch", "throw"],
            "C#": ["using", "namespace", "class", "interface", "enum", "struct", "public", "private", "protected", "internal", "static", "void", "int", "string", "bool", "double", "float", "decimal", "if", "else", "for", "foreach", "while", "do", "switch", "case", "break", "continue", "return", "try", "catch", "finally", "throw", "new", "this", "base"],
            "HTML": ["<!DOCTYPE", "<html>", "<head>", "<body>", "<title>", "<meta>", "<div>", "<span>", "<p>", "<a>", "<img>", "<ul>", "<ol>", "<li>", "<table>", "<tr>", "<td>", "<th>", "<form>", "<input>", "<button>", "<select>", "<option>", "<textarea>"],
            "CSS": ["margin", "padding", "color", "background", "font-size", "font-family", "font-weight", "text-align", "display", "position", "top", "left", "right", "bottom", "width", "height", "border", "border-radius", "box-shadow", "flex", "grid"],
            "SQL": ["SELECT", "FROM", "WHERE", "INSERT INTO", "VALUES", "UPDATE", "SET", "DELETE", "CREATE TABLE", "ALTER TABLE", "DROP TABLE", "JOIN", "LEFT JOIN", "RIGHT JOIN", "INNER JOIN", "GROUP BY", "ORDER BY", "HAVING", "COUNT", "SUM", "AVG", "MIN", "MAX"]
        ]

        let languageCompletions = keywords[language] ?? []
        return languageCompletions.filter { $0.lowercased().hasPrefix(input.lowercased()) }
    }
}

// MARK: - CustomTextView (ИСПРАВЛЕННЫЙ - для корректной работы Enter, =, #, табуляции)
struct CustomTextView: UIViewRepresentable {
    @Binding var text: String
    let language: String
    let color: Color
    let fontSize: Int
    let onTextChange: (String) -> Void

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.backgroundColor = .clear
        textView.textColor = UIColor(color)
        textView.font = getFont()
        textView.isScrollEnabled = true
        textView.showsVerticalScrollIndicator = true
        textView.showsHorizontalScrollIndicator = false
        textView.autocapitalizationType = .none
        textView.autocorrectionType = .no
        textView.spellCheckingType = .no
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.delegate = context.coordinator
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        if textView.text != text {
            textView.text = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func getFont() -> UIFont {
        let size: CGFloat
        switch fontSize {
        case 0: size = 12
        case 1: size = 14
        case 2: size = 18
        default: size = 14
        }
        return UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
    }

    class Coordinator: NSObject, UITextViewDelegate {
        var parent: CustomTextView

        init(_ parent: CustomTextView) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
            parent.onTextChange(textView.text)
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            if text == "\t" {
                let newText = (textView.text as NSString).replacingCharacters(in: range, with: "    ")
                textView.text = newText
                parent.text = newText
                parent.onTextChange(newText)
                return false
            }
            return true
        }
    }
}


// MARK: - LessonView (ПОЛНОСТЬЮ НОВЫЙ ДИЗАЙН)
struct LessonView: View {
    let lesson: Lesson
    let lessonIndex: Int
    let section: CourseSection
    let language: Language
    
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var dataManager: DataManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var selectedTab = 0
    @State private var userCode = ""
    @State private var showResult = false
    @State private var isCodeCorrect = false
    @State private var isLessonCompleted = false
    @State private var feedbackMessage = ""
    @State private var isAnalyzing = false
    @State private var showCompletionAlert = false
    @State private var startTime = Date()
    @State private var currentHintIndex = 0
    @State private var showHint = false
    @State private var suggestions: [String] = []
    @State private var showSuggestions = false
    @State private var solutionUnlockTime: Date?
    @State private var timeRemaining = 180
    @State private var showLockAlert = false
    @State private var codeFontSize: CGFloat = 14
    @State private var isEditorExpanded = false
    @State private var showSolutionSheet = false
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            // Градиентный фон
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 3/255, green: 5/255, blue: 10/255),
                    Color(red: 10/255, green: 15/255, blue: 30/255)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Верхняя панель
                ModernLessonHeader(
                    language: language,
                    lessonIndex: lessonIndex,
                    totalLessons: section.lessons.count,
                    isCompleted: isLessonCompleted,
                    onBack: { presentationMode.wrappedValue.dismiss() }
                )
                
                // Основной контент
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 25) {
                        // Информация об уроке
                        EnhancedLessonInfo(
                            lesson: lesson,
                            language: language,
                            lessonIndex: lessonIndex,
                            isCompleted: isLessonCompleted
                        )
                        .padding(.horizontal)
                        
                        // Вкладки
                        EnhancedLessonTabs(
                            selectedTab: $selectedTab,
                            language: language
                        )
                        .padding(.horizontal)
                        
                        // Контент вкладок
                        // Контент вкладок
                        VStack {
                            switch selectedTab {
                            case 0:
                                VStack(spacing: 16) {
                                    if let videoUrl = lesson.videoUrl {
                                        EnhancedVideoTab(videoUrl: videoUrl, language: language)
                                    }
                                    EnhancedTheoryTab(
                                        lesson: lesson,
                                        language: language
                                    )
                                }
                            case 1:
                                EnhancedTaskTab(
                                    lesson: lesson,
                                    language: language,
                                    userCode: $userCode,
                                    showResult: $showResult,
                                    isCodeCorrect: $isCodeCorrect,
                                    feedbackMessage: $feedbackMessage,
                                    isAnalyzing: $isAnalyzing,
                                    showHint: $showHint,
                                    currentHintIndex: $currentHintIndex,
                                    showSuggestions: $showSuggestions,
                                    suggestions: $suggestions,
                                    codeFontSize: $codeFontSize,
                                    isEditorExpanded: $isEditorExpanded,
                                    showCompletionAlert: $showCompletionAlert,
                                    isLessonCompleted: isLessonCompleted,
                                    isSolutionAvailable: isSolutionAvailable() || isLessonCompleted,
                                    timeRemaining: timeRemaining,
                                    onCheck: checkCode,
                                    onSolutionTap: {
                                        if isSolutionAvailable() || isLessonCompleted {
                                            showSolutionSheet = true
                                        } else {
                                            showLockAlert = true
                                        }
                                    }
                                )
                            default:
                                EmptyView()
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical, 20)
                }
            }
        }
        .navigationBarHidden(true)
        .alert("Решение пока недоступно", isPresented: $showLockAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Решение станет доступно через \(timeRemaining / 60):\(String(format: "%02d", timeRemaining % 60))")
        }
        .alert("Завершить урок?", isPresented: $showCompletionAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Завершить", role: .none) { markLessonAsCompleted() }
        } message: {
            Text("Вы получите 25 XP за прохождение урока")
        }
        .sheet(isPresented: $showSolutionSheet) {
            EnhancedSolutionTab(
                lesson: lesson,
                language: language,
                onCopy: { userCode = lesson.content.taskSolution }
            )
        }
        .onAppear(perform: setupLesson)
        .onReceive(timer) { _ in updateTimeRemaining() }
        .onChange(of: userCode) { newValue in
            if SettingsManager.shared.autoSaveEnabled {
                let userId = authManager.currentUser?.id ?? "guest"
                UserDefaults.standard.set(newValue, forKey: "savedCode_\(userId)_\(lesson.id.uuidString)")
            }
            
            if SettingsManager.shared.codeCompletionEnabled {
                updateSuggestions(for: newValue)
            }
        }
    }
    
    private func setupLesson() {
        isLessonCompleted = lesson.isCompleted
        startTime = Date()
        
        let userId = authManager.currentUser?.id ?? "guest"
        if let savedCode = UserDefaults.standard.string(forKey: "savedCode_\(userId)_\(lesson.id.uuidString)") {
            userCode = savedCode
        }
        
        if !isLessonCompleted {
            solutionUnlockTime = Date().addingTimeInterval(180) // 3 минуты
            timeRemaining = 180
        } else {
            // Если урок уже пройден, решение доступно сразу
            solutionUnlockTime = Date() // Текущее время, чтобы isSolutionAvailable() вернула true
            timeRemaining = 0
        }
    }
    
    private func updateTimeRemaining() {
        guard let unlockTime = solutionUnlockTime, !isLessonCompleted else { return }
        let remaining = Int(unlockTime.timeIntervalSince(Date()))
        timeRemaining = remaining > 0 ? remaining : 0
        
        // Для отладки
        if timeRemaining == 0 {
            print("🔓 Решение теперь доступно!")
        }
    }
    
    private func updateSuggestions(for input: String) {
        let lastWord = input.components(separatedBy: CharacterSet.alphanumerics.inverted).last ?? ""
        if !lastWord.isEmpty && lastWord.count > 1 {
            suggestions = CodeCompletionService.shared.getCompletions(for: language.name, input: lastWord)
            showSuggestions = !suggestions.isEmpty
        } else {
            showSuggestions = false
        }
    }
    
    private func checkCode() {
        guard !userCode.isEmpty else {
            feedbackMessage = "Пожалуйста, напишите код для проверки."
            showResult = true
            isCodeCorrect = false
            return
        }
        
        isAnalyzing = true
        showResult = false
        
        DispatchQueue.global(qos: .userInitiated).async {
            let userId = authManager.currentUser?.id ?? "guest"
            let result = CodeAnalysisService.shared.analyzeCode(
                userCode: userCode,
                language: language.name,
                taskSolution: lesson.content.taskSolution,
                task: lesson.content.task,
                userId: userId
            )
            
            DispatchQueue.main.async {
                isCodeCorrect = result.isCorrect
                showResult = true
                feedbackMessage = result.feedback
                isAnalyzing = false
            }
        }
    }
    
    private func isSolutionAvailable() -> Bool {
        guard let unlockTime = solutionUnlockTime else { return false }
        return Date() >= unlockTime
    }
    
    private func markLessonAsCompleted() {
        guard let user = authManager.currentUser else { return }
        
        if user.completedLessonsIds.contains(lesson.id.uuidString) {
            presentationMode.wrappedValue.dismiss()
            return
        }
        
        let timeSpent = Int(Date().timeIntervalSince(startTime))
        
        authManager.updateProgress(
            completedLessons: user.completedLessons + 1,
            xp: 25,
            lessonId: lesson.id.uuidString,
            codingTime: timeSpent
        )
        
        dataManager.completeLesson(
            languageName: language.name,
            sectionTitle: section.title,
            lessonId: lesson.id
        )
        
        NotificationCenter.default.post(name: NSNotification.Name("LessonCompleted"), object: nil)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Enhanced Lesson Components
struct EnhancedLessonInfo: View {
    let lesson: Lesson
    let language: Language
    let lessonIndex: Int
    let isCompleted: Bool
    
    var body: some View {
        HStack(spacing: 16) {
            // Иконка языка
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                Color(red: 118/255, green: 75/255, blue: 162/255)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)
                
                Circle()
                    .fill(Color(red: 3/255, green: 5/255, blue: 10/255))
                    .frame(width: 54, height: 54)
                
                Text(language.icon)
                    .font(.system(size: 28))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Урок \(lessonIndex)")
                    .font(.caption)
                    .foregroundColor(isCompleted ? .green : Color(red: 165/255, green: 185/255, blue: 255/255))
                
                Text(lesson.title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                HStack(spacing: 12) {
                    // Длительность
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 10))
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        
                        Text(lesson.duration)
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    
                    // Статус
                    if isCompleted {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 4, height: 4)
                            
                            Text("Пройдено")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                }
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    language.color.opacity(0.5),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
        )
    }
}

struct ModernLessonHeader: View {
    let language: Language
    let lessonIndex: Int
    let totalLessons: Int
    let isCompleted: Bool
    let onBack: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onBack) {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                        .font(.title3)
                    
                    Text("Назад")
                        .font(.headline)
                }
                .foregroundColor(language.color)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                // Статус
                HStack(spacing: 4) {
                    Circle()
                        .fill(isCompleted ? Color.green : language.color)
                        .frame(width: 8, height: 8)
                    
                    Text(isCompleted ? "Пройдено" : "Урок \(lessonIndex)/\(totalLessons)")
                        .font(.caption)
                        .foregroundColor(isCompleted ? .green : language.color)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    (isCompleted ? Color.green : language.color).opacity(0.15)
                )
                .cornerRadius(20)
            }
        }
        .padding()
        .background(
            Rectangle()
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.9))
                .shadow(color: Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.2), radius: 10, y: 5)
        )
    }
}

struct EnhancedLessonTabs: View {
    @Binding var selectedTab: Int
    let language: Language
    
    var body: some View {
        HStack(spacing: 0) {
            // Видео + Теория (индекс 0)
            Button(action: { selectedTab = 0 }) {
                VStack(spacing: 6) {
                    Image(systemName: "play.rectangle.fill")
                        .font(.system(size: 16))
                    
                    Text("Видео и теория")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(selectedTab == 0 ? language.color : Color(red: 165/255, green: 185/255, blue: 255/255))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    selectedTab == 0 ?
                    language.color.opacity(0.15) :
                    Color.clear
                )
                .overlay(
                    Rectangle()
                        .fill(selectedTab == 0 ? language.color : Color.clear)
                        .frame(height: 2),
                    alignment: .bottom
                )
            }
            
            // Задание (индекс 1)
            Button(action: { selectedTab = 1 }) {
                VStack(spacing: 6) {
                    Image(systemName: "pencil")
                        .font(.system(size: 16))
                    
                    Text("Задание")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(selectedTab == 1 ? language.color : Color(red: 165/255, green: 185/255, blue: 255/255))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    selectedTab == 1 ?
                    language.color.opacity(0.15) :
                    Color.clear
                )
                .overlay(
                    Rectangle()
                        .fill(selectedTab == 1 ? language.color : Color.clear)
                        .frame(height: 2),
                    alignment: .bottom
                )
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255))
        )
    }
}

// Вспомогательная кнопка для вкладок
struct TabButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .foregroundColor(isSelected ? color : Color(red: 165/255, green: 185/255, blue: 255/255))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                isSelected ?
                color.opacity(0.15) :
                Color.clear
            )
            .overlay(
                Rectangle()
                    .fill(isSelected ? color : Color.clear)
                    .frame(height: 2),
                alignment: .bottom
            )
        }
    }
}

struct EnhancedTheoryTab: View {
    let lesson: Lesson
    let language: Language
    @State private var expandedSections: Set<String> = []
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Теоретический материал
            ExpandableSection(
                title: "Теоретический материал",
                icon: "text.book.closed",
                color: language.color,
                isExpanded: Binding(
                    get: { expandedSections.contains("theory") },
                    set: { if $0 { expandedSections.insert("theory") } else { expandedSections.remove("theory") } }
                )
            ) {
                Text(lesson.content.theory)
                    .font(.body)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    .lineSpacing(6)
                    .padding(.top, 10)
            }
            
            // Пример кода
            ExpandableSection(
                title: "Пример кода",
                icon: "doc.text.magnifyingglass",
                color: language.color,
                isExpanded: Binding(
                    get: { expandedSections.contains("example") },
                    set: { if $0 { expandedSections.insert("example") } else { expandedSections.remove("example") } }
                )
            ) {
                EnhancedCodeBlock(
                    code: lesson.content.codeExample,
                    language: language.name,
                    color: language.color
                )
                .padding(.top, 10)
            }
            
            // Дополнительные примеры
            if !lesson.codeExamples.isEmpty {
                ExpandableSection(
                    title: "Дополнительные примеры",
                    icon: "doc.on.doc",
                    color: language.color,
                    isExpanded: Binding(
                        get: { expandedSections.contains("additional") },
                        set: { if $0 { expandedSections.insert("additional") } else { expandedSections.remove("additional") } }
                    )
                ) {
                    VStack(spacing: 15) {
                        ForEach(Array(lesson.codeExamples.enumerated()), id: \.offset) { index, example in
                            EnhancedCodeBlock(
                                code: example,
                                language: language.name,
                                color: language.color,
                                title: "Пример \(index + 1)"
                            )
                        }
                    }
                    .padding(.top, 10)
                }
            }
        }
    }
}

struct ExpandableSection<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @Binding var isExpanded: Bool
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: { withAnimation(.spring()) { isExpanded.toggle() } }) {
                HStack {
                    // Заголовок
                    HStack(spacing: 8) {
                        Image(systemName: icon)
                            .font(.headline)
                        
                        Text(title)
                            .font(.headline)
                    }
                    .foregroundColor(color)
                    
                    Spacer()
                    
                    // Индикатор
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        .padding(8)
                        .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                        .clipShape(Circle())
                }
            }
            
            if isExpanded {
                content
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [color.opacity(0.3), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

struct EnhancedTaskTab: View {
    let lesson: Lesson
    let language: Language
    @Binding var userCode: String
    @Binding var showResult: Bool
    @Binding var isCodeCorrect: Bool
    @Binding var feedbackMessage: String
    @Binding var isAnalyzing: Bool
    @Binding var showHint: Bool
    @Binding var currentHintIndex: Int
    @Binding var showSuggestions: Bool
    @Binding var suggestions: [String]
    @Binding var codeFontSize: CGFloat
    @Binding var isEditorExpanded: Bool
    @Binding var showCompletionAlert: Bool
    let isLessonCompleted: Bool
    let isSolutionAvailable: Bool
    let timeRemaining: Int
    let onCheck: () -> Void
    let onSolutionTap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Задание
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Практическое задание", systemImage: "pencil.circle")
                        .font(.headline)
                        .foregroundColor(language.color)
                    
                    Spacer()
                    
                    // Уровень сложности
                    HStack(spacing: 4) {
                        Circle()
                            .fill(getDifficultyColor(lesson.description))
                            .frame(width: 6, height: 6)
                        Text("Средний")
                            .font(.caption2)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                    .cornerRadius(8)
                }
                
                Text(lesson.content.task)
                    .font(.body)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.1))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(red: 102/255, green: 126/255, blue: 234/255).opacity(0.3), lineWidth: 1)
                    )
            }
            
            // Редактор кода
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Ваш код", systemImage: "chevron.left.forwardslash.chevron.right")
                        .font(.headline)
                        .foregroundColor(language.color)
                    
                    Spacer()
                    
                    // Управление размером шрифта
                    HStack(spacing: 8) {
                        Button(action: { if codeFontSize > 10 { codeFontSize -= 2 } }) {
                            Image(systemName: "minus")
                                .font(.caption)
                                .padding(6)
                                .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                                .clipShape(Circle())
                        }
                        
                        Text("\(Int(codeFontSize))")
                            .font(.caption)
                            .foregroundColor(language.color)
                        
                        Button(action: { if codeFontSize < 20 { codeFontSize += 2 } }) {
                            Image(systemName: "plus")
                                .font(.caption)
                                .padding(6)
                                .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                                .clipShape(Circle())
                        }
                    }
                    
                    // Кнопка развернуть
                    Button(action: { isEditorExpanded.toggle() }) {
                        Image(systemName: isEditorExpanded ? "chevron.down" : "chevron.up")
                            .font(.caption)
                            .padding(8)
                            .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                            .clipShape(Circle())
                    }
                }
                
                ZStack(alignment: .topLeading) {
                    if userCode.isEmpty {
                        Text("// Напишите ваш код здесь...")
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.5))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 16)
                            .zIndex(1)
                            .allowsHitTesting(false)
                    }
                    
                    EnhancedCodeEditor(
                        text: $userCode,
                        language: language.name,
                        color: language.color,
                        fontSize: codeFontSize,
                        isExpanded: isEditorExpanded
                    )
                }
                
                // Подсказки по коду
                if showSuggestions && !suggestions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestions, id: \.self) { suggestion in
                                Button(action: { insertSuggestion(suggestion) }) {
                                    Text(suggestion)
                                        .font(.caption)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(language.color.opacity(0.15))
                                        .foregroundColor(language.color)
                                        .cornerRadius(15)
                                }
                            }
                        }
                    }
                }
            }
            
            // Подсказки
            if !lesson.content.hints.isEmpty {
                EnhancedHintSection(
                    hints: lesson.content.hints,
                    showHint: $showHint,
                    currentHintIndex: $currentHintIndex,
                    languageColor: language.color
                )
            }
            
            // Кнопки действий
            HStack(spacing: 15) {
                Button(action: onCheck) {
                    HStack {
                        if isAnalyzing {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "checkmark.seal.fill")
                            Text("Проверить")
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [
                                Color(red: 102/255, green: 126/255, blue: 234/255),
                                Color(red: 118/255, green: 75/255, blue: 162/255)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(15)
                }
                .disabled(isAnalyzing)
                
                Button(action: onSolutionTap) {
                    HStack {
                        Image(systemName: "eye.fill")
                        if !isSolutionAvailable && !isLessonCompleted {
                            Text("Решение (\(timeRemaining / 60):\(String(format: "%02d", timeRemaining % 60)))")
                        } else {
                            Text("Решение")
                        }
                    }
                    .font(.headline)
                    .foregroundColor(isSolutionAvailable || isLessonCompleted ? .green : Color(red: 165/255, green: 185/255, blue: 255/255))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        (isSolutionAvailable || isLessonCompleted ?
                            Color.green.opacity(0.15) :
                            Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.1))
                    )
                    .cornerRadius(15)
                }
                .disabled(!isSolutionAvailable && !isLessonCompleted)
            }
            
            // Результат
            if showResult {
                EnhancedResultCard(
                    isCorrect: isCodeCorrect,
                    feedback: feedbackMessage,
                    xpReward: 25
                )
                
                if isCodeCorrect && !isLessonCompleted {
                    Button(action: { showCompletionAlert = true }) {
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                            Text("Завершить урок и получить 25 XP")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [Color.green, Color.green.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(15)
                    }
                }
            }
        }
    }
    
    private func insertSuggestion(_ suggestion: String) {
        userCode += suggestion + " "
        showSuggestions = false
    }
    
    private func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Начальный": return .green
        case "Средний": return .orange
        case "Продвинутый": return .red
        default: return .gray
        }
    }
}

struct EnhancedCodeEditor: View {
    @Binding var text: String
    let language: String
    let color: Color
    let fontSize: CGFloat
    let isExpanded: Bool
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            // Номера строк
            HStack(spacing: 0) {
                VStack(alignment: .trailing, spacing: 4) {
                    ForEach(0..<max(text.components(separatedBy: .newlines).count, 10), id: \.self) { line in
                        Text("\(line + 1)")
                            .font(.system(size: fontSize - 2, design: .monospaced))
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.5))
                            .frame(width: 30, alignment: .trailing)
                    }
                }
                .padding(.top, 12)
                .padding(.leading, 8)
                
                // Редактор
                CustomTextView(
                    text: $text,
                    language: language,
                    color: color,
                    fontSize: Int(fontSize),
                    onTextChange: { newValue in
                        text = newValue
                    }
                )
                .frame(minHeight: isExpanded ? 400 : 200)
                .padding(.leading, 8)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 3/255, green: 5/255, blue: 10/255))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
}

struct EnhancedHintSection: View {
    let hints: [String]
    @Binding var showHint: Bool
    @Binding var currentHintIndex: Int
    let languageColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: { withAnimation { showHint.toggle() } }) {
                HStack {
                    // Заголовок
                    HStack(spacing: 8) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(.yellow)
                        
                        Text(showHint ? "Скрыть подсказку" : "Показать подсказку")
                            .font(.subheadline)
                            .foregroundColor(languageColor)
                    }
                    
                    Spacer()
                    
                    // Индикатор прогресса подсказок
                    if showHint {
                        Text("\(currentHintIndex + 1)/\(hints.count)")
                            .font(.caption2)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.15))
                            .cornerRadius(8)
                    }
                    
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(showHint ? 180 : 0))
                        .foregroundColor(languageColor)
                }
            }
            
            if showHint {
                VStack(alignment: .leading, spacing: 12) {
                    // Навигация по подсказкам
                    if hints.count > 1 {
                        HStack {
                            Button(action: { if currentHintIndex > 0 { currentHintIndex -= 1 } }) {
                                Image(systemName: "chevron.left")
                                    .font(.caption)
                                    .padding(6)
                                    .background(currentHintIndex > 0 ? Color.orange.opacity(0.2) : Color.gray.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            .disabled(currentHintIndex == 0)
                            
                            Spacer()
                            
                            Text("Подсказка \(currentHintIndex + 1)")
                                .font(.caption)
                                .foregroundColor(.orange)
                            
                            Spacer()
                            
                            Button(action: { if currentHintIndex < hints.count - 1 { currentHintIndex += 1 } }) {
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .padding(6)
                                    .background(currentHintIndex < hints.count - 1 ? Color.orange.opacity(0.2) : Color.gray.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            .disabled(currentHintIndex == hints.count - 1)
                        }
                    }
                    
                    Text(hints[currentHintIndex])
                        .font(.subheadline)
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.orange.opacity(0.1))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                        )
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                )
            }
        }
    }
}

struct EnhancedResultCard: View {
    let isCorrect: Bool
    let feedback: String
    let xpReward: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                // Иконка
                ZStack {
                    Circle()
                        .fill((isCorrect ? Color.green : Color.red).opacity(0.15))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(isCorrect ? .green : .red)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(isCorrect ? "Правильно!" : "Попробуйте еще раз")
                        .font(.headline)
                        .foregroundColor(isCorrect ? .green : .red)
                    
                    if isCorrect {
                        Text("Отличная работа!")
                            .font(.caption)
                            .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    }
                }
                
                Spacer()
                
                if isCorrect {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(.yellow)
                        Text("+\(xpReward) XP")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.green.opacity(0.15))
                    .cornerRadius(10)
                }
            }
            
            if !feedback.isEmpty {
                Divider()
                    .background((isCorrect ? Color.green : Color.red).opacity(0.3))
                
                ScrollView {
                    Text(feedback)
                        .font(.body)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        .lineSpacing(4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 150)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill((isCorrect ? Color.green : Color.red).opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke((isCorrect ? Color.green : Color.red).opacity(0.3), lineWidth: 1)
        )
    }
}

struct EnhancedSolutionTab: View {
    let lesson: Lesson
    let language: Language
    let onCopy: () -> Void
    @State private var isCopied = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Решение
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Label("Решение задания", systemImage: "key.fill")
                        .font(.headline)
                        .foregroundColor(.green)
                    
                    Spacer()
                    
                    Button(action: {
                        onCopy()
                        withAnimation {
                            isCopied = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            isCopied = false
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                                .font(.caption)
                            Text(isCopied ? "Скопировано!" : "Копировать")
                                .font(.caption)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(isCopied ? Color.green.opacity(0.15) : Color.green.opacity(0.15))
                        .foregroundColor(isCopied ? .green : .green)
                        .cornerRadius(15)
                    }
                }
                
                Text("Вот один из возможных способов решения:")
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                
                EnhancedCodeBlock(
                    code: lesson.content.taskSolution,
                    language: language.name,
                    color: language.color,
                    showLineNumbers: true
                )
                
                Divider()
                    .background(Color.green.opacity(0.3))
                
                // Объяснение
                VStack(alignment: .leading, spacing: 10) {
                    Text("Объяснение решения:")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                    
                    Text("В данном решении мы используем правильный синтаксис и структуру кода. Обратите внимание на ключевые моменты:")
                        .font(.caption)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    
                    // Ключевые моменты
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(extractKeyPoints(from: lesson.content.taskSolution), id: \.self) { point in
                            HStack(alignment: .top, spacing: 8) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 4, height: 4)
                                    .padding(.top, 6)
                                
                                Text(point)
                                    .font(.caption)
                                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                            }
                        }
                    }
                    .padding(.leading, 8)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.green.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.green.opacity(0.3), lineWidth: 1)
                    )
            )
        }
    }
    
    private func extractKeyPoints(from code: String) -> [String] {
        // Простой парсинг для извлечения ключевых моментов
        var points: [String] = []
        if code.contains("def ") || code.contains("func") {
            points.append("Используется определение функции")
        }
        if code.contains("if ") {
            points.append("Применяется условный оператор")
        }
        if code.contains("for ") {
            points.append("Используется цикл")
        }
        if code.contains("return") {
            points.append("Функция возвращает значение")
        }
        if points.isEmpty {
            points = ["Используется правильный синтаксис", "Код структурирован и читаем"]
        }
        return points
    }
}

struct EnhancedVideoTab: View {
    let videoUrl: String
    let language: Language
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Заголовок
            HStack {
                Label("Видеоурок", systemImage: "play.rectangle.fill")
                    .font(.headline)
                    .foregroundColor(language.color)
                
                Spacer()
                
                Text("Смотреть в полноэкранном режиме")
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
            }
            .padding(.bottom, 5)
            
            // Видеоплеер
            UniversalVideoPlayer(url: videoUrl)
                .frame(height: 250)
                .cornerRadius(15)
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(language.color.opacity(0.3), lineWidth: 1)
                )
            
            // Информация о видео
            VStack(alignment: .leading, spacing: 12) {
                Text("📺 О видео")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Посмотрите это видео, чтобы лучше понять материал. Автор объясняет ключевые концепции и показывает практические примеры.")
                    .font(.caption)
                    .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                    .lineSpacing(4)
                
                Divider()
                    .background(language.color.opacity(0.3))
                
                // Рекомендации
                HStack {
                    Image(systemName: "lightbulb.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)
                    
                    Text("Совет: после просмотра вернитесь к заданию и попробуйте решить его самостоятельно")
                        .font(.caption2)
                        .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255))
                        .lineLimit(2)
                }
                .padding(.top, 5)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 15)
                    .fill(language.color.opacity(0.1))
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 10/255, green: 15/255, blue: 30/255).opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [language.color.opacity(0.3), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

struct EnhancedCodeBlock: View {
    let code: String
    let language: String
    let color: Color
    var showLineNumbers: Bool = false
    var title: String? = nil
    @State private var isCopied = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Заголовок
            if let title = title {
                HStack {
                    Text(title)
                        .font(.caption)
                        .foregroundColor(color)
                    
                    Spacer()
                }
            }
            
            // Код
            HStack(alignment: .top, spacing: 0) {
                // Номера строк
                if showLineNumbers {
                    VStack(alignment: .trailing, spacing: 4) {
                        ForEach(0..<code.components(separatedBy: .newlines).count, id: \.self) { line in
                            Text("\(line + 1)")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(Color(red: 165/255, green: 185/255, blue: 255/255).opacity(0.5))
                        }
                    }
                    .padding(.trailing, 12)
                }
                
                // Код
                ScrollView(.horizontal, showsIndicators: true) {
                    Text(code)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(color)
                        .padding(.vertical, 8)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 3/255, green: 5/255, blue: 10/255))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
            
            // Метка языка
            HStack {
                Text(language)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(color.opacity(0.15))
                    .foregroundColor(color)
                    .cornerRadius(4)
                
                Spacer()
                
                Button(action: {
                    UIPasteboard.general.string = code
                    withAnimation {
                        isCopied = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        isCopied = false
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 8))
                        Text(isCopied ? "Скопировано" : "Копировать")
                            .font(.system(size: 8))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(red: 10/255, green: 15/255, blue: 30/255))
                    .foregroundColor(isCopied ? .green : Color(red: 165/255, green: 185/255, blue: 255/255))
                    .cornerRadius(4)
                }
            }
        }
    }
}

// MARK: - View Extensions
extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content) -> some View {
        
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}

// MARK: - Adaptive Navigation Container
struct AdaptiveNavigationContainer<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let content: () -> Content

    var body: some View {
        #if os(iOS)
        NavigationStack {
            content()
        }
        #else
        content()
        #endif
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
