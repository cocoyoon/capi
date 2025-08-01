//
//  MainTabView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authService: AuthenticationService
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Image(systemName: selectedTab == 0 ? Constants.Images.dashboard : "chart.line.uptrend.xyaxis")
                    Text("포트폴리오")
                }
                .tag(0)
            
            PROFeaturesView()
                .tabItem {
                    Image(systemName: selectedTab == 1 ? Constants.Images.proFeatures : "star")
                    Text("PRO")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Image(systemName: selectedTab == 2 ? Constants.Images.settings : "gearshape")
                    Text("설정")
                }
                .tag(2)
        }
        .accentColor(Constants.Colors.primaryGreen)
        .onAppear {
            // Customize tab bar appearance for dark crypto wallet style
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            
            // Dark background
            appearance.backgroundColor = UIColor(Constants.Colors.backgroundSecondary)
            
            // Selected item color (bright green)
            appearance.stackedLayoutAppearance.selected.iconColor = UIColor(Constants.Colors.primaryGreen)
            appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
                .foregroundColor: UIColor(Constants.Colors.primaryGreen),
                .font: UIFont.systemFont(ofSize: 12, weight: .semibold)
            ]
            
            // Normal item color (gray)
            appearance.stackedLayoutAppearance.normal.iconColor = UIColor(Constants.Colors.textTertiary)
            appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
                .foregroundColor: UIColor(Constants.Colors.textTertiary),
                .font: UIFont.systemFont(ofSize: 12, weight: .medium)
            ]
            
            // Remove tab bar separator
            appearance.shadowColor = .clear
            appearance.shadowImage = UIImage()
            
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
            
            // Customize navigation bar appearance
            let navAppearance = UINavigationBarAppearance()
            navAppearance.configureWithOpaqueBackground()
            navAppearance.backgroundColor = UIColor(Constants.Colors.backgroundPrimary)
            navAppearance.titleTextAttributes = [
                .foregroundColor: UIColor(Constants.Colors.textPrimary),
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold)
            ]
            navAppearance.largeTitleTextAttributes = [
                .foregroundColor: UIColor(Constants.Colors.textPrimary),
                .font: UIFont.systemFont(ofSize: 34, weight: .bold)
            ]
            navAppearance.shadowColor = .clear
            
            UINavigationBar.appearance().standardAppearance = navAppearance
            UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
            UINavigationBar.appearance().compactAppearance = navAppearance
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(AuthenticationService())
}
