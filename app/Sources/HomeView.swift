import SwiftUI
import UIKit
import PhotosUI

struct HomeView: View {
    @EnvironmentObject var store: AppStore
    @State private var query = ""
    @State private var selected: Feature?
    @State private var name = ""
    @State private var url = ""
    @State private var photo: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var result = ""
    @State private var identity = ""
    @State private var code = ""

    private var filtered: [AppShortcut] {
        store.shortcuts.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                searchField
                menu
                addBar
                lists
            }
            .navigationTitle("快捷中心")
            .toolbar { EditButton() }
        }
        .sheet(item: $selected) { feature in
            FeatureSheet(
                feature: feature,
                photo: $photo,
                image: $image,
                result: $result,
                identity: $identity,
                code: $code,
                dismiss: { selected = nil }
            )
            .padding()
        }
    }

    private var searchField: some View {
        TextField("搜索 / Search", text: $query)
            .textFieldStyle(.roundedBorder)
            .padding(.horizontal)
    }

    private var menu: some View {
        RadialMenu(
            isOpen: $store.menuOpen,
            items: filtered,
            onSelect: { item in store.open(item) }
        )
    }

    private var addBar: some View {
        HStack {
            TextField("名称", text: $name)
                .textFieldStyle(.roundedBorder)
            TextField("https://…", text: $url)
                .textFieldStyle(.roundedBorder)
            Button("添加", action: addShortcut)
        }
        .padding(.horizontal)
    }

    private func addShortcut() {
        guard !name.isEmpty, !url.isEmpty else { return }
        store.add(name: name, url: url)
        name = ""
        url = ""
    }

    private var lists: some View {
        List {
            Section("应用") {
                ForEach(store.shortcuts) { item in
                    Label(item.name, systemImage: item.symbol)
                }
                .onDelete { store.shortcuts.remove(atOffsets: $0) }
                .onMove { store.shortcuts.move(fromOffsets: $0, toOffset: $1) }
            }
            Section("工具") {
                ForEach(Feature.allCases) { feature in
                    Button(action: { selectFeature(feature) }) {
                        Label(feature.title, systemImage: feature.symbol)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func selectFeature(_ feature: Feature) {
        selected = feature
        result = ""
    }
}

struct FeatureSheet: View {
    let feature: Feature
    @Binding var photo: PhotosPickerItem?
    @Binding var image: UIImage?
    @Binding var result: String
    @Binding var identity: String
    @Binding var code: String
    let dismiss: () -> Void

    @State private var sourceLanguage = TranslationLanguage.all[1]
    @State private var targetLanguage = TranslationLanguage.all[0]
    @State private var isTranslating = false
    private let translationService = TranslationService()

    var body: some View {
        NavigationView {
            VStack(spacing: 14) {
                content
                Text(result)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer()
            }
            .padding()
            .navigationTitle(feature.title)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch feature {
        case .screenshot:
            Text("截图由系统截图快捷键完成；可从照片中选择图片供 OCR 使用。")
        case .ocr:
            ocrContent
        case .translate:
            translateContent
        case .storage:
            Text(FeatureServices.storageSummary)
        case .license:
            licenseContent
        }
    }

    private var ocrContent: some View {
        VStack(spacing: 10) {
            PhotosPicker("选择图片", selection: $photo, matching: .images)
                .onChange(of: photo) { item in
                    loadPhoto(item)
                }
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 180)
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) {
        Task {
            guard let item = item else { return }
            guard let data = try? await item.loadTransferable(type: Data.self) else { return }
            guard let ui = UIImage(data: data) else { return }
            image = ui
            FeatureServices.recognize(ui) { text in
                result = text
            }
        }
    }

    private var translateContent: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Picker("源语言", selection: $sourceLanguage) {
                    ForEach(TranslationLanguage.all) { language in
                        Text(language.title).tag(language)
                    }
                }
                .pickerStyle(.menu)
                Button(action: swapLanguages) {
                    Image(systemName: "arrow.left.arrow.right")
                }
                .buttonStyle(.borderless)
                Picker("目标语言", selection: $targetLanguage) {
                    ForEach(TranslationLanguage.all) { language in
                        Text(language.title).tag(language)
                    }
                }
                .pickerStyle(.menu)
            }
            TextField("输入要翻译的文字…", text: $result, axis: .vertical)
                .lineLimit(3...6)
                .textFieldStyle(.roundedBorder)
            Button(action: runTranslation) {
                HStack(spacing: 6) {
                    if isTranslating {
                        ProgressView().controlSize(.small)
                    }
                    Text(isTranslating ? "翻译中…" : "翻译")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isTranslating || result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func swapLanguages() {
        let old = sourceLanguage
        sourceLanguage = targetLanguage
        targetLanguage = old
    }

    private func runTranslation() {
        let text = result
        let source = sourceLanguage
        let target = targetLanguage
        guard source.id != target.id else {
            result = "源语言和目标语言相同"
            return
        }
        isTranslating = true
        Task {
            do {
                let translated = try await translationService.translate(text, from: source.id, to: target.id)
                await MainActor.run {
                    result = translated
                    isTranslating = false
                }
            } catch {
                await MainActor.run {
                    result = "翻译失败：\(error.localizedDescription)"
                    isTranslating = false
                }
            }
        }
    }

    private var licenseContent: some View {
        VStack(spacing: 10) {
            TextField("标识", text: $identity)
            TextField("本地演示码", text: $code)
            Button("校验") {
                result = LicenseService.validate(code, identity: identity) ? "有效" : "无效"
            }
            Button("生成演示码") {
                code = LicenseService.makeCode(for: identity)
            }
        }
    }
}
