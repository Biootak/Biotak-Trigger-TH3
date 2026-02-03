#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property version "3.10"
#property strict
#property indicator_chart_window
#property description "Version 3.10 - GOLD: Post-Audit - All Critical Issues Fixed"
#property description "Race conditions fixed | Memory leaks eliminated | Buffer overflow prevented"

#include "ConstantsAndEnums.mqh"

//============================================================================
//  SECTION 1: CORE SETTINGS
//============================================================================

// 1.1 General Configuration
input string Group_Separator_General = "════════════ 1. GENERAL ════════════";
input group "1.1 General"
input string inpObjectPrefix = "THLevels";  // Object Prefix

// 1.2 Keyboard Shortcuts
input string Group_Separator_Hotkeys = "──── 1.2 Keyboard Shortcuts ────";
input group "1.2 Hotkeys"
input string inpHideKey = "F";  // Hide/Show All Levels
input string inpLinesToggleKey = "L";  // Toggle Lines Only
input string inpLockKey = "G";  // Lock/Unlock Timeframe
input string inpCustomPriceKey = "C";  // Set Custom Price
input string inpTriggerLevelsKey = "T";  // Toggle Trigger Levels
input string inpStepModeKey = "E";  // Cycle Step Mode
input string inpTH3ToolKey = "V";  // Draw/Clear TH3 Tool
input string inpResetKey = "Q";  // Reset to Defaults

// 1.3 Display Options
input string Group_Separator_Display = "──── 1.3 Display Options ────";
input group "1.3.1 Visibility"
input bool inpShowLines = true;  // Show Lines (Global)
input bool inpShowTHLevels = true;  // Show TH Levels
input bool inpShowTHLabels = true;  // Show TH Labels
input bool inpShowPipDistanceLabels = true;  // Show Pip Distance
input bool inpShowMidpointLine = true;  // Show Midpoint Line

input string Group_Separator_Display2 = "──── 1.3.2 Timeframes & Limits ────";
input group "1.3.2 Timeframes"
input string Info_PatternTimeframe = "Note: Current Timeframe = Pattern Timeframe";  // Info
input bool inpShowTimeframeInLabels = true;  // Show Timeframe in Labels
input bool inpShowFractalTHs = false;  // Show Fractal THs
input bool inpShowStandardTHs = false;  // Show Standard THs
input int inpMaxTHLevelsAbove = 1000;  // Max Levels Above (10=Custom, 1000=Historical)
input int inpMaxTHLevelsBelow = 1000;  // Max Levels Below (10=Custom, 1000=Historical)

// 1.4 Visual Style
input string Group_Separator_Visual = "──── 1.4 Visual Style ────";
input group "1.4 Visual"
input string inpFontName = "Arial Black";  // Font Name
input int inpFontSize = 8;  // Font Size

// 1.5 Mode Change Notifications
input string Group_Separator_ModeLabel = "──── 1.5 Notifications ────";
input group "1.5 Notifications"
input bool inpShowModeChangeLabel = true;  // Show Mode Change Label
input ENUM_MODE_LABEL_DURATION inpModeLabelDuration = MODE_LABEL_2_SEC;  // Duration
input ENUM_BASE_CORNER inpModeLabelCorner = CORNER_LEFT_UPPER;  // Position
input int inpModeLabelXDistance = 15;  // X Distance
input int inpModeLabelYDistance = 25;  // Y Distance
input int inpModeLabelFontSize = 11;  // Font Size
input color inpModeLabelColor = clrNavy;  // Color

//============================================================================
//  SECTION 2: TH CALCULATION
//============================================================================

// 2.1 Calculation Method
input string Group_Separator_THCalc = "════════════ 2. TH CALCULATION ════════════";
input group "2.1 Calculation"
input ENUM_CALCULATION_BASIS inpCalculationBasis = CALC_BASIS_TH;  // Basis (TH | ATR)
input ENUM_STEP_CALCULATION_MODE inpStepCalculationMode = M_STEP;  // Step Mode
input ENUM_TH_START_POINT_TYPE inpTHStartPointType = TH_START_POINT_CUSTOM_PRICE;  // Start Point
input ENUM_APPLIED_PRICE inpTHPriceType = PRICE_CLOSE;  // Price Type
input ENUM_LINE_STYLE inpTHLineStyle = STYLE_DOT;  // Default Style

