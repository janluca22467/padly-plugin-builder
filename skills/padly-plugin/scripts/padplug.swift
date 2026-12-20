import CryptoKit
import Foundation
import JavaScriptCore
import Security

let service = "de.janluca.padly.signing"
let account = "publisher"

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data(("Fehler: " + message + "\n").utf8))
    exit(1)
}

func signingKey() -> Curve25519.Signing.PrivateKey {
    let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
    var request = query
    request[kSecReturnData as String] = true
    var result: CFTypeRef?
    let status = SecItemCopyMatching(request as CFDictionary, &result)
    if status == errSecSuccess, let data = result as? Data, let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: data) {
        return key
    }
    guard status == errSecItemNotFound else { fail("Schlüsselbund nicht lesbar (\(status)).") }
    let key = Curve25519.Signing.PrivateKey()
    var item = query
    item[kSecValueData as String] = key.rawRepresentation
    item[kSecAttrLabel as String] = "Padly Plugin-Signierschlüssel"
    let added = SecItemAdd(item as CFDictionary, nil)
    guard added == errSecSuccess else { fail("Schlüssel nicht speicherbar (\(added)).") }
    print("Neuer Signierschlüssel im Schlüsselbund angelegt.")
    return key
}

func hex(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

func json(_ value: Any) -> String {
    String(decoding: (try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed])) ?? Data("null".utf8), as: UTF8.self)
}

func defaults(_ fields: Any?) -> [String: Any] {
    var values: [String: Any] = [:]
    for field in fields as? [[String: Any]] ?? [] {
        guard let key = field["key"] as? String, let type = field["type"] as? String else { continue }
        let fallback: Any = switch type {
        case "number": field["min"] ?? 0
        case "toggle": false
        case "choice": (field["options"] as? [[String: Any]])?.first?["value"] ?? ""
        default: ""
        }
        values[key] = field["default"] ?? fallback
    }
    return values
}

func smokeTest(_ code: String, _ manifest: [String: Any]) -> [String] {
    let context = JSContext()!
    var thrown: [String] = []
    context.exceptionHandler = { _, exception in thrown.append(exception?.toString() ?? "Unbekannter Fehler") }
    let permissions = manifest["permissions"] as? [String] ?? []
    context.evaluateScript("""
    var __problems = [], __states = [], __timers = [], __handlers = {};
    (function () {
      const granted = new Set(\(json(permissions)));
      const host = {};
      const expose = (permission, name, result) => { if (granted.has(permission)) host[name] = () => Promise.resolve(result); };
      expose("keyboard", "sendKey", null);
      expose("media", "media", null);
      expose("apps", "openApp", null);
      expose("shell", "runScript", null);
      expose("network", "fetch", { status: 200, body: "{}" });
      expose("notifications", "notify", null);
      globalThis.padly = {
        settings: \(json(defaults(manifest["settings"]))),
        host: Object.freeze(host),
        register: (definition) => { __handlers = definition; },
        setState: (action) => { __states.push(action); },
        log: () => {},
        every: (milliseconds, callback) => { __timers.push(callback); return __timers.length; },
        cancel: () => {}
      };
    })();
    """)
    context.evaluateScript(code)
    if !thrown.isEmpty { fail("Der Code lässt sich nicht ausführen: \(thrown.joined(separator: "; "))") }
    let actions = manifest["actions"] as? [[String: Any]] ?? []
    let identifiers = actions.compactMap { $0["id"] as? String }
    let missing = identifiers.filter {
        context.evaluateScript("typeof (__handlers.actions || {})[\(json($0))] === 'function'")?.toBool() != true
    }
    if !missing.isEmpty { fail("Ohne Funktion in padly.register: \(missing.joined(separator: ", "))") }
    context.evaluateScript("const __report = (where) => (error) => __problems.push(where + ': ' + (error && error.message || error));")
    context.evaluateScript("new Promise((resolve) => resolve(__handlers.onStart && __handlers.onStart(padly.settings))).catch(__report('onStart'));")
    for action in actions {
        guard let id = action["id"] as? String else { continue }
        context.evaluateScript("""
        new Promise((resolve) => resolve(__handlers.actions[\(json(id))](\(json(defaults(action["parameters"]))))))
          .then((result) => { if (result && result.ok === false) __problems.push(\(json(id)) + ': ' + (result.message || 'meldet ok: false')); }, __report(\(json(id))));
        """)
    }
    context.evaluateScript("__timers.forEach((callback) => { try { callback(); } catch (error) { __report('Zeitgeber')(error); } });")
    let states = context.evaluateScript("__states")?.toArray() as? [String] ?? []
    let unknown = Set(states).subtracting(identifiers)
    var problems = context.evaluateScript("__problems")?.toArray() as? [String] ?? []
    if !unknown.isEmpty { problems.append("setState für unbekannte Aktion: \(unknown.sorted().joined(separator: ", "))") }
    return problems + thrown
}

