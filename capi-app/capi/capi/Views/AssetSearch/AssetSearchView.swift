//
//  AssetSearchView.swift
//  capi
//
//  Created by Claude on 7/30/25.
//

import SwiftUI

struct AssetSearchView: View {
    @State private var searchText = ""
    @State private var searchResults: [AssetInfo] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedAsset: AssetInfo?
    @State private var showingAssetDetail = false
    @State private var showingAddAsset = false
    
    @Environment(\.dismiss) private var dismiss
    private let apiService = APIService.shared
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search Header
                SearchHeaderView(searchText: $searchText, onSearch: performSearch)
                    .padding()
                
                if isLoading {
                    // Loading State
                    VStack(spacing: Constants.Spacing.lg) {
                        ProgressView()
                            .scaleEffect(1.2)
                            .tint(Constants.Colors.primaryGreen)
                        
                        Text("Pyth Network에서 자산 검색 중...")
                            .font(Constants.Typography.body)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                } else if let errorMessage = errorMessage {
                    // Error State
                    VStack(spacing: Constants.Spacing.md) {
                        Image(systemName: "magnifyingglass.circle")
                            .font(.system(size: 48))
                            .foregroundColor(Constants.Colors.textTertiary)
                        
                        Text(errorMessage)
                            .font(Constants.Typography.body)
                            .foregroundColor(Constants.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Button("다시 검색") {
                            performSearch()
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Constants.Colors.primaryGreen)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                } else if searchResults.isEmpty && !searchText.isEmpty {
                    // No Results State
                    VStack(spacing: Constants.Spacing.md) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(Constants.Colors.textTertiary)
                        
                        Text("'\(searchText)'에 대한 검색 결과가 없습니다")
                            .font(Constants.Typography.headline)
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        Text("다른 키워드로 검색해보세요")
                            .font(Constants.Typography.body)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                } else if searchText.isEmpty {
                    // Empty State - Show popular assets
                    PopularAssetsView(onSelectAsset: { asset in
                        selectedAsset = asset
                        showingAssetDetail = true
                    })
                    
                } else {
                    // Search Results
                    ScrollView {
                        LazyVStack(spacing: Constants.Spacing.sm) {
                            ForEach(searchResults, id: \.priceFeedId) { asset in
                                AssetSearchResultView(asset: asset) {
                                    selectedAsset = asset
                                    showingAssetDetail = true
                                }
                            }
                        }
                        .padding()
                    }
                }
                
                Spacer()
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
                    Text("자산 검색")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Constants.Colors.textPrimary)
                }
            }
        }
        .sheet(isPresented: $showingAssetDetail) {
            if let asset = selectedAsset {
                AssetSearchDetailView(asset: asset) {
                    // When user taps "Add to Portfolio" in detail view
                    showingAssetDetail = false
                    showingAddAsset = true
                }
            }
        }
        .sheet(isPresented: $showingAddAsset) {
            if let asset = selectedAsset {
                AddAssetFromSearchView(asset: asset)
            }
        }
    }
    
    private func performSearch() {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            searchResults = []
            return
        }
        
        Task {
            await searchAssets(query: searchText)
        }
    }
    
    @MainActor
    private func searchAssets(query: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await apiService.searchAssets(query: query, limit: 50)
            searchResults = response.assets
            
            print("✅ Found \(response.totalCount) assets for '\(response.query)'")
            print("📊 Returned \(response.assets.count) assets in response")
            
        } catch {
            errorMessage = "검색 중 오류가 발생했습니다: \(error.localizedDescription)"
            searchResults = []
            
            print("❌ Asset search failed: \(error)")
        }
        
        isLoading = false
    }
}

// MARK: - Search Header
struct SearchHeaderView: View {
    @Binding var searchText: String
    let onSearch: () -> Void
    
    var body: some View {
        HStack(spacing: Constants.Spacing.md) {
            HStack(spacing: Constants.Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(Constants.Colors.textTertiary)
                    .font(.system(size: 16))
                
                TextField("NVIDIA, BTC, AAPL 등을 검색하세요", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
                    .foregroundColor(Constants.Colors.textPrimary)
                    .font(Constants.Typography.body)
                    .onSubmit {
                        onSearch()
                    }
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                        onSearch()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(Constants.Colors.textTertiary)
                            .font(.system(size: 16))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Constants.Colors.textPrimary.opacity(0.1))
            )
            
            Button("검색") {
                onSearch()
                Constants.Haptics.light()
            }
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(Constants.Colors.primaryGreen)
            .disabled(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .onChange(of: searchText) { newValue in
            // Auto-search with debounce would be implemented here
            if newValue.count >= 2 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    if searchText == newValue {
                        onSearch()
                    }
                }
            }
        }
    }
}

// MARK: - Asset Search Result
struct AssetSearchResultView: View {
    let asset: AssetInfo
    let onTap: () -> Void
    
