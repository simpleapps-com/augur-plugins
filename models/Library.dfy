// The augur-formal sources the models build on, in one place: each model includes this file, and
// a library file that moves (an augur-formal release) is changed here only. `augur-formal-verify`
// verifies each file alone, so the models include the sources rather than load the `.doo` files
// (wiki Proofs); an included file is resolved, not re-verified.

// foundation
include "../node_modules/@simpleapps-com/augur-formal/foundation/CalVer.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Decimals.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/DigitTexts.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Digits.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Durations.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/FoundationText.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Lists.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Scans.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Sequences.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/Utils.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/UtilsIdText.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/UtilsScanInstances.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/UtilsScans.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/UtilsSegments.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/UtilsShapes.dfy"
include "../node_modules/@simpleapps-com/augur-formal/foundation/UtilsTextFacts.dfy"

// standards
include "../node_modules/@simpleapps-com/augur-formal/standards/Bcp14.dfy"
include "../node_modules/@simpleapps-com/augur-formal/standards/Frontmatter.dfy"
include "../node_modules/@simpleapps-com/augur-formal/standards/SemVer.dfy"
include "../node_modules/@simpleapps-com/augur-formal/standards/Timestamps.dfy"

// utils
include "../node_modules/@simpleapps-com/augur-formal/utils/CodeScans.dfy"
include "../node_modules/@simpleapps-com/augur-formal/utils/PathNames.dfy"
include "../node_modules/@simpleapps-com/augur-formal/utils/TextForms.dfy"
include "../node_modules/@simpleapps-com/augur-formal/utils/UtilsClock.dfy"
include "../node_modules/@simpleapps-com/augur-formal/utils/UtilsPages.dfy"
include "../node_modules/@simpleapps-com/augur-formal/utils/WordScan.dfy"
