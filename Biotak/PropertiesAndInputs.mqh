#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property version "3.05"
#property strict
#property indicator_chart_window
#property description "Version 3.05 - Build Configuration System Added"
#property description "Debug/Production modes with compile-time optimization"

#include "ConstantsAndEnums.mqh"

//============================================================================
//  SECTION 1: CORE SETTINGS
//============================================================================

// 1.1 General Configuration
input string Group_Separator_General = "════════════ 1. GENERAL ════════════";
input group "1. General"
input string inpObjectPrefix = "THLevels";  // Object Prefix

// 1.2 Keyboard Shortcuts
input string Group_Separator_Hotkeys = "──── Keyboard Shortcuts ────";
input group "Hotkeys"
input string inpHideKey = "F";  // Hide/Show All Levels
input string inpLockKey = "G";  // Lock/Unlock Timeframe
input string inpCustomPriceKey = "C";  // Set Custom Price
input string inpTriggerLevelsKey = "T";  // Toggle Trigger Levels
input string inpStepModeKey = "E";  // Cycle Step Mode
input string inpTH3ToolKey = "V";  // Draw/Clear TH3 Tool
input string inpResetKey = "Q";  // Reset to Defaults

// 1.3 Display Options
input string Group_Separator_Display = "──── Display Options ────";
input group "Display"
input bool inpShowTHLevels = true;  // Show TH Levels
input bool inpShowTHLabels = true;  // Show TH Labels
input bool inpShowPipDistanceLabels = true;  // Show Pip Distance
input bool inpShowMidpointLine = true;  // Show Midpoint Line
input bool inpShowTimeframeInLabels = true;  // Show Timeframe in Labels
input bool inpShowFractalTHs = false;  // Show Fractal THs
input bool inpShowStandardTHs = false;  // Show Standard THs
input int inpMaxTHLevelsAbove = 1000;  // Max Levels Above (10=Custom, 1000=Historical)
input int inpMaxTHLevelsBelow = 1000;  // Max Levels Below (10=Custom, 1000=Historical)

// 1.4 Visual Style
input string Group_Separator_Visual = "──── Visual Style ────";
input group "Visual"
input string inpFontName = "Arial Black";  // Font Name
input int inpFontSize = 8;  // Font Size
input bool inpFontBold = true;  // Font Bold
input color inpLabelTextColor = clrNavy;  // Label Text Color (Dark for lavender background)

// 1.5 Mode Change Notifications
input string Group_Separator_ModeLabel = "──── Mode Change Notifications ────";
input group "Notifications"
input bool inpShowModeChangeLabel = true;  // Show Mode Change Label
input ENUM_MODE_LABEL_DURATION inpModeLabelDuration = MODE_LABEL_2_SEC;  // Label Duration
input ENUM_BASE_CORNER inpModeLabelCorner = CORNER_LEFT_UPPER;  // Label Position
input int inpModeLabelXDistance = 15;  // X Distance (pixels)
input int inpModeLabelYDistance = 25;  // Y Distance (pixels)
input string inpModeLabelFont = "Arial Bold";  // Label Font
input int inpModeLabelFontSize = 11;  // Label Font Size
input color inpModeLabelColor = clrNavy;  // Label Color

//============================================================================
//  SECTION 2: TH CALCULATION
//============================================================================

// 2.1 Calculation Method
input string Group_Separator_THCalc = "════════════ 2. TH CALCULATION ════════════";
input group "2. Calculation"
input ENUM_CALCULATION_BASIS inpCalculationBasis = CALC_BASIS_TH;  // Calculation Basis (TH | ATR)
input ENUM_STEP_CALCULATION_MODE inpStepCalculationMode = M_STEP;  // Step Mode
input ENUM_TH_START_POINT_TYPE inpTHStartPointType = TH_START_POINT_CUSTOM_PRICE;  // Start Point
input ENUM_APPLIED_PRICE inpTHPriceType = PRICE_CLOSE;  // Price Type
input ENUM_LINE_STYLE inpTHLineStyle = STYLE_DOT;  // Default Line Style

// 2.2 Base Price Management
input string Group_Separator_BasePrice = "──── Base Price Update ────";
input group "Base Price"
input bool inpBasePriceThresholdEnabled = true;  // Enable Threshold Filter
input double inpBasePriceThresholdPercent = 0.066;  // M1 Power Threshold % (0.001-10.0)
input bool inpUseDynamicTradingDay = true; // Use Dynamic Trading Day Detection