    var body: some View {
        Button(action: {
            onTap()
            Constants.Haptics.light()
        }) {
            HStack(spacing: Constants.Spacing.md) {
                // Asset Icon (placeholder)
                Circle()
                    .fill(Constants.Colors.primaryGreen.opacity(0.2))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Text(String(asset.base.prefix(2)).uppercased())
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Constants.Colors.primaryGreen)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(asset.base)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Constants.Colors.textPrimary)
                        
                        Spacer()
                        
                        Text(asset.assetType)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Constants.Colors.textTertiary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Constants.Colors.textTertiary.opacity(0.2))
                            )
                    }
                    
                    Text(asset.description.isEmpty ? asset.displaySymbol : asset.description)
                        .font(.system(size: 14))
                        .foregroundColor(Constants.Colors.textSecondary)
                        .lineLimit(1)
                    
                    Text(asset.displaySymbol)
                        .font(.system(size: 12))
                        .foregroundColor(Constants.Colors.textTertiary)
                }
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Constants.Colors.textTertiary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Constants.Colors.textPrimary.opacity(0.05))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Popular Assets
struct PopularAssetsView: View {
    let onSelectAsset: (AssetInfo) -> Void
    
    private let popularAssets = [
        ("BTC", "Bitcoin", "Crypto"),
        ("ETH", "Ethereum", "Crypto"),
        ("AAPL", "Apple Inc.", "Equity"),
        ("TSLA", "Tesla Inc.", "Equity"),
        ("NVDA", "NVIDIA Corporation", "Equity"),
        ("SOL", "Solana", "Crypto")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.lg) {
            VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                HStack {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 20))
                        .foregroundColor(Constants.Colors.primaryGreen)
                    
                    Text("인기 자산")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(Constants.Colors.textPrimary)
                }
                
                Text("600개 이상의 Pyth Network 자산에서 검색하세요")
                    .font(.system(size: 14))
                    .foregroundColor(Constants.Colors.textSecondary)
            }
            .padding(.horizontal)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Constants.Spacing.sm), count: 2), 
                     spacing: Constants.Spacing.md) {
                ForEach(popularAssets, id: \.0) { symbol, name, type in
                    PopularAssetCard(symbol: symbol, name: name, type: type) {
                        // Create mock AssetInfo for popular assets
                        let mockAsset = AssetInfo(
                            priceFeedId: "mock-\(symbol.lowercased())",
                            symbol: "\(type).\(symbol)/USD",
                            base: symbol,
                            quoteCurrency: "USD",
                            assetType: type,
                            description: name,
                            displaySymbol: "\(symbol)/USD"
                        )
                        onSelectAsset(mockAsset)
                    }
                }
            }
            .padding(.horizontal)
            
            Spacer()
        }
        .padding(.top, Constants.Spacing.xl)
    }
}

// MARK: - Popular Asset Card
struct PopularAssetCard: View {
    let symbol: String
    let name: String
    let type: String
    let onTap: () -> Void
    
    var body: some View {
        Button(action: {
            onTap()
            Constants.Haptics.light()
        }) {
            VStack(alignment: .leading, spacing: Constants.Spacing.sm) {
                HStack {
                    Circle()
                        .fill(Constants.Colors.primaryGreen.opacity(0.2))
                        .frame(width: 32, height: 32)
                        .overlay(
                            Text(String(symbol.prefix(2)))
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Constants.Colors.primaryGreen)
                        )
                    
                    Spacer()
                    
                    Text(type)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Constants.Colors.textTertiary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Constants.Colors.textTertiary.opacity(0.2))
                        )
                }
                
                Text(symbol)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Constants.Colors.textPrimary)
                
                Text(name)
                    .font(.system(size: 12))
                    .foregroundColor(Constants.Colors.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Constants.Colors.textPrimary.opacity(0.05))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Asset Search Detail View
struct AssetSearchDetailView: View {
    let asset: AssetInfo
    let onAddToPortfolio: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: Constants.Spacing.lg) {
                // Asset Header
                HStack(spacing: Constants.Spacing.md) {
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
                        
                        Text(asset.description)
                            .font(.system(size: 16))
                            .foregroundColor(Constants.Colors.textSecondary)
                        
                        Text(asset.displaySymbol)
                            .font(.system(size: 14))
                            .foregroundColor(Constants.Colors.textTertiary)
                    }
                    
                    Spacer()
                }
                
                // Asset Details
                VStack(alignment: .leading, spacing: Constants.Spacing.md) {
                    DetailRow(title: "Asset Type", value: asset.assetType)
                    DetailRow(title: "Quote Currency", value: asset.quoteCurrency)
                    DetailRow(title: "Symbol", value: asset.symbol)
                    DetailRow(title: "Price Feed ID", value: String(asset.priceFeedId.prefix(16)) + "...")
                }
                
                Spacer()
                
                // Add to Portfolio Button
                Button(action: {
                    Constants.Haptics.light()
                    onAddToPortfolio()
                }) {
                    Text("포트폴리오에 추가")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Constants.Colors.primaryGreen)
                        .cornerRadius(12)
                }
            }
            .padding()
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("완료") {
                        dismiss()
                    }
                    .foregroundColor(Constants.Colors.textPrimary)
                }
            }
        }
    }
}

// MARK: - Detail Row
struct DetailRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Constants.Colors.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 14))
                .foregroundColor(Constants.Colors.textPrimary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Constants.Colors.textPrimary.opacity(0.05))
        )
    }
}

#Preview {
    AssetSearchView()
}