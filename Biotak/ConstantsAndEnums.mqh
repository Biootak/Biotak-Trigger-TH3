#define MAX_LINES 10
#define CACHE_TIMEOUT 60

// Performance & Safety Constants
#define MAX_SAFE_LEVELS 2000          // Maximum safe number of levels per side
#define MAX_SAFE_OBJECTS 5000         // Warning threshold for total objects
#define CRITICAL_OBJECT_LIMIT 50000   // Critical threshold (MT4 limit ~64K)
#define CPU_WARNING_MS 100            // Warning if OnCalculate takes >100ms
#define CPU_CRITICAL_MS 500           // Critical if OnCalculate takes >500ms

// تعریف ثابت‌های مورد نیاز برای تنظیم خصوصیات آبجکت‌ها
#ifndef OBJPROP_BOLD
#define OBJPROP_BOLD 5
#endif

const string FRACTAL_TIMEFRAMES[] = {
    "M1", "M4", "M16", "H1+M4", "H4+M16", "H17+M4",
    "D2+H20+M16", "D11+H9+M4", "D45+H12+M16"
};
// Adjusted by factor 1.0415625 so H17+M4 (1024min) = 66.66% instead of 64%
// These percentages MUST match MotiveWave Constants.java FRACTAL_PERCENTAGES
const double MODIFIED_FRACTAL_PERCENTAGES[] = {
    0.0208,   // M1: 2.08%
    0.0417,   // M4: 4.17%
    0.0833,   // M16: 8.33%
    0.1666,   // H1+M4: 16.66%
    0.3333,   // H4+M16: 33.33%
    0.6666,   // H17+M4: 66.66% ✓
    1.3332,   // D2+H20+M16: 133.32%
    2.6664,   // D11+H9+M4: 266.64%
    5.3328    // D45+H12+M16: 533.28%
};
const color FRACTAL_COLORS[] = {
    clrBlack, clrBlack, clrBlack, clrBlue, clrRed,
    clrRed, clrGreen, clrBlack, clrBlack
};
const string STANDARD_TIMEFRAMES[] = {"D1", "W1", "MN1"};
const int STANDARD_MINUTES[] = {1440, 10080, 43200};
const color STANDARD_COLORS[] = {clrBlue, clrBlue, clrBlue};

enum ENUM_TH_START_POINT_TYPE {
    TH_START_POINT_MIDPOINT = 0,      // Midpoint
    TH_START_POINT_HISTORICAL_HIGH = 1, // Historical High
    TH_START_POINT_HISTORICAL_LOW = 2,  // Historical Low
    TH_START_POINT_CUSTOM_PRICE = 3    // Custom Price
};

enum ENUM_LINE_OBJECT_TYPE {
    LINE_OBJECT_HORIZONTAL_LINE = 0,
    LINE_OBJECT_RAY_LINE = 1
};

enum ENUM_LABEL_CORNER_POSITION {
    LABEL_CORNER_LEFT_TOP = 0,
    LABEL_CORNER_LEFT_BOTTOM = 1
};

enum ENUM_LABEL_ARRANGEMENT {
    LABEL_ARRANGEMENT_VERTICAL = 0,
    LABEL_ARRANGEMENT_HORIZONTAL = 1
};

// Step calculation modes (matching MotiveWave implementation exactly)
// E_STEP removed - TP is now a standalone mode (like Java version)
enum ENUM_STEP_CALCULATION_MODE {
    TH_STEP = 0,        // Traditional TH step mode
    SS_LS_STEP = 1,     // Short Step / Long Step alternating mode
    M_STEP = 2,         // M levels mode (Control-based)
    TP_STEP = 3,        // TP levels mode (TH × 0.75 × 3 = TH × 2.25)
    COMBO_STEP = 4,     // Combo Step mode (customizable: Component1 + Component2)
    FACTOR_STEP = 5     // Factor Step mode (divides High-Low range by Factor × 2)
};

// Factor calculation mode (Auto vs Manual)
enum ENUM_FACTOR_MODE {
    FACTOR_MODE_AUTO = 0,    // Auto (based on TH)
    FACTOR_MODE_MANUAL = 1   // Manual (user-defined)
};

// SS/LS basis type
enum ENUM_SSLS_BASIS_TYPE {
    SSLS_BASIS_STRUCTURE = 0,   // Based on Structure TH
    SSLS_BASIS_PATTERN = 1,     // Based on Pattern TH
    SSLS_BASIS_TRIGGER = 2      // Based on Trigger TH
};

