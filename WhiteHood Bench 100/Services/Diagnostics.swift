//
//  Diagnostics.swift
//  WhiteHood Bench 100
//
//  Лёгкий crash/diagnostics-хук без внешних SDK и ключей.
//  MetricKit раз в сутки (и после крэша/зависания) отдаёт отчёты iOS. Мы пишем их в лог
//  и сохраняем последние 20 JSON-файлов в Application Support/Diagnostics. С устройства
//  ничего не отправляется, поэтому анкету «Конфиденциальность» в App Store менять не нужно.
//
//  ⚠️ Если понадобится удалённая аналитика (TelemetryDeck / Firebase Crashlytics) —
//  подключить SDK и вызвать его в DiagnosticsObserver.didReceive(...). Для этого нужен
//  ключ (App ID) и обновление App Privacy в App Store Connect.
//

import Foundation
import MetricKit

final class DiagnosticsObserver: NSObject, MXMetricManagerSubscriber {
    static let shared = DiagnosticsObserver()
    private let maxFiles = 20
    
    func start() {
        MXMetricManager.shared.add(self)
    }
    
    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            let crashes = payload.crashDiagnostics?.count ?? 0
            let hangs = payload.hangDiagnostics?.count ?? 0
            AppLog.diagnostics.error("MetricKit diagnostics: crashes=\(crashes), hangs=\(hangs)")
            store(payload.jsonRepresentation(), prefix: "diagnostic")
        }
    }
    
    func didReceive(_ payloads: [MXMetricPayload]) {
        for payload in payloads {
            store(payload.jsonRepresentation(), prefix: "metrics")
        }
    }
    
    private func store(_ data: Data, prefix: String) {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
        let dir = base.appendingPathComponent("Diagnostics", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let name = "\(prefix)-\(Int(Date().timeIntervalSince1970)).json"
            try data.write(to: dir.appendingPathComponent(name), options: .atomic)
            let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
                .sorted { $0.lastPathComponent > $1.lastPathComponent }
            for old in files.dropFirst(maxFiles) {
                try? FileManager.default.removeItem(at: old)
            }
        } catch {
            AppLog.diagnostics.error("Diagnostics store failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
