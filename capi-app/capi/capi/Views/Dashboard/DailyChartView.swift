import SwiftUI
import Charts

struct DailyChartView: View {
    let userTier: SubscriptionTier
    let dailyChartData: DailyChartResponse?
    
    @State private var selectedTimePeriod: ChartTimePeriod = .day
    @State private var chartData = PortfolioChartData.todaySampleData
    @State private var selectedDataPoint: PortfolioChartData?
    @State private var updateTimer: Timer?
    @State private var isRealTimeActive = false
    @State private var lastUpdateTime = Date()
    @State private var animationPhase: Double = 0
    @State private var rippleAnimationPhase: Double = 0
    @State private var currentPointVisible = true
    @State private var interactivePoint: PortfolioChartData?
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.xl) {
            // Time Period Selector
            HStack(spacing: 6) {
                ForEach(ChartTimePeriod.allCases, id: \.self) { period in
                    Button(action: {
                        selectTimePeriod(period)
                    }) {
                        let isSelected = selectedTimePeriod == period
                        let isPro = period.requiresPro && !userTier.isPro
                        
                        Text(period.displayName)
                            .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                            .foregroundColor(isSelected ? Constants.Colors.textPrimary : Constants.Colors.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(isSelected ? Constants.Colors.accentPrimary.opacity(0.1) : Constants.Colors.backgroundSecondary)
                            )
                            .disabled(isPro)
                            .opacity(isPro ? 0.5 : 1.0)
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal)
            .padding(.bottom, Constants.Spacing.md)
            
            // Daily Chart
            Chart(chartData) { dataPoint in
                LineMark(
                    x: .value("Date", dataPoint.date),
                    y: .value("Value", dataPoint.value)
                )
                .foregroundStyle(Constants.Colors.chartLine)
                .lineStyle(StrokeStyle(lineWidth: 2.0))
                .interpolationMethod(.catmullRom)
                
                // Current time point highlight
                if let currentPoint = currentTimePoint {
                    PointMark(
                        x: .value("Date", currentPoint.date),
                        y: .value("Value", currentPoint.value)
                    )
                    .foregroundStyle(Constants.Colors.accentPrimary)
                    .symbolSize(currentPointVisible ? 80 : 60)
                    .opacity(currentPointVisible ? 1.0 : 0.7)
                    .scaleEffect(1.0 + sin(animationPhase) * 0.1)
                    
                    // Ripple effect
                    PointMark(
                        x: .value("Date", currentPoint.date),
                        y: .value("Value", currentPoint.value)
                    )
                    .foregroundStyle(Constants.Colors.accentPrimary.opacity(0.3))
                    .symbolSize(80 + sin(rippleAnimationPhase) * 40)
                    .opacity(0.8 - sin(rippleAnimationPhase) * 0.6)
                }
                
                // Interactive point
                if let interactivePoint = interactivePoint {
                    PointMark(
                        x: .value("Date", interactivePoint.date),
                        y: .value("Value", interactivePoint.value)
                    )
                    .foregroundStyle(Constants.Colors.accentSecondary)
                    .symbolSize(60)
                }
            }
            .frame(height: 280)
            .chartBackground { proxy in
                Rectangle()
                    .fill(Constants.Colors.backgroundSecondary.opacity(0.3))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleChartTouch(at: value.location, in: proxy.plotAreaSize)
                            }
                            .onEnded { _ in
                                withAnimation(.easeOut(duration: 0.3)) {
                                    interactivePoint = nil
                                }
                            }
                    )
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 4)) { value in
                    AxisGridLine()
                        .foregroundStyle(Constants.Colors.border.opacity(0.3))
                    AxisTick()
                        .foregroundStyle(Constants.Colors.textSecondary)
                    AxisValueLabel {
                        if let date = value.as(Date.self) {
                            Text(DateFormatter.hourMinute.string(from: date))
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
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: interactivePoint)
            .glowEffect(color: Constants.Colors.chartGlow, radius: 8)
            .padding(.horizontal)
            
            // Real-time indicator and last update time
            HStack {
                HStack(spacing: Constants.Spacing.xs) {
                    Circle()
                        .fill(isRealTimeActive ? Constants.Colors.success : Constants.Colors.textSecondary)
                        .frame(width: 8, height: 8)
                        .scaleEffect(isRealTimeActive ? (1.0 + sin(animationPhase * 2) * 0.3) : 1.0)
                    
                    Text(isRealTimeActive ? "실시간" : "일시정지")
                        .font(.caption)
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                
                Spacer()
                
                Text(lastUpdateTimeString)
                    .font(.caption)
                    .foregroundColor(Constants.Colors.textSecondary)
            }
            .padding(.horizontal)
        }
        .onAppear {
            loadChartData()
            startUpdateTimer()
            startAnimationTimer()
            startRippleAnimation()
        }
        .onChange(of: dailyChartData) { oldValue, newValue in
            loadChartData()
        }
        .onDisappear {
            stopUpdateTimer()
        }
        .onChange(of: selectedTimePeriod) { _ in
            loadChartData()
        }
    }
    
    // MARK: - Computed Properties
    private var currentTimePoint: PortfolioChartData? {
        let currentHour = Calendar.current.component(.hour, from: Date())
        return chartData.first { dataPoint in
            Calendar.current.component(.hour, from: dataPoint.date) == currentHour
        }
    }
    
    private var lastUpdateTimeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return "마지막 업데이트: \(formatter.string(from: lastUpdateTime))"
    }
    
    // MARK: - Data Loading
    private func loadChartData() {
        guard let dailyChartData = dailyChartData else {
            // Use sample data if no API data available
            chartData = PortfolioChartData.todaySampleData
            return
        }
        
        // Convert API data to chart data
        let convertedData = dailyChartData.snapshots.compactMap { snapshot in
            // Parse time string (HH:MM:SS format)
            let timeFormatter = DateFormatter()
            timeFormatter.dateFormat = "HH:mm:ss"
            
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            
            if let time = timeFormatter.date(from: snapshot.time) {
                let hour = calendar.component(.hour, from: time)
                let minute = calendar.component(.minute, from: time)
                
                let dateWithTime = calendar.date(
                    bySettingHour: hour,
                    minute: minute,
                    second: 0,
                    of: today
                ) ?? today
                
                return PortfolioChartData(
                    date: dateWithTime,
                    value: Double(snapshot.portfolioValue) ?? 0.0
                )
            }
            return nil
        }
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            chartData = convertedData.isEmpty ? PortfolioChartData.todaySampleData : convertedData
        }
        
        print("📊 Loaded daily chart data: \(chartData.count) points")
    }
    
    // MARK: - Timer Functions
    private func startUpdateTimer() {
        stopUpdateTimer()
        
        let interval = userTier.isPro ? selectedTimePeriod.proUpdateInterval : selectedTimePeriod.updateInterval
        isRealTimeActive = interval <= 60 // Consider <= 1min as real-time
        
        updateTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            updateChartData()
        }
    }
    
    private func stopUpdateTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
        isRealTimeActive = false
    }
    
    private func startAnimationTimer() {
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { timer in
            animationPhase += 0.2
            currentPointVisible.toggle()
        }
    }
    
    private func startRippleAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            rippleAnimationPhase += 0.1
        }
    }
    
    private func selectTimePeriod(_ period: ChartTimePeriod) {
        if period.requiresPro && !userTier.isPro {
            // Show upgrade prompt (in real app)
            Constants.Haptics.error()
            return
        }
        
        selectedTimePeriod = period
        Constants.Haptics.light()
    }
    
    private func updateChartData() {
        // For real-time updates, we would call the parent to refresh data
        // This is handled by the parent DashboardView's auto-refresh
        // For now, just update the timestamp
        lastUpdateTime = Date()
    }
    
    private func handleChartTouch(at location: CGPoint, in size: CGSize) {
        // Calculate the relative position (0.0 to 1.0) along the x-axis
        let relativeX = location.x / size.width
        
        // Find the corresponding data point
        let index = Int(relativeX * Double(chartData.count - 1))
        let clampedIndex = max(0, min(index, chartData.count - 1))
        
        withAnimation(.easeOut(duration: 0.2)) {
            interactivePoint = chartData[clampedIndex]
        }
        
        Constants.Haptics.light()
    }
}

// MARK: - DateFormatter Extension
extension DateFormatter {
    static let hourMinute: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}