import Foundation

extension TrackingProvider {
    var telemetryName: String {
        switch self {
        case .windowServer: return "ws"
        case .workspace: return "workspace"
        case .accessibility: return "ax"
        case .annotatedSession: return "type13"
        }
    }
}

extension AxProviderLifecycle {
    var telemetryName: String {
        switch self {
        case .unregistered: return "unregistered"
        case .registering: return "registering"
        case .healthy: return "healthy"
        case .degraded: return "degraded"
        case .unresponsive: return "unresponsive"
        case .recovering: return "recovering"
        case .globalPermissionFailure: return "globalPermissionFailure"
        }
    }
}

extension AxNotificationCapability {
    var telemetryName: String {
        switch self {
        case .focusedWindowChanged: return "focusedWindow"
        case .mainWindowChanged: return "mainWindow"
        case .titleChanged: return "titleChanged"
        case .focusedTabChanged: return "focusedTab"
        case .windowCreated: return "windowCreated"
        case .elementDestroyed: return "elementDestroyed"
        }
    }
}

extension AxObserverError {
    var telemetryName: String {
        switch self {
        case .notificationUnsupported: return "notificationUnsupported"
        case .notImplemented: return "notImplemented"
        case .cannotComplete: return "cannotComplete"
        case .invalidUIElement: return "invalidUIElement"
        case .apiDisabled: return "apiDisabled"
        case .invalidObserver: return "invalidObserver"
        case .invalidArgument: return "invalidArgument"
        case .genericFailure: return "genericFailure"
        }
    }
}
