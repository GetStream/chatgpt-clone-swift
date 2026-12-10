import StreamAgentsUI
import SwiftUI
import UIKit

/// Takes a photo for the next question. The SDK's own camera picker is internal to its photo
/// sheet, so the "+" menu's Camera has this one; the photo goes in the composer's attachments
/// as a temporary file, which the composer removes once it is no longer needed.
struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (AttachmentLocation) -> Void

    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker

        init(parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.85) {
                let url = FileManager.default.temporaryDirectory.appending(path: "camera-\(UUID().uuidString).jpg")
                if (try? data.write(to: url)) != nil {
                    parent.onCapture(AttachmentLocation(url: url, isTemporary: true))
                }
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

/// A file from the Files app, copied where the composer may read and later remove it.
enum PickedFile {
    static func temporaryCopy(of url: URL) -> AttachmentLocation? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let copy = FileManager.default.temporaryDirectory.appending(path: "file-\(UUID().uuidString)-\(url.lastPathComponent)")
        do {
            try FileManager.default.copyItem(at: url, to: copy)
            return AttachmentLocation(url: copy, isTemporary: true)
        } catch {
            return nil
        }
    }
}
