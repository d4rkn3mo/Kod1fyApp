import Foundation
import CryptoKit

// MARK: - Public Types

public enum IssueType: String {
    case syntax
    case logic
    case structure
    case style
}

public struct CodeIssue {

    public let type: IssueType
    public let message: String
    public let line: Int
    public let suggestion: String
}

public struct CodeAnalysisResult {

    public let isCorrect: Bool
    public let score: Int
    public let issues: [CodeIssue]
    public let suggestions: [String]
    public let feedback: String
}

// MARK: - Pro AI Engine (Advanced Layer)

final class ProCodeAI {

    static let shared = ProCodeAI()

    private let baseAI = SmartCodeAI.shared
    private let advancedAnalyzer = AdvancedAnalyzer()
    private let cache = AnalysisCache()

    private init() {}

    func analyzeCode(
        userCode: String,
        language: String,
        taskSolution: String,
        task: String,
        userId: String
    ) -> CodeAnalysisResult {

        let cacheKey = AnalysisCache.makeKey(
            userCode: userCode,
            language: language,
            taskSolution: taskSolution,
            task: task,
            userId: userId
        )

        if let cached = cache.get(cacheKey) {
            return cached
        }

        var base = baseAI.analyzeCode(
            userCode: userCode,
            language: language,
            taskSolution: taskSolution,
            task: task,
            userId: userId
        )

        let profile = LanguageProfile.forLanguage(language)
        let advanced = advancedAnalyzer.analyze(
            userCode: userCode,
            solution: taskSolution,
            task: task,
            profile: profile,
            baseScore: base.score,
            userId: userId
        )

        base = merge(base: base, advanced: advanced)
        cache.set(base, for: cacheKey)

        PersonalizationStore.shared.record(issues: base.issues, userId: userId)

        return base
    }

    func suggestNextCode(context: String) -> String {
        return baseAI.suggestNextCode(context: context)
    }

    private func merge(base: CodeAnalysisResult, advanced: AdvancedAnalysis) -> CodeAnalysisResult {
        let mergedScore = max(0, min(100, base.score + advanced.scoreDelta))
        let mergedIssues = dedupeIssues(base.issues + advanced.issues)
        let mergedSuggestions = dedupeStrings(base.suggestions + advanced.suggestions)

        let finalCorrect = advanced.forceIncorrect ? false : base.isCorrect
        let feedback = [base.feedback, advanced.feedbackAddendum]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return CodeAnalysisResult(
            isCorrect: finalCorrect,
            score: mergedScore,
            issues: mergedIssues,
            suggestions: mergedSuggestions,
            feedback: feedback
        )
    }

    private func dedupeIssues(_ issues: [CodeIssue]) -> [CodeIssue] {
        var seen = Set<String>()
        var result: [CodeIssue] = []

        for issue in issues {
            let key = "\(issue.type.rawValue)|\(issue.message)|\(issue.line)"
            if !seen.contains(key) {
                seen.insert(key)
                result.append(issue)
            }
        }

        return result
    }

    private func dedupeStrings(_ strings: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for item in strings {
            let key = item.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !key.isEmpty && !seen.contains(key) {
                seen.insert(key)
                result.append(item)
            }
        }

        return result
    }
}

struct AdvancedAnalysis {
    let scoreDelta: Int
    let issues: [CodeIssue]
    let suggestions: [String]
    let feedbackAddendum: String
    let forceIncorrect: Bool
}

final class AdvancedAnalyzer {

    private let similarityModel = SimilarityModel()
    private let patternDetector = PatternDetector()
    private let parser = ASTParser()
    private let complexityAnalyzer = ComplexityAnalyzer()
    private let smellDetector = CodeSmellDetector()
    private let edgeCaseAnalyzer = EdgeCaseAnalyzer()
    private let ioAnalyzer = IOAnalyzer()
    private let plagiarismDetector = PlagiarismDetector()
    private let taskSignalExtractor = TaskSignalExtractor()
    private let loopNestingAnalyzer = LoopNestingAnalyzer()
    private let constraintAnalyzer = ConstraintAnalyzer()
    private let robustnessAnalyzer = RobustnessAnalyzer()
    private let variableUsageAnalyzer = VariableUsageAnalyzer()
    private let consensusEngine = ConsensusEngine()
    private let feedbackSynthesizer = FeedbackSynthesizer()
    private let languageHintProvider = LanguageHintProvider()
    private let lineLocator = LineLocator()
    private let performanceRiskAnalyzer = PerformanceRiskAnalyzer()
    private let taskConstraintHints = TaskConstraintHints()
    private let dataStructureHintAnalyzer = DataStructureHintAnalyzer()
    private let indexingAnalyzer = IndexingAnalyzer()
    private let overflowAnalyzer = OverflowAnalyzer()
    private let outputFormatAnalyzer = OutputFormatAnalyzer()
    private let recursionDepthAnalyzer = RecursionDepthAnalyzer()
    private let memoryRiskAnalyzer = MemoryRiskAnalyzer()
    private let multiTestcaseAnalyzer = MultiTestcaseAnalyzer()
    private let issueHeuristics = IssueHeuristics()
    private let taskTypeClassifier = TaskTypeClassifier()
    private let complexityProfileProvider = ComplexityProfileProvider()
    private let templateHintProvider = TemplateHintProvider()
    private let adaptiveThresholds = AdaptiveThresholdStore()
    private let confidenceScorer = ConfidenceScorer()
    private let explanationEngine = ExplanationEngine()

    func analyze(
        userCode: String,
        solution: String,
        task: String,
        profile: LanguageProfile,
        baseScore: Int,
        userId: String
    ) -> AdvancedAnalysis {

        let intent = IntentProfile.from(code: solution, profile: profile)
        let similarity = similarityModel.compare(userCode: userCode, solution: solution, profile: profile)
        let intentMatch = intent.matchScore(userCode: userCode, profile: profile)
        let userAST = parser.parse(code: userCode, profile: profile)
        let solutionAST = parser.parse(code: solution, profile: profile)
        let userComplexity = complexityAnalyzer.analyze(userAST)
        let solutionComplexity = complexityAnalyzer.analyze(solutionAST)
        let loopNesting = loopNestingAnalyzer.depth(userCode: userCode, profile: profile)

        var issues: [CodeIssue] = []
        var suggestions: [String] = []
        var scoreDelta = 0
        var feedbackParts: [String] = []
        var forceIncorrect = false

        let taskType = taskTypeClassifier.classify(task: task)
        let similarityFloor = adaptiveThresholds.similarityFloor(for: userId, base: 0.45)

        if similarity < similarityFloor {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "Решение сильно отличается от ожидаемого",
                    line: 0,
                    suggestion: "Сверьте ключевые шаги алгоритма с условием задачи"
                )
            )
            forceIncorrect = true
        }

        let similarityDelta = Int(round((similarity - 0.6) * 30))
        scoreDelta += similarityDelta

        if intentMatch < 0.6 {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "В решении отсутствуют ключевые элементы алгоритма",
                    line: 0,
                    suggestion: "Добавьте шаги, которые явно присутствуют в эталонном решении"
                )
            )
            suggestions.append("Проверьте, что используете те же базовые конструкции, что и в решении.")
        }

        let patternIssues = patternDetector.detect(userCode: userCode, solution: solution, profile: profile)
        issues.append(contentsOf: patternIssues)

        issues.append(contentsOf: ioAnalyzer.detect(userCode: userCode, solution: solution))
        issues.append(contentsOf: smellDetector.detect(userCode: userCode, profile: profile))
        issues.append(contentsOf: edgeCaseAnalyzer.detect(userCode: userCode, task: task))
        issues.append(contentsOf: robustnessAnalyzer.detect(userCode: userCode, task: task, profile: profile))
        issues.append(contentsOf: variableUsageAnalyzer.detect(userCode: userCode, profile: profile))
        issues.append(contentsOf: performanceRiskAnalyzer.detect(userCode: userCode, loopNesting: loopNesting))
        issues.append(contentsOf: indexingAnalyzer.detect(task: task, userCode: userCode))
        issues.append(contentsOf: overflowAnalyzer.detect(task: task, userCode: userCode))
        issues.append(contentsOf: outputFormatAnalyzer.detect(task: task, userCode: userCode))
        issues.append(contentsOf: recursionDepthAnalyzer.detect(task: task, userCode: userCode, profile: profile))
        issues.append(contentsOf: memoryRiskAnalyzer.detect(task: task, userCode: userCode))
        issues.append(contentsOf: multiTestcaseAnalyzer.detect(task: task, userCode: userCode))

        if intent.prefersRecursion && !IntentProfile.hasRecursion(code: userCode, profile: profile) {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "В решении ожидается рекурсивный подход",
                    line: 0,
                    suggestion: "Попробуйте оформить решение через рекурсивную функцию"
                )
            )
        }

        if intent.usesSorting && !IntentProfile.hasSorting(code: userCode) {
            suggestions.append("Возможно, здесь уместно предварительно отсортировать данные.")
        }

        if intent.usesHashMap && !IntentProfile.hasHashMap(code: userCode) {
            suggestions.append("Подумайте о применении словаря/хеш-таблицы для ускорения доступа.")
        }

        if userComplexity.rank > solutionComplexity.rank && solutionComplexity != .unknown {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Сложность решения выше, чем в эталоне",
                    line: 0,
                    suggestion: "Попробуйте уменьшить асимптотику, убрав лишние вложенные циклы"
                )
            )
        }

        if loopNesting >= 3 {
            suggestions.append("Снизьте глубину вложенных циклов — это улучшит читаемость и скорость.")
        }

        issues.append(contentsOf: constraintAnalyzer.detect(
            task: task,
            userComplexity: userComplexity,
            solutionComplexity: solutionComplexity,
            usesRecursion: IntentProfile.hasRecursion(code: userCode, profile: profile)
        ))

        suggestions.append(contentsOf: taskSignalExtractor.suggestions(task: task, userCode: userCode))
        suggestions.append(contentsOf: taskConstraintHints.suggestions(task: task, code: userCode, language: profile.name))
        suggestions.append(contentsOf: dataStructureHintAnalyzer.suggestions(task: task, code: userCode))
        suggestions.append(contentsOf: templateHintProvider.hints(for: taskType))

        if let notice = plagiarismDetector.notice(similarity: similarity, userCode: userCode, solution: solution) {
            suggestions.append(notice)
        }

        let consensus = consensusEngine.evaluate(
            similarity: similarity,
            intentMatch: intentMatch,
            issueCount: issues.count,
            complexityDelta: userComplexity.rank - solutionComplexity.rank
        )
        scoreDelta += consensus.scoreDelta
        if consensus.forceIncorrect { forceIncorrect = true }
        suggestions.append(contentsOf: consensus.notes)

        scoreDelta -= issueHeuristics.penalty(issues: issues)

        let personalizationHint = PersonalizationStore.shared.suggestion(for: userId)
        if !personalizationHint.isEmpty {
            suggestions.append(personalizationHint)
        }

        let confidence = confidenceScorer.score(similarity: similarity, intentMatch: intentMatch, issues: issues)
        feedbackParts.append("Уверенность оценки: \(Int(round(confidence * 100)))%.")

        suggestions.append(contentsOf: languageHintProvider.hints(language: profile.name, code: userCode))

        issues = lineLocator.attachLineNumbers(issues: issues, userCode: userCode, profile: profile)
        feedbackParts.append(feedbackSynthesizer.compose(
            issues: issues,
            similarity: similarity,
            intentMatch: intentMatch,
            complexity: userComplexity
        ))
        feedbackParts.append(explanationEngine.explain(
            issues: issues,
            taskType: taskType,
            complexity: userComplexity
        ))

        adaptiveThresholds.recordSimilarity(similarity, for: userId)

        let complexityProfile = complexityProfileProvider.profile(for: taskType)
        if userComplexity.rank > complexityProfile.maxRecommendedRank {
            suggestions.append(complexityProfile.recommendation)
        }

        return AdvancedAnalysis(
            scoreDelta: scoreDelta,
            issues: issues,
            suggestions: suggestions,
            feedbackAddendum: feedbackParts.joined(separator: " "),
            forceIncorrect: forceIncorrect
        )
    }
}