// 2.2 Base Price Management
input string Group_Separator_BasePrice = "──── 2.2 Base Price ────";
input group "2.2 Base Price"
input string Info_BasePrice = "Updates every 30min | Threshold filters noise";
input bool inpBasePriceThresholdEnabled = true;  // Enable Threshold
input double inpBasePriceThresholdPercent = 0.066;  // Threshold % (0.001-10.0)
input bool inpUseDynamicTradingDay = true; // Dynamic Trading Day

// 2.3 Custom Price Settings
input string Group_Separator_CustomPrice = "──── 2.3 Custom Price ────";
input group "2.3 Custom Price"
input double inpCustomTHStartPrice = 0.0;  // Start Price
input int inpCustomPriceMaxLevels = 20;  // Max Levels
input color inpCustomPriceLevelColor = clrDodgerBlue;  // Color
input int inpCustomPriceLevelWidth = 1;  // Width

//============================================================================
//  SECTION 3: STEP MODES
//============================================================================

// 3.1 M Step Mode (Default)
input string Group_Separator_MStep = "════════════ 3. STEP MODES ════════════";
input group "3.1 M Mode"
input string Info_MStep = "C = Control | M = Every 3rd C Level";
input ENUM_MSTEP_BASIS_TYPE inpMStepBasisType = MSTEP_BASIS_C_BASED;  // Basis
input color inpCLevelColor = clrDodgerBlue;  // C Color
input color inpMLevelColor = clrGold;  // M Color
input ENUM_LINE_STYLE inpCLevelStyle = STYLE_DOT;  // C Style
input ENUM_LINE_STYLE inpMLevelStyle = STYLE_DOT;  // M Style
input int inpCLevelWidth = 1;  // C Width
input int inpMLevelWidth = 1;  // M Width

// 3.2 SS/LS Step Mode
input string Group_Separator_SSLS = "──── 3.2 SS/LS Mode ────";
input group "3.2 SS/LS"
input string Info_SSLS = "SS = TH × 1.5 | LS = TH × 2.0 | Alternating";
input bool inpLSFirst = true;  // Start with LS
input color inpSSLevelColor = clrGoldenrod;  // SS Color
input color inpLSLevelColor = clrOrange;  // LS Color
input ENUM_LINE_STYLE inpSSLevelStyle = STYLE_DOT;  // SS Style
input ENUM_LINE_STYLE inpLSLevelStyle = STYLE_DOT;  // LS Style
input int inpSSLevelWidth = 1;  // SS Width
input int inpLSLevelWidth = 1;  // LS Width

// 3.3 TP Step Mode
input string Group_Separator_TPStep = "──── 3.3 TP Mode ────";
input group "3.3 TP"
input string Info_TP = "TP = TH × 2.25 (E × 3, where E = TH × 0.75)";
input color inpTPLevelColor = clrCrimson;  // Color
input ENUM_LINE_STYLE inpTPLevelStyle = STYLE_DOT;  // Style
input int inpTPLevelWidth = 1;  // Width

// 3.4 Combo Step Mode
input string Group_Separator_ComboStep = "──── 3.4 Combo Mode ────";
input group "3.4 Combo"
input string Info_Combo = "Uses Preset/Operation system (shared with Factor Auto)";
input color inpComboLevelColor = clrMagenta;  // Color
input ENUM_LINE_STYLE inpComboLevelStyle = STYLE_DOT;  // Style
input int inpComboLevelWidth = 1;  // Width

// 3.5 Factor Step Mode
input string Group_Separator_FactorStep = "──── 3.5 Factor Mode ────";
input group "3.5 Factor"
input string Info_Factor = "Step = (High - Low) ÷ (Factor × 2)";
input string Info_Factor_Mode = "Auto: Based on TH | Manual: Fixed value";
input ENUM_FACTOR_MODE inpFactorMode = FACTOR_MODE_AUTO;  // Mode
input ENUM_FACTOR_AUTO_BASIS inpFactorAutoBasis = FACTOR_BASIS_CONTROL;  // Auto Basis
input double inpFactorValue = 50.0;  // Manual Value
input double inpFactorAdjustStep = 0.1;  // Adjust Step (keys 1/2)
input color inpFactorLevelColor = C'0,100,0';  // Color
input ENUM_LINE_STYLE inpFactorLevelStyle = STYLE_DOT;  // Style
input int inpFactorLevelWidth = 1;  // Width

