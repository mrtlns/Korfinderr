import SwiftUI
import UIKit
import PhotosUI

struct OnboardingWizard: View {
    @EnvironmentObject var app: AppState
    
    // Данные формы
    @State private var subjects: [APIClient.SubjectRes] = []
    @State private var selectedSubjectIDs = Set<Int>()
    @State private var online = true
    @State private var group  = false
    @State private var city = ""
    @State private var rate = ""
    @State private var photoUrl = ""
    @State private var expYears = 0
    
    // Фото пикер
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var avatarImage: Image? = nil
    
    // Навигация
    @State private var step = 0
    private var totalSteps: Int { app.role == .tutor ? 4 : 3 }
    
    // ВАЖНО: Перенес переменную сюда, чтобы компилятор ее видел
    private var isLastStep: Bool { step == totalSteps - 1 }
    
    @State private var isBusy = false
    @State private var errorText: String?
    
    var body: some View {
        ZStack {
            KorBackground()
            
            VStack(spacing: 14) {
                KorProgress(step: step, total: totalSteps)
                    .padding(.top, 8)
                
                if isLastStep {
                    // Финальный экран
                    VStack {
                        Spacer(minLength: 0)
                        stepSummary
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
                } else {
                    // Шаги
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 14) {
                            switch step {
                            case 0: stepSubjects
                            case 1: stepFormat
                            case 2: stepDetails
                            default: EmptyView()
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 10)
                    }
                }
                
                if isLastStep { Spacer(minLength: 0) }
                
                // Кнопки навигации
                HStack(spacing: 12) {
                    KorSecondaryButton("Wstecz", disabled: step == 0) {
                        withAnimation(.easeInOut) { step = max(0, step-1) }
                    }
                    
                    if isLastStep {
                        KorPrimaryButton("Zapisz", action: submit)
                            .disabled(isBusy)
                            .opacity(isBusy ? 0.7 : 1.0)
                    } else {
                        KorPrimaryButton("Dalej") {
                            withAnimation(.easeInOut) { step += 1 }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
    
    // MARK: - Steps Views
    
    private var stepSubjects: some View {
        KorCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Jakich przedmiotów " + (app.role == .tutor ? "uczysz?" : "szukasz?"))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                
                if subjects.isEmpty {
                    ProgressView().tint(.white)
                        .task { await loadSubjects() }
                } else {
                    FlowLayout(subjects, id: \.id, spacing: 10) { s in
                        let isOn = selectedSubjectIDs.contains(s.id)
                        SubjectChip(title: s.name, isOn: isOn) {
                            if isOn { selectedSubjectIDs.remove(s.id) }
                            else    { selectedSubjectIDs.insert(s.id) }
                            Haptics.tap()
                        }
                    }
                    .padding(.top, 4)
                }
                if let e = errorText { Text(e).font(.footnote).foregroundStyle(.red) }
            }
        }
    }
    
    private var stepFormat: some View {
        KorCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Format zajęć").font(.title2.bold()).foregroundStyle(.white)
                Toggle("Zajęcia online", isOn: $online).tint(.green).foregroundStyle(.white)
                Toggle("Zajęcia grupowe", isOn: $group).tint(.green).foregroundStyle(.white)
            }
        }
    }
    
    private var stepDetails: some View {
        KorCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Twój profil")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                
                // Фото пикер
                VStack {
                    if let avatarImage {
                        avatarImage
                            .resizable()
                            .scaledToFill()
                            .frame(width: 100, height: 100)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    } else {
                        Circle()
                            .fill(.white.opacity(0.2))
                            .frame(width: 100, height: 100)
                            .overlay(Image(systemName: "camera.fill").foregroundStyle(.white))
                    }
                    
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        Text(avatarImage == nil ? "Dodaj zdjęcie" : "Zmień zdjęcie")
                            .font(.callout)
                            .foregroundStyle(.cyan)
                            .padding(.top, 4)
                    }
                    .onChange(of: selectedItem) { newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self),
                               let uiImage = UIImage(data: data) {
                                await MainActor.run { self.avatarImage = Image(uiImage: uiImage) }
                                
                                do {
                                    let url = try await APIClient.shared.uploadProfilePhoto(uiImage)
                                    await MainActor.run { self.photoUrl = url }
                                    print("Photo OK: \(url)")
                                } catch {
                                    print("Photo Fail: \(error)")
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                
                KorTextField("Miasto", text: $city)
                
                if app.role == .tutor {
                    KorTextField("Stawka (PLN/h)", text: $rate, keyboard: .numberPad)
                    HStack {
                        Text("Doświadczenie: \(expYears) lat").foregroundStyle(.white)
                        Spacer()
                        KorIconButton("-", action: { expYears = max(0, expYears-1) })
                        KorIconButton("+", action: { expYears += 1 })
                    }
                }
            }
        }
    }
    
    private var stepSummary: some View {
        KorCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Podsumowanie").font(.title.bold()).foregroundStyle(.white).padding(.bottom, 6)
                SummaryRow(icon: "book.fill", label: "Przedmioty", value: summarySubjects)
                SummaryRow(icon: "laptopcomputer.and.iphone", label: "Format", value: online ? "Online" : "Offline")
                SummaryRow(icon: "person.3.fill", label: "Grupy", value: group ? "tak" : "nie")
                if app.role == .tutor {
                    SummaryRow(icon: "banknote.fill", label: "Stawka", value: "\(rate) PLN")
                }
                if !city.isEmpty {
                    SummaryRow(icon: "mappin.and.ellipse", label: "Miasto", value: city)
                }
                if !photoUrl.isEmpty {
                    SummaryRow(icon: "photo", label: "Zdjęcie", value: "Dodano")
                }
            }
            .padding(.horizontal, 4)
        }
    }
    
