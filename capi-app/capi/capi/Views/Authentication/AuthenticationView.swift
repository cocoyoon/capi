//
//  AuthenticationView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct AuthenticationView: View {
    @State private var isShowingLogin = true
    
    var body: some View {
        NavigationView {
            VStack(spacing: Constants.Spacing.lg) {
                Spacer()
                
                // App Logo/Title
                VStack(spacing: Constants.Spacing.md) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 60))
                        .foregroundColor(Constants.Colors.primaryGreen)
                    
                    Text("자산 성장")
                        .font(Constants.Typography.title1)
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    Text("포트폴리오를 추적하고 성장시키세요")
                        .font(Constants.Typography.subheadline)
                        .foregroundColor(Constants.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                
                Spacer()
                
                // Authentication Form
                if isShowingLogin {
                    LoginView()
                } else {
                    RegisterView()
                }
                
                Spacer()
                
                // Toggle between login and register
                HStack {
                    Text(isShowingLogin ? "계정이 없으신가요?" : "이미 계정이 있으신가요?")
                        .foregroundColor(Constants.Colors.textSecondary)
                    
                    Button(action: {
                        withAnimation(Constants.Animation.standard) {
                            isShowingLogin.toggle()
                        }
                    }) {
                        Text(isShowingLogin ? "회원가입" : "로그인")
                            .foregroundColor(Constants.Colors.primaryGreen)
                            .fontWeight(.semibold)
                    }
                }
                .padding(.bottom, Constants.Spacing.lg)
            }
            .padding(.horizontal, Constants.Spacing.lg)
            .background(Constants.Colors.backgroundPrimary)
        }
        .navigationViewStyle(StackNavigationViewStyle()) // Ensures proper navigation on iPad
    }
}

#Preview {
    AuthenticationView()
        .environmentObject(AuthenticationService())
}