// 3.6 Mid-Range Zones (Unified)
input string Group_Separator_MidZones = "──── 3.6 Mid-Zones ────";
input group "3.6 Mid-Zones"
input string Info_MidZone = "Zones inherit color from Structure/Trigger levels";
input bool inpShowMidZones = true;  // Show Zones
input ENUM_ZONE_STYLE inpMidZoneStyle = ZONE_STYLE_BOX_FILLED;  // Style
input int inpMidZoneTransparency = 60;  // Transparency (0-100) - Balanced visibility
input double inpMidZoneHeightPercent = 12.5;  // Height % (1-100)
input string Info_MidZone_Height = "12.5% = ±6.25% | 25% = ±12.5% | 50% = ±25%";

// 3.7 Harmonic Alternating Pattern
input string Group_Separator_Harmonic = "──── 3.7 Harmonic ────";
input group "3.7 Harmonic"
input bool inpEnableHarmonicPattern = false;  // Enable
input double inpHarmonicRatio = 1.333;  // Ratio (1.01-2.0)
input string Info_Harmonic = "1.333=Golden | 1.5=Medium | 2.0=Max";
input color inpHarmonicBaseColor = C'0,0,128';  // Base Color
input color inpHarmonicLargeColor = C'220,20,60';  // Large Color
input int inpHarmonicBaseWidth = 1;  // Base Width
input int inpHarmonicLargeWidth = 2;  // Large Width

// 3.8 Combo Configuration (Shared)
input string Group_Separator_ComboBasis = "──── 3.8 Combo Config ────";
input group "3.8 Config"
input string Info_PatternTimeframe_Combo = "Note: Current Timeframe = Pattern Timeframe";  // Info
input string Info_Combo_Shared = "Used by: Combo Step Mode + Factor Auto Basis";
input ENUM_COMBO_MODE inpComboMode = COMBO_MODE_PRESET;  // Mode
input ENUM_COMBO_PRESET inpComboPreset = COMBO_PRESET_BALANCED_MEDIUM;  // Preset

// 3.9 Advanced Combo (Manual Only)
input string Group_Separator_ComboAdvanced = "──── 3.9 Advanced ────";
input group "3.9 Advanced"
input string Info_PatternTimeframe_Adv = "Note: Current Timeframe = Pattern Timeframe";  // Info
input string Info_Combo_Advanced = "⚠️ Advanced: Only for Manual Mode | Most users: Use Preset";
input ENUM_CALCULATOR_TOPOLOGY inpComboTopology = TOPOLOGY_DUAL_GROUP; // Topology
input string Info_Topology = "Linear: ((A+B)+C)+D | Dual: (A+B)+(C+D)";
input ENUM_COMBO_COMPONENT_ITEM inpComboComp1 = COMP_TRIGGER_SS;  // Component 1
input ENUM_COMBO_OPERATOR inpComboOp1 = OP_PLUS;  // Operator 1
input ENUM_COMBO_COMPONENT_ITEM inpComboComp2 = COMP_PATTERN_TH;  // Component 2
input ENUM_COMBO_OPERATOR inpComboOp2 = OP_AVERAGE;  // Operator 2
input ENUM_COMBO_COMPONENT_ITEM inpComboComp3 = COMP_STRUCTURE_TH;  // Component 3
input ENUM_COMBO_OPERATOR inpComboOp3 = OP_NONE;  // Operator 3
input ENUM_COMBO_COMPONENT_ITEM inpComboComp4 = COMP_IGNORE;  // Component 4

//============================================================================
//  SECTION 4: TH3 TOOL
//============================================================================

