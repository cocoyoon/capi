import SwiftUI
import Charts

struct LongTermProjectionView: View {
    let userTier: SubscriptionTier
    let userPortfolio: UserPortfolioResponse?
    
    @State private var historicalData: [PortfolioChartData] = []
    @State private var projectionData: [PortfolioChartData] = []
    @State private var selectedProjectionType: ProjectionType = .conservative
    @State private var monthlyContribution: Double = 1000.0
    @State private var showProjectionSettings = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.xl) {
            // Projection Settings Header
            HStack {
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    Text("장기 투자 예측")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    Text("월 $\(Int(monthlyContribution)) DCA 투자 기준")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                
                Spacer()
                
                Button(action: {
                    showProjectionSettings.toggle()
                }) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(Constants.Colors.accentPrimary)
                        .padding(Constants.Spacing.sm)
                        .background(
                            Circle()
                                .fill(Constants.Colors.accentPrimary.opacity(0.1))
                        )
                }
            }
            .padding(.horizontal)
            
            // Projection Type Selector
            HStack(spacing: Constants.Spacing.sm) {
                ForEach(ProjectionType.allCases, id: \.self) { type in
                    Button(action: {
                        selectProjectionType(type)
                    }) {
                        VStack(spacing: Constants.Spacing.xs) {
                            Text(type.displayName)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(selectedProjectionType == type ? Constants.Colors.textPrimary : Constants.Colors.textSecondary)
                            
                            Text(type.annualReturnString)
                                .font(.system(size: 12, weight: .regular))
                                .foregroundColor(selectedProjectionType == type ? Constants.Colors.accentPrimary : Constants.Colors.textTertiary)
                        }
                        .padding(.horizontal, Constants.Spacing.md)
                        .padding(.vertical, Constants.Spacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedProjectionType == type ? Constants.Colors.accentPrimary.opacity(0.1) : Constants.Colors.backgroundSecondary)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(selectedProjectionType == type ? Constants.Colors.accentPrimary : Color.clear, lineWidth: 1)
                                )
                        )
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal)
            
            // Long-term Projection Chart
            Chart {
                // Historical data (actual portfolio performance)
                ForEach(historicalData) { dataPoint in
                    LineMark(
                        x: .value("Date", dataPoint.date),
                        y: .value("Value", dataPoint.value)
                    )
                    .foregroundStyle(Constants.Colors.chartLine)
                    .lineStyle(StrokeStyle(lineWidth: 2.0))
                    .interpolationMethod(.catmullRom)
                }
                
                // Current time divider line
                if let currentTime = getCurrentTimePoint() {
                    RuleMark(x: .value("Current", currentTime))
                        .foregroundStyle(Constants.Colors.textSecondary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                        .annotation(position: .top, alignment: .center) {
                            Text("현재")
                                .font(.caption)
                                .foregroundColor(Constants.Colors.textSecondary)
                                .padding(.horizontal, Constants.Spacing.xs)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Constants.Colors.backgroundPrimary.opacity(0.9))
                                )
                        }
                }
                
                // Projection data (future predictions in gray)
                ForEach(projectionData) { dataPoint in
                    LineMark(
                        x: .value("Date", dataPoint.date),
                        y: .value("Value", dataPoint.value)
                    )
                    .foregroundStyle(Constants.Colors.textSecondary.opacity(0.7))
                    .lineStyle(StrokeStyle(lineWidth: 2.0, dash: [3, 3]))
                    .interpolationMethod(.catmullRom)
                }
                
                // Projection confidence area (optimistic/pessimistic range)
                if !projectionData.isEmpty {
                    ForEach(Array(projectionData.enumerated()), id: \.offset) { index, dataPoint in
                        let upperBound = dataPoint.value * (1 + selectedProjectionType.volatilityRange)
                        let lowerBound = dataPoint.value * (1 - selectedProjectionType.volatilityRange)
                        
                        AreaMark(
                            x: .value("Date", dataPoint.date),
                            yStart: .value("Lower", lowerBound),
                            yEnd: .value("Upper", upperBound)
                        )
                        .foregroundStyle(Constants.Colors.textSecondary.opacity(0.1))
                        .interpolationMethod(.catmullRom)
                    }
                }
            }
            .frame(height: 320)
            .chartXAxis {
                AxisMarks(values: .stride(by: .month, count: 3)) { value in
                    AxisGridLine()
                        .foregroundStyle(Constants.Colors.border.opacity(0.3))
                    AxisTick()
                        .foregroundStyle(Constants.Colors.textSecondary)
                    AxisValueLabel {
                        if let date = value.as(Date.self) {
                            Text(DateFormatter.monthYear.string(from: date))
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Constants.Colors.textSecondary)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing) { value in
                    AxisGridLine()
                        .foregroundStyle(Constants.Colors.border.opacity(0.3))
                    AxisTick()
                        .foregroundStyle(Constants.Colors.textSecondary)
                    AxisValueLabel {
                        if let doubleValue = value.as(Double.self) {
                            Text("$\(Int(doubleValue/1000))K")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Constants.Colors.textSecondary)
                        }
                    }
                }
            }
            .padding(.horizontal)
            
            // Projection Summary
            VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                HStack {
                    Text("1년 후 예상 포트폴리오")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    Spacer()
                    
                    Text(projectedValueString)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Constants.Colors.success)
                }
                
                HStack {
                    VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                        Text("총 투자금")
                            .font(.caption)
                            .foregroundColor(Constants.Colors.textSecondary)
                        Text("$\(Int(totalInvestmentAmount))")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Constants.Colors.textPrimary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: Constants.Spacing.xs) {
                        Text("예상 수익률")
                            .font(.caption)
                            .foregroundColor(Constants.Colors.textSecondary)
                        Text("\(Int(projectedReturnPercent))%")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(projectedReturnPercent > 0 ? Constants.Colors.success : Constants.Colors.error)
                    }
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Constants.Colors.backgroundSecondary.opacity(0.5))
            )
            .padding(.horizontal)
        }
        .onAppear {
            generateChartData()
        }
        .onChange(of: selectedProjectionType) { _, _ in
            generateProjectionData()
        }
        .sheet(isPresented: $showProjectionSettings) {
            ProjectionSettingsView(
                monthlyContribution: $monthlyContribution,
                onUpdate: {
                    generateProjectionData()
                }
            )
            .presentationDetents([.height(400)])
        }
    }
    
    // MARK: - Computed Properties
    
    private var projectedValueString: String {
        guard let lastProjection = projectionData.last else { return "$0" }
        return "$\(Int(lastProjection.value))"
    }
    
    private var totalInvestmentAmount: Double {
        let currentValue = Double(userPortfolio?.totalValue ?? "157323.94") ?? 157323.94
        let monthlyContributions = monthlyContribution * 12 // 12 months
        return currentValue + monthlyContributions
    }
    
    private var projectedReturnPercent: Double {
        guard let lastProjection = projectionData.last else { return 0.0 }
        let totalInvested = totalInvestmentAmount
        return ((lastProjection.value - totalInvested) / totalInvested) * 100
    }
    
    // MARK: - Data Generation
    
    private func generateChartData() {
        generateHistoricalData()
        generateProjectionData()
    }
    
    private func generateHistoricalData() {
        // Generate 6 months of historical data leading up to today
        let calendar = Calendar.current
        let today = Date()
        let sixMonthsAgo = calendar.date(byAdding: .month, value: -6, to: today) ?? today
        
        let currentValue = Double(userPortfolio?.totalValue ?? "157323.94") ?? 157323.94
        let startValue = currentValue * 0.85 // Assume 15% growth over 6 months
        
        var data: [PortfolioChartData] = []
        let totalDays = calendar.dateComponents([.day], from: sixMonthsAgo, to: today).day ?? 180
        
        for i in 0...totalDays {
            let date = calendar.date(byAdding: .day, value: i, to: sixMonthsAgo) ?? sixMonthsAgo
            
            // Simulate realistic portfolio growth with volatility
            let progress = Double(i) / Double(totalDays)
            let baseGrowth = startValue + (currentValue - startValue) * progress
            let volatility = sin(Double(i) * 0.1) * currentValue * 0.03 // 3% daily volatility
            let value = baseGrowth + volatility
            
            data.append(PortfolioChartData(date: date, value: max(value, startValue * 0.9)))
        }
        
        historicalData = data
    }
    
    private func generateProjectionData() {
        guard !historicalData.isEmpty else { return }
        
        let calendar = Calendar.current
        let startDate = Date()
        let endDate = calendar.date(byAdding: .year, value: 1, to: startDate) ?? startDate
        
        let currentValue = Double(userPortfolio?.totalValue ?? "157323.94") ?? 157323.94
        let monthlyReturn = selectedProjectionType.monthlyReturn
        
        var data: [PortfolioChartData] = []
        let totalMonths = 12
        
        for month in 1...totalMonths {
            let date = calendar.date(byAdding: .month, value: month, to: startDate) ?? startDate
            
            // Calculate DCA effect: monthly contribution + compound growth
            let monthsElapsed = Double(month)
            let portfolioGrowth = currentValue * pow(1 + monthlyReturn, monthsElapsed)
            
            // DCA contributions with growth
            var dcaValue = 0.0
            for contributionMonth in 1...month {
                let monthsGrowing = Double(month - contributionMonth + 1)
                dcaValue += monthlyContribution * pow(1 + monthlyReturn, monthsGrowing - 1)
            }
            
            let totalValue = portfolioGrowth + dcaValue
            
            // Add some volatility for realism
            let volatility = sin(Double(month) * 0.5) * totalValue * 0.02
            let finalValue = totalValue + volatility
            
            data.append(PortfolioChartData(date: date, value: max(finalValue, currentValue)))
        }
        
        projectionData = data
    }
    
    private func getCurrentTimePoint() -> Date? {
        return Date()
    }
    
    private func selectProjectionType(_ type: ProjectionType) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            selectedProjectionType = type
        }
        Constants.Haptics.light()
    }
}