//+------------------------------------------------------------------+
//| Calculation Basis (matching Java CalculationBasis enum)          |
//| مبنای محاسبات (مطابق با جاوا)                                    |
//|                                                                  |
//| TH_BASIS - محاسبات بر اساس TH (درصد قیمت × √دقیقه)               |
//| ATR_BASIS - محاسبات بر اساس ATR واقعی (Weighted ATR)             |
//+------------------------------------------------------------------+
enum ENUM_CALCULATION_BASIS {
    CALC_BASIS_TH = 0,          // TH-Based (Theoretical) - پیش‌فرض
    CALC_BASIS_ATR = 1          // ATR-Based (Actual) - واقعی
};

// M step basis type
enum ENUM_MSTEP_BASIS_TYPE {
    MSTEP_BASIS_C_BASED = 0,    // Control-based (C ladder with every 3rd as M)
    MSTEP_BASIS_M_EQUAL = 1     // Equal M spacing
};

// Shared Pattern component selection
// هر سطح فراکتال (Structure, Pattern, Trigger) خودش TH, SS, LS داره
enum ENUM_SHARED_COMPONENT {
    // Trigger level components (current timeframe)
    COMP_TRIGGER_TH = 0,        // Trigger TH
    COMP_TRIGGER_SS = 1,        // Trigger SS (1.5 × Trigger)
    COMP_TRIGGER_LS = 2,        // Trigger LS (2.0 × Trigger)
    // Pattern level components (4x timeframe)
    COMP_PATTERN_TH = 3,        // Pattern TH
    COMP_PATTERN_SS = 4,        // Pattern SS (1.5 × Pattern)
    COMP_PATTERN_LS = 5,        // Pattern LS (2.0 × Pattern)
    // Structure level components (16x timeframe)
    COMP_STRUCTURE_TH = 6,      // Structure TH
    COMP_STRUCTURE_SS = 7,      // Structure SS (1.5 × Structure)
    COMP_STRUCTURE_LS = 8       // Structure LS (2.0 × Structure)
};

// Mode label duration options
// مدت زمان نمایش لیبل تغییر مود
enum ENUM_MODE_LABEL_DURATION {
    MODE_LABEL_1_SEC = 1,       // 1 Second
    MODE_LABEL_2_SEC = 2,       // 2 Seconds (Default)
    MODE_LABEL_3_SEC = 3,       // 3 Seconds
    MODE_LABEL_5_SEC = 5,       // 5 Seconds
    MODE_LABEL_10_SEC = 10,     // 10 Seconds
    MODE_LABEL_PERMANENT = 0    // Permanent (Always Show)
};

// TH3 Label Position
// موقعیت نمایش label های TH3
enum ENUM_TH3_LABEL_POSITION {
    TH3_LABEL_START = 0,        // Start (Beginning of line)
    TH3_LABEL_MIDDLE = 1,       // Middle (Center of visible range)
    TH3_LABEL_END = 2,          // End (Right side - Default)
    TH3_LABEL_HIDDEN = 3        // Hidden (No labels)
};

// TH3 Zone Display Style
// نحوه نمایش Zone های TH3
enum ENUM_TH3_ZONE_STYLE {
    TH3_ZONE_LINES = 0,         // Lines Only (Two boundary lines)
    TH3_ZONE_BOX_FILLED = 1,    // Filled Box (Rectangle with fill)
    TH3_ZONE_BOX_EMPTY = 2,     // Empty Box (Rectangle outline only)
    TH3_ZONE_HIDDEN = 3         // Hidden (No zones)
};

// TH3 Drawing Mode
// حالت رسم TH3 (Steps یا AB=CD)
enum ENUM_TH3_DRAWING_MODE {
    TH3_MODE_STEPS = 0,         // Steps Mode (2-point drag)
    TH3_MODE_ABCD = 1           // AB=CD Mode (3-point click: A, B, C → calculates D)
};

