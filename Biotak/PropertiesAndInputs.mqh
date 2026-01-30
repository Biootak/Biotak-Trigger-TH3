#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property version "3.05"
#property strict
#property indicator_chart_window
#property description "Version 3.05 - Build Configuration System Added"
#property description "Debug/Production modes with compile-time optimization"

#include "ConstantsAndEnums.mqh"

//============================================================================
//  SECTION 1: GENERAL & DISPLAY SETTINGS
//============================================================================

// General
input string Group_Separator_General = "================ General ================";
input group "General"
input string inpObjectPrefix = "THLevels";  // Object Prefix
input string inpHideKey = "F";  // Hide/Show Key
input string inpLockKey = "G";  // Lock/Unlock Timeframe Key
input bool inpDebugMode = false;  // [DEPRECATED] Use BuildConfig.mqh instead

// Base Price Update Settings
input string Group_Separator_BasePrice = "================ Base Price Update ================";
input group "Base Price Update"
input bool inpBasePriceThresholdEnabled = true;  // Enable Threshold Filter
input double inpBasePriceThresholdPercent = 0.066;  // M1 Power Threshold % (0.001-10.0)
input bool inpUseDynamicTradingDay = true; // Use Dynamic Trading Day Detection

// Display - What to Show
input string Group_Separator_Display = "================ Display ================";
input group "Display"
input bool inpShowTHLevels = true;  // Show TH Levels
input bool inpShowStructureTHLines = true;  // Show Structure Lines
input bool inpShowTriggerTHLevels = false;  // Show Trigger Levels
input bool inpShowMidpointLine = true;  // Show Midpoint Line
input bool inpShowPipDistanceLabels = true;  // Show Pip Distance Labels
input bool inpShowTHLabels = true;  // Show TH Labels
input bool inpShowFractalTHs = false;  // Show Fractal THs
input bool inpShowStandardTHs = false;  // Show Standard THs
input int inpMaxTHLevelsAbove = 1000;  // Max Levels (Auto: 10 for Custom, 1000 for Historical)
input int inpMaxTHLevelsBelow = 1000;  // Max Levels (Auto: 10 for Custom, 1000 for Historical)

// Visual - Fonts & Colors
input string Group_Separator_Visual = "================ Visual (Fonts & Colors) ================";
input group "Visual"
input string inpFontName = "Arial Black";  // Font Name
input int inpFontSize = 8;  // Font Size
input bool inpFontBold = true;  // Font Bold
input color inpLabelTextColor = clrWhite;  // Label Text Color
input bool inpShowTimeframeInLabels = true;  // Show Timeframe in Labels

// Mode Change Label Settings
input string Group_Separator_ModeLabel = "-------- Mode Change Label --------";
input group "Mode Change Label"
input bool inpShowModeChangeLabel = true;  // Show Mode Change Label (on/off)
input ENUM_MODE_LABEL_DURATION inpModeLabelDuration = MODE_LABEL_2_SEC;  // Label Duration

//============================================================================
//  SECTION 2: TH CALCULATION & STEP MODES
//============================================================================

// TH Calculation
input string Group_Separator_THCalc = "================ TH Calculation ================";
input group "TH Calculation"
input ENUM_CALCULATION_BASIS inpCalculationBasis = CALC_BASIS_TH;  // Calculation Basis (TH | ATR)
input ENUM_STEP_CALCULATION_MODE inpStepCalculationMode = M_STEP;  // Step Mode (TH | SS_LS | M | TP | Shared)
input ENUM_TH_START_POINT_TYPE inpTHStartPointType = TH_START_POINT_CUSTOM_PRICE;  // Start Point
input ENUM_APPLIED_PRICE inpTHPriceType = PRICE_CLOSE;  // Price Type for TH Calculation
input ENUM_LINE_STYLE inpTHLineStyle = STYLE_DOT;  // Default Line Style
input double inpCustomTHStartPrice = 0.0;  // Custom Start Price (if applicable)
input string inpCustomPriceKey = "C";  // Hotkey: Set Custom Price
input string inpTriggerLevelsKey = "T";  // Hotkey: Toggle Trigger Levels
input string inpStepModeKey = "E";  // Hotkey: Cycle Step Mode (all modes)
input string inpResetKey = "Q";  // Hotkey: Reset to Default Settings

