import qs.core
import Quickshell

Scope {
    Variants {
        model: Utilities.shot || Utilities.message ? Quickshell.screens : []
        CapturePreview {}
    }
    Variants {
        model: Utilities.page === "clipboard" ? Quickshell.screens : []
        ClipboardPopup {}
    }
    Variants {
        model: Utilities.page === "color" ? Quickshell.screens.filter(s => s.name === Utilities.output) : []
        UtilityResult {}
    }
    Variants {
        model: Utilities.editing ? Quickshell.screens.filter(s => s.name === Utilities.output) : []
        CaptureEditor {}
    }
}