    // MARK: - Actions & Helpers
    
    private var summarySubjects: String {
        subjects.filter { selectedSubjectIDs.contains($0.id) }.map(\.name).joined(separator: ", ")
    }
    
    private func loadSubjects() async {
        do {
            let res = try await APIClient.shared.subjects()
            await MainActor.run { subjects = res; errorText = nil }
        } catch {
            await MainActor.run { errorText = mapFriendly(error).errorDescription }
        }
    }
    
    private func submit() {
        guard !isBusy else { return }
        Haptics.tap()
        isBusy = true
        
        // Данные
        let api = APIClient.shared
        let subjectsArray = Array(selectedSubjectIDs)
        let offline = !online
        let rateValue = Double(rate.replacingOccurrences(of: ",", with: "."))
        let typesValue: [String]? = group ? ["group"] : nil
        let cityValue = city.isEmpty ? nil : city
        let pVal = photoUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        let photoField = pVal.isEmpty ? nil : pVal
        
        // Запускаем Task чисто, без вложенности, которая путала компилятор
        Task { @MainActor in
            do {
                let req = APIClient.OnboardingReq(
                    online: online,
                    offline: offline,
                    group_classes: group,
                    city: cityValue,
                    hourly_rate: rateValue,
                    types: typesValue,
                    subjects: subjectsArray.isEmpty ? nil : subjectsArray,
                    photo_url: photoField
                )
                
                _ = try await api.saveOnboarding(req)
                
                withAnimation(.easeInOut) {
                    app.finishOnboarding()
                }
            } catch {
                errorText = mapFriendly(error).errorDescription
            }
            isBusy = false
        }
    }
    
    private struct KorCard<Content: View>: View {
        @ViewBuilder var content: Content
        var body: some View {
            VStack(alignment: .leading, spacing: 12) { content }
                .padding(16)
                .kor_liquidGlass(cornerRadius: 18)
                .padding(.vertical, 4)
        }
    }
    
    private struct KorPrimaryButton: View {
        let title: String; let action: () -> Void
        init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
        var body: some View {
            Button(action: action) {
                Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
            }
            .foregroundStyle(.white)
            .kor_liquidGlass(cornerRadius: 18, tint: KorColor.brand.opacity(0.18))
            .buttonStyle(LightenOnPressStyle())
        }
    }
    
    private struct KorSecondaryButton: View {
        let title: String; var disabled = false; let action: () -> Void
        init(_ title: String, disabled: Bool = false, action: @escaping () -> Void) {
            self.title = title; self.disabled = disabled; self.action = action
        }
        var body: some View {
            Button(action: action) {
                Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
            }
            .foregroundStyle(.white.opacity(disabled ? 0.5 : 0.9))
            .kor_liquidGlass(cornerRadius: 18, tint: .clear)
            .buttonStyle(LightenOnPressStyle())
            .disabled(disabled)
            .opacity(disabled ? 0.6 : 1)
        }
    }
    
    private struct KorTextField: View {
        let placeholder: String
        @Binding var text: String
        var keyboard: UIKeyboardType = .default
        init(_ placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default) {
            self.placeholder = placeholder; self._text = text; self.keyboard = keyboard
        }
        var body: some View {
            TextField("", text: $text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .overlay(alignment: .leading) {
                    if text.isEmpty {
                        Text(placeholder).foregroundStyle(.white.opacity(0.55))
                            .padding(.horizontal, 20).padding(.vertical, 14)
                    }
                }
                .padding(14)
                .kor_liquidGlass(cornerRadius: 16)
                .foregroundStyle(.white)
        }
    }
    
    private struct KorIconButton: View {
        let title: String; let action: () -> Void
        init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
        var body: some View {
            Button(title, action: action)
                .font(.headline)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .kor_liquidGlass(cornerRadius: 12, tint: .clear)
                .foregroundStyle(.white)
                .buttonStyle(LightenOnPressStyle())
        }
    }
    
    private struct KorProgress: View {
        let step: Int; let total: Int
        var body: some View {
            GeometryReader { geo in
                let w = geo.size.width
                let progress = CGFloat(max(0, min(total, step+1))) / CGFloat(max(total,1))
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.15))
                    Capsule().fill(Color.white.opacity(0.55))
                        .frame(width: w * progress)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 18)
        }
    }
    
    private struct SubjectChip: View {
        let title: String
        let isOn: Bool
        let action: () -> Void
        
        private let checkW: CGFloat = 16
        
        var body: some View {
            Button(action: action) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .imageScale(.small)
                        .opacity(isOn ? 1 : 0)
                        .frame(width: checkW, height: checkW)
                    
                    Text(title)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
            .kor_liquidGlass(
                cornerRadius: 16,
                tint: isOn ? KorColor.brand.opacity(0.32) : .clear
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(isOn ? 0.9 : 0.35),
                                  lineWidth: isOn ? 1.2 : 1)
            )
            .scaleEffect(isOn ? 1.02 : 1.0)
            .shadow(color: KorColor.brand.opacity(isOn ? 0.35 : 0),
                    radius: isOn ? 10 : 0, y: isOn ? 6 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.8), value: isOn)
            .foregroundStyle(.white.opacity(isOn ? 1 : 0.92))
            .buttonStyle(LightenOnPressStyle())
            .accessibilityAddTraits(isOn ? .isSelected : [])
        }
    }
    
    private struct SummaryRow: View {
        let icon: String
        let label: String
        let value: String
        
        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.95))
                    .frame(width: 26)
                
                Text("\(label):")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.95))
                
                Text(value)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer(minLength: 0)
            }
            .padding(.vertical, 2)
        }
    }
    
    enum Haptics {
        static func tap() {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}