// Custom Price Line Styling
input string Group_Separator_CustomPriceLevel = "-------- Custom Price Line --------";
input group "Custom Price Line"
input color inpCustomPriceLevelColor = clrDodgerBlue;  // Custom Price Line Color
input int inpCustomPriceLevelWidth = 1;  // Custom Price Line Width
input int inpCustomPriceMaxLevels = 20;  // Max Levels for Custom Price Mode (Above & Below)

// SS/LS Step Settings
input string Group_Separator_SSLS = "================ SS/LS Step Mode ================";
input group "SS/LS Step Mode"
input string Info_SSLS_Help = "--- Formula: SS = TH x 1.5 | LS = TH x 2.0 | Alternating Pattern ---";  // Help
input bool inpLSFirst = true;  // Start Pattern: LS First (then alternates SS/LS)
input color inpSSLevelColor = clrYellow;  // SS Level Color
input color inpLSLevelColor = clrOrange;  // LS Level Color
input ENUM_LINE_STYLE inpSSLevelStyle = STYLE_DOT;  // SS Level Style
input ENUM_LINE_STYLE inpLSLevelStyle = STYLE_DOT;  // LS Level Style
input int inpSSLevelWidth = 1;  // SS Level Width
input int inpLSLevelWidth = 1;  // LS Level Width
// M Step Settings
input string Group_Separator_MStep = "================ M Step Mode ================";
input group "M Step Mode"
input string Info_MStep_Help = "--- Formula: C = Control | M = Every 3rd C Level ---";  // Help
input ENUM_MSTEP_BASIS_TYPE inpMStepBasisType = MSTEP_BASIS_C_BASED;  // Basis: C-Based (C ladder) or M-Equal (equal M spacing)
input color inpCLevelColor = clrDodgerBlue;  // C Level Color (Dodger Blue)

//============================================================================
//  SECTION 3: TH3 STRUCTURE TOOL (PROPRIETARY)
//============================================================================
input string Group_Separator_TH3 = "================ TH3 Structure Tool ================";
input group "TH3 Structure Tool"
input bool inpEnableTH3Tool = true;  // Enable TH3 Tool
input ENUM_TH3_DRAWING_MODE inpTH3DrawingMode = TH3_MODE_ABCD;  // Drawing Mode (Steps | AB=CD)
input string inpTH3ToolKey = "V";  // Hotkey: Draw/Clear TH3 Tool
input color inpTH3LevelColor = clrLime;  // TH3 Level Color
input color inpTH3PipTextColor = clrNavy; // TH3 Pip Text Color (Dark Blue for contrast)
input ENUM_LINE_STYLE inpTH3LevelStyle = STYLE_SOLID;  // TH3 Level Style
input int inpTH3LevelWidth = 1;  // TH3 Level Width
input bool inpShowTH3Labels = true;  // Show TH3 Value Labels
input ENUM_TH3_LABEL_POSITION inpTH3LabelPosition = TH3_LABEL_END;  // TH3 Label Position
input ENUM_TH3_ZONE_STYLE inpTH3ZoneStyle = TH3_ZONE_LINES;  // TH3 Zone Display Style (Lines recommended - MT4 doesn't support transparency)
input color inpTH3ZoneColor = clrNONE;  // TH3 Zone Color (NONE = Use Target Color)
input int inpTH3ZoneTransparency = 90;  // TH3 Zone Transparency (0-100, for filled boxes)
input ENUM_LINE_STYLE inpTH3ZoneBorderStyle = STYLE_DOT;  // TH3 Zone Border Style
input int inpTH3ZoneBorderWidth = 1;  // TH3 Zone Border Width
input double inpTH3BaseStepPercent = 28.125; // TH3 Base Step Percentage (Default: 28.125%)

// AB=CD Pattern Settings
input string Group_Separator_ABCD = "-------- AB=CD Pattern Settings --------";
input group "AB=CD Pattern"
input bool inpABCDShowLabels = true;  // Show A, B, C, D Labels
input color inpABCDPointColor = clrYellow;  // Point Label Color (A, B, C, D)
input color inpABCDLineABColor = clrDodgerBlue;  // Line AB Color
input int inpABCDLineWidth = 2;  // Line Width
input bool inpABCDExtendCD = true;  // Extend Targets to Right

