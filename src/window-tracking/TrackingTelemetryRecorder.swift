import Cocoa

/// The live end of `TrackingTelemetryState`: the one place the running app writes into it. Main-thread only,
/// like the model it observes.
///
/// **It observes and never decides.** Every entry point here is called after the decision it describes has
/// already been made — by `AttentionEngine`, by `AxObserverRegistry`, by `WindowAttentionEvents` — so
/// switching telemetry off cannot change what AltTab does. Release builds do: the only readers are the
/// debug-only `--qa-state` and `--qa-telemetry`, so every entry point compiles to an empty body there.
enum TrackingTelemetryRecorder {

    // MARK: attention

    /// One committed attention decision, whoever made it.
    static func attentionCommitted(pid: pid_t, wid: CGWindowID, processGeneration: UInt64?,
                                   source: TrackingProvider, reason: String, status: String) {
    }

    /// A provider named a window and the rules declined it.
    static func attentionRefused(pid: pid_t, wid: CGWindowID, source: TrackingProvider, reason: String) {
    }

    static func trackingGenerationChanged() {
    }

    static func processExited(_ pid: pid_t) {
    }

    // MARK: AX provider health

    static func axProviderHealth(pid: pid_t, state providerState: AxProviderLifecycle,
                                 observerGeneration: UInt64, attempts: Int,
                                 capabilities: [AxNotificationCapability], lastError: AxObserverError?) {
    }

    static func axProviderFailed(_ process: ProcessGeneration, _ error: AxObserverError) {
    }

    static func axNotification(_ pid: pid_t) {
    }

    /// A focused-tab notification, recorded with the window it named. **Nothing acts on it**, and the probe
    /// is off by default (`AxNotificationCapability.focusedTabProbeEnabled`): the go/no-go for this channel
    /// is a measurement, and this is the measurement.
    static func axFocusedTabSignal(pid: pid_t, wid: CGWindowID) {
    }

    // MARK: the click channel

    static func sessionTapEvent(subtype: Int, pid: pid_t?, wid: CGWindowID?, decoded: Bool) {
    }

    /// A window losing key. Counted, never used to name a winner.
    static func attentionResign(pid: pid_t, wid: CGWindowID, subtype: Int) {
    }

    static func attentionTapInvalid(subtype: Int?) {
    }

    static func attentionTapLifecycle(installed: Bool, enabled: Bool) {
    }

}
