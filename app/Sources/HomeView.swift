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
            VStack(spacing: 16) {
                searchField
                dial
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

    private var dial: some View {
        ZStack {
            Circle()
                .fill(Color.blue.opacity(0.1))
                .frame(width: 110, height: 110)
            Button(action: toggleMenu) {
                Image(systemName: "circle.grid.3x3.fill")
                    .font(.largeTitle)
                    .frame(width: 70, height: 70)
            }
            if store.menuOpen {
                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                    dialButton(item: item, index: index, total: filtered.count)
                }
            }
        }
        .frame(height: 300)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 18).onEnded { _ in toggleMenu() })
    }

    private func toggleMenu() {
        withAnimation { store.menuOpen.toggle() }
    }

    private func dialButton(item: AppShortcut, index: Int, total: Int) -> some View {
        let angle: Double = Double(index) / Double(max(total, 1)) * 2 * Double.pi - Double.pi / 2
        return Button(action: { open(item) }) {
            VStack {
                Image(systemName: item.symbol)
                Text(item.name).font(.caption)
            }
            .frame(width: 76, height: 54)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
        }
        .offset(x: cos(angle) * 125, y: sin(angle) * 125)
    }

    private func open(_ item: AppShortcut) {
        store.open(item)
        store.menuOpen = false
    }

    private var addBar: some View {
        HStack {
            TextField("名称", text: $name)
                .textFieldStyle(.roundedBorder)
            TextField("https://…", text: $url)
                .textFieldStyle(.roundedBorder)
            Button("添加", action: addShortcut)
        }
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
            TextField("输入文字", text: $result, axis: .vertical)
            Button("生成占位结果") {
                result = FeatureServices.translatePlaceholder(result)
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
