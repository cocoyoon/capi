//
//  Extensions.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI

// MARK: - View Extensions
extension View {
    /// Applies a card-like appearance with shadow and rounded corners
    func cardStyle() -> some View {
        self
            .background(Constants.Colors.cardBackground)
            .cornerRadius(Constants.CornerRadius.card)
            .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    /// Applies the primary button style
    func primaryButtonStyle() -> some View {
        self
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Constants.Colors.primaryGreen)
            .cornerRadius(Constants.CornerRadius.button)
    }
    
    /// Applies the secondary button style
    func secondaryButtonStyle() -> some View {
        self
            .foregroundColor(Constants.Colors.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Constants.Colors.backgroundSecondary)
            .cornerRadius(Constants.CornerRadius.button)
            .overlay(
                RoundedRectangle(cornerRadius: Constants.CornerRadius.button)
                    .stroke(Constants.Colors.textTertiary, lineWidth: 1)
            )
    }
    
    /// Applies a subtle loading state
    func loadingOverlay(_ isLoading: Bool) -> some View {
        self.overlay(
            Group {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                        .scaleEffect(1.2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Constants.Colors.backgroundPrimary.opacity(0.8))
                }
            }
        )
    }
    
    /// Conditional view modifier
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
    
    /// Applies haptic feedback on tap
    func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) -> some View {
        self.onTapGesture {
            let impactFeedback = UIImpactFeedbackGenerator(style: style)
            impactFeedback.impactOccurred()
        }
    }
    
    /// Applies glass morphism effect
    func glassEffect() -> some View {
        self
            .background(Constants.Colors.glassBackground)
            .overlay(
                RoundedRectangle(cornerRadius: Constants.CornerRadius.card)
                    .stroke(Constants.Colors.glassBorder, lineWidth: 1)
            )
            .cornerRadius(Constants.CornerRadius.card)
            .shadow(color: Color.black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
    
    /// Applies glow effect
    func glowEffect(color: Color = Constants.Colors.chartGlow, radius: CGFloat = 10) -> some View {
        self
            .shadow(color: color.opacity(0.8), radius: radius, x: 0, y: 0)
            .shadow(color: color.opacity(0.4), radius: radius * 2, x: 0, y: 0)
    }
    
    /// Applies animated glow effect
    @ViewBuilder
    func animatedGlow(color: Color = Constants.Colors.chartGlow, duration: Double = 2.0) -> some View {
        self.modifier(AnimatedGlowModifier(color: color, duration: duration))
    }
}

// MARK: - Color Extensions
extension Color {
    /// Creates a color from hex string
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    /// Returns profit/loss color based on value
    static func profitLossColor(for value: Decimal) -> Color {
        return value >= 0 ? Constants.Colors.primaryGreen : Constants.Colors.primaryRed
    }
}

// MARK: - Decimal Extensions
extension Decimal {
    /// Formats as currency string
    var currencyString: String {
        return Constants.Formatting.currencyFormatter.string(from: self as NSDecimalNumber) ?? "$0.00"
    }
    
    /// Formats as compact currency (no decimals)
    var compactCurrencyString: String {
        return Constants.Formatting.compactCurrencyFormatter.string(from: self as NSDecimalNumber) ?? "$0"
    }
    
    /// Formats as percentage string
    var percentString: String {
        let percentage = self / 100
        return Constants.Formatting.percentFormatter.string(from: percentage as NSDecimalNumber) ?? "0%"
    }
    
    /// Formats as profit/loss string with sign
    var profitLossString: String {
        let sign = self >= 0 ? "+" : ""
        return "\(sign)\(currencyString)"
    }
    
    /// Formats as profit/loss percentage with sign
    var profitLossPercentString: String {
        let sign = self >= 0 ? "+" : ""
        return "\(sign)\(percentString)"
    }
    
    /// Returns random decimal in range (for mock data)
    static func random(in range: ClosedRange<Double>) -> Decimal {
        let randomDouble = Double.random(in: range)
        return Decimal(randomDouble)
    }
}

// MARK: - Date Extensions
extension Date {
    /// Formats date as string using medium style
    var mediumDateString: String {
        return Constants.Formatting.dateFormatter.string(from: self)
    }
    
    /// Formats date as short string (e.g., "Jan 15")
    var shortDateString: String {
        return Constants.Formatting.shortDateFormatter.string(from: self)
    }
    
    /// Returns true if date is today
    var isToday: Bool {
        return Calendar.current.isDateInToday(self)
    }
    
    /// Returns relative time string (e.g., "2 hours ago")
    var relativeTimeString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}

// MARK: - String Extensions
extension String {
    /// Validates email format
    var isValidEmail: Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: self)
    }
    
    /// Validates password strength
    var isValidPassword: Bool {
        return self.count >= 6
    }
    
    /// Returns ticker symbol in uppercase and trimmed
    var formattedTicker: String {
        return self.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Animation Extensions
extension Animation {
    /// Standard app animation
    static var standard: Animation {
        return .easeInOut(duration: 0.3)
    }
    
    /// Quick animation for UI feedback
    static var quick: Animation {
        return .easeInOut(duration: 0.2)
    }
    
    /// Spring animation for bouncy effects
    static var spring: Animation {
        return .spring(response: 0.5, dampingFraction: 0.7)
    }
}

// MARK: - Environment Key for Safe Area
private struct SafeAreaInsetsKey: EnvironmentKey {
    static var defaultValue: EdgeInsets {
        // Use modern approach for iOS 15+
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            return window.safeAreaInsets.swiftUIInsets
        }
        return EdgeInsets()
    }
}

extension EnvironmentValues {
    var safeAreaInsets: EdgeInsets {
        self[SafeAreaInsetsKey.self]
    }
}

private extension UIEdgeInsets {
    var swiftUIInsets: EdgeInsets {
        EdgeInsets(top: top, leading: left, bottom: bottom, trailing: right)
    }
}

// MARK: - Animated Glow Modifier
struct AnimatedGlowModifier: ViewModifier {
    let color: Color
    let duration: Double
    @State private var glowIntensity: Double = 0.3
    
    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(glowIntensity), radius: 10, x: 0, y: 0)
            .shadow(color: color.opacity(glowIntensity * 0.5), radius: 20, x: 0, y: 0)
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                    glowIntensity = 0.8
                }
            }
    }
}