struct IntentProfile {
    let loops: Int
    let conditions: Int
    let functions: Int
    let prefersRecursion: Bool
    let usesSorting: Bool
    let usesHashMap: Bool
    let usesArray: Bool
    let usesStackQueue: Bool

    static func from(code: String, profile: LanguageProfile) -> IntentProfile {
        let normalized = code.lowercased()
        let loops = IntentProfile.countMatches(in: normalized, patterns: profile.loopPatterns)
        let conditions = IntentProfile.countMatches(in: normalized, patterns: profile.conditionPatterns)
        let functions = IntentProfile.countMatches(in: normalized, patterns: profile.functionPatterns)

        return IntentProfile(
            loops: loops,
            conditions: conditions,
            functions: functions,
            prefersRecursion: hasRecursion(code: code, profile: profile),
            usesSorting: hasSorting(code: code),
            usesHashMap: normalized.contains("map") || normalized.contains("dict") || normalized.contains("dictionary") || normalized.contains("hash"),
            usesArray: normalized.contains("array") || normalized.contains("[") || normalized.contains("list"),
            usesStackQueue: normalized.contains("stack") || normalized.contains("queue") || normalized.contains("deque")
        )
    }

    func matchScore(userCode: String, profile: LanguageProfile) -> Double {
        let normalized = userCode.lowercased()
        let userLoops = IntentProfile.countMatches(in: normalized, patterns: profile.loopPatterns)
        let userConditions = IntentProfile.countMatches(in: normalized, patterns: profile.conditionPatterns)
        let userFunctions = IntentProfile.countMatches(in: normalized, patterns: profile.functionPatterns)

        let loopScore = similarity(userLoops, loops)
        let conditionScore = similarity(userConditions, conditions)
        let functionScore = similarity(userFunctions, functions)

        let recursionScore = prefersRecursion && IntentProfile.hasRecursion(code: userCode, profile: profile) ? 1.0 : (prefersRecursion ? 0.0 : 1.0)
        let sortingScore = usesSorting && IntentProfile.hasSorting(code: userCode) ? 1.0 : (usesSorting ? 0.0 : 1.0)

        let structural = (loopScore + conditionScore + functionScore) / 3.0
        return (structural * 0.7) + (recursionScore * 0.15) + (sortingScore * 0.15)
    }

    static func hasRecursion(code: String, profile: LanguageProfile) -> Bool {
        let normalized = code.lowercased()
        let functionNames = extractFunctionNames(from: normalized, patterns: profile.functionPatterns)
        for name in functionNames {
            if normalized.contains("\(name)(") {
                return true
            }
        }
        return false
    }

    static func hasSorting(code: String) -> Bool {
        let normalized = code.lowercased()
        return normalized.contains("sort(") ||
            normalized.contains(".sorted") ||
            normalized.contains("quicksort") ||
            normalized.contains("merge sort") ||
            normalized.contains("heapsort") ||
            normalized.contains("bubble") ||
            normalized.contains("sort ")
    }

    static func hasHashMap(code: String) -> Bool {
        let normalized = code.lowercased()
        return normalized.contains("map") ||
            normalized.contains("dict") ||
            normalized.contains("dictionary") ||
            normalized.contains("hash")
    }

    private static func extractFunctionNames(from code: String, patterns: [String]) -> [String] {
        var names: [String] = []

        let candidates = code.components(separatedBy: .whitespacesAndNewlines)
        for (index, token) in candidates.enumerated() {
            if patterns.contains(where: { token.hasPrefix($0.trimmingCharacters(in: .whitespaces)) }) {
                if index + 1 < candidates.count {
                    let raw = candidates[index + 1]
                    let name = raw.replacingOccurrences(of: "(", with: "")
                        .replacingOccurrences(of: "{", with: "")
                        .replacingOccurrences(of: ":", with: "")
                    if name.count > 2 {
                        names.append(name)
                    }
                }
            }
        }

        return names
    }

    private static func countMatches(in code: String, patterns: [String]) -> Int {
        var count = 0
        for pattern in patterns {
            if code.contains(pattern) {
                count += 1
            }
        }
        return count
    }

    private func similarity(_ a: Int, _ b: Int) -> Double {
        if a == 0 && b == 0 { return 1.0 }
        let maxVal = max(a, b)
        let minVal = min(a, b)
        return maxVal == 0 ? 0.0 : Double(minVal) / Double(maxVal)
    }
}

final class SimilarityModel {

    func compare(userCode: String, solution: String, profile: LanguageProfile) -> Double {
        let normalizedUser = normalize(userCode, profile: profile)
        let normalizedSolution = normalize(solution, profile: profile)

        let tokenScore = jaccardSimilarity(
            tokens(from: userCode, profile: profile),
            tokens(from: solution, profile: profile)
        )

        let ngramScore = ngramSimilarity(normalizedUser, normalizedSolution, n: 4)
        let editScore = editSimilarity(normalizedUser, normalizedSolution)

        return (tokenScore * 0.45) + (ngramScore * 0.35) + (editScore * 0.20)
    }

    private func normalize(_ code: String, profile: LanguageProfile) -> String {
        var result = code

        if profile.commentPatterns.contains("/*") {
            result = result.replacingOccurrences(of: "/\\*[\\s\\S]*?\\*/", with: "", options: .regularExpression)
        }
        if profile.commentPatterns.contains("//") {
            result = result.replacingOccurrences(of: "//.*", with: "", options: .regularExpression)
        }
        if profile.commentPatterns.contains("#") {
            result = result.replacingOccurrences(of: "#.*", with: "", options: .regularExpression)
        }

        return result
            .lowercased()
            .replacingOccurrences(of: "\\s+", with: "", options: .regularExpression)
    }

    private func tokens(from code: String, profile: LanguageProfile) -> Set<String> {
        let cleaned = stripComments(code, profile: profile)
        let rawTokens = cleaned
            .split { !$0.isLetter && !$0.isNumber && $0 != "_" }
            .map(String.init)

        return Set(rawTokens.filter { !profile.keywords.contains($0) })
    }

    private func jaccardSimilarity(_ a: Set<String>, _ b: Set<String>) -> Double {
        if a.isEmpty && b.isEmpty { return 1.0 }
        if a.isEmpty || b.isEmpty { return 0.0 }

        let intersection = a.intersection(b).count
        let union = a.union(b).count
        return Double(intersection) / Double(union)
    }

    private func ngramSimilarity(_ a: String, _ b: String, n: Int) -> Double {
        let setA = ngrams(from: a, n: n)
        let setB = ngrams(from: b, n: n)
        if setA.isEmpty && setB.isEmpty { return 1.0 }
        if setA.isEmpty || setB.isEmpty { return 0.0 }

        let intersection = setA.intersection(setB).count
        let union = setA.union(setB).count
        return Double(intersection) / Double(union)
    }

    private func ngrams(from text: String, n: Int) -> Set<String> {
        guard text.count >= n else { return Set([text]) }
        let chars = Array(text)
        var result = Set<String>()
        for i in 0...(chars.count - n) {
            result.insert(String(chars[i..<i+n]))
        }
        return result
    }

    private func stripComments(_ code: String, profile: LanguageProfile) -> String {
        var result = code

        if profile.commentPatterns.contains("/*") {
            result = result.replacingOccurrences(of: "/\\*[\\s\\S]*?\\*/", with: "", options: .regularExpression)
        }
        if profile.commentPatterns.contains("//") {
            result = result.replacingOccurrences(of: "//.*", with: "", options: .regularExpression)
        }
        if profile.commentPatterns.contains("#") {
            result = result.replacingOccurrences(of: "#.*", with: "", options: .regularExpression)
        }

        return result
    }

    private func editSimilarity(_ a: String, _ b: String) -> Double {
        let maxLen = 2000
        let left = String(a.prefix(maxLen))
        let right = String(b.prefix(maxLen))
        if left.isEmpty && right.isEmpty { return 1.0 }
        let distance = levenshtein(left, right)
        let maxCount = max(left.count, right.count)
        return maxCount == 0 ? 0.0 : 1.0 - (Double(distance) / Double(maxCount))
    }

    private func levenshtein(_ s: String, _ t: String) -> Int {
        let sChars = Array(s)
        let tChars = Array(t)

        var dist = Array(repeating: Array(repeating: 0, count: tChars.count + 1), count: sChars.count + 1)

        for i in 0...sChars.count { dist[i][0] = i }
        for j in 0...tChars.count { dist[0][j] = j }

        if sChars.isEmpty || tChars.isEmpty {
            return max(sChars.count, tChars.count)
        }

        for i in 1...sChars.count {
            for j in 1...tChars.count {
                let cost = sChars[i - 1] == tChars[j - 1] ? 0 : 1
                dist[i][j] = min(
                    dist[i - 1][j] + 1,
                    dist[i][j - 1] + 1,
                    dist[i - 1][j - 1] + cost
                )
            }
        }

        return dist[sChars.count][tChars.count]
    }
}

final class PatternDetector {

    func detect(userCode: String, solution: String, profile: LanguageProfile) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let normalized = userCode.lowercased()

        if hasPotentialInfiniteLoop(code: userCode) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Возможен бесконечный цикл",
                    line: 0,
                    suggestion: "Убедитесь, что условие выхода из цикла выполняется"
                )
            )
        }

        if solution.lowercased().contains("return") && !normalized.contains("return") {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "В решении отсутствует возврат значения",
                    line: 0,
                    suggestion: "Добавьте корректный оператор возврата результата"
                )
            )
        }

        if requiresOutput(solution: solution) && !hasOutput(code: userCode) {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "Вывод результата отсутствует",
                    line: 0,
                    suggestion: "Добавьте вывод результата в требуемом формате"
                )
            )
        }

        if normalized.contains("todo") || normalized.contains("fixme") {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "В коде остались незавершенные участки",
                    line: 0,
                    suggestion: "Замените TODO/FIXME на полноценную реализацию"
                )
            )
        }

        if hasSuspiciousBounds(userCode: userCode, solution: solution) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Возможна ошибка в границах цикла",
                    line: 0,
                    suggestion: "Проверьте условия цикла и индексы"
                )
            )
        }

        return issues
    }

    private func hasPotentialInfiniteLoop(code: String) -> Bool {
        let lower = code.lowercased()
        if lower.contains("while true") || lower.contains("for(;;)") || lower.contains("for (;;") {
            return !lower.contains("break") && !lower.contains("return")
        }
        return false
    }

    private func requiresOutput(solution: String) -> Bool {
        let lower = solution.lowercased()
        return lower.contains("print") ||
            lower.contains("cout") ||
            lower.contains("console.log") ||
            lower.contains("system.out") ||
            lower.contains("printf")
    }

    private func hasOutput(code: String) -> Bool {
        let lower = code.lowercased()
        return lower.contains("print") ||
            lower.contains("cout") ||
            lower.contains("console.log") ||
            lower.contains("system.out") ||
            lower.contains("printf")
    }

    private func hasSuspiciousBounds(userCode: String, solution: String) -> Bool {
        let user = userCode.lowercased()
        let sol = solution.lowercased()
        if sol.contains("..<") && user.contains("...") {
            return true
        }
        if sol.contains("<=") == false && user.contains("<=") {
            return true
        }
        if sol.contains("<= ") == false && user.contains("<= ") {
            return true
        }
        return false
    }
}

