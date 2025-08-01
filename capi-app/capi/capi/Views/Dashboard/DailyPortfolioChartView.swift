//
//  DailyPortfolioChartView.swift
//  capi
//
//  Created by Claude on 7/31/25.
//

import SwiftUI
import Charts

struct DailyPortfolioChartView: View {
    let chartData: DailyChartResponse
    let userTier: SubscriptionTier
    
    @State private var selectedDataPoint: DailyChartDataPoint?
    @State private var updateTimer: Timer?
    @State private var lastUpdateTime = Date()
    @State private var animationPhase: Double = 0
    @State private var currentPointVisible = true
    
    // Converted chart data points
    private var chartDataPoints: [DailyChartDataPoint] {
        chartData.snapshots.compactMap { point in
            guard let portfolioValue = Double(point.portfolioValue),
                  let dailyChangePercent = Double(point.dailyChangePercent) else {
                return nil
            }
            
            // Parse time (HH:MM format)
            let timeComponents = point.time.split(separator: ":")
            guard timeComponents.count == 2,
                  let hour = Int(timeComponents[0]),
                  let minute = Int(timeComponents[1]) else {
                return nil
            }
            
            // Create date for today at this time
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            let timeDate = calendar.date(byAdding: .hour, value: hour, to: today)
                .flatMap { calendar.date(byAdding: .minute, value: minute, to: $0) } ?? Date()
            
            return DailyChartDataPoint(
                time: timeDate,
                portfolioValue: portfolioValue,
                dailyChangePercent: dailyChangePercent,
                isCurrentTime: point.isCurrentTime
            )
        }
    }
    
