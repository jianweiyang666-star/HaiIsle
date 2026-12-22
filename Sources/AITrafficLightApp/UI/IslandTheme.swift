import AITrafficLightCore
import SwiftUI

public enum IslandMood: String, CaseIterable, Sendable {
    case idle
    case working
    case done
    case attention

    public static func resolve(red: Int, yellow: Int, green: Int) -> IslandMood {
        if red > 0 { return .attention }
        if yellow > 0 { return .working }
        if green > 0 { return .done }
        return .idle
    }

    public var displayName: String {
        switch self {
        case .idle: return "空闲"
        case .working: return "进行中"
        case .done: return "已完成"
        case .attention: return "待处理"
        }
    }

    public var accentColor: Color {
        switch self {
        case .idle: return Color.white.opacity(0.55)
        case .working: return Color(red: 0.96, green: 0.74, blue: 0.28)
        case .done: return Color(red: 0.24, green: 0.84, blue: 0.54)
        case .attention: return Color(red: 0.98, green: 0.38, blue: 0.38)
        }
    }

    public var ambientGlow: Color {
        switch self {
        case .idle: return Color.white.opacity(0.06)
        case .working: return Color(red: 0.90, green: 0.72, blue: 0.50).opacity(0.14)
        case .done: return Color(red: 0.24, green: 0.84, blue: 0.54).opacity(0.14)
        case .attention: return Color(red: 0.98, green: 0.38, blue: 0.38).opacity(0.16)
        }
    }
}

public enum IslandTheme: String, Codable, CaseIterable, Identifiable, Sendable {
    case haiyu

    public var id: String { rawValue }

    public var displayName: String { "小海" }

    public var menuTitle: String { "小海" }

    public var symbolName: String { "computermouse.fill" }

    public var chipAccent: Color {
        Color(red: 0.28, green: 0.80, blue: 0.86)
    }

    public func headline(mood: IslandMood, red: Int, yellow: Int, green: Int) -> String {
        switch mood {
        case .attention:
            return red > 0 ? "等你拍板 · \(red) 条待确认" : "有对话等你确认"
        case .working:
            return yellow > 0 ? "正在活跃 · \(yellow) 个进行中" : "高效推进中"
        case .done:
            return green > 0 ? "任务完工 · \(green) 个待查看" : "任务已完成"
        case .idle:
            return "静置待命中"
        }
    }

    public func subtitle(mood: IslandMood, red: Int, yellow: Int, green: Int) -> String {
        var parts: [String] = []
        if red > 0 { parts.append("\(red) 待处理") }
        if yellow > 0 { parts.append("\(yellow) 进行中") }
        if green > 0 { parts.append("\(green) 待查看") }
        if !parts.isEmpty {
            return parts.joined(separator: " · ")
        }
        return "点一下鼠标，召唤小海彩蛋"
    }

    public func pokeMessage(count: Int) -> String {
        let pool = [
            "喝口热咖啡，淡定缓一缓",
            "稍作思考，灵感瞬间亮灯啦",
            "鼠标丝滑微操，效率拉满！",
            "指尖起飞，专注写代码中",
            "戴上耳机，随节拍松口气",
            "伸个大懒腰，满血复活继续冲",
            "差点打盹，瞬间清醒继续盯！"
        ]
        let idx = max(0, count - 1) % pool.count
        return pool[idx]
    }
}