final class CodeSmellDetector {

    func detect(userCode: String, profile: LanguageProfile) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let lines = userCode.components(separatedBy: .newlines)
        let nonEmpty = lines.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }

        if nonEmpty.count > 220 {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "Код слишком большой и сложно читается",
                    line: 0,
                    suggestion: "Разбейте решение на функции или логические блоки"
                )
            )
        }

        let maxDepth = profile.usesBraces ? braceDepth(lines) : indentDepth(lines)
        if maxDepth >= 5 {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "Слишком глубокая вложенность",
                    line: 0,
                    suggestion: "Упростите вложенность через ранние выходы или дополнительные функции"
                )
            )
        }

        let magicCount = countMagicNumbers(in: userCode)
        if magicCount >= 6 {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "Слишком много «магических» чисел",
                    line: 0,
                    suggestion: "Вынесите числа в константы с понятными именами"
                )
            )
        }

        if hasDuplicateLines(lines) {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "Обнаружены повторяющиеся строки",
                    line: 0,
                    suggestion: "Сведите дублирование к функции или общему блоку"
                )
            )
        }

        return issues
    }

    private func braceDepth(_ lines: [String]) -> Int {
        var depth = 0
        var maxDepth = 0
        for line in lines {
            let open = line.filter { $0 == "{" }.count
            let close = line.filter { $0 == "}" }.count
            depth += open
            maxDepth = max(maxDepth, depth)
            depth = max(0, depth - close)
        }
        return maxDepth
    }

    private func indentDepth(_ lines: [String]) -> Int {
        var maxDepth = 0
        for line in lines {
            let spaces = line.prefix { $0 == " " }.count
            let depth = spaces / 4
            maxDepth = max(maxDepth, depth)
        }
        return maxDepth
    }

    private func countMagicNumbers(in code: String) -> Int {
        let pattern = "\\b\\d{2,}\\b"
        let matches = code.range(of: pattern, options: .regularExpression)
        if matches == nil { return 0 }
        let regex = try? NSRegularExpression(pattern: pattern)
        let results = regex?.matches(in: code, options: [], range: NSRange(location: 0, length: code.utf16.count)) ?? []
        return results.count
    }

    private func hasDuplicateLines(_ lines: [String]) -> Bool {
        var counts: [String: Int] = [:]
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.count < 6 { continue }
            if line.hasPrefix("//") || line.hasPrefix("#") { continue }
            counts[line, default: 0] += 1
            if counts[line, default: 0] >= 4 { return true }
        }
        return false
    }
}

final class EdgeCaseAnalyzer {

    func detect(userCode: String, task: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if mentionsEmptyCase(taskLower) && !hasEmptyCheck(codeLower) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Нет обработки пустого случая",
                    line: 0,
                    suggestion: "Добавьте проверку на пустой ввод или нулевой размер"
                )
            )
        }

        if mentionsNegative(taskLower) && !hasNegativeCheck(codeLower) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Нет обработки отрицательных значений",
                    line: 0,
                    suggestion: "Проверьте, что учитываете отрицательные значения во входных данных"
                )
            )
        }

        if mentionsDuplicates(taskLower) && !hasDuplicateHandling(codeLower) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Не видно обработки повторяющихся элементов",
                    line: 0,
                    suggestion: "Подумайте, как корректно обрабатывать дубликаты"
                )
            )
        }

        return issues
    }

    private func mentionsEmptyCase(_ task: String) -> Bool {
        return task.contains("пуст") || task.contains("empty") || task.contains("нулев") || task.contains("0") && task.contains("n")
    }

    private func mentionsNegative(_ task: String) -> Bool {
        return task.contains("отриц") || task.contains("negative") || task.contains("negatives")
    }

    private func mentionsDuplicates(_ task: String) -> Bool {
        return task.contains("дублик") || task.contains("повтор") || task.contains("distinct") || task.contains("unique")
    }

    private func hasEmptyCheck(_ code: String) -> Bool {
        return code.contains("isEmpty") || code.contains("== 0") || code.contains("<= 0") || code.contains("len(") && code.contains("==0")
    }

    private func hasNegativeCheck(_ code: String) -> Bool {
        return code.contains("< 0") || code.contains("<= -") || code.contains("negative")
    }

    private func hasDuplicateHandling(_ code: String) -> Bool {
        return code.contains("set") || code.contains("hash") || code.contains("distinct") || code.contains("unique")
    }
}

final class IOAnalyzer {

    func detect(userCode: String, solution: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []

        if requiresInput(solution: solution) && !hasInput(code: userCode) {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "Отсутствует чтение входных данных",
                    line: 0,
                    suggestion: "Добавьте чтение входных данных в требуемом формате"
                )
            )
        }

        return issues
    }

    private func requiresInput(solution: String) -> Bool {
        let lower = solution.lowercased()
        return lower.contains("readline") ||
            lower.contains("scanf") ||
            lower.contains("cin") ||
            lower.contains("input(") ||
            lower.contains("stdin")
    }

    private func hasInput(code: String) -> Bool {
        let lower = code.lowercased()
        return lower.contains("readline") ||
            lower.contains("scanf") ||
            lower.contains("cin") ||
            lower.contains("input(") ||
            lower.contains("stdin")
    }
}

final class PlagiarismDetector {

    func notice(similarity: Double, userCode: String, solution: String) -> String? {
        let cleanUser = userCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSolution = solution.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanUser.count > 80 && cleanSolution.count > 80 else { return nil }

        if similarity >= 0.985 {
            return "Решение почти дословно совпадает с эталоном — попробуйте написать своими словами для лучшего понимания."
        }

        return nil
    }
}

final class TaskSignalExtractor {

    func suggestions(task: String, userCode: String) -> [String] {
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()
        var suggestions: [String] = []

        if taskLower.contains("бинар") || taskLower.contains("binary search") {
            if !codeLower.contains("mid") && !codeLower.contains("left") && !codeLower.contains("right") {
                suggestions.append("Если здесь требуется бинарный поиск, проверьте наличие переменных середины и границ.")
            }
        }

        if taskLower.contains("граф") || taskLower.contains("graph") {
            if !codeLower.contains("bfs") && !codeLower.contains("dfs") && !codeLower.contains("queue") && !codeLower.contains("stack") {
                suggestions.append("Для задач на графах обычно нужен обход (BFS/DFS).")
            }
        }

        if taskLower.contains("матриц") || taskLower.contains("matrix") {
            if !codeLower.contains("[[") && !codeLower.contains("matrix") && !codeLower.contains("rows") && !codeLower.contains("cols") {
                suggestions.append("Проверьте корректность обхода матрицы по строкам и столбцам.")
            }
        }

        if taskLower.contains("префикс") || taskLower.contains("prefix") || taskLower.contains("sum") && taskLower.contains("prefix") {
            if !codeLower.contains("prefix") && !codeLower.contains("sum") {
                suggestions.append("Подумайте о префиксных суммах для оптимизации.")
            }
        }

        if taskLower.contains("двойной указатель") || taskLower.contains("two pointers") {
            if !codeLower.contains("left") && !codeLower.contains("right") && !codeLower.contains("l =") {
                suggestions.append("Возможно, стоит использовать технику двух указателей.")
            }
        }

        if taskLower.contains("динамическ") || taskLower.contains("dynamic programming") || taskLower.contains("dp") {
            if !codeLower.contains("dp") && !codeLower.contains("table") && !codeLower.contains("memo") {
                suggestions.append("Для динамического программирования обычно нужен DP-массив или мемоизация.")
            }
        }

        if taskLower.contains("скользящ") || taskLower.contains("sliding window") {
            if !codeLower.contains("window") && !codeLower.contains("left") && !codeLower.contains("right") {
                suggestions.append("Подумайте о технике скользящего окна.")
            }
        }

        if taskLower.contains("стек") || taskLower.contains("stack") {
            if !codeLower.contains("stack") && !codeLower.contains("push") && !codeLower.contains("pop") {
                suggestions.append("Возможно, здесь нужен стек.")
            }
        }

        if taskLower.contains("очеред") || taskLower.contains("queue") {
            if !codeLower.contains("queue") && !codeLower.contains("enqueue") && !codeLower.contains("dequeue") {
                suggestions.append("Возможно, здесь нужна очередь.")
            }
        }

        return suggestions
    }
}

final class PerformanceRiskAnalyzer {

    func detect(userCode: String, loopNesting: Int) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let lower = userCode.lowercased()

        if loopNesting >= 3 {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Глубокая вложенность циклов может привести к медленной работе",
                    line: 0,
                    suggestion: "Попробуйте сократить количество вложенных циклов"
                )
            )
        }

        if lower.contains("sort(") && (lower.contains("for ") || lower.contains("while ")) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Сортировка внутри цикла может сильно замедлить решение",
                    line: 0,
                    suggestion: "Попробуйте вынести сортировку из цикла или снизить количество сортировок"
                )
            )
        }

        if lower.contains("for") && lower.contains("for") && lower.contains("for") {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Возможна кубическая сложность (три вложенных цикла)",
                    line: 0,
                    suggestion: "Подумайте об оптимизации структуры алгоритма"
                )
            )
        }

        return issues
    }
}

final class TaskConstraintHints {

    func suggestions(task: String, code: String, language: String) -> [String] {
        let taskLower = task.lowercased()
        let codeLower = code.lowercased()
        var suggestions: [String] = []

        if taskLower.contains("mod") || taskLower.contains("модул") {
            if !codeLower.contains("%") && !codeLower.contains("mod") {
                suggestions.append("В задаче требуется модуль, но в коде его не видно.")
            }
        }

        if mentionsBigNumbers(taskLower) {
            if language.lowercased() == "swift" && !codeLower.contains("int64") && !codeLower.contains("long") {
                suggestions.append("При больших числах может понадобиться Int64/Long.")
            }
            if codeLower.contains("int ") || codeLower.contains("int32") {
                suggestions.append("Проверьте, что типы данных выдерживают большие значения.")
            }
        }

        if taskLower.contains("точност") || taskLower.contains("precision") {
            if !codeLower.contains("epsilon") && !codeLower.contains("abs") {
                suggestions.append("Для точности сравнения используйте epsilon-погрешность.")
            }
        }

        return suggestions
    }

    private func mentionsBigNumbers(_ task: String) -> Bool {
        return task.contains("10^9") || task.contains("10^18") || task.contains("1e9") || task.contains("1e18") || task.contains("миллиард")
    }
}

final class DataStructureHintAnalyzer {

