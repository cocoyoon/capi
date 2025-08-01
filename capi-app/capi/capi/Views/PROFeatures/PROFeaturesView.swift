//
//  PROFeaturesView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct PROFeaturesView: View {
    @EnvironmentObject var authService: AuthenticationService
    @State private var showingUpgrade = false
    
    private var isPROUser: Bool {
        authService.currentUser?.subscriptionTier.isPro ?? false
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Constants.Spacing.lg) {
                    // PRO Header
                    PROHeaderView(isPROUser: isPROUser) {
                        showingUpgrade = true
                    }
                    
                    if isPROUser {
                        // PRO Features for subscribed users
                        VStack(spacing: Constants.Spacing.md) {
                            PROFeatureCard(
                                title: "DCA 시뮬레이터",
                                description: "정기 투자 전략을 시뮬레이션하고 수익률을 예측해보세요",
                                icon: "chart.line.uptrend.xyaxis",
                                destination: DCASimulatorView()
                            )
                            
                            PROFeatureCard(
                                title: "자산 추천",
                                description: "AI 기반 포트폴리오 분석과 헤징 자산 추천을 받아보세요",
                                icon: "lightbulb.fill",
                                destination: RecommendationView()
                            )
                        }
                    } else {
                        // PRO Features preview for free users
                        VStack(spacing: Constants.Spacing.md) {
                            LockedPROFeatureCard(
                                title: "DCA 시뮬레이터",
                                description: "정기 투자 전략을 시뮬레이션하고 수익률을 예측해보세요",
                                icon: "chart.line.uptrend.xyaxis"
                            ) {
                                showingUpgrade = true
                            }
                            
                            LockedPROFeatureCard(
                                title: "자산 추천",
                                description: "AI 기반 포트폴리오 분석과 헤징 자산 추천을 받아보세요",
                                icon: "lightbulb.fill"
                            ) {
                                showingUpgrade = true
                            }
                        }
                    }
                    
                    Spacer(minLength: Constants.Spacing.xxl)
                }
                .padding(.horizontal, Constants.Spacing.md)
            }
            .background(Constants.Colors.backgroundPrimary)
            .navigationTitle("PRO 기능")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showingUpgrade) {
            PROUpgradeView()
        }
    }
}

// MARK: - PRO Header
struct PROHeaderView: View {
    let isPROUser: Bool
    let onUpgrade: () -> Void
    
    var body: some View {
        VStack(spacing: Constants.Spacing.md) {
            // Crown Icon
            Image(systemName: Constants.Images.crown)
                .font(.system(size: 50))
                .foregroundColor(isPROUser ? Constants.Colors.proGold : Constants.Colors.textTertiary)
            
            // Title
            Text(isPROUser ? "PRO 사용자" : "PRO로 업그레이드")
                .font(Constants.Typography.title1)
                .foregroundColor(Constants.Colors.textPrimary)
            
            // Description
            Text(isPROUser ? 
                 "고급 분석 도구와 AI 추천을 이용하여 더 스마트한 투자를 하세요" :
                 "전문적인 투자 분석 도구와 AI 기반 추천을 받아보세요")
                .font(Constants.Typography.callout)
                .foregroundColor(Constants.Colors.textSecondary)
                .multilineTextAlignment(.center)
            
            // Upgrade Button (only for free users)
            if !isPROUser {
                Button(action: onUpgrade) {
                    HStack {
                        Image(systemName: Constants.Images.crown)
                        Text("PRO 업그레이드")
                    }
                    .font(Constants.Typography.headline)
                }
                .primaryButtonStyle()
                .padding(.horizontal, Constants.Spacing.xl)
            }
        }
        .padding(.vertical, Constants.Spacing.lg)
    }
}

// MARK: - PRO Feature Card (Unlocked)
struct PROFeatureCard<Destination: View>: View {
    let title: String
    let description: String
    let icon: String
    let destination: Destination
    
    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: Constants.Spacing.md) {
                // Icon
                Image(systemName: icon)
                    .font(.system(size: 30))
                    .foregroundColor(Constants.Colors.primaryGreen)
                    .frame(width: 50, height: 50)
                
                // Content
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    Text(title)
                        .font(Constants.Typography.headline)
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    Text(description)
                        .font(Constants.Typography.callout)
                        .foregroundColor(Constants.Colors.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                // Arrow
                Image(systemName: "chevron.right")
                    .foregroundColor(Constants.Colors.textTertiary)
            }
            .padding(Constants.Spacing.md)
        }
        .buttonStyle(PlainButtonStyle())
        .cardStyle()
    }
}

// MARK: - Locked PRO Feature Card
struct LockedPROFeatureCard: View {
    let title: String
    let description: String
    let icon: String
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Constants.Spacing.md) {
                // Icon with lock overlay
                ZStack {
                    Image(systemName: icon)
                        .font(.system(size: 30))
                        .foregroundColor(Constants.Colors.textTertiary)
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: Constants.Images.lock)
                        .font(.system(size: 16))
                        .foregroundColor(Constants.Colors.textTertiary)
                        .background(
                            Circle()
                                .fill(Constants.Colors.backgroundPrimary)
                                .frame(width: 24, height: 24)
                        )
                        .offset(x: 15, y: -15)
                }
                
                // Content
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    HStack {
                        Text(title)
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textSecondary)
                        
                        Image(systemName: Constants.Images.crown)
                            .font(.system(size: 14))
                            .foregroundColor(Constants.Colors.proGold)
                    }
                    
                    Text(description)
                        .font(Constants.Typography.callout)
                        .foregroundColor(Constants.Colors.textTertiary)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                // Upgrade arrow
                Image(systemName: "chevron.right")
                    .foregroundColor(Constants.Colors.proGold)
            }
            .padding(Constants.Spacing.md)
        }
        .buttonStyle(PlainButtonStyle())
        .cardStyle()
        .overlay(
            RoundedRectangle(cornerRadius: Constants.CornerRadius.card)
                .stroke(Constants.Colors.proGold.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Placeholder Views
struct DCASimulatorView: View {
    var body: some View {
        VStack {
            Text("DCA 시뮬레이터")
                .font(Constants.Typography.title1)
            Text("구현 예정")
                .foregroundColor(Constants.Colors.textSecondary)
        }
        .navigationTitle("DCA 시뮬레이터")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct RecommendationView: View {
    var body: some View {
        VStack {
            Text("자산 추천")
                .font(Constants.Typography.title1)
            Text("구현 예정")
                .foregroundColor(Constants.Colors.textSecondary)
        }
        .navigationTitle("자산 추천")
        .navigationBarTitleDisplayMode(.large)
    }
}


#Preview {
    PROFeaturesView()
        .environmentObject(AuthenticationService())
}