// 2.3 Custom Price Settings
input string Group_Separator_CustomPrice = "──── Custom Price Mode ────";
input group "Custom Price"
input double inpCustomTHStartPrice = 0.0;  // Custom Start Price
input int inpCustomPriceMaxLevels = 20;  // Max Levels (Above & Below)
input color inpCustomPriceLevelColor = clrDodgerBlue;  // Custom Price Line Color
input int inpCustomPriceLevelWidth = 1;  // Custom Price Line Width

// 2.4 Historical Data Range
input string Group_Separator_Historical_Data = "──── Historical Data Range ────";
input group "Historical Data"
input ENUM_TIMEFRAMES inpHistoricalTimeframe = PERIOD_MN1;  // Timeframe for Analysis
input int inpHistoricalPeriods = 0;  // Number of Periods (0=Auto)

//============================================================================
//  SECTION 3: STEP MODES
//============================================================================

// 3.1 M Step Mode (Default)
input string Group_Separator_MStep = "════════════ 3. STEP MODES ════════════";
input group "3.1 M Step Mode"
input string Info_MStep_Help = "Formula: C = Control | M = Every 3rd C Level";
input ENUM_MSTEP_BASIS_TYPE inpMStepBasisType = MSTEP_BASIS_C_BASED;  // Basis Type
input color inpCLevelColor = clrDodgerBlue;  // C Level Color
input color inpMLevelColor = clrGold;  // M Level Color
input ENUM_LINE_STYLE inpCLevelStyle = STYLE_DOT;  // C Level Style
input ENUM_LINE_STYLE inpMLevelStyle = STYLE_DOT;  // M Level Style
input int inpCLevelWidth = 1;  // C Level Width
input int inpMLevelWidth = 1;  // M Level Width
input bool inpShowMMidZones = false;  // Show Mid-Range Zones (±12.5% of halfStep)
input color inpMMidZoneColor = C'220,220,220';  // Mid-Zone Color (Light Gray)
input int inpMZoneTransparency = 85;  // Zone Transparency (0-100)

// 3.2 SS/LS Step Mode
input string Group_Separator_SSLS = "──── 3.2 SS/LS Step Mode ────";
input group "3.2 SS/LS Mode"
input string Info_SSLS_Help = "Formula: SS = TH × 1.5 | LS = TH × 2.0 | Alternating";
input bool inpLSFirst = true;  // Start with LS (then alternates)
input color inpSSLevelColor = clrGoldenrod;  // SS Level Color (Dark yellow for visibility)
input color inpLSLevelColor = clrOrange;  // LS Level Color
input ENUM_LINE_STYLE inpSSLevelStyle = STYLE_DOT;  // SS Level Style
input ENUM_LINE_STYLE inpLSLevelStyle = STYLE_DOT;  // LS Level Style
input int inpSSLevelWidth = 1;  // SS Level Width
input int inpLSLevelWidth = 1;  // LS Level Width
input bool inpShowSSLSMidZones = false;  // Show Mid-Range Zones (±12.5% of halfStep)
input color inpSSLSMidZoneColor = C'220,220,220';  // Mid-Zone Color (Light Gray)
input int inpSSLSZoneTransparency = 85;  // Zone Transparency (0-100)

// 3.3 TP Step Mode
input string Group_Separator_TPStep = "──── 3.3 TP Step Mode ────";
input group "3.3 TP Mode"
input string Info_TP_Help = "Formula: TP = TH × 2.25 (E × 3, where E = TH × 0.75)";
input bool inpShowTPMidZones = false;  // Show Mid-Range Zones (±12.5% of halfStep)
input color inpTPMidZoneColor = C'220,220,220';  // Mid-Zone Color (Light Gray)
input int inpTPZoneTransparency = 85;  // Zone Transparency (0-100)

// 3.4 Combo Step Mode
input string Group_Separator_ComboStep = "──── 3.4 Combo Step Mode ────";
input group "3.4 Combo Mode"
input string Info_Combo_Help = "Uses Preset/Operation system (shared with Factor Auto Basis)";
input color inpSharedLevelColor = clrMagenta;  // Combo Level Color
input ENUM_LINE_STYLE inpSharedLevelStyle = STYLE_DOT;  // Combo Level Style
input int inpSharedLevelWidth = 1;  // Combo Level Width
input bool inpShowComboMidZones = false;  // Show Mid-Range Zones (±12.5% of halfStep)
input color inpComboMidZoneColor = C'220,220,220';  // Mid-Zone Color (Light Gray)
input int inpComboZoneTransparency = 85;  // Zone Transparency (0-100)