input group "AB=CD Info Label"
input ENUM_BASE_CORNER inpABCDInfoCorner = CORNER_LEFT_UPPER;  // Info Label Corner
input int inpABCDInfoXDistance = 10;  // Info Label X Distance (pixels)
input int inpABCDInfoYDistance = 20;  // Info Label Y Distance (pixels)
input int inpABCDInfoFontSize = 9;  // Info Label Font Size
input color inpABCDInfoColor = clrWhite;  // Info Label Color


input color inpMLevelColor = clrGold;  // M Level Color (Gold)
input ENUM_LINE_STYLE inpCLevelStyle = STYLE_DOT;  // C Level Style
input ENUM_LINE_STYLE inpMLevelStyle = STYLE_DOT;  // M Level Style
input int inpCLevelWidth = 1;  // C Level Width
input int inpMLevelWidth = 1;  // M Level Width

// Combo Step Settings (UNIFIED with Factor Combo Basis)
input string Group_Separator_ComboStep = "================ Combo Step Mode ================";
input group "Combo Step"
input string Info_Combo_Help = "--- Uses same Preset/Operation system as Factor Combo Basis ---";  // Help
input string Info_Combo_Unified = "--- Configure in 'Combo Basis' section below (shared settings) ---";  // Unified
input color inpSharedLevelColor = clrMagenta;  // Combo Level Color
input ENUM_LINE_STYLE inpSharedLevelStyle = STYLE_DOT;  // Combo Level Style
input int inpSharedLevelWidth = 1;  // Combo Level Width

// Factor Step Settings (divides High-Low range by Factor × 2)
input string Group_Separator_FactorStep = "================ Factor Step Mode ================";
input group "Factor Step"
input string Info_Factor_Help = "--- Formula: Step = (High - Low) ÷ (Factor × 2) ---";  // Help
input ENUM_FACTOR_MODE inpFactorMode = FACTOR_MODE_AUTO;  // Factor Mode (Auto/Manual)
input ENUM_FACTOR_AUTO_BASIS inpFactorAutoBasis = FACTOR_BASIS_CONTROL;  // Auto Basis
input string Info_Basis_Examples = "--- Control=Balanced | SS=More | LS=Fewer | Trigger/Pattern/Structure=Multi-TF ---";
input double inpFactorValue = 50.0;           // Manual Factor Value (used when Mode = Manual)
input double inpFactorAdjustStep = 0.1;       // Factor Adjust Step (keys 1/2)
input color inpFactorLevelColor = C'0,100,0';       // Factor Level Color (DarkGreen)
input ENUM_LINE_STYLE inpFactorLevelStyle = STYLE_DOT;  // Factor Level Style
input int inpFactorLevelWidth = 1;            // Factor Level Width

// Combo Basis Settings (SHARED by both Combo Step Mode and Factor Auto Basis)
input string Group_Separator_ComboBasis = "-------- Combo Configuration (Shared) --------";
input group "Combo Configuration"
input string Info_Combo_Note = "--- Used by: Combo Step Mode + Factor Auto Basis (when = COMBO) ---";
input ENUM_COMBO_MODE inpComboMode = COMBO_MODE_PRESET;  // Mode (Preset=Simple | Manual=Advanced)
input ENUM_COMBO_PRESET inpComboPreset = COMBO_PRESET_BALANCED_MEDIUM;  // Preset
input string Info_Preset_Categories = "--- Balanced | Conservative | Aggressive | Special | Custom ---";

// Advanced Combo Settings (only when Preset = CUSTOM)
input string Group_Separator_ComboAdvanced = "-------- Advanced (Custom Only) --------";
input group "Advanced Combo (Calculator Mode)"
input ENUM_CALCULATOR_TOPOLOGY inpComboTopology = TOPOLOGY_DUAL_GROUP; // Calculation Topology (Structure)
input string Info_Topology_Help = "--- Linear: ((A+B)+C)+D | Dual: (A+B) + (C+D) ---";

