import Foundation

// ============================================================================
// JOSH'S PIECE (PLAN.md, learning piece 2): turn minutes into text.
//
// Goal: given a whole number of minutes, return friendly text like:
//     0   -> "0 min"
//     45  -> "45 min"
//     60  -> "1 h"
//     95  -> "1 h 35 min"
//     125 -> "2 h 5 min"
//
// Hints:
//   - Integer division (/) and remainder (%) split minutes into hours and leftovers.
//   - String interpolation builds the text: "\(hours) h"
//   - Decide what to do when hours or leftover minutes are zero.
//
// The end-of-session summary in the menu already calls this, so you'll see
// your version as soon as it builds. Ask Claude to review it when done.
// ============================================================================

/// Friendly text for a number of minutes, such as "1 h 35 min".
func durationText(minutes: Int) -> String {
    let hours = minutes / 60
    let leftovers = minutes % 60
    
    if hours == 0 {
        return "\(leftovers) min"
    } else if leftovers == 0 {
        return "\(hours) h"
    } else {
        return "\(hours) h \(leftovers) min"
    }
}
   
    
    
