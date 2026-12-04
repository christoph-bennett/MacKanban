import Testing
@testable import KanbanCore

/// The texts in the Archive window (spec 0003).
struct ArchiveTextTests {
    /// The ⓘ beside "Counts" (archive tickets 07 and 08).
    @Test func theCountsExplanationSaysHowLongACardGivesRoomAndThatRoomStopsAtTwenty() {
        #expect(Capacity.countsExplanation ==
            "Done or Archived Cards each give you room for one more Card, for 14 days after they moved to Done. "
            + "The bar shows how much of that time is left. After that, the Card stays here but no longer gives you room. "
            + "The Board never has room for more than 20 Open Cards, however many you finish.")
    }
}