//+------------------------------------------------------------------+
//| TH3 Frequency Test System - Available Frequencies (0-100%)      |
//| سیستم تست فرکانس TH3 - فرکانس‌های موجود (0 تا 100 درصد)         |
//+------------------------------------------------------------------+
// Base frequencies: multiples of 3.125% (1/32) - 32 frequencies
// Plus: Geometric and Harmonic means between adjacent frequencies
// Total: ~94 frequencies covering full 0-100% range
// 
// فرکانس‌های پایه: مضرب 3.125% (1/32) - 32 فرکانس
// به علاوه: میانگین هندسی و هارمونیک بین فرکانس‌های مجاور
// جمع: حدود 94 فرکانس که کل بازه 0-100% را پوشش می‌دهند
const double TH3_TEST_FREQUENCIES[] = {
    3.125,   // 1/32 (Base)
    4.419,   // Geometric mean: √(3.125 × 6.25)
    4.167,   // Harmonic mean: 2/(1/3.125 + 1/6.25)
    6.25,    // 2/32 (Base)
    7.629,   // Geometric mean: √(6.25 × 9.375)
    7.5,     // Harmonic mean
    9.375,   // 3/32 (Base)
    10.825,  // Geometric mean: √(9.375 × 12.5)
    10.714,  // Harmonic mean
    12.5,    // 4/32 (Base)
    13.975,  // Geometric mean: √(12.5 × 15.625)
    13.889,  // Harmonic mean
    15.625,  // 5/32 (Base)
    17.089,  // Geometric mean: √(15.625 × 18.75)
    17.045,  // Harmonic mean
    18.75,   // 6/32 (Base)
    20.176,  // Geometric mean: √(18.75 × 21.875)
    20.161,  // Harmonic mean
    21.875,  // 7/32 (Base)
    23.242,  // Geometric mean: √(21.875 × 25)
    23.333,  // Harmonic mean
    25.0,    // 8/32 (Base) - Quarter 1 end
    26.491,  // Geometric mean: √(25 × 28.125)
    26.471,  // Harmonic mean
    28.125,  // 9/32 (Base) - DEFAULT
    29.619,  // Geometric mean: √(28.125 × 31.25)
    29.630,  // Harmonic mean
    31.25,   // 10/32 (Base)
    32.795,  // Geometric mean: √(31.25 × 34.375)
    32.813,  // Harmonic mean
    34.375,  // 11/32 (Base)
    35.951,  // Geometric mean: √(34.375 × 37.5)
    35.938,  // Harmonic mean
    37.5,    // 12/32 (Base)
    39.063,  // Geometric mean: √(37.5 × 40.625)
    39.063,  // Harmonic mean
    40.625,  // 13/32 (Base)
    42.157,  // Geometric mean: √(40.625 × 43.75)
    42.188,  // Harmonic mean
    43.75,   // 14/32 (Base)
    45.234,  // Geometric mean: √(43.75 × 46.875)
    45.313,  // Harmonic mean
    46.875,  // 15/32 (Base)
    48.295,  // Geometric mean: √(46.875 × 50)
    48.438,  // Harmonic mean
    50.0,    // 16/32 (Base) - MIDPOINT
    51.705,  // Geometric mean: √(50 × 53.125)
    51.563,  // Harmonic mean
    53.125,  // 17/32 (Base)
    54.766,  // Geometric mean: √(53.125 × 56.25)
    54.688,  // Harmonic mean
    56.25,   // 18/32 (Base)
    57.843,  // Geometric mean: √(56.25 × 59.375)
    57.813,  // Harmonic mean
    59.375,  // 19/32 (Base)
    60.937,  // Geometric mean: √(59.375 × 62.5)
    60.938,  // Harmonic mean
    62.5,    // 20/32 (Base)
    64.049,  // Geometric mean: √(62.5 × 65.625)
    64.063,  // Harmonic mean
    65.625,  // 21/32 (Base)
    67.187,  // Geometric mean: √(65.625 × 68.75)
    67.188,  // Harmonic mean
    68.75,   // 22/32 (Base)
    70.205,  // Geometric mean: √(68.75 × 71.875)
    70.313,  // Harmonic mean
    71.875,  // 23/32 (Base)
    73.381,  // Geometric mean: √(71.875 × 75)
    73.438,  // Harmonic mean
    75.0,    // 24/32 (Base) - Quarter 3 end
    76.509,  // Geometric mean: √(75 × 78.125)
    76.563,  // Harmonic mean
    78.125,  // 25/32 (Base)
    79.658,  // Geometric mean: √(78.125 × 81.25)
    79.688,  // Harmonic mean
    81.25,   // 26/32 (Base)
    82.795,  // Geometric mean: √(81.25 × 84.375)
    82.813,  // Harmonic mean
    84.375,  // 27/32 (Base)
    85.911,  // Geometric mean: √(84.375 × 87.5)
    85.938,  // Harmonic mean
    87.5,    // 28/32 (Base)
    89.024,  // Geometric mean: √(87.5 × 90.625)
    89.063,  // Harmonic mean
    90.625,  // 29/32 (Base)
    92.157,  // Geometric mean: √(90.625 × 93.75)
    92.188,  // Harmonic mean
    93.75,   // 30/32 (Base)
    95.299,  // Geometric mean: √(93.75 × 96.875)
    95.313,  // Harmonic mean
    96.875,  // 31/32 (Base)
    98.425,  // Geometric mean: √(96.875 × 100)
    98.438,  // Harmonic mean
    100.0    // 32/32 (Base) - Full range
};

const int TH3_FREQUENCY_COUNT = 94; // Total number of frequencies (32 base + 62 means)
