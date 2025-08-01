//
//  SettingsView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authService: AuthenticationService
    @State private var showingLogoutAlert = false
    @State private var showingPROUpgrade = false
    
    private var isPROUser: Bool {
        authService.currentUser?.subscriptionTier.isPro ?? false
    }
    
    var body: some View {
        NavigationView {
            List {
                // User Profile Section
                Section {
                    HStack {
                        // Profile Avatar
                        Circle()
                            .fill(Constants.Colors.primaryGreen.opacity(0.2))
                            .frame(width: 50, height: 50)
                            .overlay(
                                Image(systemName: Constants.Images.person)
                                    .font(.system(size: 24))
                                    .foregroundColor(Constants.Colors.primaryGreen)
                            )
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(authService.currentUser?.email ?? "사용자")
                                .font(Constants.Typography.headline)
                                .foregroundColor(Constants.Colors.textPrimary)
                            
                            HStack {
                                Text(authService.currentUser?.subscriptionTier.displayName ?? "무료")
                                    .font(Constants.Typography.callout)
                                    .foregroundColor(isPROUser ? Constants.Colors.proGold : Constants.Colors.textSecondary)
                                
                                if isPROUser {
                                    Image(systemName: Constants.Images.crown)
                                        .font(.system(size: 12))
                                        .foregroundColor(Constants.Colors.proGold)
                                }
                            }
                        }
                        
                        Spacer()
                    }
                    .padding(.vertical, Constants.Spacing.xs)
                }
                .listRowBackground(Constants.Colors.backgroundSecondary)
                
                // Subscription Section
                if !isPROUser {
                    Section {
                        Button(action: {
                            showingPROUpgrade = true
                            Constants.Haptics.light()
                        }) {
                            HStack {
                                Image(systemName: Constants.Images.crown)
                                    .foregroundColor(Constants.Colors.proGold)
                                
                                Text("PRO로 업그레이드")
                                    .foregroundColor(Constants.Colors.textPrimary)
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .foregroundColor(Constants.Colors.textTertiary)
                                    .font(.system(size: 12))
                            }
                        }
                    } header: {
                        Text("구독")
                            .foregroundColor(Constants.Colors.textSecondary)
                    } footer: {
                        Text("고급 분석 도구와 AI 추천을 받아보세요")
                    }
                    .listRowBackground(Constants.Colors.backgroundSecondary)
                }
                
                // App Settings Section
                Section {
                    SettingsRow(
                        icon: "bell.fill",
                        title: "알림 설정",
                        subtitle: "가격 알림 및 포트폴리오 업데이트"
                    ) {
                        // Navigation to notification settings
                    }
                    
                    SettingsRow(
                        icon: "paintbrush.fill",
                        title: "테마 설정",
                        subtitle: "라이트/다크 모드"
                    ) {
                        // Navigation to theme settings
                    }
                    
                    SettingsRow(
                        icon: "dollarsign.circle.fill",
                        title: "통화 설정",
                        subtitle: "기본 통화: USD"
                    ) {
                        // Navigation to currency settings
                    }
                }
                .listRowBackground(Constants.Colors.backgroundSecondary)
                
                // Support Section
                Section {
                    SettingsRow(
                        icon: "questionmark.circle.fill",
                        title: "도움말",
                        subtitle: "자주 묻는 질문"
                    ) {
                        // Navigation to help
                    }
                    
                    SettingsRow(
                        icon: "envelope.fill",
                        title: "문의하기",
                        subtitle: "support@capiapp.com"
                    ) {
                        // Open email compose
                    }
                    
                    SettingsRow(
                        icon: "star.fill",
                        title: "앱 평가",
                        subtitle: "App Store에서 평가하기"
                    ) {
                        // Open App Store review
                    }
                } header: {
                    Text("지원")
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                .listRowBackground(Constants.Colors.backgroundSecondary)
                
                // Legal Section
                Section {
                    SettingsRow(
                        icon: "doc.text.fill",
                        title: "이용약관",
                        subtitle: nil
                    ) {
                        // Navigation to terms
                    }
                    
                    SettingsRow(
                        icon: "hand.raised.fill",
                        title: "개인정보 처리방침",
                        subtitle: nil
                    ) {
                        // Navigation to privacy policy
                    }
                } header: {
                    Text("약관")
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                .listRowBackground(Constants.Colors.backgroundSecondary)
                
                // Account Section
                Section {
                    Button(action: {
                        showingLogoutAlert = true
                        Constants.Haptics.medium()
                    }) {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .foregroundColor(Constants.Colors.primaryRed)
                            
                            Text("로그아웃")
                                .foregroundColor(Constants.Colors.primaryRed)
                            
                            Spacer()
                        }
                    }
                } header: {
                    Text("계정")
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                .listRowBackground(Constants.Colors.backgroundSecondary)
                
                // App Info Section
                Section {
                    VStack(spacing: Constants.Spacing.xs) {
                        Text("버전 1.0.0")
                            .font(Constants.Typography.footnote)
                            .foregroundColor(Constants.Colors.textTertiary)
                        
                        Text("© 2025 Capi. All rights reserved.")
                            .font(Constants.Typography.caption)
                            .foregroundColor(Constants.Colors.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                    .padding(.vertical, Constants.Spacing.md)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Constants.Colors.backgroundPrimary)
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .alert("로그아웃", isPresented: $showingLogoutAlert) {
            Button("취소", role: .cancel) { }
            Button("로그아웃", role: .destructive) {
                authService.logout()
                Constants.Haptics.success()
            }
        } message: {
            Text("정말로 로그아웃하시겠습니까?")
        }
        .sheet(isPresented: $showingPROUpgrade) {
            PROUpgradeView()
        }
    }
}

// MARK: - Settings Row
struct SettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String?
    let action: () -> Void
    
    var body: some View {
        Button(action: {
            action()
            Constants.Haptics.light()
        }) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(Constants.Colors.primaryGreen)
                    .frame(width: 24, height: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(Constants.Typography.callout)
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(Constants.Typography.caption)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(Constants.Colors.textTertiary)
                    .font(.system(size: 12))
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    SettingsView()
        .environmentObject(AuthenticationService())
}