    func suggestions(task: String, code: String) -> [String] {
        let taskLower = task.lowercased()
        let codeLower = code.lowercased()
        var suggestions: [String] = []

        if taskLower.contains("уникаль") || taskLower.contains("distinct") || taskLower.contains("unique") {
            if !codeLower.contains("set") && !codeLower.contains("hash") && !codeLower.contains("dictionary") {
                suggestions.append("Для уникальности часто подходит Set или хеш-таблица.")
            }
        }

        if taskLower.contains("частот") || taskLower.contains("frequency") {
            if !codeLower.contains("map") && !codeLower.contains("dict") && !codeLower.contains("dictionary") {
                suggestions.append("Для подсчета частот удобно использовать словарь/хеш-таблицу.")
            }
        }

        if taskLower.contains("миним") || taskLower.contains("максим") {
            if !codeLower.contains("min") && !codeLower.contains("max") && !codeLower.contains("heap") && !codeLower.contains("priority") {
                suggestions.append("Если нужно много min/max операций, подумайте о куче/priority queue.")
            }
        }

        return suggestions
    }
}

enum TaskType {
    case graph
    case dynamicProgramming
    case strings
    case geometry
    case greedy
    case sorting
    case numberTheory
    case arrays
    case unknown
}

struct ComplexityProfile {
    let maxRecommendedRank: Int
    let recommendation: String
}

final class TaskTypeClassifier {

    func classify(task: String) -> TaskType {
        let t = task.lowercased()

        if t.contains("граф") || t.contains("graph") || t.contains("tree") || t.contains("дерев") {
            return .graph
        }
        if t.contains("dp") || t.contains("динамическ") || t.contains("dynamic programming") {
            return .dynamicProgramming
        }
        if t.contains("строк") || t.contains("string") || t.contains("substring") || t.contains("pattern") {
            return .strings
        }
        if t.contains("геом") || t.contains("polygon") || t.contains("circle") || t.contains("plane") {
            return .geometry
        }
        if t.contains("жадн") || t.contains("greedy") {
            return .greedy
        }
        if t.contains("sort") || t.contains("сортиров") {
            return .sorting
        }
        if t.contains("прост") || t.contains("gcd") || t.contains("lcm") || t.contains("prime") || t.contains("mod") {
            return .numberTheory
        }
        if t.contains("массив") || t.contains("array") || t.contains("list") {
            return .arrays
        }

        return .unknown
    }
}

final class ComplexityProfileProvider {

    func profile(for type: TaskType) -> ComplexityProfile {
        switch type {
        case .graph:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "Для графов обычно достаточно O(n + m) или O(n log n).")
        case .dynamicProgramming:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "DP чаще всего укладывается в O(n * m) или лучше.")
        case .strings:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "Для строк часто применяют линейные или O(n log n) подходы.")
        case .geometry:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "В геометрии часто требуется оптимизация до O(n log n).")
        case .greedy:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On.rank, recommendation: "Жадные решения обычно близки к O(n) или O(n log n).")
        case .sorting:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "Сортировка обычно O(n log n) — избегайте O(n^2) при больших n.")
        case .numberTheory:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On.rank, recommendation: "Для теории чисел старайтесь избегать квадратичных циклов.")
        case .arrays:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "Для массивов часто возможно O(n) или O(n log n).")
        case .unknown:
            return ComplexityProfile(maxRecommendedRank: ComplexityAnalyzer.Complexity.On2.rank, recommendation: "Проверьте, что решение не слишком медленное для ограничений.")
        }
    }
}

final class TemplateHintProvider {

    func hints(for type: TaskType) -> [String] {
        switch type {
        case .graph:
            return ["Тип задачи похож на граф: рассмотрите BFS/DFS, Dijkstra, топологическую сортировку."]
        case .dynamicProgramming:
            return ["Похоже на DP: определите состояния, переходы и порядок вычисления."]
        case .strings:
            return ["Для строк часто помогают префикс-функция, Z-функция, хеши или два указателя."]
        case .geometry:
            return ["В геометрии важно аккуратно работать с погрешностями и ориентацией точек."]
        case .greedy:
            return ["Для жадного подхода докажите оптимальность выбора на каждом шаге."]
        case .sorting:
            return ["Если ключ к задаче — сортировка, попробуйте рассортировать и пройти один раз."]
        case .numberTheory:
            return ["Для теории чисел пригодятся gcd/lcm, быстрые проверки простоты, модульные свойства."]
        case .arrays:
            return ["Для массивов часто помогают префиксные суммы, два указателя или хеш-таблица."]
        case .unknown:
            return []
        }
    }
}

final class AdaptiveThresholdStore {
    private let defaults = UserDefaults.standard

    func similarityFloor(for userId: String, base: Double) -> Double {
        guard !userId.isEmpty else { return base }
        let key = "ai.user.\(userId).simAvg"
        let avg = defaults.double(forKey: key)
        if avg == 0 { return base }
        let adjustment = max(-0.1, min(0.1, (avg - 0.7) * 0.2))
        return max(0.3, min(0.7, base + adjustment))
    }

    func recordSimilarity(_ value: Double, for userId: String) {
        guard !userId.isEmpty else { return }
        let key = "ai.user.\(userId).simAvg"
        let prev = defaults.double(forKey: key)
        let next = prev == 0 ? value : (prev * 0.8 + value * 0.2)
        defaults.set(next, forKey: key)
    }
}

final class ConfidenceScorer {

    func score(similarity: Double, intentMatch: Double, issues: [CodeIssue]) -> Double {
        let typePenalty = issues.reduce(0.0) { partial, issue in
            switch issue.type {
            case .syntax: return partial + 0.10
            case .logic: return partial + 0.08
            case .structure: return partial + 0.06
            case .style: return partial + 0.03
            }
        }
        let base = (similarity * 0.6 + intentMatch * 0.4)
        let adjusted = base - min(0.35, typePenalty)
        return min(0.98, max(0.2, adjusted))
    }
}

final class ExplanationEngine {

    func explain(issues: [CodeIssue], taskType: TaskType, complexity: ComplexityAnalyzer.Complexity) -> String {
        let topIssues = issues.prefix(3).map { $0.message }
        if topIssues.isEmpty {
            return ""
        }

        var steps: [String] = []
        steps.append("Шаг 1 — устраните ключевые ошибки: \(topIssues.joined(separator: "; ")).")

        switch taskType {
        case .graph:
            steps.append("Шаг 2 — убедитесь, что корректно реализован обход/путь и обработка вершин.")
        case .dynamicProgramming:
            steps.append("Шаг 2 — перепроверьте DP-состояния и переходы.")
        case .strings:
            steps.append("Шаг 2 — убедитесь в корректной работе со строковыми индексами и границами.")
        case .geometry:
            steps.append("Шаг 2 — проверьте точность вычислений и погрешности.")
        case .greedy:
            steps.append("Шаг 2 — проверьте, что жадный выбор действительно оптимален.")
        case .sorting:
            steps.append("Шаг 2 — убедитесь, что сортировка применяется в нужный момент.")
        case .numberTheory:
            steps.append("Шаг 2 — перепроверьте свойства модулей и gcd/lcm.")
        case .arrays:
            steps.append("Шаг 2 — проверьте индексацию и границы массива.")
        case .unknown:
            steps.append("Шаг 2 — перепроверьте ключевые шаги алгоритма по условию.")
        }

        if complexity == .On2 || complexity == .On3 {
            steps.append("Шаг 3 — подумайте об оптимизации алгоритма.")
        }

        return steps.joined(separator: " ")
    }
}

final class IndexingAnalyzer {

    func detect(task: String, userCode: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if taskLower.contains("нумерац") && taskLower.contains("с 1") {
            if codeLower.contains("0..") || codeLower.contains("..<") || codeLower.contains("[0]") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "В задаче индексация с 1, а в коде используется 0",
                        line: 0,
                        suggestion: "Проверьте границы циклов и смещения индексов"
                    )
                )
            }
        }

        if taskLower.contains("нумерац") && taskLower.contains("с 0") {
            if codeLower.contains("1..") || codeLower.contains("...") && !codeLower.contains("..<") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "В задаче индексация с 0, а в коде возможна 1-индексация",
                        line: 0,
                        suggestion: "Убедитесь, что используете 0-индексацию"
                    )
                )
            }
        }

        return issues
    }
}

final class OverflowAnalyzer {

    func detect(task: String, userCode: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if taskLower.contains("10^9") || taskLower.contains("10^18") || taskLower.contains("1e9") || taskLower.contains("1e18") {
            if codeLower.contains("int ") || codeLower.contains("int32") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "Возможное переполнение 32-битного int",
                        line: 0,
                        suggestion: "Используйте 64-битные типы (Int64/Long)"
                    )
                )
            }
        }

        if codeLower.contains("*") && codeLower.contains("+") && (taskLower.contains("произвед") || taskLower.contains("product")) {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Проверьте, нет ли переполнения при умножениях",
                    line: 0,
                    suggestion: "Используйте 64-битные типы или промежуточное приведение"
                )
            )
        }

        return issues
    }
}

final class OutputFormatAnalyzer {

    func detect(task: String, userCode: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if taskLower.contains("кажд") && taskLower.contains("строк") {
            if codeLower.contains("print") && !codeLower.contains("\\n") && !codeLower.contains("println") && !codeLower.contains("print(") {
                issues.append(
                    CodeIssue(
                        type: .structure,
                        message: "Формат вывода может не соответствовать требуемым строкам",
                        line: 0,
                        suggestion: "Убедитесь, что каждый элемент выводится на новой строке"
                    )
                )
            }
        }

        if taskLower.contains("через пробел") {
            if codeLower.contains("print") && !codeLower.contains(" ") {
                issues.append(
                    CodeIssue(
                        type: .structure,
                        message: "Формат вывода через пробел может быть нарушен",
                        line: 0,
                        suggestion: "Проверьте, что элементы разделены пробелом"
                    )
                )
            }
        }

        return issues
    }
}

final class RecursionDepthAnalyzer {

    func detect(task: String, userCode: String, profile: LanguageProfile) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if IntentProfile.hasRecursion(code: userCode, profile: profile) {
            if taskLower.contains("10^5") || taskLower.contains("1e5") || taskLower.contains("100000") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "Глубокая рекурсия может переполнить стек при больших ограничениях",
                        line: 0,
                        suggestion: "Рассмотрите итеративное решение или явный стек"
                    )
                )
            }
            if taskLower.contains("граф") || taskLower.contains("tree") || taskLower.contains("дерев") {
                if !codeLower.contains("stack") && !codeLower.contains("iter") {
                    issues.append(
                        CodeIssue(
                            type: .logic,
                            message: "Рекурсивный обход может быть нестабилен для глубоких структур",
                            line: 0,
                            suggestion: "При больших глубинах используйте явный стек"
                        )
                    )
                }
            }
        }

        return issues
    }
}

final class MemoryRiskAnalyzer {

    func detect(task: String, userCode: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if taskLower.contains("памят") || taskLower.contains("memory") {
            if codeLower.contains("[][]") || codeLower.contains("matrix") || codeLower.contains("[[") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "Возможен высокий расход памяти из-за 2D-структуры",
                        line: 0,
                        suggestion: "Подумайте о снижении памяти (rolling array, сжатие)"
                    )
                )
            }
        }

        if taskLower.contains("10^5") || taskLower.contains("10^6") {
            if codeLower.contains("vector<vector") || codeLower.contains("array[][]") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "Для больших размеров 2D-структуры может не хватить памяти",
                        line: 0,
                        suggestion: "Используйте разреженные структуры или сжатие"
                    )
                )
            }
        }

        return issues
    }
}

