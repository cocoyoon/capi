//
//  AddAssetFromSearchView.swift
//  capi
//
//  Created by Claude on 7/30/25.
//

import SwiftUI

struct AddAssetFromSearchView: View {
    let asset: AssetInfo
    @State private var quantity = ""
    @State private var averagePrice = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authService: AuthenticationService
    private let apiService = APIService.shared
    
    private var isFormValid: Bool {
        guard !quantity.isEmpty,
              !averagePrice.isEmpty else {
            return false
        }
        
        guard let quantityDouble = Double(quantity),
              let priceDouble = Double(averagePrice) else {
            return false
        }
        
        return quantityDouble > 0 && priceDouble > 0
    }
    
    private var totalInvestment: Double {
        guard let quantityDouble = Double(quantity),
              let priceDouble = Double(averagePrice) else {
            return 0
        }
        
        return quantityDouble * priceDouble
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Constants.Spacing.xl) {
                    // Asset Header
                    AssetHeaderView(asset: asset)
                    
                    // Investment Form
                    InvestmentFormView(
                        quantity: $quantity,
                        averagePrice: $averagePrice,
                        totalInvestment: totalInvestment
                    )
                    
                    // Success Message
                    if let successMessage = successMessage {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(Constants.Colors.primaryGreen)
                            
                            Text(successMessage)
                                .font(Constants.Typography.callout)
                                .foregroundColor(Constants.Colors.primaryGreen)
                            
                            Spacer()
                        }
                        .padding()
                        .background(Constants.Colors.primaryGreen.opacity(0.1))
                        .cornerRadius(Constants.CornerRadius.medium)
                        .padding(.horizontal)
                    }
                    
                    // Error Message
                    if let errorMessage = errorMessage {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(Constants.Colors.primaryRed)
                            
                            Text(errorMessage)
                                .font(Constants.Typography.callout)
                                .foregroundColor(Constants.Colors.primaryRed)
                            
                            Spacer()
                        }
                        .padding()
                        .background(Constants.Colors.primaryRed.opacity(0.1))
                        .cornerRadius(Constants.CornerRadius.medium)
                        .padding(.horizontal)
                    }
                    
                    // Add to Portfolio Button
                    Button(action: {
                        Task {
                            await addAssetToPortfolio()
                        }
                    }) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.white)
                            } else {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            
                            Text(isLoading ? "추가 중..." : "포트폴리오에 추가")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            isFormValid && !isLoading ? 
                            Constants.Colors.primaryGreen : 
                            Constants.Colors.textTertiary
                        )
                        .cornerRadius(12)
                        .animation(.easeInOut(duration: 0.2), value: isFormValid)
                    }
                    .disabled(!isFormValid || isLoading)
                    .padding(.horizontal)
                    .padding(.top, Constants.Spacing.md)
                    
                    Spacer(minLength: 50)
                }
                .padding(.vertical)
            }
            .background(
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("취소") {
                        dismiss()
                    }
                    .foregroundColor(Constants.Colors.textPrimary)
                }
                
                ToolbarItem(placement: .principal) {
                    Text("자산 추가")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                }
            }
        }
    }
    
    private func addAssetToPortfolio() async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        do {
            // Validate input
            guard let quantityDecimal = Decimal(string: quantity),
                  let priceDecimal = Decimal(string: averagePrice),
                  quantityDecimal > 0,
                  priceDecimal > 0 else {
                throw AssetAddValidationError.invalidInput
            }
            
            // Create request matching backend AddAssetRequest structure
            let request = AddAssetToPortfolioRequest(
                ticker: asset.base,
                name: asset.description.isEmpty ? asset.base : asset.description,
                quantity: quantityDecimal,
                averagePrice: priceDecimal
            )
            
            print("🔄 Adding asset to portfolio:")
            print("Asset: \(asset.base) (\(asset.displaySymbol))")
            print("Quantity: \(quantityDecimal)")
            print("Average Price: $\(priceDecimal)")
            print("Total Investment: $\(totalInvestment)")
            
            // Call API using current authenticated user
            let response = try await apiService.addAssetToCurrentUserPortfolio(request: request)
            
            print("✅ Asset added successfully: \(response.message)")
            
            await MainActor.run {
                successMessage = "자산이 성공적으로 추가되었습니다!"
                Constants.Haptics.success()
            }
            
            // Wait a moment to show success message, then dismiss
            try await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 seconds
            
            await MainActor.run {
                dismiss()
            }
            
        } catch {
            await MainActor.run {
                errorMessage = "자산 추가에 실패했습니다: \(error.localizedDescription)"
                Constants.Haptics.error()
                print("❌ Failed to add asset: \(error)")
            }
        }
        
        await MainActor.run {
            isLoading = false
        }
    }
}