// 4.1 TH3 Tool Settings
input string Group_Separator_TH3 = "════════════ 4. TH3 TOOL ════════════";
input group "4.1 TH3 Tool"
input bool inpEnableTH3Tool = true;  // Enable
input ENUM_TH3_DRAWING_MODE inpTH3DrawingMode = TH3_MODE_ABCD;  // Mode
input double inpTH3BaseStepPercent = 28.125; // Base Step %
input color inpTH3Color = clrForestGreen;  // Color
input color inpTH3PipTextColor = clrNavy; // Pip Text Color
input ENUM_LINE_STYLE inpTH3Style = STYLE_SOLID;  // Style
input int inpTH3Width = 1;  // Width
input bool inpShowTH3Labels = true;  // Show Labels
input ENUM_TH3_LABEL_POSITION inpTH3LabelPosition = TH3_LABEL_END;  // Label Position

// 4.2 TH3 Zone Display
input string Group_Separator_TH3Zone = "──── 4.2 TH3 Zone ────";
input group "4.2 Zone"
input ENUM_ZONE_STYLE inpTH3ZoneStyle = ZONE_STYLE_LINES;  // Style
input color inpTH3ZoneColor = clrNONE;  // Color (NONE = Use Target)
input int inpTH3ZoneTransparency = 60;  // Transparency (0-100) - Balanced visibility
input double inpTH3ZoneHeightPercent = 12.5;  // Height % (1-100)
input string Info_TH3_Zone_Height = "12.5% = ±6.25% | 25% = ±12.5% | 50% = ±25%";
input ENUM_LINE_STYLE inpTH3ZoneBorderStyle = STYLE_DOT;  // Border Style
input int inpTH3ZoneBorderWidth = 1;  // Border Width

// 4.3 AB=CD Pattern
input string Group_Separator_ABCD = "──── 4.3 AB=CD ────";
input group "4.3 AB=CD"
input bool inpABCDShowLabels = true;  // Show Labels
input color inpABCDPointColor = clrGold;  // Point Color
input double inpABCDLabelOffsetPercent = 20.0;  // Label Offset % (0=auto)
input color inpABCDLineColor = clrDodgerBlue;  // Line Color
input int inpABCDWidth = 2;  // Width
input bool inpABCDExtendCD = true;  // Extend to Right

// 4.4 AB=CD Info Label
input string Group_Separator_ABCDInfo = "──── 4.4 Info Label ────";
input group "4.4 Info"
input ENUM_BASE_CORNER inpABCDInfoCorner = CORNER_LEFT_UPPER;  // Corner
input int inpABCDInfoXDistance = 10;  // X Distance
input int inpABCDInfoYDistance = 20;  // Y Distance
input int inpABCDInfoFontSize = 9;  // Font Size
input color inpABCDInfoColor = clrNavy;  // Color

//============================================================================
//  SECTION 5: LEVELS
//============================================================================

// 5.1 High/Low Lines
input string Group_Separator_HighLow = "════════════ 5. LEVELS ════════════";
input group "5.1 High/Low"
input color inpHighColor = C'220,20,60';  // High Color (Crimson)
input color inpLowColor = C'0,0,128';  // Low Color (Navy)
input ENUM_LINE_STYLE inpHighStyle = STYLE_DASHDOT;  // High Style
input ENUM_LINE_STYLE inpLowStyle = STYLE_DASHDOT;  // Low Style
input int inpHighWidth = 1;  // High Width
input int inpLowWidth = 1;  // Low Width
input string inpHighLineTooltip = "Historical High";  // High Tooltip
input string inpLowLineTooltip = "Historical Low";  // Low Tooltip

// 5.2 Trigger Levels
input string Group_Separator_TriggerLevels = "──── 5.2 Trigger ────";
input group "5.2 Trigger"
input bool inpShowTrigger = false;  // Show Trigger
input color inpTriggerColor = C'192,192,192';  // Color (Silver - Neutral & Professional)
input ENUM_LINE_STYLE inpTriggerStyle = STYLE_DOT;  // Style
input int inpTriggerWidth = 1;  // Width
input color inpTriggerLabelColor = C'192,192,192';  // Label Color (Silver)

// 5.3 Structure Levels
input string Group_Separator_StructureLevels = "──── 5.3 Structure ────";
input group "5.3 Structure"
input bool inpShowStructure = true;  // Show Structure
input ENUM_STRUCTURE_BASE_MULTIPLIER inpStructureBase = BASE_MULTIPLIER_2;  // Power Base (2-9)
input string Info_Structure = "Base defines hierarchy | Ex: 2→L1:2,L2:4,L3:8,L4:16,L5:32";