// Component 1
input ENUM_COMBO_COMPONENT_ITEM inpComboComp1 = COMP_TRIGGER_SS;    // Component 1 (Linear: Start | Dual: G1_A)
input ENUM_COMBO_OPERATOR       inpComboOp1   = OP_PLUS;            // Operator 1  (Linear: Op1   | Dual: G1_Op)

// Component 2
input ENUM_COMBO_COMPONENT_ITEM inpComboComp2 = COMP_PATTERN_TH;    // Component 2 (Linear: 2nd   | Dual: G1_B)
input ENUM_COMBO_OPERATOR       inpComboOp2   = OP_AVERAGE;         // Operator 2  (Linear: Op2   | Dual: MainOp)

// Component 3
input ENUM_COMBO_COMPONENT_ITEM inpComboComp3 = COMP_STRUCTURE_TH;  // Component 3 (Linear: 3rd   | Dual: G2_A)
input ENUM_COMBO_OPERATOR       inpComboOp3   = OP_NONE;            // Operator 3  (Linear: Op3   | Dual: G2_Op)

// Component 4
input ENUM_COMBO_COMPONENT_ITEM inpComboComp4 = COMP_IGNORE;        // Component 4 (Linear: End   | Dual: G2_B)


// Legacy inputs (Internal use for Presets, not shown in inputs if possible, but MQL4 doesn't support hidden inputs well)
// We remove them to force using the new system.
// input ENUM_COMBO_OPERATION inpComboOperation = COMBO_OP_AVERAGE; 
// input double inpComboWeight1 = 0.5;
// input double inpComboWeight2 = 0.5;

// Harmonic Alternating Pattern (within Factor Mode)
input string Group_Separator_Harmonic = "-------- Harmonic Alternating Pattern --------";
input group "Harmonic Pattern"
input bool inpEnableHarmonicPattern = false;  // Enable Harmonic Alternating Pattern
input double inpHarmonicRatio = 1.333;        // Large/Base Step Ratio (1.01-2.0, default: 4/3)
input string Info_Harmonic_Help = "--- Ratio: 1.01-2.0 | 1.333=Golden | 1.5=Medium | 2.0=Max ---";
input string Info_Harmonic_Priority = "--- Note: Overrides Structure/Trigger colors when enabled ---";
input string Info_Harmonic_Range = "--- Works best with Historical High/Low range ---";

// Color Schemes (Optimized for Lavender Background):
// ═══════════════════════════════════════════════════════════════════
// Background: Lavender (230,230,250) - Light purple/blue
//
// SCHEME 1: Navy/Crimson (High Contrast - Default)
//   Base:  C'0,0,128'     (Navy)           - Deep blue, excellent contrast
//   Large: C'220,20,60'   (Crimson)        - Bold red, stands out
//
// SCHEME 2: DarkGreen/DarkOrange (Natural)
//   Base:  C'0,100,0'     (DarkGreen)      - Forest green, clear
//   Large: C'255,140,0'   (DarkOrange)     - Warm orange, visible
//
// SCHEME 3: Indigo/Gold (Elegant)
//   Base:  C'75,0,130'    (Indigo)         - Deep purple, harmonious
//   Large: C'255,215,0'   (Gold)           - Bright gold, premium
//
// SCHEME 4: Teal/Magenta (Vibrant)
//   Base:  C'0,128,128'   (Teal)           - Dark cyan, professional
//   Large: C'255,0,255'   (Magenta)        - Bright pink, eye-catching
//
// SCHEME 5: Black/Red (Maximum Contrast)
//   Base:  C'0,0,0'       (Black)          - Ultimate contrast
//   Large: C'255,0,0'     (Red)            - Pure red, alert
// ═══════════════════════════════════════════════════════════════════

input color inpHarmonicBaseColor = C'0,0,128';      // Base Step Color (Navy - smaller steps)
input color inpHarmonicLargeColor = C'220,20,60';   // Large Step Color (Crimson - larger steps)
input int inpHarmonicBaseWidth = 1;           // Base Step Width
input int inpHarmonicLargeWidth = 2;          // Large Step Width

// TP Step Mode Info (uses Structure/Trigger colors like TH mode)
// TP = E × 3 = TH × 0.75 × 3 = TH × 2.25

