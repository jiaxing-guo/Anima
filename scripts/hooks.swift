#!/usr/bin/env swift
import Foundation

typealias Object = [String: Any]
func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

let args = CommandLine.arguments
guard args.count == 2, ["install", "remove"].contains(args[1]) else {
  fail("Usage: swift scripts/hooks.swift install|remove")
}
let install = args[1] == "install"
let fm = FileManager.default
let env = ProcessInfo.processInfo.environment
let home = URL(fileURLWithPath: env["HOME"]!)
let root =
  env["CODEX_HOME"].map { URL(fileURLWithPath: $0) } ?? home.appendingPathComponent(".codex")
let file = root.appendingPathComponent("hooks.json")
let helper = "Applications/Anima.app/Contents/MacOS/AnimaEvent"
if install && !fm.isExecutableFile(atPath: home.appendingPathComponent(helper).path) {
  fail("Install Anima first.")
}
let events = [
  "UserPromptSubmit", "PreToolUse", "PermissionRequest", "PostToolUse", "Stop", "Interrupt",
]
let command = #""$HOME/Applications/Anima.app/Contents/MacOS/AnimaEvent""#
let group: Object = ["hooks": [["type": "command", "command": command, "timeout": 2]]]
do {
  if (try? fm.destinationOfSymbolicLink(atPath: file.path)) != nil {
    fail("Refusing to replace a symlink. Edit the target manually.")
  }
  let exists = fm.fileExists(atPath: file.path)
  if !exists && !install {
    print("No hooks file.")
    exit(0)
  }
  let original = exists ? try Data(contentsOf: file) : Data("{}".utf8)
  guard var doc = try JSONSerialization.jsonObject(with: original) as? Object,
    var hooks = (doc["hooks"] ?? Object()) as? Object
  else { fail("Expected a JSON object with a hooks dictionary.") }
  var changed = false
  for event in events {
    guard var groups = (hooks[event] ?? [Object]()) as? [Object] else {
      fail("Invalid group for " + event)
    }
    let matches: (Object) -> Bool = { NSDictionary(dictionary: $0).isEqual(to: group) }
    if install {
      if groups.contains(where: matches) { continue }
      groups.append(group)
    } else {
      guard groups.contains(where: matches) else { continue }
      groups.removeAll(where: matches)
    }
    changed = true
    if groups.isEmpty { hooks.removeValue(forKey: event) } else { hooks[event] = groups }
  }
  if !changed {
    print("Already configured.")
    exit(0)
  }
  doc["hooks"] = hooks
  let data = try JSONSerialization.data(
    withJSONObject: doc, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
  try fm.createDirectory(at: root, withIntermediateDirectories: true)
  if exists {
    let backup = root.appendingPathComponent("hooks.json.before-anima-" + UUID().uuidString)
    try fm.copyItem(at: file, to: backup)
    print("Backup: " + backup.path)
  }
  try data.write(to: file, options: .atomic)
  print(
    install
      ? "Review the six AnimaEvent commands in Codex /hooks before trusting them."
      : "Removed Anima hooks.")
} catch { fail(error.localizedDescription) }
