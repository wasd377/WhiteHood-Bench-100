//
//  DataController.swift
//  WhiteHood Bench 100
//
//  Created by Natalia D on 13.01.2024.
//

import Foundation
import CoreData

class DataController: ObservableObject {
    
    let container = NSPersistentContainer(name: "CDModel")
    
    /// true, если хранилище Core Data не открылось (например, запуск до первой разблокировки).
    @Published private(set) var storeLoadFailed = false
    private var storeLoaded = false
    
    init() {
        if let description = container.persistentStoreDescriptions.first {
            // Явно включаем лёгкую миграцию, чтобы будущие изменения модели не стирали историю.
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = true
            // Загружаем синхронно: @FetchRequest не должен выполниться до открытия store.
            description.shouldAddStoreAsynchronously = false
        }
        loadStores()
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    private func loadStores() {
        container.loadPersistentStores { [weak self] description, error in
            if let error = error {
                // Не роняем приложение и НЕ удаляем файл базы: история пользователя остаётся
                // на диске, а повторная попытка будет при следующем переходе в .active.
                AppLog.data.fault("Core Data failed to load: \(error.localizedDescription, privacy: .public)")
                self?.storeLoadFailed = true
            } else {
                self?.storeLoaded = true
                self?.storeLoadFailed = false
            }
        }
    }
    
    /// Повторная попытка открыть хранилище, если первая не удалась.
    func reloadIfNeeded() {
        guard !storeLoaded, container.persistentStoreCoordinator.persistentStores.isEmpty else { return }
        AppLog.data.notice("Retrying Core Data store load")
        loadStores()
    }
    
    /// Сохраняем незаписанные изменения (вызывается при уходе приложения в фон).
    func saveIfNeeded() {
        let context = container.viewContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            AppLog.data.error("Failed to save context: \(error.localizedDescription, privacy: .public)")
        }
    }
    
    /// Удаляет все тренировки и сразу мержит изменения в viewContext (иначе UI видит «призраков»).
    /// Вызывается ТОЛЬКО по явному действию пользователя (сброс / новый старт программы).
    static func deleteAllWorkouts(in context: NSManagedObjectContext) {
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = CDWorkout.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        deleteRequest.resultType = .resultTypeObjectIDs
        
        do {
            let result = try context.execute(deleteRequest) as? NSBatchDeleteResult
            let objectIDs = result?.result as? [NSManagedObjectID] ?? []
            NSManagedObjectContext.mergeChanges(
                fromRemoteContextSave: [NSDeletedObjectsKey: objectIDs],
                into: [context]
            )
        } catch {
            AppLog.data.error("Failed to delete workout history: \(error.localizedDescription, privacy: .public)")
        }
    }
}