//============================================================================
//  SECTION 3: MODE LABELS (Frequency, Factor, etc.)
//============================================================================

// Mode Change Label Positioning
input string Group_Separator_ModeLabels = "================ Mode Labels Positioning ================";
input group "Mode Labels"
input ENUM_BASE_CORNER inpModeLabelCorner = CORNER_LEFT_UPPER;  // Label Corner Position
input int inpModeLabelXDistance = 15;  // Label X Distance (pixels)
input int inpModeLabelYDistance = 25;  // Label Y Distance (pixels)
input string inpModeLabelFont = "Arial Bold";  // Label Font
input int inpModeLabelFontSize = 11;  // Label Font Size
input color inpModeLabelColor = clrNavy;  // Label Text Color

//============================================================================
//  SECTION 4: HISTORICAL DATA & LEVELS
//============================================================================

// Historical High/Low Lines
input string Group_Separator_Historical = "================ Historical High/Low Lines ================";
input group "Historical"
input string inpHighLineTooltip = "Historical High";  // High Line Tooltip
input string inpLowLineTooltip = "Historical Low";  // Low Line Tooltip
input color inpHighLineColor = C'220,20,60';  // High Line Color (Crimson - optimized for Lavender)
input color inpLowLineColor = C'0,0,128';  // Low Line Color (Navy - optimized for Lavender)
input ENUM_LINE_STYLE inpHighLineStyle = STYLE_DASHDOT;  // High Line Style
input ENUM_LINE_STYLE inpLowLineStyle = STYLE_DASHDOT;  // Low Line Style
input int inpHighLineWidth = 1;  // High Line Width
input int inpLowLineWidth = 1;  // Low Line Width

// Historical Data Settings
input string Group_Separator_Historical_Data = "================ Historical Data Period ================";
input group "Historical Data"
input ENUM_TIMEFRAMES inpHistoricalTimeframe = PERIOD_MN1;  // Timeframe for Historical Analysis
input int inpHistoricalPeriods = 0;  // Number of Historical Periods (0=Auto)

//============================================================================
//  SECTION 5: TRIGGER & STRUCTURE LEVELS
//============================================================================

// Trigger Levels
input string Group_Separator_TriggerLevels = "================ Trigger Levels ================";
input group "Trigger Levels"
input color inpTriggerTHLevelColor = clrSilver;  // Trigger Line Color
input ENUM_LINE_STYLE inpTriggerTHLevelStyle = STYLE_DOT;  // Trigger Line Style
input int inpTriggerTHLevelWidth = 1;  // Trigger Line Width
input color inpTriggerTHLevelLabelColor = clrGray;  // Trigger Label Color

// Structure Levels (Collapsible Groups)
input string Group_Separator_StructureTH = "================ Structure Levels ================";
input group "Structure Levels"
input int inpStructureBaseMultiplier = 3;  // Base Multiplier (2-9): Levels at base^1, base^2, base^3, base^4, base^5
input string Info_Structure_Help = "--- Example: 3 → 3,9,27,81,243 | 4 → 4,16,64,256,1024 ---";  // Help

// Structure Level 1
input string Group_Separator_Level1 = "-------- Level 1 (Single Structure) --------";
input group "Structure Level 1"
input bool inpShowStructureTHLineLevel1 = true;  // Show Level 1
input color inpStructureTHLineColor = C'100,149,237';  // Color (CornflowerBlue)
input ENUM_LINE_STYLE inpStructureTHLineStyle = STYLE_DOT;  // Line Style
input int inpStructureTHLineWidth = 1;  // Line Width
input color inpStructureTHLineLevel1LabelColor = C'100,149,237';  // Label Color

// Structure Level 2
input string Group_Separator_Level2 = "-------- Level 2 (Double Structure) --------";
input group "Structure Level 2"
input bool inpShowStructureTHLineLevel2 = true;  // Show Level 2
input color inpDoubleStructureTHLineColor = C'60,179,113';  // Color (MediumSeaGreen)
input ENUM_LINE_STYLE inpDoubleStructureTHLineStyle = STYLE_DOT;  // Line Style
input int inpDoubleStructureTHLineWidth = 1;  // Line Width
input color inpDoubleStructureTHLineLevel2LabelColor = C'60,179,113';  // Label Color

