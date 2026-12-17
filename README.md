# Standings

A SwiftUI iOS application for displaying and exploring tournament standings in a responsive, accessible table.

Standings loads local football table data and presents it with frozen position and club columns, synchronized horizontal and vertical scrolling, recent-match indicators, Dynamic Type support, and an expandable abbreviation legend.

## Build & Run Instructions

### Requirements

- Xcode 27 or later
- iOS 27.3+ deployment target
- Swift 5

### Clone the Repository

```sh
git clone https://github.com/leomesou/standings.git
cd standings
```

### Open and Run

1. Open `Standings.xcodeproj` in Xcode.
2. Select the **Standings** scheme.
3. Choose an iPhone simulator or a compatible device.
4. Build and run with **Run** (`⌘ + R`).

The app loads its bundled standings from `Standings/table-data.json`. No API keys or network services are required.

## Architecture Overview

### The Composable Architecture

- **State and reducer:** `StandingsFeature` owns loading state, table data, viewport dimensions, column widths, and scroll offsets.
- **Data models:** `StandingsDocument` decodes the bundled JSON and maps it into presentation-ready columns and rows.
- **Dependency:** `StandingsClient` provides a testable async data-loading boundary.
- **Views:** SwiftUI views remain focused on rendering the table, loading state, and abbreviation legend.

### Key Features and Design Decisions

- The position and club columns stay frozen while the remaining standings columns scroll horizontally.
- Table headers and body rows share a single scroll offset.
- Drag gestures and VoiceOver scroll actions use the same scroll calculations.
- Column widths are measured from the relevant headers and values, then adapted for Dynamic Type.
- Recent match results are rendered as accessible win, draw, and loss icons.
- Table data and presentation state are validated before rendering.
- An expandable legend explains the table abbreviations.

## Frameworks and APIs

| Technology | Purpose |
| --- | --- |
| **SwiftUI** | Declarative application and table UI |
| **The Composable Architecture** | State management, effects, and test dependencies |
| **Foundation** | JSON decoding and data types |
| **UIKit** | Dynamic Type font measurement and text metrics |
| **Swift Testing** | Unit and reducer tests |
| **XCUIAutomation** | User interface and accessibility tests |

No third-party frameworks are used beyond Swift Package Manager dependencies.

## Testing

Run the unit tests and UI tests from Xcode using the **StandingsTests** and **StandingsUITests** schemes.

The test suite covers:

- Bundled JSON decoding and row ordering
- Table data validation
- Data loading and retry behavior
- Column sizing and Dynamic Type
- Scroll bounds and synchronization
- VoiceOver labels and the abbreviation legend
