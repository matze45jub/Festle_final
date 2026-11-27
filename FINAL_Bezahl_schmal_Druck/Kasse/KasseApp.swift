//
//  KasseApp.swift
//  Kasse
//
//  Created by Wundi-iMac2 on 31.03.25.
//


import SwiftUI
import WebKit


@main
struct KasseApp: App {
    let persistenceController = PersistenceController.shared
    
    init() {
           UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = UIColor.gray
       }
    

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
