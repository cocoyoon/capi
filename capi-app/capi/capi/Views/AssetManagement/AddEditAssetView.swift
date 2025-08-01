//
//  AddEditAssetView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct AddEditAssetView: View {
    let asset: AssetWithPrice? // nil for adding new asset
    
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var ticker = ""
    @State private var selectedAssetType = AssetType.defaultTypes[0]
    @State private var quantity = ""
    @State private var averagePrice = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    private var isEditing: Bool {
        asset != nil
    }
    
    private var navigationTitle: String {
        isEditing ? "자산 편집" : "자산 추가"
    }
    
    private var isFormValid: Bool {
        // Check if fields are not empty
        guard !name.isEmpty,
              !ticker.isEmpty,
              !quantity.isEmpty,
              !averagePrice.isEmpty else {
            return false
        }
        
        // Check if quantity and price are valid numbers
        guard let quantityDouble = Double(quantity),
              let priceDouble = Double(averagePrice) else {
            return false
        }
        
        // Check if values are positive
        return quantityDouble > 0 && priceDouble > 0
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Constants.Spacing.xl) {
                    // Asset Type Section
                    VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                        Text("자산 유형")
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textPrimary)
                            .padding(.horizontal)
                        
                        VStack(spacing: Constants.Spacing.sm) {
                            ForEach(AssetType.defaultTypes, id: \.id) { type in
                                Button(action: {
                                    selectedAssetType = type
                                    Constants.Haptics.light()
                                }) {
                                    HStack(spacing: Constants.Spacing.md) {
                                        Image(systemName: iconForAssetType(type))
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundColor(selectedAssetType.id == type.id ? Constants.Colors.primaryGreen : Constants.Colors.textSecondary)
                                            .frame(width: 30)
                                        
                                        Text(type.name)
                                            .font(Constants.Typography.callout)
                                            .foregroundColor(selectedAssetType.id == type.id ? Constants.Colors.textPrimary : Constants.Colors.textSecondary)
                                        
                                        Spacer()
                                        
                                        if selectedAssetType.id == type.id {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 20, weight: .semibold))
                                                .foregroundColor(Constants.Colors.primaryGreen)
                                        }
                                    }
                                    .padding(.horizontal)
                                    .padding(.vertical, Constants.Spacing.md)
                                    .background(selectedAssetType.id == type.id ? Constants.Colors.primaryGreen.opacity(0.1) : Color.clear)
                                    .cornerRadius(Constants.CornerRadius.medium)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal)
                    }
                
                    // Asset Info Section
                    VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                        Text("자산 정보")
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textPrimary)
                            .padding(.horizontal)
                        
                        VStack(spacing: Constants.Spacing.md) {
                            CustomTextField(
                                title: "자산명",
                                placeholder: "예: Apple Inc.",
                                text: $name
                            )
                            
                            CustomTextField(
                                title: "티커",
                                placeholder: "예: AAPL",
                                text: $ticker
                            )
                            .onChange(of: ticker) {
                                ticker = ticker.formattedTicker
                            }
                        }
                        .padding(.horizontal)
                    }
                
                    // Investment Info Section
                    VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                        Text("투자 정보")
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textPrimary)
                            .padding(.horizontal)
                        
                        VStack(spacing: Constants.Spacing.md) {
                            CustomTextField(
                                title: "수량",
                                placeholder: "0",
                                text: $quantity
                            )
                            .keyboardType(.decimalPad)
                            
                            CustomTextField(
                                title: "평단가 ($)",
                                placeholder: "0.00",
                                text: $averagePrice
                            )
                            .keyboardType(.decimalPad)
                            
                            // Total Investment Display
                            if let quantityDouble = Double(quantity),
                               let priceDouble = Double(averagePrice),
                               quantityDouble > 0 && priceDouble > 0 {
                                let totalInvestment = quantityDouble * priceDouble
                                HStack {
                                    Text("총 투자금:")
                                        .font(Constants.Typography.callout)
                                        .foregroundColor(Constants.Colors.textSecondary)
                                    
                                    Spacer()
                                    
                                    Text(Decimal(totalInvestment).currencyString)
                                        .font(Constants.Typography.callout)
                                        .fontWeight(.semibold)
                                        .foregroundColor(Constants.Colors.primaryGreen)
                                }
                                .padding(.horizontal)
                                .padding(.vertical, Constants.Spacing.sm)
                                .background(Constants.Colors.primaryGreen.opacity(0.1))
                                .cornerRadius(Constants.CornerRadius.medium)
                            }
                        }
                        .padding(.horizontal)
                    }
                
                    // Error Section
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
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Constants.Colors.backgroundPrimary, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("취소") {
                        dismiss()
                    }
                    .foregroundColor(Constants.Colors.textSecondary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isEditing ? "저장" : "추가") {
                        Task {
                            await saveAsset()
                        }
                    }
                    .disabled(!isFormValid || isLoading)
                    .foregroundColor(isFormValid && !isLoading ? Constants.Colors.primaryGreen : Constants.Colors.textTertiary)
                    .fontWeight(.semibold)
                }
            }
            .loadingOverlay(isLoading)
        }
        .onAppear {
            populateFields()
        }
    }
    
    private func populateFields() {
        if let asset = asset {
            name = asset.name
            ticker = asset.ticker
            quantity = asset.quantity.formatted(.number.precision(.fractionLength(0...8)))
            averagePrice = asset.averagePrice.formatted(.number.precision(.fractionLength(0...8)))
            // Set asset type based on existing asset (simplified)
            selectedAssetType = AssetType.defaultTypes.first { $0.category == "stock" } ?? AssetType.defaultTypes[0]
        }
    }
    
    private func saveAsset() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // Validate input
            guard let quantityDecimal = Decimal(string: quantity),
                  let priceDecimal = Decimal(string: averagePrice),
                  quantityDecimal > 0,
                  priceDecimal > 0 else {
                throw ValidationError.invalidInput
            }
            
            // Create request
            let request = CreateAssetRequest(
                name: name,
                ticker: ticker.formattedTicker,
                quantity: quantityDecimal,
                averagePrice: priceDecimal
            )
            
            // Call API (mock implementation)
            if isEditing {
                // Update existing asset
                let _: AssetWithPrice = try await APIService.shared.put("/portfolio/assets/\(asset!.id)", body: request, responseType: AssetWithPrice.self)
            } else {
                // Create new asset
                let _: AssetWithPrice = try await APIService.shared.post("/portfolio/assets", body: request, responseType: AssetWithPrice.self)
            }
            
            // Success
            Constants.Haptics.success()
            dismiss()
            
        } catch {
            errorMessage = error.localizedDescription
            Constants.Haptics.error()
        }
        
        isLoading = false
    }
    
    private func iconForAssetType(_ type: AssetType) -> String {
        switch type.category {
        case "stock":
            return Constants.Images.stock
        case "crypto":
            return Constants.Images.crypto
        default:
            return Constants.Images.custom
        }
    }
}

enum ValidationError: Error, LocalizedError {
    case invalidInput
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "입력값이 올바르지 않습니다. 수량과 가격을 확인해주세요."
        case .networkError:
            return "네트워크 오류가 발생했습니다. 다시 시도해주세요."
        }
    }
}

#Preview("Add Asset") {
    AddEditAssetView(asset: nil)
}

#Preview("Edit Asset") {
    AddEditAssetView(asset: Portfolio.sample.assets[0])
}
