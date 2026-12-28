import SwiftUI
import AppKit

@main
struct Desktop: App {
    var body: some Scene {
        Window("FolderX", id: "main") {
            Panel().frame(minWidth: 800, minHeight: 610)
        }.defaultSize(width: 940, height: 680)
    }
}

struct Panel: View {
    let actions: [String] = ["list", "add", "search", "open", "dialog", "forget"]
    let fields: [String: [String]] = ["list": [], "add": ["Folder"], "search": ["Query"], "open": ["Folder"], "dialog": ["Folder"], "forget": ["Folder"]]
    @State private var selected = 0
    @State private var input = ["", "", ""]
    @State private var output = "Ready. Choose an operation."
    @State private var busy = false
    @State private var confirm = false
    @State private var failed = false
    var action: String { actions[selected] }
    var args: [String] {
        [action] + Array(input.prefix(fields[action]!.count))
    }
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: "folder").font(.largeTitle).foregroundStyle(.mint)
                Text("FolderX").font(.title2.bold())
                Text("Save folders and jump to a file dialog.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Divider().padding(.vertical, 6)
                ForEach(actions.indices, id: \.self) { i in
                    Button {
                        selected = i
                        input = ["", "", ""]
                    } label: {
                        HStack {
                            Image(systemName: selected == i ? "circle.inset.filled" : "circle")
                            Text(actions[i].capitalized)
                            Spacer()
                        }.padding(9).background(selected == i ? Color.mint.opacity(0.18) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                    }.buttonStyle(.plain)
                }
                Spacer()
                Button("CLI reference") { launch(["--help"]) }
            }.padding(22).frame(width: 225).background(.thinMaterial).disabled(busy)
            Divider()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(action.capitalized).font(.largeTitle.bold())
                    Spacer()
                    if busy { ProgressView().controlSize(.small) }
                    Button("Run") {
                        if ["run","install-brew","brew","rust","store","disconnect","guard","dialog","trigger"].contains(action) {
                            confirm = true
                        } else { launch(args) }
                    }.buttonStyle(.borderedProminent).tint(.teal).keyboardShortcut(.return, modifiers: .command).disabled(busy)
                }

                ForEach(Array(fields[action]!.enumerated()), id: \.offset) { i, label in
                    HStack {
                        Text(label).frame(width: 135, alignment: .leading)
                        TextField(label, text: $input[i]).textFieldStyle(.roundedBorder)
                        if label.lowercased().contains("folder") || label.contains("snapshot") || label.contains("destination") || label.contains("WAV") {
                            Button("Browse") { choose(i, label) }
                        }
                    }.disabled(busy)
                }
                Divider()
                HStack {
                    Text("Activity").font(.headline)
                    Spacer()
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(output, forType: .string)
                    }.buttonStyle(.link)
                }
                ScrollView([.vertical, .horizontal]) {
                    Text(output).font(.system(.body, design: .monospaced))
                        .foregroundColor(failed ? .orange : .primary).textSelection(.enabled).padding(14)
                }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
            }.padding(26)
        }.alert("Run \(action)?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("Continue") { launch(args) }
        } message: { Text(action == "dialog" ? "After continuing, focus a file sheet within four seconds." : args.joined(separator: "\n")) }
    }

    func choose(_ i: Int, _ label: String) {
        if label.hasPrefix("New") {
            let dialog = NSSavePanel()
            if dialog.runModal() == .OK { input[i] = dialog.url?.path ?? "" }
        } else {
            let dialog = NSOpenPanel()
            dialog.canChooseDirectories = !label.contains("WAV")
            dialog.canChooseFiles = !dialog.canChooseDirectories
            if dialog.runModal() == .OK { input[i] = dialog.url?.path ?? "" }
        }
    }

    func launch(_ arguments: [String]) {
        guard !busy else { return }
        busy = true
        failed = false
        output = "Running " + arguments[0] + "…"
        DispatchQueue.global(qos: .userInitiated).async {
            let task = Process()
            task.executableURL = Bundle.main.url(forResource: "folderx", withExtension: nil)
            task.arguments = arguments
            var env = ProcessInfo.processInfo.environment
            env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:" + NSHomeDirectory() + "/.cargo/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
            task.environment = env
            let pipe = Pipe()
            task.standardOutput = pipe
            task.standardError = pipe
            do {
                try task.run()
                let result = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                task.waitUntilExit()
                DispatchQueue.main.async {
                    failed = task.terminationStatus != 0
                    output = result.isEmpty ? "Done" : result
                    busy = false
                }
            } catch {
                DispatchQueue.main.async { failed = true; output = error.localizedDescription; busy = false }
            }
        }
    }

}
