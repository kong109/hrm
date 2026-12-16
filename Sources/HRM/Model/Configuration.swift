struct Configuration: Codable, Equatable {
    var enabled: Bool
    var quickTapTermMs: Int
    var requirePriorIdleMs: Int
    var bilateralFiltering: Bool
    var holdTriggerOnRelease: Bool
    /// A key held at least this long when an eligible other key is pressed
    /// becomes a hold right away, so a rolled shortcut still fires. 0 disables.
    var holdTermMs: Int
    var keyBindings: [KeyBinding]

    func effectiveQuickTapTerm(for binding: KeyBinding) -> Int {
        binding.quickTapTermMs ?? quickTapTermMs
    }

    func effectiveRequirePriorIdle(for binding: KeyBinding) -> Int {
        binding.requirePriorIdleMs ?? requirePriorIdleMs
    }

    func effectiveBilateralFiltering(for binding: KeyBinding) -> Bool {
        binding.bilateralFiltering ?? bilateralFiltering
    }

    func binding(for keyCode: UInt16) -> KeyBinding? {
        keyBindings.first { $0.keyCode == keyCode && $0.enabled }
    }
}

extension Configuration {
    private enum CodingKeys: String, CodingKey {
        case enabled, quickTapTermMs, requirePriorIdleMs, bilateralFiltering
        case holdTriggerOnRelease, holdTermMs, keyBindings
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try c.decode(Bool.self, forKey: .enabled)
        quickTapTermMs = try c.decode(Int.self, forKey: .quickTapTermMs)
        requirePriorIdleMs = try c.decode(Int.self, forKey: .requirePriorIdleMs)
        bilateralFiltering = try c.decode(Bool.self, forKey: .bilateralFiltering)
        holdTriggerOnRelease = try c.decode(Bool.self, forKey: .holdTriggerOnRelease)
        holdTermMs = try c.decodeIfPresent(Int.self, forKey: .holdTermMs)
            ?? DefaultConfiguration.holdTermMs
        keyBindings = try c.decode([KeyBinding].self, forKey: .keyBindings)
    }
}