final class MultiTestcaseAnalyzer {

    func detect(task: String, userCode: String) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let taskLower = task.lowercased()
        let codeLower = userCode.lowercased()

        if taskLower.contains("несколько тестов") || taskLower.contains("t тест") || taskLower.contains("each test") || taskLower.contains("multiple test") {
            let hasTestLoop = codeLower.contains("for t") ||
                codeLower.contains("while t") ||
                codeLower.contains("for _ in 0..<t") ||
                codeLower.contains("repeat") && codeLower.contains("t")
            if !hasTestLoop {
                issues.append(
                    CodeIssue(
                        type: .structure,
                        message: "Не видно обработки нескольких тестов",
                        line: 0,
                        suggestion: "Добавьте цикл по числу тестов"
                    )
                )
            }
        }

        return issues
    }
}

final class IssueHeuristics {

    func penalty(issues: [CodeIssue]) -> Int {
        guard !issues.isEmpty else { return 0 }
        var penalty = 0

        for issue in issues {
            switch issue.type {
            case .syntax:
                penalty += 6
            case .logic:
                penalty += 5
            case .structure:
                penalty += 4
            case .style:
                penalty += 2
            }
        }

        return min(20, penalty)
    }
}

final class ConsensusEngine {

    struct Result {
        let scoreDelta: Int
        let forceIncorrect: Bool
        let notes: [String]
    }

    func evaluate(
        similarity: Double,
        intentMatch: Double,
        issueCount: Int,
        complexityDelta: Int
    ) -> Result {
        var scoreDelta = 0
        var forceIncorrect = false
        var notes: [String] = []

        if similarity < 0.35 && intentMatch < 0.45 {
            forceIncorrect = true
            notes.append("Решение сильно отклоняется от ожидаемого подхода — сравните основные шаги.")
        }

        if similarity > 0.9 && issueCount <= 1 {
            scoreDelta += 5
        }

        if issueCount >= 4 {
            scoreDelta -= 8
        }

        if complexityDelta >= 2 {
            scoreDelta -= 6
            notes.append("Сложность заметно хуже эталона — подумайте об оптимизации.")
        }

        return Result(scoreDelta: scoreDelta, forceIncorrect: forceIncorrect, notes: notes)
    }
}

final class FeedbackSynthesizer {

    func compose(
        issues: [CodeIssue],
        similarity: Double,
        intentMatch: Double,
        complexity: ComplexityAnalyzer.Complexity
    ) -> String {
        if issues.isEmpty {
            if similarity > 0.9 {
                return "Решение очень близко к эталону."
            }
            return "Решение выглядит корректным, но можно улучшить стиль или читаемость."
        }

        let top = issues.prefix(2).map { $0.message }.joined(separator: "; ")
        let confidenceLabel = similarity > 0.8 && intentMatch > 0.75 ? "Высокая" : "Средняя"

        switch complexity {
        case .O1, .On:
            return "\(confidenceLabel) уверенность. Основные замечания: \(top)."
        case .On2, .On3:
            return "\(confidenceLabel) уверенность. Основные замечания: \(top). Подумайте об оптимизации."
        case .unknown:
            return "\(confidenceLabel) уверенность. Основные замечания: \(top)."
        }
    }
}

final class LanguageHintProvider {

    func hints(language: String, code: String) -> [String] {
        let lower = language.lowercased()
        let c = code.lowercased()
        var result: [String] = []

        if lower == "swift" {
            if c.contains("for") && !c.contains("guard") {
                result.append("Для Swift часто удобно использовать guard для раннего выхода.")
            }
            if c.contains("var ") && !c.contains("let ") {
                result.append("Где возможно, используйте let вместо var для иммутабельности.")
            }
        } else if lower == "python" {
            if c.contains("for") && !c.contains("enumerate") {
                result.append("В Python можно использовать enumerate для индексов в цикле.")
            }
            if c.contains("if") && !c.contains("elif") {
                result.append("Если есть несколько условий, рассмотрите elif для читаемости.")
            }
        } else if lower == "javascript" || lower == "typescript" {
            if c.contains("for") && !c.contains("const ") {
                result.append("В JS/TS старайтесь использовать const для неизменяемых значений.")
            }
            if c.contains("function") && c.contains("var ") {
                result.append("В JS/TS избегайте var, предпочитайте let/const.")
            }
        }

        return result
    }
}

final class LineLocator {

    func attachLineNumbers(issues: [CodeIssue], userCode: String, profile: LanguageProfile) -> [CodeIssue] {
        guard !issues.isEmpty else { return issues }
        let lines = userCode.components(separatedBy: .newlines)

        return issues.map { issue in
            if issue.line != 0 { return issue }
            let line = findLine(for: issue, lines: lines, profile: profile)
            return CodeIssue(type: issue.type, message: issue.message, line: line, suggestion: issue.suggestion)
        }
    }

    private func findLine(for issue: CodeIssue, lines: [String], profile: LanguageProfile) -> Int {
        let message = issue.message.lowercased()

        if message.contains("цикл") {
            return firstLine(matchingAny: profile.loopPatterns, in: lines)
        }
        if message.contains("услов") {
            return firstLine(matchingAny: profile.conditionPatterns, in: lines)
        }
        if message.contains("функц") {
            return firstLine(matchingAny: profile.functionPatterns, in: lines)
        }
        if message.contains("вывод") {
            return firstLine(matchingAny: ["print", "cout", "console.log", "printf", "system.out"], in: lines)
        }
        if message.contains("рекурс") {
            return firstLine(matchingAny: profile.functionPatterns, in: lines)
        }

        return 0
    }

    private func firstLine(matchingAny patterns: [String], in lines: [String]) -> Int {
        for (index, line) in lines.enumerated() {
            let lower = line.lowercased()
            for pattern in patterns {
                if lower.contains(pattern) {
                    return index + 1
                }
            }
        }
        return 0
    }
}

final class LoopNestingAnalyzer {

    func depth(userCode: String, profile: LanguageProfile) -> Int {
        let lines = userCode.components(separatedBy: .newlines)
        if profile.usesBraces {
            return braceDepth(lines)
        }
        return indentDepth(lines)
    }

    private func braceDepth(_ lines: [String]) -> Int {
        var depth = 0
        var maxDepth = 0
        for line in lines {
            let lower = line.lowercased()
            if lower.contains("for ") || lower.contains("while ") || lower.contains("foreach") {
                maxDepth = max(maxDepth, depth + 1)
            }
            let open = line.filter { $0 == "{" }.count
            let close = line.filter { $0 == "}" }.count
            depth += open
            maxDepth = max(maxDepth, depth)
            depth = max(0, depth - close)
        }
        return maxDepth
    }

    private func indentDepth(_ lines: [String]) -> Int {
        var maxDepth = 0
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            let spaces = line.prefix { $0 == " " }.count
            let depth = spaces / 4
            maxDepth = max(maxDepth, depth)
        }
        return maxDepth
    }
}

final class ConstraintAnalyzer {

    func detect(
        task: String,
        userComplexity: ComplexityAnalyzer.Complexity,
        solutionComplexity: ComplexityAnalyzer.Complexity,
        usesRecursion: Bool
    ) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let maxN = extractMaxN(from: task)

        if let maxN, maxN >= 100000 {
            if userComplexity.rank >= ComplexityAnalyzer.Complexity.On2.rank {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "При больших ограничениях такое решение может быть слишком медленным",
                        line: 0,
                        suggestion: "Подумайте об оптимизации до O(n log n) или O(n)"
                    )
                )
            }

            if usesRecursion {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "Рекурсия может привести к переполнению стека при больших входных данных",
                        line: 0,
                        suggestion: "Рассмотрите итеративное решение или хвостовую рекурсию"
                    )
                )
            }
        }

        if solutionComplexity != .unknown && userComplexity.rank > solutionComplexity.rank + 1 {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Сильное ухудшение сложности по сравнению с эталоном",
                    line: 0,
                    suggestion: "Сверьте подход с эталонным алгоритмом"
                )
            )
        }

        return issues
    }

    private func extractMaxN(from task: String) -> Int? {
        let patterns = [
            "\\b10\\^([0-9]+)\\b",
            "\\b1e([0-9]+)\\b",
            "\\b([0-9]{4,})\\b"
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let matches = regex.matches(in: task, options: [], range: NSRange(location: 0, length: task.utf16.count))
                if let match = matches.first {
                    if match.numberOfRanges >= 2,
                       let range = Range(match.range(at: 1), in: task) {
                        let value = String(task[range])
                        if pattern.contains("10\\^"), let pow = Int(value) {
                            return Int(pow10: pow)
                        }
                        if pattern.contains("1e"), let pow = Int(value) {
                            return Int(pow10: pow)
                        }
                        if let number = Int(value) {
                            return number
                        }
                    }
                }
            }
        }

        return nil
    }
}

final class RobustnessAnalyzer {

    func detect(userCode: String, task: String, profile: LanguageProfile) -> [CodeIssue] {
        var issues: [CodeIssue] = []
        let lower = userCode.lowercased()

        if lower.contains("/") && !lower.contains("!= 0") && !lower.contains("== 0") && !lower.contains("epsilon") {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "Возможное деление на ноль",
                    line: 0,
                    suggestion: "Проверьте знаменатель перед делением"
                )
            )
        }

        if profile.isWhitespaceSensitive && lower.contains("\t") {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "Смешаны табы и пробелы в чувствительном к отступам языке",
                    line: 0,
                    suggestion: "Используйте единый стиль отступов (пробелы)"
                )
            )
        }

        if task.lowercased().contains("float") || task.lowercased().contains("double") {
            if !lower.contains("epsilon") && !lower.contains("abs") {
                issues.append(
                    CodeIssue(
                        type: .logic,
                        message: "Нет проверки погрешности для вещественных чисел",
                        line: 0,
                        suggestion: "Сравнивайте с учетом эпсилон-погрешности"
                    )
                )
            }
        }

        return issues
    }
}

final class VariableUsageAnalyzer {

    func detect(userCode: String, profile: LanguageProfile) -> [CodeIssue] {
        let declarations = extractDeclarations(code: userCode, profile: profile)
        guard !declarations.isEmpty else { return [] }

        var issues: [CodeIssue] = []
        for name in declarations {
            let occurrences = countOccurrences(of: name, in: userCode)
            if occurrences <= 1 {
                issues.append(
                    CodeIssue(
                        type: .style,
                        message: "Переменная \(name) объявлена, но не используется",
                        line: 0,
                        suggestion: "Удалите неиспользуемую переменную или примените ее по назначению"
                    )
                )
            }
        }

        return issues
    }

    private func extractDeclarations(code: String, profile: LanguageProfile) -> [String] {
        let lower = code.lowercased()
        var names: [String] = []

        let patterns = [
            "\\bvar\\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            "\\blet\\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            "\\bconst\\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            "\\bval\\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            "\\bint\\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            "\\bdouble\\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            "\\bfloat\\s+([a-zA-Z_][a-zA-Z0-9_]*)"
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
                let matches = regex.matches(in: lower, options: [], range: NSRange(location: 0, length: lower.utf16.count))
                for match in matches {
                    if match.numberOfRanges >= 2,
                       let range = Range(match.range(at: 1), in: lower) {
                        names.append(String(lower[range]))
                    }
                }
            }
        }