// 3.5 Factor Step Mode
input string Group_Separator_FactorStep = "──── 3.5 Factor Step Mode ────";
input group "3.5 Factor Mode"
input string Info_Factor_Help = "Formula: Step = (High - Low) ÷ (Factor × 2)";
input ENUM_FACTOR_MODE inpFactorMode = FACTOR_MODE_AUTO;  // Factor Mode (Auto/Manual)
input ENUM_FACTOR_AUTO_BASIS inpFactorAutoBasis = FACTOR_BASIS_CONTROL;  // Auto Basis
input double inpFactorValue = 50.0;  // Manual Factor Value
input double inpFactorAdjustStep = 0.1;  // Factor Adjust Step (keys 1/2)
input color inpFactorLevelColor = C'0,100,0';  // Factor Level Color (DarkGreen)
input ENUM_LINE_STYLE inpFactorLevelStyle = STYLE_DOT;  // Factor Level Style
input int inpFactorLevelWidth = 1;  // Factor Level Width
input bool inpShowFactorMidZones = true;  // Show Mid-Range Zones (±12.5% of halfStep)
input ENUM_FACTOR_ZONE_STYLE inpFactorZoneStyle = FACTOR_ZONE_BOX_FILLED;  // Zone Style
input color inpFactorMidZoneColor = C'220,220,220';  // Mid-Zone Color (Light Gray)
input int inpFactorZoneTransparency = 85;  // Zone Transparency (0-100)

// 3.6 Harmonic Alternating Pattern
input string Group_Separator_Harmonic = "──── 3.6 Harmonic Pattern ────";
input group "3.6 Harmonic"
input bool inpEnableHarmonicPattern = false;  // Enable Harmonic Pattern
input double inpHarmonicRatio = 1.333;  // Large/Base Ratio (1.01-2.0, 1.333=Golden)
input string Info_Harmonic_Help = "Ratio: 1.01-2.0 | 1.333=Golden | 1.5=Medium | 2.0=Max";
input color inpHarmonicBaseColor = C'0,0,128';  // Base Step Color (Navy)
input color inpHarmonicLargeColor = C'220,20,60';  // Large Step Color (Crimson)
input int inpHarmonicBaseWidth = 1;  // Base Step Width
input int inpHarmonicLargeWidth = 2;  // Large Step Width

// 3.7 Combo Configuration (Shared)
input string Group_Separator_ComboBasis = "──── 3.7 Combo Configuration ────";
input group "3.7 Combo Config"
input string Info_Combo_Note = "Used by: Combo Step Mode + Factor Auto Basis (when = COMBO)";
input ENUM_COMBO_MODE inpComboMode = COMBO_MODE_PRESET;  // Mode (Preset | Manual)
input ENUM_COMBO_PRESET inpComboPreset = COMBO_PRESET_BALANCED_MEDIUM;  // Preset

// 3.7 Advanced Combo (Custom Only)
input string Group_Separator_ComboAdvanced = "──── 3.7 Advanced Combo ────";
input group "3.7 Advanced"
input ENUM_CALCULATOR_TOPOLOGY inpComboTopology = TOPOLOGY_DUAL_GROUP; // Topology
input string Info_Topology_Help = "Linear: ((A+B)+C)+D | Dual: (A+B) + (C+D)";
input ENUM_COMBO_COMPONENT_ITEM inpComboComp1 = COMP_TRIGGER_SS;  // Component 1
input ENUM_COMBO_OPERATOR inpComboOp1 = OP_PLUS;  // Operator 1
input ENUM_COMBO_COMPONENT_ITEM inpComboComp2 = COMP_PATTERN_TH;  // Component 2
input ENUM_COMBO_OPERATOR inpComboOp2 = OP_AVERAGE;  // Operator 2
input ENUM_COMBO_COMPONENT_ITEM inpComboComp3 = COMP_STRUCTURE_TH;  // Component 3
input ENUM_COMBO_OPERATOR inpComboOp3 = OP_NONE;  // Operator 3
input ENUM_COMBO_COMPONENT_ITEM inpComboComp4 = COMP_IGNORE;  // Component 4

//============================================================================
//  SECTION 4: TH3 STRUCTURE TOOL
//============================================================================

