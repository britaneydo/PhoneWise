//
//  PhoneWiseApp.swift
//  PhoneWise
//
//  Created by Britaney Do on 11/07/26.
//

import SwiftUI

@main
struct PhoneWiseApp: App {
    @State private var store = PhoneHistoryStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
        }
    }
}
