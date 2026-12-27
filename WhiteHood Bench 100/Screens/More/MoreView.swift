//
//  MoreView.swift
//  WhiteHood Bench 100
//
//  Вкладка «Ещё»: поделиться результатом, напоминания, полезные ссылки, сброс программы.
//

import SwiftUI
import CoreData

struct MoreView: View {
    
    @EnvironmentObject var vm: ContentViewViewModel
    @Environment(\.managedObjectContext) var moc
    
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \CDWorkout.id, ascending: true)])
    var CDhistory: FetchedResults<CDWorkout>
    
    @AppStorage(WorkoutReminder.enabledKey) private var remindersEnabled = true
    @State private var showingResetConfirmation = false
    
    private var appVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return "\(v) (\(b))"
    }
    
    var body: some View {
        List {
            Section {
                ShareResultButton(history: Array(CDhistory), startDate: vm.startDay)
            } header: {
                Text("Результат")
            } footer: {
                Text("Картинка «до / после»: жим на старте, текущий теоретический максимум и цель.")
            }
            
            Section {
                Toggle("Напоминать о тренировке", isOn: $remindersEnabled)
                    .onChange(of: remindersEnabled) { enabled in
                        if enabled, let last = CDhistory.last {
                            WorkoutReminder.schedule(lastWorkoutDay: Int(last.day), completedWorkouts: CDhistory.count)
                        } else {
                            WorkoutReminder.cancel()
                        }
                    }
            } header: {
                Text("Напоминания")
            } footer: {
                Text("Пришлём уведомление, когда закончатся 2 дня отдыха и можно будет выполнить следующую тренировку.")
            }
            
            Section {
                Link(destination: AppLinks.youtube) {
                    Label("Разборы техники жима — YouTube «Белый Капюшон»", systemImage: "play.rectangle")
                }
                Link(destination: AppLinks.shop) {
                    Label("Инвентарь для тренировок — kuchumov.shop", systemImage: "bag")
                }
            } header: {
                Text("Полезное")
            }
            
            Section {
                Button(role: .destructive) {
                    showingResetConfirmation = true
                } label: {
                    Text("Начать программу сначала")
                }
            } footer: {
                Text("Версия \(appVersion)")
            }
        }
        .listStyle(.insetGrouped)
        .confirmationDialog("Начать программу сначала?", isPresented: $showingResetConfirmation, titleVisibility: .visible) {
            Button("Удалить прогресс и начать сначала", role: .destructive) {
                DataController.deleteAllWorkouts(in: moc)
                vm.clearProgram()
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Вся история тренировок и стартовые данные будут удалены без возможности восстановления.")
        }
    }
}

struct MoreView_Previews: PreviewProvider {
    static var dataController = DataController()
    static var previews: some View {
        MoreView()
            .environmentObject(ContentViewViewModel())
            .environment(\.managedObjectContext, dataController.container.viewContext)
    }
}
