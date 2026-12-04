/// The Archive window's texts that come from the Capacity rules (spec 0003).
public extension Capacity {
    /// The ⓘ beside "Counts" (archive tickets 07 and 08). The days are the Throughput
    /// window the bars drain over; the last sentence names the cap on Capacity as a
    /// whole, since finished Cards alone never take the Board past it.
    static var countsExplanation: String {
        "Done or Archived Cards each give you room for one more Card, for \(throughputWindowDays) days after they moved to Done. "
            + "The bar shows how much of that time is left. After that, the Card stays here but no longer gives you room. "
            + "The Board never has room for more than \(cap) Open Cards, however many you finish."
    }
}
