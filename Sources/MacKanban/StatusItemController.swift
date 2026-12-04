import AppKit
import KanbanCore

/// The menu bar extra: an icon showing the Board's state at a glance, and a menu
/// with the Capacity line, the Doing Cards to finish and the everyday actions.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    var onNewCard: (() -> Void)?
    var onOpenBoard: (() -> Void)?
    /// As Window > Archive (⌘⇧A): reachable here while the Dock icon, and with it
    /// the app's menu bar, is hidden (spec 0004).
    var onOpenArchive: (() -> Void)?
    var onSettings: (() -> Void)?
    var onAbout: (() -> Void)?
    /// Moves the chosen Doing Card to Done.
    var onFinish: ((UUID) -> Void)?
    var onAddSampleCards: (() -> Void)?
    var onRemoveSampleCards: (() -> Void)?

    private let board: Board
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var refreshTimer: Timer?
    /// While the menu is open the icon is the plain template, which the menu bar
    /// highlights correctly; a coloured image would stay coloured (HIG audit, finding 10).
    private var isMenuOpen = false
    /// What the button shows now. The once-a-minute refresh reassigns nothing when
    /// it's unchanged: setting a tooltip again restarts AppKit's tooltip tracking
    /// and can pop it up with no pointer movement (ghost tooltips).
    private var shownImageKey: String?
    /// "Color the menu bar icon by Urgency" in Settings (spec 0004, story 27). Off,
    /// the icon keeps the menu bar's colour and only fills when Capacity is used up.
    var colorsByUrgency: Bool {
        didSet { if colorsByUrgency != oldValue { refresh() } }
    }

    init(board: Board, colorsByUrgency: Bool) {
        self.board = board
        self.colorsByUrgency = colorsByUrgency
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        refresh()
        // Its own timer: the Board window skips its minute refresh while hidden,
        // and the icon matters most then.
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    /// After every change, and once a minute as Cards age.
    func refresh() {
        guard let state = try? board.state() else {
            // Never a stale state, and never no icon at all: the plain icon, with
            // the menu saying the Board can't be read.
            let image = NSImage(systemSymbolName: "rectangle.split.3x1", accessibilityDescription: "MacKanban")
            image?.isTemplate = true
            update(image: image, key: "unreadable")
            return
        }
        show(state)
    }

    /// Tinted by the highest Urgency of any Open Card: neutral while none is aging,
    /// amber while one is, red once one is fully red (when Triage asks about it).
    /// Filled once there's no room for a new Card. Never tinted while the setting is off.
    func show(_ state: BoardState) {
        let urgency = Self.openCards(in: state).map(\.urgency).max() ?? 0
        let isFull = state.capacity.free <= 0
        let tint: NSColor? = if !colorsByUrgency {
            nil
        } else {
            switch urgency {
            case 1...: .systemRed
            case 0: nil
            default: .systemOrange
            }
        }
        var image = NSImage(systemSymbolName: isFull ? "rectangle.split.3x1.fill" : "rectangle.split.3x1",
                            accessibilityDescription: "MacKanban")
        if let tint, !isMenuOpen {
            // The menu bar ignores a tint on template images, so colour the symbol itself.
            image = image?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors: [tint]))
            image?.isTemplate = false
        } else {
            image?.isTemplate = true  // the menu bar's own colour, light or dark
        }
        let key = "\(isFull)-\(tint?.description ?? "none")-\(isMenuOpen)"
        update(image: image, key: key)
        // TEST 2026-11-15: static label; the changing "x of y used" label may be what macOS 27 shows as a ghost tooltip.
        item.button?.setAccessibilityLabel("MacKanban")
    }

    /// No toolTip on purpose: macOS 27 left status item tooltips on screen with no
    /// hover (seen in MacKanban and MacJot). VoiceOver still gets the accessibility label.
    private func update(image: NSImage?, key: String) {
        if key != shownImageKey {
            item.button?.image = image
            shownImageKey = key
        }
    }

    // MARK: NSMenuDelegate

    /// Built fresh each time it opens, so it never shows a Card that's gone.
    func menuNeedsUpdate(_ menu: NSMenu) {
        isMenuOpen = true  // just before it opens: the icon below is drawn as the template
        menu.removeAllItems()
        guard let state = try? board.state() else {
            menu.addItem(disabled("The Board can't be read right now."))
            addActions(to: menu)
            return
        }
        show(state)

        menu.addItem(disabled(state.capacity.usageLine))
        menu.addItem(.separator())
        menu.addItem(.sectionHeader(title: "Move to Done"))
        let doing = state.columns[.doing] ?? []
        if doing.isEmpty {
            menu.addItem(disabled("Nothing in Doing"))
        }
        for card in doing {
            let cardItem = NSMenuItem(title: card.menuTitle, action: #selector(finish(_:)), keyEquivalent: "")
            cardItem.target = self
            cardItem.representedObject = card.id
            cardItem.toolTip = card.ageLabel(in: .doing).map { "\($0). Choose to move it to Done." }
            menu.addItem(cardItem)
        }
        addSampleCardsItem(to: menu)
        addActions(to: menu)
    }

    /// "Remove Sample Cards" while any exist, Archive included; "Add Sample Cards"
    /// while the Board has no Open Cards and no Sample Cards; otherwise nothing (ADR 0005).
    private func addSampleCardsItem(to menu: NSMenu) {
        if (try? board.sampleCardCount()) ?? 0 > 0 {
            menu.addItem(.separator())
            menu.addItem(withTitle: "Remove Sample Cards…", action: #selector(removeSampleCards(_:)), keyEquivalent: "").target = self
        } else if (try? board.canAddSampleCards()) == true {
            menu.addItem(.separator())
            menu.addItem(withTitle: "Add Sample Cards", action: #selector(addSampleCards(_:)), keyEquivalent: "").target = self
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        isMenuOpen = false
        refresh()
    }

    private func addActions(to menu: NSMenu) {
        menu.addItem(.separator())
        menu.addItem(withTitle: "New Card…", action: #selector(newCard(_:)), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Open Board", action: #selector(openBoard(_:)), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Open Archive", action: #selector(openArchive(_:)), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Settings…", action: #selector(settings(_:)), keyEquivalent: "").target = self
        // Last before Quit: the least important item (MVP ticket 22).
        menu.addItem(withTitle: "About MacKanban", action: #selector(about(_:)), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit MacKanban", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
    }

    @objc private func finish(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID else { return }
        onFinish?(id)
    }

    @objc private func newCard(_ sender: Any?) { onNewCard?() }
    @objc private func openBoard(_ sender: Any?) { onOpenBoard?() }
    @objc private func openArchive(_ sender: Any?) { onOpenArchive?() }
    @objc private func settings(_ sender: Any?) { onSettings?() }
    @objc private func about(_ sender: Any?) { onAbout?() }
    @objc private func addSampleCards(_ sender: Any?) { onAddSampleCards?() }
    @objc private func removeSampleCards(_ sender: Any?) { onRemoveSampleCards?() }

    private static func openCards(in state: BoardState) -> [Card] {
        (state.columns[.backlog] ?? []) + (state.columns[.doing] ?? [])
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
