//
//  sumorcApp.swift
//  sumorc
//
//  Created by usr on 04/11/25.
//

import SwiftUI
import CoreData

@main
struct sumorcApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