// 4.1 TH3 Tool Settings
input string Group_Separator_TH3 = "════════════ 4. TH3 TOOL ════════════";
input group "4. TH3 Tool"
input bool inpEnableTH3Tool = true;  // Enable TH3 Tool
input ENUM_TH3_DRAWING_MODE inpTH3DrawingMode = TH3_MODE_ABCD;  // Drawing Mode (Steps | AB=CD)
input double inpTH3BaseStepPercent = 28.125; // Base Step % (Default: 28.125%)
input color inpTH3LevelColor = clrForestGreen;  // TH3 Level Color (Dark green for visibility)
input color inpTH3PipTextColor = clrNavy; // TH3 Pip Text Color
input ENUM_LINE_STYLE inpTH3LevelStyle = STYLE_SOLID;  // TH3 Level Style
input int inpTH3LevelWidth = 1;  // TH3 Level Width
input bool inpShowTH3Labels = true;  // Show TH3 Value Labels
input ENUM_TH3_LABEL_POSITION inpTH3LabelPosition = TH3_LABEL_END;  // TH3 Label Position

// 4.2 TH3 Zone Display
input string Group_Separator_TH3Zone = "──── TH3 Zone Display ────";
input group "TH3 Zone"
input ENUM_TH3_ZONE_STYLE inpTH3ZoneStyle = TH3_ZONE_LINES;  // Zone Style (Lines recommended)
input color inpTH3ZoneColor = clrNONE;  // Zone Color (NONE = Use Target Color)
input int inpTH3ZoneTransparency = 90;  // Zone Transparency (0-100)
input ENUM_LINE_STYLE inpTH3ZoneBorderStyle = STYLE_DOT;  // Zone Border Style
input int inpTH3ZoneBorderWidth = 1;  // Zone Border Width

// 4.3 AB=CD Pattern
input string Group_Separator_ABCD = "──── AB=CD Pattern ────";
input group "AB=CD Pattern"
input bool inpABCDShowLabels = true;  // Show A, B, C, D Labels
input color inpABCDPointColor = clrGold;  // Point Label Color (Dark yellow for visibility)
input double inpABCDLabelOffsetPercent = 20.0;  // Label Offset (% of avg candle size, 0=auto)
input color inpABCDLineABColor = clrDodgerBlue;  // Line AB Color
input int inpABCDLineWidth = 2;  // Line Width
input bool inpABCDExtendCD = true;  // Extend Targets to Right

// 4.4 AB=CD Info Label
input string Group_Separator_ABCDInfo = "──── AB=CD Info Label ────";
input group "AB=CD Info"
input ENUM_BASE_CORNER inpABCDInfoCorner = CORNER_LEFT_UPPER;  // Info Corner
input int inpABCDInfoXDistance = 10;  // Info X Distance (pixels)
input int inpABCDInfoYDistance = 20;  // Info Y Distance (pixels)
input int inpABCDInfoFontSize = 9;  // Info Font Size
input color inpABCDInfoColor = clrNavy;  // Info Color (Dark for lavender background)

//============================================================================
//  SECTION 5: STRUCTURE & TRIGGER LEVELS
//============================================================================

// 5.1 Historical High/Low Lines
input string Group_Separator_Historical = "════════════ 5. LEVELS ════════════";
input group "5. Historical Lines"
input string inpHighLineTooltip = "Historical High";  // High Line Tooltip
input string inpLowLineTooltip = "Historical Low";  // Low Line Tooltip
input color inpHighLineColor = C'220,20,60';  // High Line Color (Crimson)
input color inpLowLineColor = C'0,0,128';  // Low Line Color (Navy)
input ENUM_LINE_STYLE inpHighLineStyle = STYLE_DASHDOT;  // High Line Style
input ENUM_LINE_STYLE inpLowLineStyle = STYLE_DASHDOT;  // Low Line Style
input int inpHighLineWidth = 1;  // High Line Width
input int inpLowLineWidth = 1;  // Low Line Width

// 5.2 Trigger Levels
input string Group_Separator_TriggerLevels = "──── Trigger Levels ────";
input group "Trigger Levels"
input bool inpShowTriggerTHLevels = false;  // Show Trigger Levels
input color inpTriggerTHLevelColor = clrDimGray;  // Trigger Line Color
input ENUM_LINE_STYLE inpTriggerTHLevelStyle = STYLE_DOT;  // Trigger Line Style
input int inpTriggerTHLevelWidth = 1;  // Trigger Line Width
input color inpTriggerTHLevelLabelColor = clrDimGray;  // Trigger Label Color