        return names
    }

    private func countOccurrences(of name: String, in code: String) -> Int {
        guard !name.isEmpty else { return 0 }
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: name))\\b"
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        let matches = regex?.matches(in: code, options: [], range: NSRange(location: 0, length: code.utf16.count)) ?? []
        return matches.count
    }
}

private extension Int {
    init?(pow10: Int) {
        guard pow10 >= 0 && pow10 <= 9 else { return nil }
        self = Int(pow(10.0, Double(pow10)))
    }
}

final class PersonalizationStore {
    static let shared = PersonalizationStore()

    private let defaults = UserDefaults.standard
    private let queue = DispatchQueue(label: "ai.personalization")

    private init() {}

    func record(issues: [CodeIssue], userId: String) {
        guard !userId.isEmpty else { return }
        queue.async {
            let key = self.storageKey(for: userId)
            var counts = self.loadCounts(forKey: key)
            for issue in issues {
                counts[issue.type.rawValue, default: 0] += 1
            }
            self.saveCounts(counts, forKey: key)
        }
    }

    func suggestion(for userId: String) -> String {
        guard !userId.isEmpty else { return "" }
        let key = storageKey(for: userId)
        let counts = loadCounts(forKey: key)

        if let top = counts.max(by: { $0.value < $1.value }) {
            switch top.key {
            case IssueType.syntax.rawValue:
                return "Обратите внимание на синтаксис: это частая причина ошибок в ваших решениях."
            case IssueType.logic.rawValue:
                return "Чаще проверяйте логику шагов и крайние случаи."
            case IssueType.structure.rawValue:
                return "Старайтесь сначала наметить структуру решения, затем код."
            case IssueType.style.rawValue:
                return "Небольшая чистка стиля кода повысит читаемость и оценку."
            default:
                break
            }
        }

        return ""
    }

    private func storageKey(for userId: String) -> String {
        return "ai.user.\(userId).issueCounts"
    }

    private func loadCounts(forKey key: String) -> [String: Int] {
        if let data = defaults.data(forKey: key),
           let counts = try? JSONDecoder().decode([String: Int].self, from: data) {
            return counts
        }
        return [:]
    }

    private func saveCounts(_ counts: [String: Int], forKey key: String) {
        if let data = try? JSONEncoder().encode(counts) {
            defaults.set(data, forKey: key)
        }
    }
}

final class AnalysisCache {

    private let queue = DispatchQueue(label: "ai.cache", qos: .userInitiated)
    private var entries: [String: CodeAnalysisResult] = [:]
    private var order: [String] = []
    private let maxEntries = 64

    func get(_ key: String) -> CodeAnalysisResult? {
        return queue.sync {
            entries[key]
        }
    }

    func set(_ value: CodeAnalysisResult, for key: String) {
        queue.async {
            if self.entries[key] == nil {
                self.order.append(key)
            }
            self.entries[key] = value

            while self.order.count > self.maxEntries {
                if let oldest = self.order.first {
                    self.order.removeFirst()
                    self.entries.removeValue(forKey: oldest)
                }
            }
        }
    }