    // Current time point for highlighting
    private var currentTimePoint: DailyChartDataPoint? {
        chartDataPoints.first { $0.isCurrentTime }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.lg) {
            // Header with real-time indicator
            HStack {
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    Text("오늘의 포트폴리오")
                        .font(Constants.Typography.headline)
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    HStack(spacing: Constants.Spacing.xs) {
                        Circle()
                            .fill(chartData.isRealTime ? Constants.Colors.primaryGreen : Constants.Colors.textTertiary)
                            .frame(width: 8, height: 8)
                            .scaleEffect(chartData.isRealTime ? 1.0 : 0.8)
                        
                        Text(chartData.isRealTime ? "실시간 업데이트" : "데이터 로딩 중")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Constants.Colors.textSecondary)
                        
                        Spacer()
                        
                        Text("00:00 - 23:59")
                            .font(.system(size: 10))
                            .foregroundColor(Constants.Colors.textTertiary)
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal)
            
            // Chart
            Chart(chartDataPoints) { dataPoint in
                LineMark(
                    x: .value("Time", dataPoint.time),
                    y: .value("Value", dataPoint.portfolioValue)
                )
                .foregroundStyle(Constants.Colors.chartLine)
                .lineStyle(StrokeStyle(lineWidth: 2.0))
                .interpolationMethod(.catmullRom)
                
                // Area under the line
                AreaMark(
                    x: .value("Time", dataPoint.time),
                    y: .value("Value", dataPoint.portfolioValue)
                )
                .foregroundStyle(Constants.Colors.chartArea)
                .interpolationMethod(.catmullRom)
                
                // Current time point highlighting
                if dataPoint.isCurrentTime {
                    // Ripple effect (outer circles)
                    PointMark(
                        x: .value("Time", dataPoint.time),
                        y: .value("Value", dataPoint.portfolioValue)
                    )
                    .foregroundStyle(Constants.Colors.chartGlow.opacity(0.4))
                    .symbolSize(120 + 40 * sin(animationPhase))
                    
                    PointMark(
                        x: .value("Time", dataPoint.time),
                        y: .value("Value", dataPoint.portfolioValue)
                    )
                    .foregroundStyle(Constants.Colors.chartGlow.opacity(0.2))
                    .symbolSize(160 + 60 * sin(animationPhase * 0.8))
                    
                    // Main current time point
                    PointMark(
                        x: .value("Time", dataPoint.time),
                        y: .value("Value", dataPoint.portfolioValue)
                    )
                    .foregroundStyle(Constants.Colors.primaryGreen)
                    .symbolSize(100)
                }
                
                // Selected point
                if let selectedPoint = selectedDataPoint, 
                   selectedPoint.time == dataPoint.time {
                    PointMark(
                        x: .value("Time", dataPoint.time),
                        y: .value("Value", dataPoint.portfolioValue)
                    )
                    .foregroundStyle(Constants.Colors.textPrimary)
                    .symbolSize(80)
                }
            }
            .frame(height: 220)
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                    AxisValueLabel {
                        if let date = value.as(Date.self) {
                            Text(DateFormatter.hourFormatter.string(from: date))
                                .font(.system(size: 10))
                                .foregroundColor(Constants.Colors.textTertiary)
                        }
                    }
                    AxisGridLine()
                        .foregroundStyle(Constants.Colors.textTertiary.opacity(0.2))
                }
            }
            .chartYAxis(.hidden)
            .overlay(
                // Touch overlay for interaction
                GeometryReader { geometry in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            handleChartTouch(at: location, in: geometry.size)
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    handleChartTouch(at: value.location, in: geometry.size)
                                }
                                .onEnded { _ in
                                    withAnimation(.spring()) {
                                        selectedDataPoint = nil
                                    }
                                }
                        )
                }
            )
            .glowEffect(color: Constants.Colors.chartGlow, radius: 8)
            .padding(.horizontal)
            
            // Data point info
            if let selectedPoint = selectedDataPoint {
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    Text("시간: \(DateFormatter.timeFormatter.string(from: selectedPoint.time))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Constants.Colors.textSecondary)
                    
                    Text("포트폴리오 가치: $\(selectedPoint.portfolioValue.formatted(.number.precision(.fractionLength(2))))")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    let changeColor = selectedPoint.dailyChangePercent >= 0 ? Constants.Colors.primaryGreen : Constants.Colors.primaryRed
                    let changeSign = selectedPoint.dailyChangePercent >= 0 ? "+" : ""
                    
                    Text("일일 변동: \(changeSign)\(selectedPoint.dailyChangePercent.formatted(.number.precision(.fractionLength(2))))%")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(changeColor)
                }
                .padding(.horizontal)
            } else if let currentPoint = currentTimePoint {
                VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                    Text("현재 시간: \(DateFormatter.timeFormatter.string(from: currentPoint.time))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Constants.Colors.textSecondary)
                    
                    Text("현재 가치: $\(currentPoint.portfolioValue.formatted(.number.precision(.fractionLength(2))))")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    let changeColor = currentPoint.dailyChangePercent >= 0 ? Constants.Colors.primaryGreen : Constants.Colors.primaryRed
                    let changeSign = currentPoint.dailyChangePercent >= 0 ? "+" : ""
                    
                    Text("오늘 변동: \(changeSign)\(currentPoint.dailyChangePercent.formatted(.number.precision(.fractionLength(2))))%")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(changeColor)
                }
                .padding(.horizontal)
            }
        }
        .onAppear {
            startAnimationTimer()
        }
        .onDisappear {
            stopAnimationTimer()
        }
    }
    
    private func handleChartTouch(at location: CGPoint, in size: CGSize) {
        // Calculate the relative position along x-axis
        let relativeX = location.x / size.width
        let clampedX = max(0.0, min(1.0, relativeX))
        
        // Find corresponding data point
        let dataIndex = Int(clampedX * Double(chartDataPoints.count - 1))
        let validIndex = max(0, min(chartDataPoints.count - 1, dataIndex))
        
        if validIndex < chartDataPoints.count {
            let targetPoint = chartDataPoints[validIndex]
            
            withAnimation(.spring()) {
                selectedDataPoint = targetPoint
            }
            
            Constants.Haptics.light()
        }
    }
    
    private func startAnimationTimer() {
        updateTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            animationPhase += 0.1
        }
    }
    
    private func stopAnimationTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }
}

// MARK: - Data Models
struct DailyChartDataPoint: Identifiable, Equatable {
    let id = UUID()
    let time: Date
    let portfolioValue: Double
    let dailyChangePercent: Double
    let isCurrentTime: Bool
    
    static func == (lhs: DailyChartDataPoint, rhs: DailyChartDataPoint) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - Extensions
extension DateFormatter {
    static let hourFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
    
    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

#Preview {
    // Mock data for preview
    let mockChartData = DailyChartResponse(
        userId: "test-user",
        date: "2025-07-31",
        snapshots: [
            DailyChartPoint(
                time: "09:00",
                portfolioValue: "10000.00",
                profitLossPercent: "0.00",
                dailyChange: "0.00",
                dailyChangePercent: "0.00",
                isCurrentTime: false
            ),
            DailyChartPoint(
                time: "12:00",
                portfolioValue: "10250.00",
                profitLossPercent: "2.50",
                dailyChange: "250.00",
                dailyChangePercent: "2.50",
                isCurrentTime: false
            ),
            DailyChartPoint(
                time: "15:30",
                portfolioValue: "10150.00",
                profitLossPercent: "1.50",
                dailyChange: "150.00",
                dailyChangePercent: "1.50",
                isCurrentTime: true
            )
        ],
        currentTime: "15:30",
        isRealTime: true
    )
    
    DailyPortfolioChartView(chartData: mockChartData, userTier: .free)
        .background(Constants.Colors.backgroundPrimary)
}