//
//  Constants.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI

struct Constants {
    
    // MARK: - Colors (Dark Crypto Wallet Style)
    struct Colors {
        static let primaryGreen = Color(red: 0.0, green: 0.78, blue: 0.02) // #00C805
        static let primaryRed = Color(red: 1.0, green: 0.23, blue: 0.19) // #FF3B30
        
        // Accent Colors
        static let accentPrimary = Color(red: 0.0, green: 0.78, blue: 0.02) // #00C805 - Same as primaryGreen
        static let accentSecondary = Color(red: 0.0, green: 1.0, blue: 0.4) // #00FF66
        static let success = Color(red: 0.0, green: 0.78, blue: 0.02) // #00C805
        static let error = Color(red: 1.0, green: 0.23, blue: 0.19) // #FF3B30
        static let warning = Color(red: 1.0, green: 0.58, blue: 0.0) // #FF9500
        
        // Border Colors
        static let border = Color(red: 0.3, green: 0.3, blue: 0.3) // #4D4D4D
        
        // Dark Theme Colors
        static let backgroundPrimary = Color(red: 0.05, green: 0.05, blue: 0.08) // #0D0D14
        static let backgroundSecondary = Color(red: 0.08, green: 0.08, blue: 0.12) // #14141F
        static let cardBackground = Color(red: 0.1, green: 0.1, blue: 0.15).opacity(0.6) // Semi-transparent glass
        
        // Gradient Colors
        static let gradientTop = Color(red: 0.05, green: 0.05, blue: 0.08) // #0D0D14
        static let gradientMiddle = Color(red: 0.08, green: 0.06, blue: 0.12) // #14101F
        static let gradientBottom = Color(red: 0.12, green: 0.08, blue: 0.18) // #1F142E
        
        // Text Colors (Dark Theme)
        static let textPrimary = Color.white
        static let textSecondary = Color(red: 0.7, green: 0.7, blue: 0.7) // #B3B3B3
        static let textTertiary = Color(red: 0.5, green: 0.5, blue: 0.5) // #808080
        
        // Chart Colors
        static let chartLine = Color.white
        static let chartGlow = Color(red: 0.0, green: 1.0, blue: 0.4) // Bright green glow
        static let chartArea = LinearGradient(
            gradient: Gradient(stops: [
                .init(color: Color(red: 0.0, green: 1.0, blue: 0.4).opacity(0.3), location: 0),
                .init(color: Color(red: 0.0, green: 1.0, blue: 0.4).opacity(0.1), location: 0.5),
                .init(color: Color.clear, location: 1)
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
        
        // PRO Features
        static let proGold = Color(red: 1.0, green: 0.84, blue: 0.0) // #FFD700
        static let proPurple = Color(red: 0.55, green: 0.27, blue: 0.95) // #8B44F7
        
        // Glass Effect
        static let glassBackground = Color.white.opacity(0.05)
        static let glassBorder = Color.white.opacity(0.1)
    }
    
    // MARK: - Typography
    struct Typography {
        static let largeTitle = Font.system(size: 34, weight: .bold, design: .default)
        static let title1 = Font.system(size: 28, weight: .bold, design: .default)
        static let title2 = Font.system(size: 22, weight: .bold, design: .default)
        static let title3 = Font.system(size: 20, weight: .semibold, design: .default)
        static let headline = Font.system(size: 17, weight: .semibold, design: .default)
        static let body = Font.system(size: 17, weight: .regular, design: .default)
        static let callout = Font.system(size: 16, weight: .regular, design: .default)
        static let subheadline = Font.system(size: 15, weight: .regular, design: .default)
        static let footnote = Font.system(size: 13, weight: .regular, design: .default)
        static let caption = Font.system(size: 12, weight: .regular, design: .default)
        
        // Custom sizes for portfolio values
        static let portfolioValue = Font.system(size: 36, weight: .bold, design: .default)
        static let portfolioChange = Font.system(size: 18, weight: .semibold, design: .default)
    }
    
    // MARK: - Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }
    
    // MARK: - Corner Radius
    struct CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let button: CGFloat = 12
        static let card: CGFloat = 16
    }
    
    // MARK: - Animation
    struct Animation {
        static let standard = SwiftUI.Animation.easeInOut(duration: 0.3)
        static let quick = SwiftUI.Animation.easeInOut(duration: 0.2)
        static let slow = SwiftUI.Animation.easeInOut(duration: 0.5)
        static let spring = SwiftUI.Animation.spring(response: 0.5, dampingFraction: 0.7)
    }
    
    // MARK: - System Images
    struct Images {
        // Tab Bar Icons
        static let dashboard = "chart.line.uptrend.xyaxis"
        static let portfolio = "briefcase.fill"
        static let proFeatures = "star.fill"
        static let settings = "gearshape.fill"
        
        // Asset Types
        static let stock = "building.columns.fill"
        static let crypto = "bitcoinsign.circle.fill"
        static let custom = "plus.circle.fill"
        
        // Actions
        static let add = "plus"
        static let edit = "pencil"
        static let delete = "trash"
        static let refresh = "arrow.clockwise"
        
        // Charts
        static let chartUp = "chart.line.uptrend.xyaxis"
        static let chartDown = "chart.line.downtrend.xyaxis"
        
        // Authentication
        static let eye = "eye"
        static let eyeSlash = "eye.slash"
        static let person = "person.circle"
        
        // PRO Features
        static let crown = "crown.fill"
        static let lock = "lock.fill"
        static let unlock = "lock.open.fill"
    }
    
    // MARK: - Formatting
    struct Formatting {
        static let currencyFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = "USD"
            formatter.minimumFractionDigits = 2
            formatter.maximumFractionDigits = 2
            return formatter
        }()
        
        static let percentFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .percent
            formatter.minimumFractionDigits = 1
            formatter.maximumFractionDigits = 2
            return formatter
        }()
        
        static let compactCurrencyFormatter: NumberFormatter = {
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = "USD"
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
            return formatter
        }()
        
        static let dateFormatter: DateFormatter = {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return formatter
        }()
        
        static let shortDateFormatter: DateFormatter = {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter
        }()
    }
    
    // MARK: - Haptic Feedback
    struct Haptics {
        static func light() {
            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
            impactFeedback.impactOccurred()
        }
        
        static func medium() {
            let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
            impactFeedback.impactOccurred()
        }
        
        static func heavy() {
            let impactFeedback = UIImpactFeedbackGenerator(style: .heavy)
            impactFeedback.impactOccurred()
        }
        
        static func success() {
            let notificationFeedback = UINotificationFeedbackGenerator()
            notificationFeedback.notificationOccurred(.success)
        }
        
        static func error() {
            let notificationFeedback = UINotificationFeedbackGenerator()
            notificationFeedback.notificationOccurred(.error)
        }
    }
}