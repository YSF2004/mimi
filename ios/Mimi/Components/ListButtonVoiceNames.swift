import SwiftUI

extension View {
    /// Short names Voice Control listens for on the button that makes or opens tonight's list (the
    /// pick and the dish). Its title changes once the list is made, and "On your list · Open it"
    /// is a mouthful to say.
    func listButtonVoiceNames(isOnList: Bool) -> some View {
        let names: [String] = isOnList ? ["Open list", "Open my list", "On your list"] : ["Make my list", "Make list"]
        return accessibilityInputLabels(names)
    }
}
