//
//  ContentView.swift
//  WhiteHood Bench 100
//
//  Created by Natalia D on 01.12.2023.
//

import SwiftUI
import CoreData

struct ContentView: View {
    
    @EnvironmentObject var vm: ContentViewViewModel
    @EnvironmentObject var vmWorkout: WorkoutViewViewModel
    @EnvironmentObject var dataController: DataController
    
    var body: some View {
        
        NavigationView {
            VStack {
                if !vm.programStateLoaded || dataController.storeLoadFailed {
                    // Данные устройства ещё недоступны — ничего не показываем и ничего не стираем.
                    VStack(spacing: 12) {
                        SwiftUI.ProgressView()
                        Text("Загружаем данные…")
                            .foregroundColor(.secondary)
                    }
                } else if vm.hasActiveProgram {
                    MenuView()
                } else {
                    IntroView()
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}



struct ContentView_Previews: PreviewProvider {
    
    static var dataController = DataController()
    
    static var previews: some View {
        ContentView()
            .environmentObject(ContentViewViewModel())
            .environmentObject(WorkoutViewViewModel())
            .environmentObject(ProgressViewViewModel())
            .environmentObject(IntroViewViewModel())
            .environmentObject(dataController)
            .environment(\.managedObjectContext, dataController.container.viewContext)
    }
}