// 5.3 Structure Levels Configuration
input string Group_Separator_StructureTH = "──── Structure Levels ────";
input group "Structure Config"
input bool inpShowStructureTHLines = true;  // Show Structure Lines
input int inpStructureBaseMultiplier = 3;  // Base Multiplier (2-9)
input string Info_Structure_Help = "Example: 3 → 3,9,27,81,243 | 4 → 4,16,64,256,1024";

// 5.4 Structure Level 1
input string Group_Separator_Level1 = "──── Structure Level 1 ────";
input group "Level 1"
input bool inpShowStructureTHLineLevel1 = true;  // Show Level 1
input color inpStructureTHLineLevel1Color = C'100,149,237';  // Line Color (CornflowerBlue)
input ENUM_LINE_STYLE inpStructureTHLineLevel1Style = STYLE_DOT;  // Line Style
input int inpStructureTHLineLevel1Width = 1;  // Line Width
input color inpStructureTHLineLevel1LabelColor = C'100,149,237';  // Label Color

// 5.5 Structure Level 2
input string Group_Separator_Level2 = "──── Structure Level 2 ────";
input group "Level 2"
input bool inpShowStructureTHLineLevel2 = true;  // Show Level 2
input color inpStructureTHLineLevel2Color = C'60,179,113';  // Line Color (MediumSeaGreen)
input ENUM_LINE_STYLE inpStructureTHLineLevel2Style = STYLE_DOT;  // Line Style
input int inpStructureTHLineLevel2Width = 1;  // Line Width
input color inpStructureTHLineLevel2LabelColor = C'60,179,113';  // Label Color

// 5.6 Structure Level 3
input string Group_Separator_Level3 = "──── Structure Level 3 ────";
input group "Level 3"
input bool inpShowStructureTHLineLevel3 = true;  // Show Level 3
input color inpStructureTHLineLevel3Color = C'138,43,226';  // Line Color (BlueViolet)
input ENUM_LINE_STYLE inpStructureTHLineLevel3Style = STYLE_DOT;  // Line Style
input int inpStructureTHLineLevel3Width = 1;  // Line Width
input color inpStructureTHLineLevel3LabelColor = C'138,43,226';  // Label Color

// 5.7 Structure Level 4
input string Group_Separator_Level4 = "──── Structure Level 4 ────";
input group "Level 4"
input bool inpShowStructureTHLineLevel4 = true;  // Show Level 4
input color inpStructureTHLineLevel4Color = C'255,140,0';  // Line Color (DarkOrange)
input ENUM_LINE_STYLE inpStructureTHLineLevel4Style = STYLE_DOT;  // Line Style
input int inpStructureTHLineLevel4Width = 1;  // Line Width
input color inpStructureTHLineLevel4LabelColor = C'255,140,0';  // Label Color

// 5.8 Structure Level 5
input string Group_Separator_Level5 = "──── Structure Level 5 ────";
input group "Level 5"
input bool inpShowStructureTHLineLevel5 = true;  // Show Level 5
input color inpStructureTHLineLevel5Color = C'205,92,92';  // Line Color (IndianRed)
input ENUM_LINE_STYLE inpStructureTHLineLevel5Style = STYLE_DOT;  // Line Style
input int inpStructureTHLineLevel5Width = 1;  // Line Width
input color inpStructureTHLineLevel5LabelColor = C'205,92,92';  // Label Color

//============================================================================
//  SECTION 6: ALERTS
//============================================================================

// 6.1 Alert Configuration
input string Group_Separator_AlertSettings = "════════════ 6. ALERTS ════════════";
input group "6. Alerts"
input bool inpEnableHighLowAlerts = false;  // Enable High/Low Alerts
input bool inpEnableTHAlerts = false;  // Enable TH Alerts
input bool inpEnableStructureTHAlerts = false;  // Enable Structure Alerts
input bool inpAlertOnce = true;  // Alert Once Per Bar
input bool inpPlaySound = true;  // Play Sound
input string inpAlertSoundFile = "alert.wav";  // Sound File Name
input bool inpSendNotification = false;  // Send Push Notification
input bool inpSendEmail = false;  // Send Email Alert

//============================================================================
//  SECTION 7: ADVANCED SETTINGS
//============================================================================

// 7.1 Line Object Type
input string Group_Separator_LineObject = "════════════ 7. ADVANCED ════════════";
input group "7. Line Object"
input ENUM_LINE_OBJECT_TYPE inpTHLineObjectType = LINE_OBJECT_HORIZONTAL_LINE;  // Line Object Type

// 7.2 Label Positioning
input string Group_Separator_Labels = "──── Label Positioning ────";
input group "Label Position"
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
