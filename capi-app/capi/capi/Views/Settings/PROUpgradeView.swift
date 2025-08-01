//
//  PROUpgradeView.swift
//  capi
//
//  Created by Claude on 7/31/25.
//

import SwiftUI

struct PROUpgradeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authService: AuthenticationService
    @State private var selectedPlan = PROPlan.monthly
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Constants.Spacing.lg) {
                    // Header
                    VStack(spacing: Constants.Spacing.md) {
                        Image(systemName: Constants.Images.crown)
                            .font(.system(size: 60))
                            .foregroundColor(Constants.Colors.proGold)
                        
                        Text("PRO로 업그레이드")
                            .font(Constants.Typography.title1)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        Text("고급 분석 도구와 AI 추천으로\n투자 성과를 극대화하세요")
                            .font(Constants.Typography.subheadline)
                            .foregroundColor(Constants.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, Constants.Spacing.xl)
                    
                    // Features
                    VStack(spacing: Constants.Spacing.md) {
                        PROFeatureRow(
                            icon: "chart.bar.fill",
                            title: "고급 포트폴리오 분석",
                            description: "위험도 평가, 다각화 분석, 성과 벤치마킹"
                        )
                        
                        PROFeatureRow(
                            icon: "brain.head.profile",
                            title: "AI 투자 추천",
                            description: "개인 맞춤형 자산 배분 및 리밸런싱 제안"
                        )
                        
                        PROFeatureRow(
                            icon: "clock.arrow.circlepath",
                            title: "DCA 시뮬레이션",
                            description: "정액 적립식 투자 전략 백테스팅"
                        )
                        
                        PROFeatureRow(
                            icon: "bell.badge.fill",
                            title: "스마트 알림",
                            description: "목표가 도달, 리밸런싱 시점 알림"
                        )
                        
                        PROFeatureRow(
                            icon: "chart.line.uptrend.xyaxis",
                            title: "고급 차트",
                            description: "상세 기술 분석 도구 및 지표"
                        )
                    }
                    .padding(.horizontal, Constants.Spacing.md)
                    
                    // Pricing Plans
                    VStack(spacing: Constants.Spacing.sm) {
                        Text("요금제 선택")
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        VStack(spacing: Constants.Spacing.sm) {
                            PROPlanCard(
                                plan: .yearly,
                                isSelected: selectedPlan == .yearly,
                                onSelect: { selectedPlan = .yearly }
                            )
                            
                            PROPlanCard(
                                plan: .monthly,
                                isSelected: selectedPlan == .monthly,
                                onSelect: { selectedPlan = .monthly }
                            )
                        }
                    }
                    .padding(.horizontal, Constants.Spacing.md)
                    
                    // Subscribe Button
                    Button(action: {
                        subscribeToPRO()
                    }) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: Constants.Images.crown)
                                Text("PRO 시작하기")
                                    .font(Constants.Typography.headline)
                            }
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Constants.Colors.proGold)
                        .cornerRadius(Constants.CornerRadius.button)
                    }
                    .disabled(isLoading)
                    .padding(.horizontal, Constants.Spacing.md)
                    
                    // Terms
                    Text("구독 시 이용약관 및 개인정보처리방침에 동의하게 됩니다.")
                        .font(Constants.Typography.caption)
                        .foregroundColor(Constants.Colors.textTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Constants.Spacing.md)
                        .padding(.bottom, Constants.Spacing.xl)
                }
            }
            .background(Constants.Colors.backgroundPrimary)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("닫기") {
                        dismiss()
                    }
                    .foregroundColor(Constants.Colors.textPrimary)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private func subscribeToPRO() {
        isLoading = true
        Constants.Haptics.medium()
        
        // TODO: Implement StoreKit subscription
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isLoading = false
            Constants.Haptics.success()
            dismiss()
        }
    }
}

// MARK: - Supporting Views

struct PROFeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: Constants.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(Constants.Colors.proGold)
                .frame(width: 32, height: 32)
            
            VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                Text(title)
                    .font(Constants.Typography.callout)
                    .fontWeight(.semibold)
                    .foregroundColor(Constants.Colors.textPrimary)
                
                Text(description)
                    .font(Constants.Typography.caption)
                    .foregroundColor(Constants.Colors.textSecondary)
            }
            
            Spacer()
        }
        .padding(.vertical, Constants.Spacing.xs)
        .padding(.horizontal, Constants.Spacing.md)
        .background(Constants.Colors.backgroundSecondary.opacity(0.5))
        .cornerRadius(Constants.CornerRadius.medium)
    }
}

enum PROPlan: CaseIterable {
    case monthly, yearly
    
    var title: String {
        switch self {
        case .monthly: return "월간"
        case .yearly: return "연간"
        }
    }
    
    var price: String {
        switch self {
        case .monthly: return "₩9,900"
        case .yearly: return "₩99,000"
        }
    }
    
    var period: String {
        switch self {
        case .monthly: return "/월"
        case .yearly: return "/년"
        }
    }
    
    var savings: String? {
        switch self {
        case .monthly: return nil
        case .yearly: return "17% 절약"
        }
    }
    
    var description: String {
        switch self {
        case .monthly: return "언제든 취소 가능"
        case .yearly: return "2개월 무료 (₩19,800 절약)"
        }
    }
}

struct PROPlanCard: View {
    let plan: PROPlan
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: {
            onSelect()
            Constants.Haptics.light()
        }) {
            HStack {
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    HStack {
                        Text(plan.title)
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        if let savings = plan.savings {
                            Text(savings)
                                .font(Constants.Typography.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.black)
                                .padding(.horizontal, Constants.Spacing.xs)
                                .padding(.vertical, 2)
                                .background(Constants.Colors.proGold)
                                .cornerRadius(4)
                        }
                        
                        Spacer()
                    }
                    
                    HStack(alignment: .bottom, spacing: 2) {
                        Text(plan.price)
                            .font(Constants.Typography.title2)
                            .fontWeight(.bold)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        Text(plan.period)
                            .font(Constants.Typography.callout)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                    
                    Text(plan.description)
                        .font(Constants.Typography.caption)
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(isSelected ? Constants.Colors.proGold : Constants.Colors.textTertiary)
            }
            .padding(Constants.Spacing.md)
            .background(
                isSelected ? 
                Constants.Colors.backgroundSecondary :
                Constants.Colors.backgroundSecondary.opacity(0.5)
            )
            .cornerRadius(Constants.CornerRadius.medium)
            .overlay(
                RoundedRectangle(cornerRadius: Constants.CornerRadius.medium)
                    .stroke(
                        isSelected ? Constants.Colors.proGold : Color.clear,
                        lineWidth: 2
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    PROUpgradeView()
        .environmentObject(AuthenticationService())
}