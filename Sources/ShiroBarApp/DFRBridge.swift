import AppKit
import Darwin
import Foundation
import ObjectiveC

@MainActor
final class DFRBridge {
    static let shared = DFRBridge()

    private typealias PresentWithPlacementIMP = @convention(c) (AnyClass, Selector, NSTouchBar, Int, NSString?) -> Void
    private typealias PresentSimpleIMP = @convention(c) (AnyClass, Selector, NSTouchBar, NSString?) -> Void
    private typealias TouchBarActionIMP = @convention(c) (AnyClass, Selector, NSTouchBar) -> Void
    private typealias TrayItemActionIMP = @convention(c) (AnyClass, Selector, NSTouchBarItem) -> Void

    private typealias DFRSetCloseBoxFunc = @convention(c) (ObjCBool) -> Void
    private typealias DFRSetPresenceFunc = @convention(c) (CFString, ObjCBool) -> Void
    private typealias DFRGetScreenSizeFunc = @convention(c) () -> CGSize

    private let dfrHandle: UnsafeMutableRawPointer?
    private let setCloseBoxFn: DFRSetCloseBoxFunc?
    private let setPresenceFn: DFRSetPresenceFunc?
    private let getScreenSizeFn: DFRGetScreenSizeFunc?

    private let presentWithPlacementSel = Selector(("presentSystemModalTouchBar:placement:systemTrayItemIdentifier:"))
    private let presentSimpleSel = Selector(("presentSystemModalTouchBar:systemTrayItemIdentifier:"))
    private let dismissSel = Selector(("dismissSystemModalTouchBar:"))
    private let minimizeSel = Selector(("minimizeSystemModalTouchBar:"))
    private let addTraySel = Selector(("addSystemTrayItem:"))
    private let removeTraySel = Selector(("removeSystemTrayItem:"))

    private let presentWithPlacementIMP: PresentWithPlacementIMP?
    private let presentSimpleIMP: PresentSimpleIMP?
    private let dismissIMP: TouchBarActionIMP?
    private let minimizeIMP: TouchBarActionIMP?
    private let addTrayIMP: TrayItemActionIMP?
    private let removeTrayIMP: TrayItemActionIMP?

    private init() {
        let handle = dlopen("/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation", RTLD_LAZY)
        self.dfrHandle = handle

        if let handle {
            if let sym = dlsym(handle, "DFRSystemModalShowsCloseBoxWhenFrontMost") {
                self.setCloseBoxFn = unsafeBitCast(sym, to: DFRSetCloseBoxFunc.self)
            } else {
                self.setCloseBoxFn = nil
            }
            if let sym = dlsym(handle, "DFRElementSetControlStripPresenceForIdentifier") {
                self.setPresenceFn = unsafeBitCast(sym, to: DFRSetPresenceFunc.self)
            } else {
                self.setPresenceFn = nil
            }
            if let sym = dlsym(handle, "DFRGetScreenSize") {
                self.getScreenSizeFn = unsafeBitCast(sym, to: DFRGetScreenSizeFunc.self)
            } else {
                self.getScreenSizeFn = nil
            }
        } else {
            self.setCloseBoxFn = nil
            self.setPresenceFn = nil
            self.getScreenSizeFn = nil
        }

        if let m = class_getClassMethod(NSTouchBar.self, presentWithPlacementSel) {
            self.presentWithPlacementIMP = unsafeBitCast(method_getImplementation(m), to: PresentWithPlacementIMP.self)
        } else {
            self.presentWithPlacementIMP = nil
        }

        if let m = class_getClassMethod(NSTouchBar.self, presentSimpleSel) {
            self.presentSimpleIMP = unsafeBitCast(method_getImplementation(m), to: PresentSimpleIMP.self)
        } else {
            self.presentSimpleIMP = nil
        }

        if let m = class_getClassMethod(NSTouchBar.self, dismissSel) {
            self.dismissIMP = unsafeBitCast(method_getImplementation(m), to: TouchBarActionIMP.self)
        } else {
            self.dismissIMP = nil
        }

        if let m = class_getClassMethod(NSTouchBar.self, minimizeSel) {
            self.minimizeIMP = unsafeBitCast(method_getImplementation(m), to: TouchBarActionIMP.self)
        } else {
            self.minimizeIMP = nil
        }

        if let m = class_getClassMethod(NSTouchBarItem.self, addTraySel) {
            self.addTrayIMP = unsafeBitCast(method_getImplementation(m), to: TrayItemActionIMP.self)
        } else {
            self.addTrayIMP = nil
        }

        if let m = class_getClassMethod(NSTouchBarItem.self, removeTraySel) {
            self.removeTrayIMP = unsafeBitCast(method_getImplementation(m), to: TrayItemActionIMP.self)
        } else {
            self.removeTrayIMP = nil
        }
    }

    var supportsSystemModalTouchBar: Bool {
        presentWithPlacementIMP != nil || presentSimpleIMP != nil
    }

    var touchBarScreenSize: CGSize {
        if let size = getScreenSizeFn?(), size.width > 100, size.height >= 20 {
            return size
        }
        return CGSize(width: 1085.0, height: 30.0)
    }

    func setShowsCloseBoxWhenFrontMost(_ shows: Bool) {
        setCloseBoxFn?(ObjCBool(shows))
    }

    func addSystemTrayItem(_ item: NSTouchBarItem) {
        addTrayIMP?(NSTouchBarItem.self, addTraySel, item)
    }

    func removeSystemTrayItem(_ item: NSTouchBarItem) {
        removeTrayIMP?(NSTouchBarItem.self, removeTraySel, item)
    }

    func setControlStripPresence(_ present: Bool, for identifier: NSTouchBarItem.Identifier) {
        setPresenceFn?(identifier.rawValue as CFString, ObjCBool(present))
    }

    func presentSystemModalTouchBar(
        _ touchBar: NSTouchBar,
        placement: Int,
        systemTrayItemIdentifier: NSTouchBarItem.Identifier?
    ) {
        let idStr = systemTrayItemIdentifier?.rawValue as NSString?
        if let imp = presentWithPlacementIMP {
            imp(NSTouchBar.self, presentWithPlacementSel, touchBar, placement, idStr)
        } else if let imp = presentSimpleIMP {
            imp(NSTouchBar.self, presentSimpleSel, touchBar, idStr)
        }
    }

    func dismissSystemModalTouchBar(_ touchBar: NSTouchBar) {
        dismissIMP?(NSTouchBar.self, dismissSel, touchBar)
    }
}