// MARK: - Asset Header View
struct AssetHeaderView: View {
    let asset: AssetInfo
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.lg) {
            // Asset Info
            HStack(spacing: Constants.Spacing.md) {
                // Asset Icon
                Circle()
                    .fill(Constants.Colors.primaryGreen.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay(
                        Text(String(asset.base.prefix(2)).uppercased())
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Constants.Colors.primaryGreen)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(asset.base)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(Constants.Colors.textPrimary)
                    
                    Text(asset.description.isEmpty ? asset.displaySymbol : asset.description)
                        .font(.system(size: 16))
                        .foregroundColor(Constants.Colors.textSecondary)
                        .lineLimit(2)
                    
                    HStack {
                        Text(asset.assetType)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Constants.Colors.textTertiary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Constants.Colors.textTertiary.opacity(0.2))
                            )
                        
                        Text(asset.displaySymbol)
                            .font(.system(size: 12))
                            .foregroundColor(Constants.Colors.textTertiary)
                    }
                }
                
                Spacer()
            }
            
            // Pyth Network Badge
            HStack {
                Image(systemName: "network")
                    .font(.system(size: 12))
                    .foregroundColor(Constants.Colors.primaryGreen)
                
                Text("Pyth Network에서 실시간 가격 제공")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Constants.Colors.primaryGreen)
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Constants.Colors.primaryGreen.opacity(0.1))
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Constants.Colors.textPrimary.opacity(0.05))
        )
        .padding(.horizontal)
    }
}

// MARK: - Investment Form View
struct InvestmentFormView: View {
    @Binding var quantity: String
    @Binding var averagePrice: String
    let totalInvestment: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.lg) {
            Text("투자 정보 입력")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(Constants.Colors.textPrimary)
                .padding(.horizontal)
            
            VStack(spacing: Constants.Spacing.md) {
                // Quantity Input
                VStack(alignment: .leading, spacing: Constants.Spacing.sm) {
                    Text("수량")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Constants.Colors.textSecondary)
                    
                    TextField("0", text: $quantity)
                        .font(.system(size: 16))
                        .foregroundColor(Constants.Colors.textPrimary)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Constants.Colors.textPrimary.opacity(0.1))
                        )
                        .keyboardType(.decimalPad)
                }
                
                // Average Price Input
                VStack(alignment: .leading, spacing: Constants.Spacing.sm) {
                    Text("평단가 (USD)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Constants.Colors.textSecondary)
                    
                    TextField("0.00", text: $averagePrice)
                        .font(.system(size: 16))
                        .foregroundColor(Constants.Colors.textPrimary)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Constants.Colors.textPrimary.opacity(0.1))
                        )
                        .keyboardType(.decimalPad)
                }
                
                // Total Investment Display
                if totalInvestment > 0 {
                    VStack(alignment: .leading, spacing: Constants.Spacing.sm) {
                        Text("총 투자금")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Constants.Colors.textSecondary)
                        
                        HStack {
                            Text("$\(totalInvestment, specifier: "%.2f")")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(Constants.Colors.primaryGreen)
                            
                            Spacer()
                            
                            Text("USD")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Constants.Colors.textTertiary)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Constants.Colors.primaryGreen.opacity(0.1))
                        )
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: totalInvestment)
                }
            }
            .padding(.horizontal)
        }
    }
}

enum AssetAddValidationError: Error, LocalizedError {
    case invalidInput
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "수량과 가격을 올바르게 입력해주세요."
        case .networkError:
            return "네트워크 오류가 발생했습니다."
        }
    }
}

#Preview("Add Bitcoin") {
    AddAssetFromSearchView(asset: AssetInfo(
        priceFeedId: "e62df6c8b4c85fe1a67db44dc12de5db330f7ac66b72dc658afedf0f4a415b43",
        symbol: "Crypto.BTC/USD",
        base: "BTC",
        quoteCurrency: "USD",
        assetType: "Crypto",
        description: "Bitcoin",
        displaySymbol: "BTC/USD"
    ))
}

#Preview("Add Apple Stock") {
    AddAssetFromSearchView(asset: AssetInfo(
        priceFeedId: "49f6b65cb1de6b10eaf75e7c03ca029c306d0357e91b5311b8230c0c0e5d43b7",
        symbol: "Equity.US.AAPL/USD",
        base: "AAPL",
        quoteCurrency: "USD",
        assetType: "Equity",
        description: "Apple Inc.",
        displaySymbol: "AAPL/USD"
    ))
}