// Structure Level 3
input string Group_Separator_Level3 = "-------- Level 3 (Triple Structure) --------";
input group "Structure Level 3"
input bool inpShowStructureTHLineLevel3 = true;  // Show Level 3
input color inpTripleStructureTHLineColor = C'138,43,226';  // Color (BlueViolet)
input ENUM_LINE_STYLE inpTripleStructureTHLineStyle = STYLE_DOT;  // Line Style
input int inpTripleStructureTHLineWidth = 1;  // Line Width
input color inpTripleStructureTHLineLevel3LabelColor = C'138,43,226';  // Label Color

// Structure Level 4
input string Group_Separator_Level4 = "-------- Level 4 (Quadruple Structure) --------";
input group "Structure Level 4"
input bool inpShowStructureTHLineLevel4 = true;  // Show Level 4
input color inpQuadrupleStructureTHLineColor = C'255,140,0';  // Color (DarkOrange)
input ENUM_LINE_STYLE inpQuadrupleStructureTHLineStyle = STYLE_DOT;  // Line Style
input int inpQuadrupleStructureTHLineWidth = 1;  // Line Width
input color inpQuadrupleStructureTHLineLevel4LabelColor = C'255,140,0';  // Label Color

// Structure Level 5
input string Group_Separator_Level5 = "-------- Level 5 (Quintuple Structure) --------";
input group "Structure Level 5"
input bool inpShowStructureTHLineLevel5 = true;  // Show Level 5
input color inpQuintupleStructureTHLineColor = C'205,92,92';  // Color (IndianRed)
input ENUM_LINE_STYLE inpQuintupleStructureTHLineStyle = STYLE_DOT;  // Line Style
input int inpQuintupleStructureTHLineWidth = 1;  // Line Width
input color inpQuintupleStructureTHLineLevel5LabelColor = C'205,92,92';  // Label Color

//============================================================================
//  SECTION 5: ALERTS
//============================================================================

// Alerts
input string Group_Separator_AlertSettings = "================ Alerts ================";
input group "Alerts"
input bool inpEnableHighLowAlerts = false;  // Enable High/Low Alerts
input bool inpEnableTHAlerts = false;  // Enable TH Alerts
input bool inpEnableStructureTHAlerts = false;  // Enable Structure Alerts
input bool inpAlertOnce = true;  // Alert Once Per Bar
input bool inpPlaySound = true;  // Play Sound
input string inpAlertSoundFile = "alert.wav";  // Sound File Name
input bool inpSendNotification = false;  // Send Push Notification
input bool inpSendEmail = false;  // Send Email Alert

//============================================================================
//  SECTION 6: ADVANCED SETTINGS (Less Frequently Used)
//============================================================================

// Line Object Type
input string Group_Separator_LineObject = "================ Line Object Type ================";
input group "Line Object Type"
input ENUM_LINE_OBJECT_TYPE inpTHLineObjectType = LINE_OBJECT_HORIZONTAL_LINE;  // Line Object Type

// Label Positioning (Advanced)
input string Group_Separator_Labels = "================ Label Positioning (Advanced) ================";
input group "Label Positioning"
input ENUM_LABEL_CORNER_POSITION inpLabelCornerPosition = LABEL_CORNER_LEFT_BOTTOM;  // Label Corner Position
input ENUM_LABEL_ARRANGEMENT inpLabelArrangement = LABEL_ARRANGEMENT_HORIZONTAL;  // Label Arrangement
input int inpInitialX = 20;  // Initial X Position
input int inpInitialY = 10;  // Initial Y Position
input int inpHorizontalSpacingFractal = 18;  // Horizontal Spacing (Fractal)
input int inpHorizontalSpacingStandard = 18;  // Horizontal Spacing (Standard)
input int inpVerticalSpacingStandard = 18;  // Vertical Spacing (Standard)
input int inpHorizontalSpacingStructure = 18;  // Horizontal Spacing (Structure)
input int inpVerticalSpacingStructureLabels = 18;  // Vertical Spacing (Structure)
input int inpLabelSpacing = 18;  // General Label Spacing
input int inpMaxLabelWidth = 250;  // Maximum Label Width