// Level 1
input bool inpShowStructureL1 = true;  // Show L1
input color inpStructureL1Color = C'100,149,237';  // L1 Color (Cornflower Blue)
input ENUM_LINE_STYLE inpStructureL1Style = STYLE_DOT;  // L1 Style
input int inpStructureL1Width = 1;  // L1 Width
input color inpStructureL1LabelColor = C'100,149,237';  // L1 Label

// Level 2
input bool inpShowStructureL2 = true;  // Show L2
input color inpStructureL2Color = C'60,179,113';  // L2 Color (Medium Sea Green)
input ENUM_LINE_STYLE inpStructureL2Style = STYLE_DOT;  // L2 Style
input int inpStructureL2Width = 1;  // L2 Width
input color inpStructureL2LabelColor = C'60,179,113';  // L2 Label

// Level 3
input bool inpShowStructureL3 = true;  // Show L3
input color inpStructureL3Color = C'138,43,226';  // L3 Color (Blue Violet)
input ENUM_LINE_STYLE inpStructureL3Style = STYLE_DOT;  // L3 Style
input int inpStructureL3Width = 1;  // L3 Width
input color inpStructureL3LabelColor = C'138,43,226';  // L3 Label

// Level 4
input bool inpShowStructureL4 = true;  // Show L4
input color inpStructureL4Color = C'255,140,0';  // L4 Color (Dark Orange)
input ENUM_LINE_STYLE inpStructureL4Style = STYLE_DOT;  // L4 Style
input int inpStructureL4Width = 1;  // L4 Width
input color inpStructureL4LabelColor = C'255,140,0';  // L4 Label

// Level 5
input bool inpShowStructureL5 = true;  // Show L5
input color inpStructureL5Color = C'205,92,92';  // L5 Color (Indian Red)
input ENUM_LINE_STYLE inpStructureL5Style = STYLE_DOT;  // L5 Style
input int inpStructureL5Width = 1;  // L5 Width
input color inpStructureL5LabelColor = C'205,92,92';  // L5 Label

//============================================================================
//  SECTION 6: ALERTS
//============================================================================

// 6.1 Alert Configuration
input string Group_Separator_AlertSettings = "════════════ 6. ALERTS ════════════";
input group "6.1 Alerts"
input bool inpEnableHighLowAlerts = false;  // High/Low Alerts
input bool inpEnableTHAlerts = false;  // TH Alerts
input bool inpEnableStructureTHAlerts = false;  // Structure Alerts
input bool inpAlertOnce = true;  // Once Per Bar
input bool inpPlaySound = true;  // Play Sound
input string inpAlertSoundFile = "alert.wav";  // Sound File
input bool inpSendNotification = false;  // Push Notification
input bool inpSendEmail = false;  // Email Alert

//============================================================================
//  SECTION 7: ADVANCED
//============================================================================

// 7.1 Line Object Type
input string Group_Separator_LineObject = "════════════ 7. ADVANCED ════════════";
input group "7.1 Line Object"
input ENUM_LINE_OBJECT_TYPE inpTHLineObjectType = LINE_OBJECT_HORIZONTAL_LINE;  // Type

// 7.2 Label Positioning
input string Group_Separator_Labels = "──── 7.2 Labels ────";
input group "7.2 Labels"
input ENUM_LABEL_CORNER_POSITION inpLabelCornerPosition = LABEL_CORNER_LEFT_BOTTOM;  // Corner
input ENUM_LABEL_ARRANGEMENT inpLabelArrangement = LABEL_ARRANGEMENT_HORIZONTAL;  // Arrangement
input int inpInitialX = 20;  // Initial X
input int inpInitialY = 10;  // Initial Y
input int inpLabelSpacing = 18;  // Spacing
input int inpMaxLabelWidth = 250;  // Max Width

// 7.3 Historical Data
input string Group_Separator_HistoricalData = "──── 7.3 Historical ────";
input group "7.3 Historical"
input string Info_Historical = "0=Auto (all available) | >0=Specific count";
input ENUM_TIMEFRAMES inpHistoricalTimeframe = PERIOD_CURRENT;  // Timeframe
input int inpHistoricalPeriods = 0;  // Periods (0=Auto)