    static func makeKey(
        userCode: String,
        language: String,
        taskSolution: String,
        task: String,
        userId: String
    ) -> String {
        let payload = "\(userCode)|\(language)|\(taskSolution)|\(task)|\(userId)"
        let digest = SHA256.hash(data: Data(payload.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - AI Engine Config

struct AIEngineConfig {

    enum Provider: String {
        case none
        case openAICompatible
    }

    var provider: Provider
    var baseURL: String
    var apiKey: String
    var model: String
    var temperature: Double
    var maxTokens: Int
    var timeoutSeconds: Double

    static func load() -> AIEngineConfig {
        let defaults = UserDefaults.standard
        let provider = Provider(rawValue: defaults.string(forKey: "ai.provider") ?? "none") ?? .none

        return AIEngineConfig(
            provider: provider,
            baseURL: defaults.string(forKey: "ai.baseURL") ?? "https://api.openai.com/v1/chat/completions",
            apiKey: defaults.string(forKey: "ai.apiKey") ?? "",
            model: defaults.string(forKey: "ai.model") ?? "gpt-4.1-mini",
            temperature: defaults.object(forKey: "ai.temperature") as? Double ?? 0.2,
            maxTokens: defaults.object(forKey: "ai.maxTokens") as? Int ?? 700,
            timeoutSeconds: defaults.object(forKey: "ai.timeoutSeconds") as? Double ?? 18.0
        )
    }
}

// MARK: - Language Profile

struct LanguageProfile {

    let name: String
    let keywords: Set<String>
    let loopPatterns: [String]
    let conditionPatterns: [String]
    let functionPatterns: [String]
    let assignmentPatterns: [String]
    let commentPatterns: [String]
    let usesBraces: Bool
    let isWhitespaceSensitive: Bool
    let stringQuoteChars: [Character]

    static func forLanguage(_ name: String) -> LanguageProfile {
        let lower = name.lowercased()

        switch lower {
        case "python":
            return LanguageProfile(
                name: "Python",
                keywords: ["def", "return", "if", "elif", "else", "for", "while", "in", "range", "print", "class", "import", "from"],
                loopPatterns: ["for ", "while "],
                conditionPatterns: ["if ", "elif ", "else:"],
                functionPatterns: ["def "],
                assignmentPatterns: ["=", "+=", "-=", "*=", "/=", "//="],
                commentPatterns: ["#"],
                usesBraces: false,
                isWhitespaceSensitive: true,
                stringQuoteChars: ["\"", "'"]
            )

        case "javascript", "typescript", "java", "c++", "c#", "swift", "kotlin", "go", "rust", "php", "ruby", "ruby on rails", "sql", "html", "css":
            return LanguageProfile(
                name: name,
                keywords: defaultKeywords(for: lower),
                loopPatterns: ["for ", "while ", "for(", "while(", "foreach"],
                conditionPatterns: ["if ", "if(", "else", "switch"],
                functionPatterns: defaultFunctionPatterns(for: lower),
                assignmentPatterns: ["=", "+=", "-=", "*=", "/="],
                commentPatterns: ["//", "/*", "*/", "#"],
                usesBraces: lower != "sql" && lower != "html" && lower != "css",
                isWhitespaceSensitive: false,
                stringQuoteChars: ["\"", "'"]
            )

        default:
            return LanguageProfile(
                name: name,
                keywords: [],
                loopPatterns: ["for ", "while ", "foreach"],
                conditionPatterns: ["if ", "else", "switch"],
                functionPatterns: ["func ", "def ", "function ", "fn "],
                assignmentPatterns: ["="],
                commentPatterns: ["//", "#"],
                usesBraces: true,
                isWhitespaceSensitive: false,
                stringQuoteChars: ["\"", "'"]
            )
        }
    }

    private static func defaultKeywords(for language: String) -> Set<String> {
        switch language {
        case "javascript":
            return ["function", "return", "if", "else", "for", "while", "const", "let", "var", "class", "import", "export", "console"]
        case "typescript":
            return ["function", "return", "if", "else", "for", "while", "const", "let", "var", "class", "interface", "type", "import", "export"]
        case "java":
            return ["class", "public", "private", "static", "void", "return", "if", "else", "for", "while", "new"]
        case "c++":
            return ["int", "double", "return", "if", "else", "for", "while", "class", "struct", "include"]
        case "c#":
            return ["class", "public", "private", "static", "void", "return", "if", "else", "for", "while", "using", "new"]
        case "swift":
            return ["func", "let", "var", "if", "else", "for", "while", "return", "struct", "class", "import"]
        case "kotlin":
            return ["fun", "val", "var", "if", "else", "for", "while", "return", "class", "object"]
        case "go":
            return ["func", "var", "const", "if", "else", "for", "return", "package", "import"]
        case "rust":
            return ["fn", "let", "mut", "if", "else", "for", "while", "match", "return", "use"]
        case "php":
            return ["function", "return", "if", "else", "for", "while", "class", "public", "private", "echo"]
        case "ruby":
            return ["def", "end", "return", "if", "else", "elsif", "while", "do", "class", "module"]
        case "ruby on rails":
            return ["class", "def", "end", "before_action", "render", "redirect_to"]
        case "sql":
            return ["select", "from", "where", "group", "by", "order", "join", "insert", "update", "delete", "limit"]
        case "html":
            return ["html", "head", "body", "div", "span", "script", "style", "h1", "p", "a"]
        case "css":
            return ["color", "background", "display", "flex", "grid", "margin", "padding", "font", "width", "height"]
        default:
            return []
        }
    }

    private static func defaultFunctionPatterns(for language: String) -> [String] {
        switch language {
        case "javascript", "typescript":
            return ["function ", "=>", "const ", "let ", "class "]
        case "java", "c#":
            return ["void ", "public ", "private ", "static "]
        case "c++":
            return ["int ", "void ", "double ", "auto "]
        case "swift":
            return ["func "]
        case "kotlin":
            return ["fun "]
        case "go":
            return ["func "]
        case "rust":
            return ["fn "]
        case "php":
            return ["function "]
        case "ruby", "ruby on rails":
            return ["def "]
        case "sql":
            return ["create ", "select "]
        default:
            return ["func ", "def ", "function ", "fn "]
        }
    }
}

// MARK: - AI Engine

final class SmartCodeAI {

    static let shared = SmartCodeAI()

    private let parser = ASTParser()
    private let algorithmDetector = AlgorithmDetector()
    private let complexityAnalyzer = ComplexityAnalyzer()
    private let qualityAnalyzer = CodeQualityAnalyzer()
    private let hintGenerator = HintGenerator()
    private let completionEngine = CodeCompletionEngine()
    private let heuristicAnalyzer = HeuristicAnalyzer()
    private let ruleEngine = RuleEngine()
    private let llmClient = OpenAICompatibleClient()

    private init() {}

    func analyzeCode(
        userCode: String,
        language: String,
        taskSolution: String,
        task: String,
        userId: String
    ) -> CodeAnalysisResult {

        let profile = LanguageProfile.forLanguage(language)
        let ast = parser.parse(code: userCode, profile: profile)

        let algorithm = algorithmDetector.detect(ast)
        let complexity = complexityAnalyzer.analyze(ast)
        let quality = qualityAnalyzer.analyze(code: userCode, profile: profile)

        let heuristic = heuristicAnalyzer.analyze(
            userCode: userCode,
            solution: taskSolution,
            task: task,
            profile: profile,
            algorithm: algorithm,
            complexity: complexity,
            quality: quality
        )

        let ruleReport = ruleEngine.evaluate(
            userCode: userCode,
            solution: taskSolution,
            task: task,
            profile: profile
        )

        var combined = combine(heuristic: heuristic, ruleReport: ruleReport)
        combined = mergeHints(base: combined, extra: hintGenerator.generateHints(algorithm: algorithm, complexity: complexity))

        if let llmAnalysis = llmClient.evaluate(
            userCode: userCode,
            language: language,
            taskSolution: taskSolution,
            task: task,
            userId: userId
        ) {
            combined = mergeLLM(heuristic: combined, llm: llmAnalysis)
        }

        return combined
    }

    // MARK: - Copilot-like feature

    func suggestNextCode(context: String) -> String {
        if let suggestion = llmClient.generateCompletion(context: context) {
            return suggestion
        }

        return completionEngine.generate(context: context)
    }

    private func combine(heuristic: HeuristicAnalysis, ruleReport: RuleReport) -> CodeAnalysisResult {
        let isCorrect = heuristic.isCorrect && !ruleReport.hasBlockingIssues
        let score = max(0, min(100, heuristic.score + ruleReport.scoreDelta))
        let issues = dedupeIssues(heuristic.issues + ruleReport.issues)
        let suggestions = dedupeStrings(heuristic.suggestions + ruleReport.suggestions)

        let feedback = heuristic.feedback

        return CodeAnalysisResult(
            isCorrect: isCorrect,
            score: score,
            issues: issues,
            suggestions: suggestions,
            feedback: feedback
        )
    }

    private func mergeHints(base: CodeAnalysisResult, extra: [String]) -> CodeAnalysisResult {
        let suggestions = dedupeStrings(base.suggestions + extra)
        return CodeAnalysisResult(
            isCorrect: base.isCorrect,
            score: base.score,
            issues: base.issues,
            suggestions: suggestions,
            feedback: base.feedback
        )
    }

    private func mergeLLM(heuristic: CodeAnalysisResult, llm: CodeAnalysisResult) -> CodeAnalysisResult {
        let mergedScore = Int(round(Double(heuristic.score) * 0.35 + Double(llm.score) * 0.65))
        let mergedIssues = dedupeIssues(heuristic.issues + llm.issues)
        let mergedSuggestions = dedupeStrings(heuristic.suggestions + llm.suggestions)

        return CodeAnalysisResult(
            isCorrect: llm.isCorrect,
            score: max(0, min(100, mergedScore)),
            issues: mergedIssues,
            suggestions: mergedSuggestions,
            feedback: llm.feedback
        )
    }

    private func dedupeIssues(_ issues: [CodeIssue]) -> [CodeIssue] {
        var seen = Set<String>()
        var result: [CodeIssue] = []

        for issue in issues {
            let key = "\(issue.type.rawValue)|\(issue.message)|\(issue.line)"
            if !seen.contains(key) {
                seen.insert(key)
                result.append(issue)
            }
        }

        return result
    }

    private func dedupeStrings(_ strings: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for item in strings {
            let key = item.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !key.isEmpty && !seen.contains(key) {
                seen.insert(key)
                result.append(item)
            }
        }

        return result
    }
}

///////////////////////////////////////////////////////////
// AST
///////////////////////////////////////////////////////////

class ASTNode {

    enum NodeType {
        case root
        case loop
        case condition
        case function
        case assignment
    }

    let type: NodeType
    var children: [ASTNode] = []

    init(type: NodeType) {
        self.type = type
    }
}

class ASTParser {

    func parse(code: String, profile: LanguageProfile) -> ASTNode {

        let root = ASTNode(type: .root)
        let lines = code.components(separatedBy: .newlines)

        for line in lines {
            let l = line.lowercased()

            if profile.loopPatterns.contains(where: { l.contains($0) }) {
                root.children.append(ASTNode(type: .loop))
            }

            if profile.conditionPatterns.contains(where: { l.contains($0) }) {
                root.children.append(ASTNode(type: .condition))
            }

            if profile.functionPatterns.contains(where: { l.contains($0) }) {
                root.children.append(ASTNode(type: .function))
            }

            if profile.assignmentPatterns.contains(where: { l.contains($0) }) {
                root.children.append(ASTNode(type: .assignment))
            }
        }

        return root
    }
}

///////////////////////////////////////////////////////////
// Algorithm detection
///////////////////////////////////////////////////////////

class AlgorithmDetector {

    enum AlgorithmType {
        case recursion
        case bubbleSort
        case search
        case loop
        case unknown
    }

    func detect(_ ast: ASTNode) -> AlgorithmType {

        let loops = ast.children.filter { $0.type == .loop }.count

        if loops >= 2 {
            return .bubbleSort
        }

        if loops == 1 {
            return .loop
        }

        return .unknown
    }
}

///////////////////////////////////////////////////////////
// Complexity
///////////////////////////////////////////////////////////

class ComplexityAnalyzer {

    enum Complexity {
        case unknown
        case O1
        case On
        case On2
        case On3

        var rank: Int {
            switch self {
            case .unknown: return 0
            case .O1: return 1
            case .On: return 2
            case .On2: return 3
            case .On3: return 4
            }
        }
    }

    func analyze(_ ast: ASTNode) -> Complexity {

        let loops = ast.children.filter { $0.type == .loop }.count

        switch loops {
        case 0: return .O1
        case 1: return .On
        case 2: return .On2
        default: return .On3
        }
    }
}

///////////////////////////////////////////////////////////
// Code Quality
///////////////////////////////////////////////////////////

struct QualityResult {
    let score: Int
    let issues: [CodeIssue]
}

class CodeQualityAnalyzer {

    func analyze(code: String, profile: LanguageProfile) -> QualityResult {

        var issues: [CodeIssue] = []
        var score = 80

        if !code.contains("\n") {
            issues.append(
                CodeIssue(
                    type: .style,
                    message: "Код написан в одну строку",
                    line: 0,
                    suggestion: "Разбейте код на строки"
                )
            )
            score -= 10
        }

        if code.count > 800 {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "Решение слишком длинное",
                    line: 0,
                    suggestion: "Разделите решение на функции"
                )
            )
            score -= 10
        }

        if profile.usesBraces {
            let braceBalance = balance(of: "{", closing: "}", in: code)
            if braceBalance != 0 {
                issues.append(
                    CodeIssue(
                        type: .syntax,
                        message: "Несбалансированные фигурные скобки",
                        line: 0,
                        suggestion: "Проверьте количество { и }"
                    )
                )
                score -= 15
            }
        }

        let parenBalance = balance(of: "(", closing: ")", in: code)
        if parenBalance != 0 {
            issues.append(
                CodeIssue(
                    type: .syntax,
                    message: "Несбалансированные круглые скобки",
                    line: 0,
                    suggestion: "Проверьте количество ( и )"
                )
            )
            score -= 10
        }

        if profile.isWhitespaceSensitive {
            if hasMixedIndentation(code) {
                issues.append(
                    CodeIssue(
                        type: .style,
                        message: "Смешаны табы и пробелы",
                        line: 0,
                        suggestion: "Используйте единый стиль отступов"
                    )
                )
                score -= 8
            }
        }

        return QualityResult(score: max(score, 0), issues: issues)
    }

    private func balance(of opening: Character, closing: Character, in text: String) -> Int {
        var count = 0
        for ch in text {
            if ch == opening { count += 1 }
            if ch == closing { count -= 1 }
        }
        return count
    }

    private func hasMixedIndentation(_ code: String) -> Bool {
        var hasTabs = false
        var hasSpaces = false
        let lines = code.components(separatedBy: .newlines)

        for line in lines {
            if line.hasPrefix("\t") { hasTabs = true }
            if line.hasPrefix(" ") { hasSpaces = true }
            if hasTabs && hasSpaces { return true }
        }

        return false
    }
}

///////////////////////////////////////////////////////////
// Hints
///////////////////////////////////////////////////////////

class HintGenerator {

    func generateHints(
        algorithm: AlgorithmDetector.AlgorithmType,
        complexity: ComplexityAnalyzer.Complexity
    ) -> [String] {

        var hints: [String] = []

        if algorithm == .unknown {
            hints.append("Попробуйте использовать цикл или разбиение задачи на шаги.")
        }

        if complexity == .On2 {
            hints.append("Алгоритм можно оптимизировать до O(n).")
        }

        if complexity == .On3 {
            hints.append("Попробуйте уменьшить количество вложенных циклов.")
        }

        return hints
    }
}

///////////////////////////////////////////////////////////
// Heuristic Analysis
///////////////////////////////////////////////////////////

struct HeuristicAnalysis {

    let isCorrect: Bool
    let score: Int
    let issues: [CodeIssue]
    let suggestions: [String]
    let feedback: String
    let confidence: Double

    func toResult() -> CodeAnalysisResult {
        CodeAnalysisResult(
            isCorrect: isCorrect,
            score: score,
            issues: issues,
            suggestions: suggestions,
            feedback: feedback
        )
    }
}

class HeuristicAnalyzer {

    func analyze(
        userCode: String,
        solution: String,
        task: String,
        profile: LanguageProfile,
        algorithm: AlgorithmDetector.AlgorithmType,
        complexity: ComplexityAnalyzer.Complexity,
        quality: QualityResult
    ) -> HeuristicAnalysis {

        let normalizedUser = normalize(userCode, profile: profile)
        let normalizedSolution = normalize(solution, profile: profile)
        let exactMatch = !normalizedSolution.isEmpty && normalizedUser == normalizedSolution

        let tokenSimilarity = jaccardSimilarity(
            tokens(from: userCode, profile: profile),
            tokens(from: solution, profile: profile)
        )

        let structuralSimilarity = structureSimilarity(userCode: userCode, solution: solution, profile: profile)

        let combined = (tokenSimilarity * 0.6) + (structuralSimilarity * 0.4)
        let likelyCorrect = exactMatch || combined >= 0.75

        let correctnessConfidence = exactMatch ? 1.0 : combined
        let baseScore = Int(round(50 + combined * 40))
        let score = max(0, min(100, baseScore + quality.score / 4))

        var issues = quality.issues
        issues.append(contentsOf: detectMissingConstructs(userCode: userCode, solution: solution, profile: profile))

        let feedback = generateFeedback(
            correct: likelyCorrect,
            algorithm: algorithm,
            complexity: complexity,
            confidence: correctnessConfidence
        )

        let suggestions = HintGenerator().generateHints(algorithm: algorithm, complexity: complexity)

        return HeuristicAnalysis(
            isCorrect: likelyCorrect,
            score: score,
            issues: issues,
            suggestions: suggestions,
            feedback: feedback,
            confidence: correctnessConfidence
        )
    }

    private func normalize(_ code: String, profile: LanguageProfile) -> String {
        let noComments = stripComments(code, profile: profile)
        return noComments
            .replacingOccurrences(of: "\\s+", with: "", options: .regularExpression)
            .lowercased()
    }

    private func stripComments(_ code: String, profile: LanguageProfile) -> String {
        var result = code

        if profile.commentPatterns.contains("/*") {
            result = result.replacingOccurrences(of: "/\\*[\\s\\S]*?\\*/", with: "", options: .regularExpression)
        }

        if profile.commentPatterns.contains("//") {
            result = result.replacingOccurrences(of: "//.*", with: "", options: .regularExpression)
        }

        if profile.commentPatterns.contains("#") {
            result = result.replacingOccurrences(of: "#.*", with: "", options: .regularExpression)
        }

        return result
    }

    private func tokens(from code: String, profile: LanguageProfile) -> Set<String> {
        let cleaned = stripComments(code, profile: profile)
        let rawTokens = cleaned
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber && $0 != "_" }
            .map(String.init)

        return Set(rawTokens.filter { !profile.keywords.contains($0) })
    }

    private func jaccardSimilarity(_ a: Set<String>, _ b: Set<String>) -> Double {
        if a.isEmpty && b.isEmpty { return 1.0 }
        if a.isEmpty || b.isEmpty { return 0.0 }

        let intersection = a.intersection(b).count
        let union = a.union(b).count
        return Double(intersection) / Double(union)
    }

    private func structureSimilarity(userCode: String, solution: String, profile: LanguageProfile) -> Double {
        let user = structureSignature(code: userCode, profile: profile)
        let expected = structureSignature(code: solution, profile: profile)

        if expected.total == 0 { return 0.5 }

        let loopScore = similarity(user.loops, expected.loops)
        let conditionScore = similarity(user.conditions, expected.conditions)
        let functionScore = similarity(user.functions, expected.functions)

        return (loopScore + conditionScore + functionScore) / 3.0
    }

    private func structureSignature(code: String, profile: LanguageProfile) -> (loops: Int, conditions: Int, functions: Int, total: Int) {
        let lines = code.components(separatedBy: .newlines)
        var loops = 0
        var conditions = 0
        var functions = 0

        for line in lines {
            let l = line.lowercased()
            if profile.loopPatterns.contains(where: { l.contains($0) }) { loops += 1 }
            if profile.conditionPatterns.contains(where: { l.contains($0) }) { conditions += 1 }
            if profile.functionPatterns.contains(where: { l.contains($0) }) { functions += 1 }
        }

        return (loops, conditions, functions, loops + conditions + functions)
    }

    private func similarity(_ a: Int, _ b: Int) -> Double {
        if a == 0 && b == 0 { return 1.0 }
        let maxVal = max(a, b)
        let minVal = min(a, b)
        return maxVal == 0 ? 0.0 : Double(minVal) / Double(maxVal)
    }

    private func detectMissingConstructs(userCode: String, solution: String, profile: LanguageProfile) -> [CodeIssue] {
        var issues: [CodeIssue] = []

        let userSignature = structureSignature(code: userCode, profile: profile)
        let solutionSignature = structureSignature(code: solution, profile: profile)

        if userSignature.loops < solutionSignature.loops {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "В решении отсутствует цикл",
                    line: 0,
                    suggestion: "Попробуйте использовать цикл для перебора"
                )
            )
        }

