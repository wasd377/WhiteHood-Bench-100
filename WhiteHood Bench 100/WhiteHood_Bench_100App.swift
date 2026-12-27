//
//  WhiteHood_Bench_100App.swift
//  WhiteHood Bench 100
//
//  Created by Natalia D on 01.12.2023.
//

import SwiftUI
import UIKit
import CoreData

@main
struct WhiteHood_Bench_100App: App {
    
    @Environment(\.scenePhase) private var scenePhase
    
    @StateObject var dataController = DataController()
    // ViewModel'и держим как @StateObject: раньше они создавались прямо в body,
    // и при каждом пересчёте body App SwiftUI получал новые экземпляры (сбрасывалось
    // состояние экрана, введённые значения и флаги).
    @StateObject private var contentVM = ContentViewViewModel()
    @StateObject private var introVM = IntroViewViewModel()
    @StateObject private var workoutVM = WorkoutViewViewModel()
    @StateObject private var progressVM = ProgressViewViewModel()
    
    init() {
        DiagnosticsObserver.shared.start()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(contentVM)
                .environmentObject(introVM)
                .environmentObject(workoutVM)
                .environmentObject(progressVM)
                .environmentObject(dataController)
                .environment(\.managedObjectContext, dataController.container.viewContext)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in
                    AppLog.lifecycle.notice("Protected data became available")
                    dataController.reloadIfNeeded()
                    contentVM.reloadProgramState()
                }
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                dataController.reloadIfNeeded()
                contentVM.reloadProgramState()
                rescheduleReminder()
            case .background:
                dataController.saveIfNeeded()
                ProgramBackup.save()
            default:
                break
            }
        }
    }
    
    /// Перепланируем напоминание по последней записанной тренировке (идемпотентно).
    private func rescheduleReminder() {
        guard ProgramDefaults.hasProgram else { return }
        let request: NSFetchRequest<CDWorkout> = CDWorkout.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \CDWorkout.id, ascending: true)]
        guard let history = try? dataController.container.viewContext.fetch(request),
              let last = history.last else { return }
        WorkoutReminder.schedule(lastWorkoutDay: Int(last.day), completedWorkouts: history.count)
    }
}