// MARK: - Supporting Types

enum ProjectionType: String, CaseIterable {
    case conservative = "보수적"
    case moderate = "중도"
    case aggressive = "공격적"
    
    var displayName: String {
        return self.rawValue
    }
    
    var annualReturn: Double {
        switch self {
        case .conservative: return 0.06  // 6% annual return
        case .moderate: return 0.08      // 8% annual return  
        case .aggressive: return 0.12    // 12% annual return
        }
    }
    
    var monthlyReturn: Double {
        return pow(1 + annualReturn, 1.0/12.0) - 1
    }
    
    var annualReturnString: String {
        return "\(Int(annualReturn * 100))% 연수익"
    }
    
    var volatilityRange: Double {
        switch self {
        case .conservative: return 0.15  // ±15% volatility
        case .moderate: return 0.25      // ±25% volatility
        case .aggressive: return 0.35    // ±35% volatility
        }
    }
}

// MARK: - Projection Settings View

struct ProjectionSettingsView: View {
    @Binding var monthlyContribution: Double
    let onUpdate: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: Constants.Spacing.xl) {
                VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                    Text("월 투자금액")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    HStack {
                        Text("$")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        Slider(value: $monthlyContribution, in: 100...5000, step: 100) {
                            Text("Monthly Investment")
                        }
                        .accentColor(Constants.Colors.accentPrimary)
                        
                        Text("\(Int(monthlyContribution))")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(Constants.Colors.accentPrimary)
                            .frame(width: 60, alignment: .trailing)
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("투자 설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("완료") {
                        onUpdate()
                        dismiss()
                    }
                    .foregroundColor(Constants.Colors.accentPrimary)
                }
            }
        }
    }
}

// MARK: - DateFormatter Extension
extension DateFormatter {
    static let monthYear: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yy"
        return formatter
    }()
}