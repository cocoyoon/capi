//
//  DashboardView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI
import Charts

struct DashboardView: View {
    @State private var portfolio = Portfolio.sample
    @State private var userPortfolio: UserPortfolioResponse?
    @State private var dailyChartData: DailyChartResponse?
    @State private var isLoading = false
    @State private var showingAddAsset = false
    @State private var currentUser = UserProfile(id: UUID(), email: "test@example.com", subscriptionTier: .free)
    @State private var errorMessage: String?
    @State private var refreshTimer: Timer?
    @State private var lastUpdateTime = Date()
    
    private let apiService = APIService.shared
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Custom Navigation Header
                    CustomNavigationHeaderView(showingAddAsset: $showingAddAsset)
                    
                    if isLoading {
                        // Loading State
                        VStack(spacing: Constants.Spacing.lg) {
                            ProgressView()
                                .scaleEffect(1.2)
                                .tint(Constants.Colors.primaryGreen)
                            
                            Text("실시간 포트폴리오 로딩 중...")
                                .font(Constants.Typography.body)
                                .foregroundColor(Constants.Colors.textSecondary)
                        }
                        .padding(.top, 100)
                        
                    } else if let errorMessage = errorMessage {
                        // Error State
                        VStack(spacing: Constants.Spacing.md) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 32))
                                .foregroundColor(Constants.Colors.primaryRed)
                            
                            Text(errorMessage)
                                .font(Constants.Typography.body)
                                .foregroundColor(Constants.Colors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            Button("다시 시도") {
                                Task {
                                    await loadPortfolio()
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Constants.Colors.primaryGreen)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        .padding(.top, 100)
                        
                    } else {
                        // Content State
                        VStack(spacing: 0) {
                            // Portfolio Header
                            PortfolioHeaderView(portfolio: portfolio)
                            
                            // Real-time indicator if we have user data
                            if userPortfolio != nil {
                                HStack {
                                    Circle()
                                        .fill(refreshTimer != nil ? Constants.Colors.primaryGreen : Constants.Colors.textTertiary)
                                        .frame(width: 8, height: 8)
                                        .scaleEffect(refreshTimer != nil ? 1.0 : 0.8)
                                        .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: refreshTimer != nil)
                                    
                                    Text(refreshTimer != nil ? "실시간 Pyth Network 데이터" : "자동 업데이트 중지됨")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(Constants.Colors.textSecondary)
                                    
                                    Spacer()
                                    
                                    if let userPortfolio = userPortfolio {
                                        Text("마지막 업데이트: \(formatLastUpdateTime(userPortfolio.lastUpdated))")
                                            .font(.system(size: 10))
                                            .foregroundColor(Constants.Colors.textTertiary)
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.bottom, Constants.Spacing.sm)
                            }
                            
                            // Portfolio Chart with real data
                            PortfolioChartView(
                                userTier: currentUser.subscriptionTier,
                                dailyChartData: dailyChartData,
                                userPortfolio: userPortfolio
                            )
                            
                            // Assets List
                            AssetsListView(assets: portfolio.assets, onDelete: deleteAsset)
                                .padding(.top, Constants.Spacing.xxl)
                        }
                    }
                }
            }
            .background(
                // Dark gradient background
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: Constants.Colors.gradientTop, location: 0),
                        .init(color: Constants.Colors.gradientMiddle, location: 0.5),
                        .init(color: Constants.Colors.gradientBottom, location: 1)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea(.all)
            )
            .navigationBarHidden(true)
            .refreshable {
                await refreshPortfolio()
            }
            .sheet(isPresented: $showingAddAsset) {
                AssetSearchView()
                    .onDisappear {
                        // Refresh portfolio when asset search is dismissed
                        // This will catch any new assets that were added
                        Task {
                            await refreshPortfolio()
                        }
                    }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .task {
            await loadPortfolio()
            startAutoRefresh()
        }
        .onDisappear {
            stopAutoRefresh()
        }
    }
    
    private func loadPortfolio() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Load portfolio data and chart data
            let response = try await apiService.getCurrentUserPortfolio()
            let chartResponse = try await apiService.getTodayChartData()
            
            await MainActor.run {
                self.userPortfolio = response
                self.dailyChartData = chartResponse
                
                // Debug: Print received data
                print("🔍 Received user portfolio data:")
                print("User ID: \(response.userId)")
                print("Total Value: \(response.totalValue)")
                print("Total Invested: \(response.totalInvested)")
                print("Daily Change: \(response.dailyChange) (\(response.dailyChangePercent)%)")
                
                // Convert user portfolio to local Portfolio model for display
                self.portfolio = Portfolio(
                    id: UUID(),
                    totalValue: Decimal(string: response.totalValue) ?? 0,
                    totalInvested: Decimal(string: response.totalInvested) ?? 0,
                    dailyChange: Decimal(string: response.dailyChange) ?? 0,
                    dailyChangePercent: Decimal(string: response.dailyChangePercent) ?? 0,
                    assets: response.assets.compactMap { userAsset in
                        AssetWithPrice(
                            id: UUID(uuidString: userAsset.id) ?? UUID(),
                            name: userAsset.name,
                            ticker: userAsset.ticker,
                            quantity: Decimal(string: userAsset.quantity) ?? 0,
                            averagePrice: Decimal(string: userAsset.averagePrice) ?? 0,
                            currentPrice: Decimal(string: userAsset.currentPrice) ?? 0,
                            totalValue: Decimal(string: userAsset.totalValue) ?? 0,
                            profitLoss: Decimal(string: userAsset.profitLoss) ?? 0,
                            profitLossPercent: Decimal(string: userAsset.profitLossPercent) ?? 0
                        )
                    }
                )
                
                isLoading = false
            }
            
            print("✅ User portfolio loaded successfully!")
            print("💰 Total Value: $\(response.totalValue)")
            print("📊 Assets Count: \(response.assets.count)")
            
        } catch {
            await MainActor.run {
                self.errorMessage = "포트폴리오를 불러오는데 실패했습니다: \(error.localizedDescription)"
                self.isLoading = false
            }
            
            print("❌ Failed to load user portfolio/chart: \(error)")
        }
    }
    
    private func refreshPortfolio() async {
        Constants.Haptics.light()
        await loadPortfolio()
    }
    
    private func startAutoRefresh() {
        // Auto-refresh every 30 seconds for real-time updates
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { _ in
            Task {
                await loadPortfolio()
            }
        }
    }
    
    private func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }
    
    private func deleteAsset(at offsets: IndexSet) {
        // In real implementation, this would call the API
        Constants.Haptics.medium()
        // For now, just remove from local array (this won't work with sample data)
    }
    
    private func formatLastUpdateTime(_ timeString: String) -> String {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: timeString) {
            let timeFormatter = DateFormatter()
            timeFormatter.timeStyle = .short
            return timeFormatter.string(from: date)
        }
        return "방금"
    }
}

