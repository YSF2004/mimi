import Foundation

public enum Format {
    /// "$4.85" from 485 cents. Negative amounts read "-$1.00".
    public static func money(_ cents: Int) -> String {
        let sign = cents < 0 ? "-" : ""
        let value = abs(cents)
        let remainder = value % 100
        return "\(sign)$\(value / 100).\(remainder < 10 ? "0" : "")\(remainder)"
    }

    /// Whole numbers without ".0", others with up to two decimals: 300, 0.5, 1.25.
    public static func number(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == rounded.rounded() { return String(Int(rounded)) }
        var text = String(format: "%.2f", rounded)
        while text.hasSuffix("0") { text.removeLast() }
        return text
    }

    /// "300g", "2 cloves", "0.5" — a space only before word units.
    public static func quantity(_ value: Double, unit: String) -> String {
        guard !unit.isEmpty else { return number(value) }
        let compact = ["g", "kg", "ml", "l", "tbsp", "tsp"]
        return compact.contains(unit) ? "\(number(value))\(unit)" : "\(number(value)) \(unit)"
    }
}
