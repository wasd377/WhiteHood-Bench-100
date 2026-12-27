//
//  HistoryView.swift
//  WhiteHood Bench 100
//
//  Created by Natalia D on 06.12.2023.
//

import SwiftUI
import CoreData

struct CDHistoryView: View {
    
    @EnvironmentObject var vm: ContentViewViewModel
    
    @Environment(\.managedObjectContext) var moc
    
    static var getHistoryFetchRequest: NSFetchRequest<CDWorkout> {
            let request: NSFetchRequest<CDWorkout> = CDWorkout.fetchRequest()
            request.sortDescriptors = [
                NSSortDescriptor(keyPath: \CDWorkout.id, ascending: true)
            ]
            return request
       }
    
    func CDhistoryKOSTYLCalculation() {
        vm.historyKOSTYL = []
        for workout in CDhistory {
            if workout.isDone == true {
                vm.historyKOSTYL.append(Int(ceil(Double(workout.day)/7)))
            }
        }
    }
    
    @FetchRequest(fetchRequest: getHistoryFetchRequest) var CDhistory: FetchedResults<CDWorkout>
    
    @State private var showingResetConfirmation = false
    
    var body: some View {
        
        VStack(alignment: .leading) {
            
            if CDhistory.isEmpty {
                Text("Здесь будет отображаться история всех прошедших тренировок с информацией о весе и количестве повторений.")
                    .padding(20)
            } else {
                
                List{
                    ForEach(1...8, id: \.self) { weekNumber in
                        if vm.historyKOSTYL.contains(weekNumber) {
                            Text("Неделя \(weekNumber)")
                                .font(.system(size: 20, weight: .bold))
                        } else {
                        }
                        
                        ForEach(CDhistory, id: \.self) { item in
                          
                                if Int(ceil(Double(item.day)/7)) == weekNumber {
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text("Тренировка №\(Int(item.id))")
                                            Text("День \(Int(item.day))")
                                        }
                                        Spacer()
                                        VStack(alignment: .leading) {
                                            HStack{
                                                Text("Вес:")
                                                Text("\(item.weight, specifier: "%.2f")")
                                                Text("кг")
                                            }
                                            HStack {
                                                Text("Повторения:")
                                                Text("\(Int(item.reps))")
                                            }
                                        }
                                        
                                    }
                                    .padding(.bottom, 10)
                                    
                                }
                            }
                        
                    }
                    
                }
                .listStyle(.plain)
                
            
            }
            
            // Раньше одно случайное нажатие стирало весь прогресс без вопросов.
            Button("Начать сначала") {
                showingResetConfirmation = true
            }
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
        .padding(20)
      
        .onAppear{
            CDhistoryKOSTYLCalculation()
        }
        .onChange(of: CDhistory.count) { _ in
            CDhistoryKOSTYLCalculation()
        }
    }
}

struct CDHistoryView_Previews: PreviewProvider {
    
    static var dataController = DataController()
    
    static var previews: some View {
        CDHistoryView()
            .environmentObject(ContentViewViewModel())
            .environment(\.managedObjectContext, dataController.container.viewContext)
          
    }
}
