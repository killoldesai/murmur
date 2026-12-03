import Foundation

/// Which notes are ticked while the person picks several to share, export or delete.
public struct NoteSelection: Equatable {
    public private(set) var ids: Set<UUID> = []
    public private(set) var isActive = false

    public init() {}

    public var count: Int { ids.count }
    public var isEmpty: Bool { ids.isEmpty }

    public mutating func begin() {
        isActive = true
        ids = []
    }

    /// Leaves selecting and forgets the ticks.
    public mutating func end() {
        isActive = false
        ids = []
    }

    public func contains(_ id: UUID) -> Bool { ids.contains(id) }

    public mutating func toggle(_ id: UUID) {
        if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
    }

    /// Ticks every given note, or clears them when all of them are already ticked.
    public mutating func toggleAll(_ all: [UUID]) {
        if isAll(of: all) { ids = [] } else { ids = Set(all) }
    }

    public func isAll(of all: [UUID]) -> Bool {
        !all.isEmpty && all.allSatisfy(ids.contains)
    }

    /// Ticks everything from `anchor` to `target` in the shown order (Shift-click on the Mac).
    /// Does nothing when either note is not in `all`.
    public mutating func selectRange(from anchor: UUID, to target: UUID, in all: [UUID]) {
        guard let a = all.firstIndex(of: anchor), let t = all.firstIndex(of: target) else { return }
        isActive = true
        ids = Set(all[min(a, t)...max(a, t)])
    }

    /// Drops ticks for notes that are gone (deleted here or on another device).
    public mutating func prune(keeping existing: [UUID]) {
        ids.formIntersection(existing)
    }

    /// "Select notes" until something is ticked, then "3 selected".
    public var title: String {
        ids.isEmpty ? "Select notes" : "\(ids.count) selected"
    }

    /// The ticked notes, in the order they are shown.
    public func picked<Item>(from items: [Item], id: (Item) -> UUID) -> [Item] {
        items.filter { ids.contains(id($0)) }
    }

    /// The text of the delete confirmation.
    public var deleteQuestion: String {
        ids.count == 1 ? "Delete this note?" : "Delete \(ids.count) notes?"
    }
}
