//
//  WorkoutView.swift
//  WhiteHood Bench 100
//
//  Created by Natalia D on 06.12.2023.
//

import SwiftUI
import Foundation
import CoreData
import StoreKit

struct WorkoutView: View {
    
    @Environment(\.managedObjectContext) var moc
 
    static var getHistoryFetchRequest: NSFetchRequest<CDWorkout> {
            let request: NSFetchRequest<CDWorkout> = CDWorkout.fetchRequest()
            request.sortDescriptors = [
                NSSortDescriptor(keyPath: \CDWorkout.id, ascending: true)
            ]
            return request
       }
    
    @FetchRequest(fetchRequest: getHistoryFetchRequest) var CDhistory: FetchedResults<CDWorkout>

    @EnvironmentObject var vmWorkout : WorkoutViewViewModel
    @EnvironmentObject var vm : ContentViewViewModel
    @Environment(\.requestReview) private var requestReview

    
    var trainingId : Int
    var dayNumber : Int
    var weekNumber : Int
  
    var body: some View {
          
            VStack {
                Text("Тренировка №\(trainingId)")
                    .font(.title3)
                    .padding(.bottom, 20)
                HStack {
                    Text("Рабочий вес")
                    Spacer()
                    VStack(alignment: .center){
                        
                        Text("План")
                        Text("**\((vmWorkout.planWeight),specifier: "%.2f")** кг")
                            .frame(height: 30)
                    
                    }
                    
                    Spacer()
                    VStack{
                   
                            Text("Факт")
                        HStack{
                            TextField("", text: $vmWorkout.enterWeight)
                                .keyboardType(.numberPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 50)
                            Text("кг")
                        }
                           
                        
                    }
                   
                }
                .padding(.bottom, 30)
                HStack{
                    Text("Количество \nповторений")
                       
                    Spacer()
                    VStack(alignment: .center){
                        
                        Text("План")
                            Text("**\(vmWorkout.planReps)**  раз")
                            .frame(height: 30)
                        
                        }
                    Spacer()
                    VStack{
                   
                            Text("Факт")
                        HStack{
                            TextField("", text: $vmWorkout.enterReps)
                                .keyboardType(.numberPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 50)
                            Text("раз")
                        }
                    }
                }
                .padding(.bottom, 30)
                HStack {
                    Spacer()
                    Button("Отменить") {
                        vm.trainingActivated = false
                    }
                    Spacer()
                    LargeButton(title: "Сохранить", disabled: Int(vmWorkout.enterReps) ?? 0 > 0 && Double(vmWorkout.enterWeight) ?? 0 > 0 ? false :  true, backgroundColor: .black) {
                        guard let weight = Double(vmWorkout.enterWeight),
                              let reps = Int16(vmWorkout.enterReps) else {
                            return
                        }
                        
                        let savingworkout = CDWorkout(context: moc)
                        savingworkout.id = Int16(trainingId)
                        savingworkout.day = Int16(dayNumber)
                        savingworkout.isDone = true
                        savingworkout.weight = weight
                        savingworkout.reps = reps
                        
                        do {
                            try moc.save()
                            vm.markRestNeeded()
                            
                            if trainingId == 4 && Int(vmWorkout.enterReps) ?? 0 > Int(vmWorkout.planReps) {
                                UserDefaults.standard.set(weight, forKey: ProgramDefaults.newBench)
                            }
                            
                            vmWorkout.enterReps = ""
                            vmWorkout.enterWeight = ""
                            vm.trainingActivated = false
                            ProgramBackup.save()
                            
                            // Считаем записи напрямую в контексте: @FetchRequest обновится только на следующем кадре.
                            let countRequest: NSFetchRequest<CDWorkout> = CDWorkout.fetchRequest()
                            let completed = (try? moc.count(for: countRequest)) ?? (CDhistory.count + 1)
                            WorkoutReminder.schedule(lastWorkoutDay: dayNumber, completedWorkouts: completed)
                            
                            // Последняя (16-я) тренировка 8-й недели — просим оценку один раз на версию.
                            if ReviewPrompt.shouldRequest(completedWorkouts: completed, dayNumber: dayNumber) {
                                ReviewPrompt.markRequested()
                                Task { @MainActor in
                                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                                    requestReview()
                                }
                            }
                        } catch {
                            moc.rollback()
                            print("Failed to save workout: \(error.localizedDescription)")
                        }
                        
                    }
                    Spacer()
                }
                
                if trainingId == 4 {
                    Text("Если плановый вес сегодня идет легко, то вместо планового количества повторений можно сделать подход на максимум. Тогда приложение пересчитает нагрузку на второй блок программы.")
                        .multilineTextAlignment(.center)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .padding([.trailing, .leading], 20)
                }
            
            }
            .padding()
            .onAppear{
                vmWorkout.calculateWorkout(workoutWeek: Int(weekNumber))
            }
        
      
    }
}

struct WorkoutView_Previews: PreviewProvider {
    
    static var dayNumber = 1
    static var trainingId = 4
    static var weekNumber = 1
    
    static var previews: some View {
        WorkoutView(trainingId: trainingId, dayNumber: dayNumber, weekNumber: weekNumber)
            .environmentObject(WorkoutViewViewModel())
            .environmentObject(ContentViewViewModel())

    }
}
