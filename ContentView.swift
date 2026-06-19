import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var selectedImage: UIImage?
    @State private var photosItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var diagnosis: DiagnosisResult?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 画像エリア
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.systemGray6))
                            .frame(height: 260)
                        if let img = selectedImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 260)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "leaf.circle")
                                    .font(.system(size: 60))
                                    .foregroundStyle(.green)
                                Text("作物の写真を選んでください")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    // ボタン
                    HStack(spacing: 12) {
                        PhotosPicker(selection: $photosItem, matching: .images) {
                            Label("ライブラリから選ぶ", systemImage: "photo")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .onChange(of: photosItem) { _, item in
                            Task { await loadImage(from: item) }
                        }

                        Button {
                            showCamera = true
                        } label: {
                            Label("カメラで撮影", systemImage: "camera")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    // 診断ボタン
                    Button {
                        Task { await diagnose() }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView().tint(.white)
                            }
                            Text(isLoading ? "診断中…" : "病害虫を診断する")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedImage != nil ? Color.green : Color.gray)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(selectedImage == nil || isLoading)

                    // エラー
                    if let err = errorMessage {
                        Text(err)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }

                    // 診断結果
                    if let result = diagnosis {
                        DiagnosisCard(result: result)
                    }
                }
                .padding()
            }
            .navigationTitle("作物ドクター")
            .navigationBarTitleDisplayMode(.large)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraView(image: $selectedImage)
                .ignoresSafeArea()
        }
    }

    func loadImage(from item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let img  = UIImage(data: data) else { return }
        selectedImage = img
        diagnosis     = nil
    }

    func diagnose() async {
        guard let img = selectedImage,
              let data = img.jpegData(compressionQuality: 0.7) else { return }
        isLoading    = true
        errorMessage = nil
        diagnosis    = nil
        defer { isLoading = false }
        do {
            diagnosis = try await DiagnosisService.shared.analyze(imageData: data)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