func padlyBinary() -> URL? {
    var candidates = [ProcessInfo.processInfo.environment["PADLY_APP"]].compactMap { $0 }
    let search = Process()
    let pipe = Pipe()
    search.executableURL = URL(filePath: "/usr/bin/mdfind")
    search.arguments = ["kMDItemCFBundleIdentifier == 'de.janluca.padly'"]
    search.standardOutput = pipe
    if (try? search.run()) != nil {
        candidates += String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: "\n").map(String.init)
        search.waitUntilExit()
    }
    candidates.append("/Applications/Padly.app")
    for path in candidates {
        let contents = URL(filePath: path).appending(path: "Contents")
        guard let info = NSDictionary(contentsOf: contents.appending(path: "Info.plist")), info["PadlyPluginCheck"] as? Bool == true else { continue }
        return contents.appending(path: "MacOS/Padly")
    }
    return nil
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 2, arguments[1].hasSuffix(".padplug") else { fail("Aufruf: swift padplug.swift <ordner> <ziel.padplug>") }
let manager = FileManager.default
let base = URL(filePath: manager.currentDirectoryPath, directoryHint: .isDirectory)
let source = URL(filePath: arguments[0], directoryHint: .isDirectory, relativeTo: base).absoluteURL
let target = URL(filePath: arguments[1], relativeTo: base).absoluteURL

guard let manifestData = try? Data(contentsOf: source.appending(path: "manifest.json")),
      var manifest = (try? JSONSerialization.jsonObject(with: manifestData)) as? [String: Any] else { fail("manifest.json fehlt oder ist kein gültiges JSON.") }
for key in ["id", "name", "version", "minAppVersion", "main"] where (manifest[key] as? String ?? "").isEmpty {
    fail("Im Manifest fehlt \(key).")
}
guard let code = try? String(contentsOf: source.appending(path: manifest["main"] as! String), encoding: .utf8) else { fail("Die Skriptdatei aus main fehlt.") }
let warnings = smokeTest(code, manifest)

let staging = URL.temporaryDirectory.appending(path: "padplug-\(UUID().uuidString)", directoryHint: .isDirectory)
do {
    try manager.createDirectory(at: staging, withIntermediateDirectories: true)
    defer { try? manager.removeItem(at: staging) }
    var hashes: [String: String] = [:]
    for path in manager.enumerator(atPath: source.path(percentEncoded: false))?.compactMap({ $0 as? String }).sorted() ?? [] {
        let url = source.appending(path: path)
        var isFolder: ObjCBool = false
        _ = manager.fileExists(atPath: url.path(percentEncoded: false), isDirectory: &isFolder)
        if isFolder.boolValue || url.lastPathComponent.hasPrefix(".") || ["manifest.json", "signature.json"].contains(url.lastPathComponent) { continue }
        let data = try Data(contentsOf: url)
        hashes[path] = hex(data)
        let copy = staging.appending(path: path)
        try manager.createDirectory(at: copy.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: copy)
    }
    manifest["files"] = hashes
    let encoded = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    try encoded.write(to: staging.appending(path: "manifest.json"))
    let key = signingKey()
    let signature = [
        "publicKey": key.publicKey.rawRepresentation.base64EncodedString(),
        "signature": try key.signature(for: encoded).base64EncodedString()
    ]
    try JSONSerialization.data(withJSONObject: signature, options: [.sortedKeys]).write(to: staging.appending(path: "signature.json"))
    try manager.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? manager.removeItem(at: target)
    let zip = Process()
    zip.executableURL = URL(filePath: "/usr/bin/zip")
    zip.currentDirectoryURL = staging
    zip.arguments = ["-q", "-X", "-r", target.path(percentEncoded: false), "."]
    try zip.run()
    zip.waitUntilExit()
    guard zip.terminationStatus == 0 else { fail("Packen fehlgeschlagen.") }
} catch {
    fail(error.localizedDescription)
}

for warning in warnings {
    print("Warnung: \(warning)")
}
if let binary = padlyBinary() {
    let check = Process()
    check.executableURL = binary
    check.arguments = ["--check-plugin", target.path(percentEncoded: false)]
    try check.run()
    check.waitUntilExit()
    if check.terminationStatus != 0 {
        try? manager.removeItem(at: target)
        exit(1)
    }
} else {
    print("Hinweis: Kein passendes Padly gefunden. Die volle Prüfung findet erst beim Import statt.")
}
print("Fertig: \(arguments[1])")
