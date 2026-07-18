//
//  DNSToolkitApp.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

import SwiftUI

@main
struct DNSToolkitApp: App {
    var body: some Scene {
        WindowGroup {
            ZStack {
                // Global glassy gradient background
                GlassBackground()

                ContentView()
            }
        }
    }
}