        if userSignature.conditions < solutionSignature.conditions {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "В решении отсутствует условие",
                    line: 0,
                    suggestion: "Проверьте, нужен ли if/else для проверки условий"
                )
            )
        }

        if userSignature.functions < solutionSignature.functions && profile.name.lowercased() != "sql" {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "В решении отсутствует функция",
                    line: 0,
                    suggestion: "Оформите решение в виде функции"
                )
            )
        }

        return issues
    }

    private func generateFeedback(
        correct: Bool,
        algorithm: AlgorithmDetector.AlgorithmType,
        complexity: ComplexityAnalyzer.Complexity,
        confidence: Double
    ) -> String {

        if !correct {
            if confidence > 0.55 {
                return "Похоже, решение близко, но есть ошибки. Проверьте условия и крайние случаи."
            }
            return "Решение неверное. Проверьте логику и структуру."
        }

        switch complexity {
        case .unknown:
            return "Решение корректное, но сложность оценить затруднительно."
        case .O1:
            return "Отличное решение с быстрым алгоритмом."
        case .On:
            return "Хорошее решение."
        case .On2:
            return "Решение корректное, но можно оптимизировать."
        case .On3:
            return "Решение корректное, но алгоритм медленный."
        }
    }
}

///////////////////////////////////////////////////////////
// Rule Engine (task-aware)
///////////////////////////////////////////////////////////

struct RuleReport {
    let issues: [CodeIssue]
    let suggestions: [String]
    let scoreDelta: Int
    let hasBlockingIssues: Bool
}

class RuleEngine {

    func evaluate(userCode: String, solution: String, task: String, profile: LanguageProfile) -> RuleReport {

        var issues: [CodeIssue] = []
        var suggestions: [String] = []
        var scoreDelta = 0
        var hasBlocking = false

        let mustContain = extractKeyTokens(from: solution, profile: profile)
        let userTokens = tokenize(userCode, profile: profile)

        let missing = mustContain.subtracting(userTokens)
        if missing.count >= 3 {
            issues.append(
                CodeIssue(
                    type: .logic,
                    message: "В решении отсутствуют ключевые элементы",
                    line: 0,
                    suggestion: "Сравните свой код с примером решения и проверьте основные шаги"
                )
            )
            scoreDelta -= 8
        }

        let quotedExpected = extractQuotedStrings(from: solution, profile: profile)
        let quotedInUser = extractQuotedStrings(from: userCode, profile: profile)

        let missingStrings = quotedExpected.subtracting(quotedInUser)
        if !missingStrings.isEmpty {
            suggestions.append("Проверьте выводимые строки — возможно, текст отличается от ожидаемого.")
            scoreDelta -= 3
        }

        if looksLikePrintTask(task) && !containsPrint(userCode, profile: profile) {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "В решении нет вывода",
                    line: 0,
                    suggestion: "Добавьте вывод результата (print / console.log / println)"
                )
            )
            scoreDelta -= 6
        }

        if solution.count > 0 && userCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append(
                CodeIssue(
                    type: .structure,
                    message: "Код не найден",
                    line: 0,
                    suggestion: "Напишите решение и повторите проверку"
                )
            )
            hasBlocking = true
            scoreDelta -= 20
        }

        return RuleReport(issues: issues, suggestions: suggestions, scoreDelta: scoreDelta, hasBlockingIssues: hasBlocking)
    }

    private func extractKeyTokens(from code: String, profile: LanguageProfile) -> Set<String> {
        let tokens = tokenize(code, profile: profile)
        let filtered = tokens.filter { $0.count > 2 }
        return Set(filtered)
    }

    private func tokenize(_ code: String, profile: LanguageProfile) -> Set<String> {
        let cleaned = code
            .lowercased()
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)

        let raw = cleaned
            .split { !$0.isLetter && !$0.isNumber && $0 != "_" }
            .map(String.init)

        return Set(raw.filter { !profile.keywords.contains($0) })
    }

    private func extractQuotedStrings(from code: String, profile: LanguageProfile) -> Set<String> {
        var results = Set<String>()
        let text = code

        for quote in profile.stringQuoteChars {
            let pattern = "\(quote)(.*?)(\(quote))"
            if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
                let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: text.count))
                for match in matches {
                    if match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: text) {
                        let value = String(text[range])
                        if !value.isEmpty { results.insert(value) }
                    }
                }
            }
        }

        return results
    }

    private func looksLikePrintTask(_ task: String) -> Bool {
        let lower = task.lowercased()
        return lower.contains("выведите") || lower.contains("print") || lower.contains("output") || lower.contains("вывод")
    }

    private func containsPrint(_ code: String, profile: LanguageProfile) -> Bool {
        let lower = code.lowercased()
        if profile.name.lowercased() == "python" {
            return lower.contains("print")
        }
        if profile.name.lowercased() == "javascript" || profile.name.lowercased() == "typescript" {
            return lower.contains("console.log")
        }
        return lower.contains("print") || lower.contains("println") || lower.contains("echo")
    }
}

///////////////////////////////////////////////////////////
// OpenAI-compatible LLM client
///////////////////////////////////////////////////////////

final class OpenAICompatibleClient {

    private let config = AIEngineConfig.load()

    func evaluate(
        userCode: String,
        language: String,
        taskSolution: String,
        task: String,
        userId: String
    ) -> CodeAnalysisResult? {

        guard config.provider == .openAICompatible,
              !config.apiKey.isEmpty,
              let url = URL(string: config.baseURL) else {
            return nil
        }

        let systemPrompt = """
        Ты — ассистент автопроверки задач по программированию. Верни строго JSON без пояснений.
        Формат:
        {
          "isCorrect": true|false,
          "score": 0-100,
          "issues": [{"type":"syntax|logic|structure|style","message":"...","line":0,"suggestion":"..."}],
          "suggestions": ["..."],
          "feedback": "..."
        }
        """

        let userPrompt = """
        Язык: \(language)
        Задание: \(task)
        Официальное решение: \(taskSolution)
        Код пользователя:
        \(userCode)
        Оцени корректность, укажи ошибки и дай краткую обратную связь на русском.
        """

        let payload: [String: Any] = [
            "model": config.model,
            "temperature": config.temperature,
            "max_tokens": config.maxTokens,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = config.timeoutSeconds
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload, options: [])

        let semaphore = DispatchSemaphore(value: 0)
        var result: CodeAnalysisResult?

        let task = URLSession.shared.dataTask(with: request) { data, _, _ in
            defer { semaphore.signal() }

            guard let data else { return }
            guard let content = Self.extractMessageContent(from: data) else { return }
            guard let json = Self.extractJSON(from: content) else { return }
            result = Self.decodeAnalysis(from: json)
        }

        task.resume()
        _ = semaphore.wait(timeout: .now() + config.timeoutSeconds)

        return result
    }

    func generateCompletion(context: String) -> String? {
        guard config.provider == .openAICompatible,
              !config.apiKey.isEmpty,
              let url = URL(string: config.baseURL) else {
            return nil
        }

        let systemPrompt = "Ты — ассистент по коду. Верни только продолжение кода без пояснений."
        let userPrompt = "Контекст:\n\(context)\nПродолжение:"

        let payload: [String: Any] = [
            "model": config.model,
            "temperature": 0.3,
            "max_tokens": 200,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = config.timeoutSeconds
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload, options: [])

        let semaphore = DispatchSemaphore(value: 0)
        var result: String?

        let task = URLSession.shared.dataTask(with: request) { data, _, _ in
            defer { semaphore.signal() }

            guard let data else { return }
            result = Self.extractMessageContent(from: data)
        }

        task.resume()
        _ = semaphore.wait(timeout: .now() + config.timeoutSeconds)

        return result
    }

    private static func extractMessageContent(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
            return nil
        }
        guard let choices = json["choices"] as? [[String: Any]] else { return nil }
        guard let message = choices.first?["message"] as? [String: Any] else { return nil }
        return message["content"] as? String
    }

    private static func extractJSON(from content: String) -> String? {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.hasPrefix("{") && trimmed.hasSuffix("}") {
            return trimmed
        }

        let pattern = "\\{[\\s\\S]*\\}"
        if let range = trimmed.range(of: pattern, options: .regularExpression) {
            return String(trimmed[range])
        }

        return nil
    }

    private static func decodeAnalysis(from jsonString: String) -> CodeAnalysisResult? {
        guard let data = jsonString.data(using: .utf8) else { return nil }
        guard let obj = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
            return nil
        }

        let isCorrect = obj["isCorrect"] as? Bool ?? false
        let score = obj["score"] as? Int ?? 0
        let feedback = obj["feedback"] as? String ?? ""

        let issuesArray = obj["issues"] as? [[String: Any]] ?? []
        let issues = issuesArray.compactMap { item -> CodeIssue? in
            let typeRaw = item["type"] as? String ?? "logic"
            let type = IssueType(rawValue: typeRaw) ?? .logic
            let message = item["message"] as? String ?? ""
            let line = item["line"] as? Int ?? 0
            let suggestion = item["suggestion"] as? String ?? ""
            return CodeIssue(type: type, message: message, line: line, suggestion: suggestion)
        }

        let suggestions = obj["suggestions"] as? [String] ?? []

        return CodeAnalysisResult(
            isCorrect: isCorrect,
            score: max(0, min(100, score)),
            issues: issues,
            suggestions: suggestions,
            feedback: feedback
        )
    }
}

///////////////////////////////////////////////////////////
// Code completion (fallback)
///////////////////////////////////////////////////////////

class CodeCompletionEngine {

    func generate(context: String) -> String {

        let lower = context.lowercased()

        if lower.contains("for") {
            return """
            for i in 0..<n {
                // TODO
            }
            """
        }

        if lower.contains("if") {
            return """
            if condition {
                // TODO
            }
            """
        }

        return "// AI suggestion"
    }
}
