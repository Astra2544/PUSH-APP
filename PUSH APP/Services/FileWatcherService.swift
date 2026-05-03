import Foundation

final class FileWatcherService {
    private var source: DispatchSourceFileSystemObject?
    private var folderPath: String?
    private var changeCallback: (() -> Void)?
    private let queue = DispatchQueue(label: "com.pushapp.filewatcher", qos: .utility)

    private var lastEventTime: Date?
    private var debounceInterval: TimeInterval = 2.0

    deinit {
        stopMonitoring()
    }

    func startMonitoring(path: String, onChange: @escaping () -> Void) {
        stopMonitoring()

        self.folderPath = path
        self.changeCallback = onChange

        let fileDescriptor = open(path, O_EVTONLY)

        guard fileDescriptor >= 0 else {
            print("FileWatcher: Could not open path \(path)")
            return
        }

        source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: [.write, .extend, [.attrib], [.delete], [.rename]],
            queue: queue
        )

        source?.setEventHandler { [weak self] in
            self?.handleFileSystemEvent()
        }

        source?.setCancelHandler { [weak self] in
            if let fd = self?.source?.fileDescriptor {
                close(fd)
            }
        }

        source?.resume()

        print("FileWatcher: Started monitoring \(path)")
    }

    func stopMonitoring() {
        source?.cancel()
        source = nil
        folderPath = nil
        changeCallback = nil
        lastEventTime = nil
    }

    private func handleFileSystemEvent() {
        let now = Date()

        if let lastTime = lastEventTime, now.timeIntervalSince(lastTime) < 0.5 {
            lastEventTime = now
            return
        }

        lastEventTime = now

        DispatchQueue.main.asyncAfter(deadline: .now() + debounceInterval) { [weak self] in
            guard let self = self else { return }

            if let lastTime = self.lastEventTime,
               Date().timeIntervalSince(lastTime) >= self.debounceInterval {
                self.changeCallback?()
            }
        }
    }

    func setDebounceInterval(_ interval: TimeInterval) {
        debounceInterval = max(0.5, min(interval, 10.0))
    }

    func isMonitoring() -> Bool {
        return source != nil
    }

    func currentMonitoredPath() -> String? {
        return folderPath
    }
}

extension FileWatcherService {
    static func directoryHash(at path: String) -> String? {
        let fileManager = FileManager.default

        guard let enumerator = fileManager.enumerator(
            at: URL(fileURLWithPath: path),
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        var hashComponents: [String] = []

        while let fileURL = enumerator.nextObject() as? URL {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
                if let size = resourceValues.fileSize, let date = resourceValues.contentModificationDate {
                    let relativePath = fileURL.path.replacingOccurrences(of: path, with: "")
                    hashComponents.append("\(relativePath):\(size):\(date.timeIntervalSince1970)")
                }
            } catch {
                continue
            }
        }

        hashComponents.sort()

        let hashString = hashComponents.joined(separator: "|")

        return hashString.data(using: .utf8)?.base64EncodedString()
    }

    static func hasChanges(oldHash: String?, at path: String) -> Bool {
        let currentHash = directoryHash(at: path)
        return currentHash != oldHash
    }

    static func saveState(hash: String, to path: String) -> Bool {
        let stateURL = URL(fileURLWithPath: path).appendingPathComponent(".pushapp_state")

        let state: [String: Any] = [
            "hash": hash,
            "timestamp": Date().timeIntervalSince1970
        ]

        return (state as NSDictionary).write(to: stateURL, atomically: true)
    }

    static func loadState(from path: String) -> (hash: String, timestamp: Date)? {
        let stateURL = URL(fileURLWithPath: path).appendingPathComponent(".pushapp_state")

        guard let data = NSDictionary(contentsOf: stateURL) as? [String: Any],
              let hash = data["hash"] as? String,
              let timestamp = data["timestamp"] as? TimeInterval else {
            return nil
        }

        return (hash, Date(timeIntervalSince1970: timestamp))
    }
}