import TyphonCore

/// AppleScript source for each Terminal.app operation.
///
/// Kept separate from execution so the generated scripts can be checked in tests.
enum TerminalScript {
  typealias Literal = AppleScriptLiteral

  /// Replies with a reference to the new tab, such as `tab 1 of window id 7801`.
  static func openWindow(running command: String) -> String {
    terminal(["return do script \(Literal.string(command))"])
  }

  static func windowID(forTTY tty: String) -> String {
    terminal([
      """
      repeat with w in windows
      	repeat with t in tabs of w
      		if tty of t is \(Literal.string(tty)) then return id of w
      	end repeat
      end repeat
      return missing value
      """
    ])
  }

  /// Replies with a list of every window's ID.
  static func openWindows() -> String {
    terminal(["return id of every window"])
  }

  /// Shows the windows and brings them forward in order, leaving where they
  /// go to `WindowMover`.
  static func arrange(_ windows: [TerminalWindowID]) -> String {
    terminal(
      windows.map { window in
        """
        try
        	set w to window id \(window)
        	set miniaturized of w to false
        	set visible of w to true
        	set frontmost of w to true
        end try
        """
      })
  }

  static func frame(of window: TerminalWindowID) -> String {
    terminal(["return bounds of window id \(window)"])
  }

  /// Terminal misplaces windows this way when there's a display above the main
  /// one, so this is only a fallback; see `WindowMover`.
  static func setFrames(_ placements: [WindowPlacement]) -> String {
    terminal(
      placements.map {
        "try\n\tset bounds of window id \($0.window) to \(Literal.bounds($0.frame))\nend try"
      })
  }

  /// Replies with a list holding, for each window in turn, its
  /// `{foreground, background}` or `missing value` if it has gone.
  static func colors(of windows: [TerminalWindowID]) -> String {
    terminal(
      ["set replies to {}"]
        + windows.map { window in
          """
          try
          	set t to selected tab of window id \(window)
          	set end of replies to {normal text color of t, background color of t}
          on error
          	set end of replies to missing value
          end try
          """
        } + ["return replies"])
  }

  static func setColors(_ colors: [TerminalWindowID: ColorPair]) -> String {
    terminal(
      colors.sorted { $0.key < $1.key }.map { window, colors in
        var lines = ["try", "\tset t to selected tab of window id \(window)"]
        if let foreground = colors.foreground {
          lines.append("\tset normal text color of t to \(foreground.appleScriptLiteral)")
        }
        if let background = colors.background {
          lines.append("\tset background color of t to \(background.appleScriptLiteral)")
        }
        return (lines + ["end try"]).joined(separator: "\n")
      })
  }

  static func setProfile(_ name: String, of window: TerminalWindowID) -> String {
    terminal([
      "set current settings of selected tab of window id \(window) to settings set \(Literal.string(name))"
    ])
  }

  static func set(_ property: String, to value: Bool, of windows: [TerminalWindowID]) -> String {
    terminal(windows.map { "try\n\tset \(property) of window id \($0) to \(value)\nend try" })
  }

  static func close(_ windows: [TerminalWindowID]) -> String {
    terminal(windows.map { "try\n\tclose window id \($0)\nend try" })
  }

  static func history(of window: TerminalWindowID) -> String {
    terminal(["return history of selected tab of window id \(window)"])
  }

  static func send(
    _ keystroke: Keystroke, to windows: [TerminalWindowID], thenFocus focus: TerminalWindowID?
  ) -> String {
    var lines = ["tell application \"Terminal\" to activate"]
    for window in windows {
      lines += [
        "tell application \"Terminal\" to set frontmost of window id \(window) to true",
        "delay 0.05",
        "tell application \"System Events\" to keystroke \(Literal.string(keystroke.key)) using {\(keystroke.modifiers.joined(separator: ", "))}",
        "delay 0.05",
      ]
    }
    if let focus {
      lines.append("tell application \"Terminal\" to set frontmost of window id \(focus) to true")
    }
    return lines.joined(separator: "\n")
  }

  private static func terminal(_ statements: [String]) -> String {
    let body =
      statements
      .flatMap { $0.split(separator: "\n", omittingEmptySubsequences: false) }
      .map { "\t" + $0 }
      .joined(separator: "\n")
    return "tell application \"Terminal\"\n\(body)\nend tell"
  }
}

/// A key press sent through System Events.
struct Keystroke: Hashable {
  var key: String
  var modifiers: [String]

  init(for shortcut: TerminalShortcut) {
    switch shortcut {
    case .splitPane: self.init(key: "d", modifiers: ["command down"])
    case .closeSplitPane: self.init(key: "d", modifiers: ["command down", "shift down"])
    case .biggerFont: self.init(key: "+", modifiers: ["command down"])
    case .smallerFont: self.init(key: "-", modifiers: ["command down"])
    }
  }

  init(key: String, modifiers: [String]) {
    self.key = key
    self.modifiers = modifiers
  }
}
