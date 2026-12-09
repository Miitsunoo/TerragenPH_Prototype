# Implementation Plan - 19 UI & Logic Refinements

This plan outlines the implementation details for the 19 requested refinements across navigation, UI copy, map legends, scoring logic, profiles, and error handling.

## User Review Required

> [!IMPORTANT]
> - **Navigation Tab Removal**: The Profile tab will be removed from the bottom navigation bar since profile management is accessible from the top-left banner.
> - **Scoring Logic Adjustment**: Item 9 mandates that areas with zero available nearby lots receive a lower/penalized score.

## Proposed Changes

### [Navigation & Shell]
- **[MODIFY] [main.dart](file:///C:/Users/johnj/StudioProjects/TerragenPH_Prototype/lib/main.dart)**:
  - Remove Profile tab from bottom navigation destinations (destinations count becomes 4: Map, Compare, Messages, Saved).
  - Remove "Valenzuela City 33 barangays" subtitle below TerraGen title in top left.
  - Change profile avatar icon to default profile icon.

### [Auth & Onboarding Pages]
- **[MODIFY] [main.dart](file:///C:/Users/johnj/StudioProjects/TerragenPH_Prototype/lib/main.dart)**:
  - Sign-in page: Remove "scored block by block" text and update header to "Find your ideal business location."
  - Forgot password: Remove "prototype" text.
  - Sign-up: Make mobile number a required field with validation.

### [Map, Legends & Selected Block Sheet]
- **[MODIFY] [main.dart](file:///C:/Users/johnj/StudioProjects/TerragenPH_Prototype/lib/main.dart)**:
  - Replace Scoring and Safety settings button/modal with a Legend card/sheet explaining: Heatmap, Customer infrastructure, Competitors, Available space, Hazards.
  - Rename "Foot traffic" to "Customer generated infrastructure".
  - Remove block numbers (e.g. `Block F11`).
  - Make selected block bottom sheet expandable (DraggableScrollableSheet) to show complete nearby infrastructure and details.
  - Standardize infrastructure icons to match nearby area icons and use full words.

### [Scoring & Comparison Logic]
- **[MODIFY] [site_scoring.dart](file:///C:/Users/johnj/StudioProjects/TerragenPH_Prototype/lib/site_scoring.dart) & [site_compare.dart](file:///C:/Users/johnj/StudioProjects/TerragenPH_Prototype/lib/site_compare.dart)**:
  - Item 9: Adjust scoring factor so blocks with zero available nearby space receive a score penalty.
  - Item 16: Remove Foot traffic, Low competition, Lot availability, and Hazards breakdown rows from full comparison table.

### [Saved, Profile & Messages Tabs]
- **[MODIFY] [main.dart](file:///C:/Users/johnj/StudioProjects/TerragenPH_Prototype/lib/main.dart)**:
  - Saved tab: Remove star rating; tapping a saved location opens its detail view directly.
  - Profile page: Remove "New lot alerts" button and remove saved sites count below user email.
  - Messages tab: Replace empty text with "Select an available space and send an inquiry to the owner."
  - Inquiry service / error handling: Display network connection error inline on the page when sending inquiries fails.

## Verification Plan

### Automated Tests
- Run `flutter test` to ensure existing unit tests pass.

### Manual Verification
- Deploy app to emulator and verify all 19 requirements visually and interactively.
