//
//  AssetRowView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct AssetRowView: View {
    let asset: AssetWithPrice
    @State private var showingDetail = false
    
    var body: some View {
        Button(action: {
            showingDetail = true
            Constants.Haptics.light()
        }) {
            HStack(spacing: Constants.Spacing.md) {
                // Token Icon
                tokenIcon(for: asset)
                    .frame(width: 44, height: 44)
                
                // Asset Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(asset.name)
                        .font(Constants.Typography.headline)
                        .foregroundColor(Constants.Colors.textPrimary)
                        .lineLimit(1)
                    
                    Text("\(asset.quantity.formatted(.number.precision(.fractionLength(0...4)))) \(asset.ticker)")
                        .font(Constants.Typography.callout)
                        .foregroundColor(Constants.Colors.textSecondary)
                }
                
                Spacer()
                
                // Price Info
                VStack(alignment: .trailing, spacing: 4) {
                    Text(asset.totalValue.currencyString)
                        .font(Constants.Typography.headline)
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    HStack(spacing: 4) {
                        Text(asset.formattedProfitLossPercent)
                            .font(Constants.Typography.callout)
                            .foregroundColor(asset.changeColor)
                        
                        Image(systemName: asset.isProfit ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(asset.changeColor)
                    }
                }
            }
            .padding(.horizontal, 0)
            .padding(.vertical, Constants.Spacing.md)
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showingDetail) {
            AssetRowDetailView(asset: asset)
        }
    }
    
    // MARK: - Token Icon Helper
    @ViewBuilder
    private func tokenIcon(for asset: AssetWithPrice) -> some View {
        let iconName = getIconName(for: asset.ticker)
        let iconColor = getIconColor(for: asset.ticker)
        
        Circle()
            .fill(iconColor.opacity(0.2))
            .overlay(
                Image(systemName: iconName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(iconColor)
            )
            .shadow(color: iconColor.opacity(0.3), radius: 4, x: 0, y: 2)
    }
    
    private func getIconName(for ticker: String) -> String {
        switch ticker.uppercased() {
        case "BTC", "BITCOIN":
            return "bitcoinsign.circle.fill"
        case "ETH", "ETHEREUM":
            return "diamond.fill"
        case "USDC", "USDT":
            return "dollarsign.circle.fill"
        case "AAPL":
            return "applelogo"
        case "TSLA":
            return "bolt.fill"
        case "MSFT":
            return "square.fill"
        case "GOOGL", "GOOG":
            return "magnifyingglass.circle.fill"
        case "AMZN":
            return "cart.fill"
        default:
            return "building.columns.fill"
        }
    }
    
    private func getIconColor(for ticker: String) -> Color {
        switch ticker.uppercased() {
        case "BTC", "BITCOIN":
            return Color.orange
        case "ETH", "ETHEREUM":
            return Color.blue
        case "USDC", "USDT":
            return Constants.Colors.primaryGreen
        case "AAPL":
            return Color.gray
        case "TSLA":
            return Color.red
        case "MSFT":
            return Color.blue
        case "GOOGL", "GOOG":
            return Color.red
        case "AMZN":
            return Color.orange
        default:
            return Constants.Colors.textSecondary
        }
    }
}

// MARK: - Asset Detail View (Modal)
struct AssetRowDetailView: View {
    let asset: AssetWithPrice
    @Environment(\.dismiss) private var dismiss
    @State private var showingEditAsset = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Constants.Spacing.lg) {
                    // Asset Header
                    VStack(spacing: Constants.Spacing.sm) {
                        Circle()
                            .fill(Constants.Colors.primaryGreen.opacity(0.2))
                            .frame(width: 80, height: 80)
                            .overlay(
                                Text(String(asset.ticker.prefix(2)))
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(Constants.Colors.primaryGreen)
                            )
                        
                        Text(asset.name)
                            .font(Constants.Typography.title2)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        Text(asset.ticker)
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                    .padding(.top, Constants.Spacing.lg)
                    
                    // Current Value
                    VStack(spacing: Constants.Spacing.xs) {
                        Text(asset.totalValue.currencyString)
                            .font(Constants.Typography.portfolioValue)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        HStack(spacing: Constants.Spacing.xs) {
                            Text(asset.formattedProfitLoss)
                            Text("(\(asset.formattedProfitLossPercent))")
                        }
                        .font(Constants.Typography.portfolioChange)
                        .foregroundColor(asset.changeColor)
                    }
                    
                    // Asset Stats
                    VStack(spacing: Constants.Spacing.md) {
                        AssetStatRow(title: "보유 수량", value: "\(asset.quantity.formatted(.number.precision(.fractionLength(0...4))))")
                        AssetStatRow(title: "평단가", value: asset.averagePrice.currencyString)
                        AssetStatRow(title: "현재가", value: asset.currentPrice.currencyString)
                        AssetStatRow(title: "총 투자금", value: (asset.averagePrice * asset.quantity).currencyString)
                    }
                    .cardStyle()
                    .padding(.horizontal)
                    
                    Spacer()
                }
            }
            .background(Constants.Colors.backgroundPrimary)
            .navigationTitle("자산 상세")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("닫기") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("편집") {
                        showingEditAsset = true
                    }
                    .foregroundColor(Constants.Colors.primaryGreen)
                }
            }
        }
        .sheet(isPresented: $showingEditAsset) {
            // Pass the asset for editing
            AddEditAssetView(asset: asset)
        }
    }
}

// MARK: - Asset Stat Row
struct AssetStatRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(Constants.Typography.callout)
                .foregroundColor(Constants.Colors.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(Constants.Typography.callout)
                .foregroundColor(Constants.Colors.textPrimary)
                .fontWeight(.medium)
        }
        .padding(.horizontal, Constants.Spacing.md)
        .padding(.vertical, Constants.Spacing.sm)
    }
}

#Preview {
    AssetRowView(asset: Portfolio.sample.assets[0])
}