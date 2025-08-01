//
//  capiApp.swift
//  capi
//
//  Created by Raf  on 7/29/25.
//

import SwiftUI

@main
struct capiApp: App {
    @StateObject private var authService = AuthenticationService()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .preferredColorScheme(.dark) // Robinhood style defaults to dark
        }
    }
}
