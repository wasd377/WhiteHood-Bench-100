//
//  ViewModel.swift
//  WhiteHood Bench 100
//
//  Created by Natalia D on 01.12.2023.
//

import Foundation
import CoreData
import SwiftUI
import UIKit

enum ProgramDefaults {
    static let startBench = "StartBench"
    static let realStart = "RealStart"
    static let startDate = "StartDate"
    static let benchGoal = "BenchGoal"
    static let newBench = "NewBench"
    /// Флаг «алерт об окончании программы уже показан» для текущей программы.
    static let finishAlertShown = "FinishAlertShown"
    
    static let allKeys = [startBench, realStart, startDate, benchGoal, newBench, finishAlertShown]
    
    static func clearAll() {
        for key in allKeys {
            UserDefaults.standard.removeObject(forKey: key)
        }
        ProgramBackup.remove()
    }
    
    static var hasProgram: Bool {
        UserDefaults.standard.object(forKey: startBench) != nil
    }
    
    static func loadStartDate() -> Date {
        // 1.04 и раньше читали StartDate как Date, хотя писали Double (timeIntervalSince1970),
        // из-за этого день программы при каждом запуске становился «День 1».
        // Поддерживаем оба формата на случай старых установок.
        if let date = UserDefaults.standard.object(forKey: startDate) as? Date {
            return date
        }
        let interval = UserDefaults.standard.double(forKey: startDate)
        return interval > 0 ? Date(timeIntervalSince1970: interval) : Date()
    }
}

/// Резервная копия параметров программы в Application Support.
/// Если UserDefaults по какой-то причине пуст (сбой, восстановление, чтение до первой
/// разблокировки устройства), прогресс не теряется: параметры восстанавливаются из файла.
enum ProgramBackup {
    private struct Snapshot: Codable {
        var startBench: Double
        var realStart: Bool
        var startDate: Double
        var benchGoal: Double
        var newBench: Double?
        var finishAlertShown: Bool?
    }
    
    private static var url: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        return dir.appendingPathComponent("program-backup.json")
    }
    
    static func save() {
        let d = UserDefaults.standard
        guard d.object(forKey: ProgramDefaults.startBench) != nil, let url else { return }
        let snapshot = Snapshot(
            startBench: d.double(forKey: ProgramDefaults.startBench),
            realStart: d.bool(forKey: ProgramDefaults.realStart),
            startDate: ProgramDefaults.loadStartDate().timeIntervalSince1970,
            benchGoal: d.double(forKey: ProgramDefaults.benchGoal),
            newBench: d.object(forKey: ProgramDefaults.newBench) != nil ? d.double(forKey: ProgramDefaults.newBench) : nil,
            finishAlertShown: d.bool(forKey: ProgramDefaults.finishAlertShown)
        )
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            AppLog.data.error("Program backup save failed: \(error.localizedDescription, privacy: .public)")
        }
    }
    
    /// Восстанавливает UserDefaults из резервной копии. Возвращает true, если восстановление произошло.
    @discardableResult
    static func restoreIfNeeded() -> Bool {
        let d = UserDefaults.standard
        guard d.object(forKey: ProgramDefaults.startBench) == nil,
              let url,
              let data = try? Data(contentsOf: url),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return false }
        d.set(s.startBench, forKey: ProgramDefaults.startBench)
        d.set(s.realStart, forKey: ProgramDefaults.realStart)
        d.set(s.startDate, forKey: ProgramDefaults.startDate)
        d.set(s.benchGoal, forKey: ProgramDefaults.benchGoal)
        if let nb = s.newBench { d.set(nb, forKey: ProgramDefaults.newBench) }
        d.set(s.finishAlertShown ?? false, forKey: ProgramDefaults.finishAlertShown)
        AppLog.data.notice("Program state restored from backup file")
        return true
    }
    
    static func remove() {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

class ContentViewViewModel: ObservableObject {
    @Published var progress: [Progress]
    @Published var introduction: Introduction
    @Published var historyKOSTYL: [Int]
    
    @Published var startDay: Date
    /// Обновляется при каждом возврате приложения на экран, чтобы пересчитать день программы.
    @Published var today = Date()
    
    /// Есть ли активная программа (ключ StartBench). Нужен, чтобы SwiftUI переключил Intro ↔ Menu.
    @Published var hasActiveProgram: Bool
    
    /// false, пока данные устройства недоступны (запуск до первой разблокировки / prewarm).
    /// Пока false, ContentView не показывает ни Intro, ни Menu — так стартовый экран
    /// не может «случайно» открыться поверх существующего прогресса.
    @Published var programStateLoaded: Bool
    
    @Published var trainingDisabled: Bool
    
    //Эта переменная нужна только для дебага
    @Published var addingDays = 0
    @Published var trainingActivated = false
    
    init() {
        progress = []
        introduction = Introduction(introCompleted: false, realBench: true)
        historyKOSTYL = []
        trainingDisabled = false
        startDay = Date()
        hasActiveProgram = false
        programStateLoaded = false
        reloadProgramState()
    }
    
    /// Перечитывает состояние программы с диска. Вызывается при старте, при каждом
    /// переходе в .active и когда iOS сообщает, что защищённые данные стали доступны.
    func reloadProgramState() {
        guard Self.protectedDataAvailable else {
            AppLog.data.notice("Protected data unavailable, postponing program state load")
            return
        }
        ProgramBackup.restoreIfNeeded()
        let active = ProgramDefaults.hasProgram
        if active {
            ProgramBackup.save()
        }
        startDay = ProgramDefaults.loadStartDate()
        today = Date()
        hasActiveProgram = active
        introduction.introCompleted = active
        programStateLoaded = true
    }
    
    /// ViewModel создаётся и вызывается только из SwiftUI (главный поток).
    private static var protectedDataAvailable: Bool {
        UIApplication.shared.isProtectedDataAvailable
    }

    func Reset() {
        introduction = Introduction(introCompleted: false, realBench: true)
        hasActiveProgram = false
        startDay = Date()
        trainingDisabled = false
        trainingActivated = false
        addingDays = 0
        historyKOSTYL = []
    }
    
    func applyProgramStart() {
        ProgramBackup.save()
        startDay = ProgramDefaults.loadStartDate()
        today = Date()
        hasActiveProgram = true
        introduction.introCompleted = true
        trainingDisabled = false
        trainingActivated = false
        addingDays = 0
        historyKOSTYL = []
    }
    
    /// Явный сброс программы пользователем (с подтверждением в UI). Единственное место,
    /// где стираются параметры программы.
    func clearProgram() {
        ProgramDefaults.clearAll()
        WorkoutReminder.cancel()
        Reset()
    }
    
    // Просчитываем активность кнопки Тренировки, по правилам программы должно быть не более 2х занятий в неделю, примерно равномерно удаленных друг от друга.
    func restCalculation(CDhistory: FetchedResults<CDWorkout>, weekN: Int, dayNumber: Int) {
        guard let last = CDhistory.last else {
            trainingDisabled = false
            return
        }
        trainingDisabled = Int16(dayNumber) < (last.day + 3)
    }
    
    /// После только что сохранённой тренировки отдых нужен сразу, без ожидания обновления FetchResults.
    func markRestNeeded() {
        trainingDisabled = true
    }
}
