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
    private var filtered: [AppShortcut] { store.shortcuts.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) } }
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                TextField("搜索 / Search", text: $query).textFieldStyle(.roundedBorder).padding(.horizontal)
                ZStack {
                    Circle().fill(.blue.opacity(0.1)).frame(width: 110, height: 110)
                    Button { withAnimation { store.menuOpen.toggle() } } label: { Image(systemName: "circle.grid.3x3.fill").font(.largeTitle).frame(width: 70, height: 70) }
                    if store.menuOpen {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                            let angle = Double(index) / Double(max(filtered.count, 1)) * 2 * .pi - .pi / 2
                            Button { store.open(item); store.menuOpen = false } label: { VStack { Image(systemName: item.symbol); Text(item.name).font(.caption) }.frame(width: 76, height: 54).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14)) }
                                .offset(x: cos(angle) * 125, y: sin(angle) * 125)
                        }
                    }
                }.frame(height: 300).contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 18).onEnded { _ in withAnimation { store.menuOpen.toggle() } })
                HStack { TextField("名称", text: $name).textFieldStyle(.roundedBorder); TextField("https://…", text: $url).textFieldStyle(.roundedBorder); Button("添加") { guard !name.isEmpty, !url.isEmpty else { return }; store.add(name: name, url: url); name = ""; url = "" } }
                List {
                    Section("应用") { ForEach(store.shortcuts) { item in Label(item.name, systemImage: item.symbol) }.onDelete { store.shortcuts.remove(atOffsets: $0) }.onMove { store.shortcuts.move(fromOffsets: $0, toOffset: $1) } }
                    Section("工具") { ForEach(Feature.allCases) { feature in Button { selected = feature; result = "" } label: { Label(feature.title, systemImage: feature.symbol) } } }
                }.listStyle(.insetGrouped)
            }.navigationTitle("快捷中心").toolbar { EditButton() }
        }.sheet(item: $selected) { feature in featureSheet(feature).padding() }
    }
    @ViewBuilder private func featureSheet(_ feature: Feature) -> some View {
        NavigationView { VStack(spacing: 14) {
            switch feature {
            case .screenshot: Text("截图由系统截图快捷键完成；可从照片中选择图片供 OCR 使用。")
            case .ocr:
                PhotosPicker("选择图片", selection: $photo, matching: .images).onChange(of: photo) { item in Task { if let loaded = try? await item?.loadTransferable(type: Data.self), let data = loaded, let ui = UIImage(data: data) { image = ui; FeatureServices.recognize(ui) { result = $0 } } } }
                if let image { Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180) }
            case .translate: TextField("输入文字", text: $result, axis: .vertical); Button("生成占位结果") { result = FeatureServices.translatePlaceholder(result) }
            case .storage: Text(FeatureServices.storageSummary)
            case .license: TextField("标识", text: $identity); TextField("本地演示码", text: $code); Button("校验") { result = LicenseService.validate(code, identity: identity) ? "有效" : "无效" }; Button("生成演示码") { code = LicenseService.makeCode(for: identity) }
            }
            Text(result).frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
        }.padding().navigationTitle(feature.title).toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { selected = nil } } } }
    }
}
