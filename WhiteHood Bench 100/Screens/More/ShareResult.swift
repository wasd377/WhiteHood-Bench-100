//
//  ShareResult.swift
//  WhiteHood Bench 100
//
//  Карточка «до / после» для шеринга результата.
//

import SwiftUI
import CoreData

struct ShareResultData {
    let startMax: Double
    let currentMax: Double?
    let goal: Double
    let week: Int
    let completedWorkouts: Int
    
    init(history: [CDWorkout], startDate: Date) {
        let d = UserDefaults.standard
        startMax = d.double(forKey: ProgramDefaults.startBench)
        goal = d.double(forKey: ProgramDefaults.benchGoal)
        let done = history.filter { $0.isDone }
        completedWorkouts = done.count
        if let last = done.last {
            currentMax = ProgramMath.estimatedMax(weight: last.weight, reps: Int(last.reps))
        } else {
            currentMax = nil
        }
        let days = (Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0) + 1
        week = min(max(1, Int(ceil(Double(days) / 7))), 8)
    }
    
    var gain: Double? { currentMax.map { $0 - startMax } }
    
    var gainPercent: Int? {
        guard let gain, startMax > 0 else { return nil }
        return Int((gain / startMax * 100).rounded())
    }
    
    /// Насколько пройден путь от старта к цели, 0...100.
    var goalProgress: Int? {
        guard let currentMax, goal > startMax else { return nil }
        return Int(min(max((currentMax - startMax) / (goal - startMax), 0), 1) * 100)
    }
    
    var shareText: String {
        let start = ProgramMath.format(startMax)
        let goalText = ProgramMath.format(goal)
        if let currentMax {
            return L("Мой жим лёжа: %@ кг → %@ кг (цель %@ кг) за %@ тренировок по программе «Белый Капюшон». %@",
                     start, ProgramMath.format(currentMax), goalText, String(completedWorkouts), AppLinks.appStore.absoluteString)
        }
        return L("Начинаю программу «Белый Капюшон»: жим лёжа %@ кг → цель %@ кг за 8 недель. %@",
                 start, goalText, AppLinks.appStore.absoluteString)
    }
}

struct ShareCardView: View {
    let data: ShareResultData
    
    var body: some View {
        VStack(spacing: 18) {
            Text("ЖИМ ЛЁЖА · БЕЛЫЙ КАПЮШОН")
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.white.opacity(0.7))
            HStack(alignment: .bottom, spacing: 24) {
                VStack(spacing: 4) {
                    Text("ДО")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                    Text(ProgramMath.format(data.startMax))
                        .font(.system(size: 44, weight: .black))
                        .foregroundColor(.white)
                    Text("кг")
                        .foregroundColor(.white.opacity(0.6))
                }
                Image(systemName: "arrow.right")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.green)
                    .padding(.bottom, 28)
                VStack(spacing: 4) {
                    (data.currentMax == nil ? Text("ЦЕЛЬ") : Text("ПОСЛЕ"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                    Text(ProgramMath.format(data.currentMax ?? data.goal))
                        .font(.system(size: 44, weight: .black))
                        .foregroundColor(.green)
                    Text("кг")
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            if let gain = data.gain, let pct = data.gainPercent {
                Text(verbatim: L("%@ кг (%@%%)",
                                 (gain >= 0 ? "+" : "") + ProgramMath.format(gain),
                                 (pct >= 0 ? "+" : "") + String(pct)))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }
            HStack(spacing: 16) {
                Text("Цель: \(ProgramMath.format(data.goal)) кг")
                Text("Неделя \(data.week) из 8")
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white.opacity(0.8))
            if let goalProgress = data.goalProgress {
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.15))
                            Capsule().fill(Color.green)
                                .frame(width: geo.size.width * CGFloat(goalProgress) / 100)
                        }
                    }
                    .frame(height: 10)
                    Text(verbatim: L("Путь к цели: %@%%", String(goalProgress)))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.horizontal, 24)
            }
        }
        .padding(28)
        .frame(width: 360)
        .background(Color.black)
    }
}

/// Кнопка «Поделиться результатом» с готовой картинкой «до / после».
struct ShareResultButton: View {
    let history: [CDWorkout]
    let startDate: Date
    
    @State private var cardImage: Image?
    
    var body: some View {
        let data = ShareResultData(history: history, startDate: startDate)
        Group {
            if let cardImage {
                ShareLink(item: cardImage,
                          message: Text(data.shareText),
                          preview: SharePreview(Text("Мой результат в жиме лёжа"), image: cardImage)) {
                    Label("Поделиться результатом", systemImage: "square.and.arrow.up")
                }
            } else {
                ShareLink(item: data.shareText) {
                    Label("Поделиться результатом", systemImage: "square.and.arrow.up")
                }
            }
        }
        .onAppear { render(data) }
        .onChange(of: history.count) { _ in
            render(ShareResultData(history: history, startDate: startDate))
        }
    }
    
    @MainActor
    private func render(_ data: ShareResultData) {
        let renderer = ImageRenderer(content: ShareCardView(data: data).environment(\.locale, Locale.current))
        renderer.scale = 3
        if let uiImage = renderer.uiImage {
            cardImage = Image(uiImage: uiImage)
        }
    }
}