// MARK: - Custom Navigation Header
struct CustomNavigationHeaderView: View {
    @Binding var showingAddAsset: Bool
    
    var body: some View {
        HStack {
            Text("포트폴리오")
                .font(.system(size: 34, weight: .bold))
                .foregroundColor(Constants.Colors.textPrimary)
            
            Spacer()
            
            Button(action: {
                showingAddAsset = true
                Constants.Haptics.light()
            }) {
                Image(systemName: Constants.Images.add)
                    .foregroundColor(Constants.Colors.primaryGreen)
                    .font(.system(size: 20, weight: .bold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }
}

// MARK: - Portfolio Header
struct PortfolioHeaderView: View {
    let portfolio: Portfolio
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.sm) {
            // App Title
            Text("My Wallet")
                .font(Constants.Typography.title2)
                .foregroundColor(Constants.Colors.textPrimary)
            
            // Total Value
            Text(portfolio.formattedTotalValue)
                .font(Constants.Typography.portfolioValue)
                .foregroundColor(Constants.Colors.textPrimary)
                .animatedGlow(color: Constants.Colors.textPrimary.opacity(0.3), duration: 3.0)
            
            // Daily Change with arrow
            HStack(spacing: Constants.Spacing.xs) {
                Image(systemName: portfolio.isDailyGain ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(portfolio.dailyChangeColor)
                
                Text(portfolio.formattedDailyChange)
                    .foregroundColor(portfolio.dailyChangeColor)
                
                Text("(\(portfolio.formattedDailyChangePercent)) Today")
                    .foregroundColor(portfolio.dailyChangeColor)
            }
            .font(Constants.Typography.portfolioChange)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.top, Constants.Spacing.md)
        .padding(.bottom, Constants.Spacing.lg)
    }
}

// MARK: - Portfolio Chart
struct PortfolioChartView: View {
    let userTier: SubscriptionTier
    let dailyChartData: DailyChartResponse?
    let userPortfolio: UserPortfolioResponse?
    
    @State private var selectedChartMode: ChartMode = .daily  // Default to daily
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.xl) {
            // Chart Mode Selector (Daily vs Long-term)
            HStack(spacing: Constants.Spacing.md) {
                ForEach(ChartMode.allCases, id: \.self) { mode in
                    Button(action: {
                        selectChartMode(mode)
                    }) {
                        Text(mode.displayName)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(selectedChartMode == mode ? Constants.Colors.textPrimary : Constants.Colors.textSecondary)
                            .padding(.horizontal, Constants.Spacing.lg)
                            .padding(.vertical, Constants.Spacing.sm)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(selectedChartMode == mode ? Constants.Colors.accentPrimary.opacity(0.1) : Color.clear)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(selectedChartMode == mode ? Constants.Colors.accentPrimary : Constants.Colors.border, lineWidth: 1)
                                    )
                            )
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal)
            
            // Time Period Selector (only shown in daily mode)
            if selectedChartMode == .daily {
                HStack(spacing: 6) {
                    ForEach(ChartTimePeriod.allCases, id: \.self) { period in
                    Button(action: {
                        selectTimePeriod(period)
                    }) {
                        Text(period.displayName)
                            .font(.system(size: 14, weight: selectedTimePeriod == period ? .semibold : .medium))
                            .foregroundColor(selectedTimePeriod == period ? 
                                           Constants.Colors.textPrimary : 
                                           Constants.Colors.textTertiary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(selectedTimePeriod == period ? 
                                         Constants.Colors.textPrimary.opacity(0.15) : 
                                         Color.clear)
                            )
                            .disabled(period.requiresPro && !userTier.isPro)
                            .opacity((period.requiresPro && !userTier.isPro) ? 0.5 : 1.0)
                    }
                }
                
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, Constants.Spacing.md)
            }
            
            // Chart Content - Switch between Daily and Long-term views
            if selectedChartMode == .daily {
                DailyChartView(
                    userTier: userTier,
                    dailyChartData: dailyChartData
                )
            } else {
                LongTermProjectionView(
                    userTier: userTier,
                    userPortfolio: userPortfolio
                )
            }
        }
    }
    
    private func selectChartMode(_ mode: ChartMode) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            selectedChartMode = mode
        }
        Constants.Haptics.light()
    }
    
    private func selectTimePeriod(_ period: ChartTimePeriod) {
        if period.requiresPro && !userTier.isPro {
            Constants.Haptics.error()
            return
        }
        
        selectedTimePeriod = period
        Constants.Haptics.light()
    }
    
    @State private var selectedTimePeriod: ChartTimePeriod = .day
}

// MARK: - Assets List
struct AssetsListView: View {
    let assets: [AssetWithPrice]
    let onDelete: (IndexSet) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.lg) {
            HStack {
                Text("Tokens")
                    .font(Constants.Typography.title2)
                    .foregroundColor(Constants.Colors.textPrimary)
                
                Spacer()
                
                Button(action: {
                    Constants.Haptics.light()
                }) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Constants.Colors.textSecondary)
                }
            }
            
            LazyVStack(spacing: Constants.Spacing.md) {
                ForEach(assets) { asset in
                    AssetRowView(asset: asset)
                }
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Extensions
extension DateFormatter {
    static let hourOnly: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

#Preview {
    DashboardView()
}
