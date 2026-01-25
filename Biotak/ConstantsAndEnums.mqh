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

//+------------------------------------------------------------------+
//| TH3 Frequency Test System - Available Frequencies (0-100%)      |
//| سیستم تست فرکانس TH3 - فرکانس‌های موجود (0 تا 100 درصد)         |
//+------------------------------------------------------------------+
// All frequencies are multiples of 3.125% (1/32) for consistency
// 50% is the arithmetic mean of many pairs (e.g., 25%+75%, 0%+100%)
// همه فرکانس‌ها مضرب 3.125% (1/32) هستند
// 50% میانگین حسابی بسیاری از جفت‌هاست (مثلاً 25%+75%، 0%+100%)
const double TH3_TEST_FREQUENCIES[] = {
    3.125,   // 1/32
    6.25,    // 2/32 (1/16)
    9.375,   // 3/32
    12.5,    // 4/32 (1/8)
    15.625,  // 5/32
    18.75,   // 6/32 (3/16)
    21.875,  // 7/32
    25.0,    // 8/32 (1/4) - Quarter 1 end
    28.125,  // 9/32 (current default - arithmetic mean of 25% & 31.25%)
    31.25,   // 10/32 (5/16)
    34.375,  // 11/32
    37.5,    // 12/32 (3/8)
    40.625,  // 13/32
    43.75,   // 14/32 (7/16)
    46.875,  // 15/32
    50.0,    // 16/32 (1/2) - MIDPOINT (arithmetic mean of 0% & 100%, 25% & 75%, etc.)
    53.125,  // 17/32
    56.25,   // 18/32 (9/16)
    59.375,  // 19/32
    62.5,    // 20/32 (5/8)
    65.625,  // 21/32
    68.75,   // 22/32 (11/16)
    71.875,  // 23/32 (arithmetic mean complement of 28.125%)
    75.0,    // 24/32 (3/4) - Quarter 3 end
    78.125,  // 25/32
    81.25,   // 26/32 (13/16)
    84.375,  // 27/32
    87.5,    // 28/32 (7/8)
    90.625,  // 29/32
    93.75,   // 30/32 (15/16)
    96.875,  // 31/32
    100.0    // 32/32 (full range)
};

const int TH3_FREQUENCY_COUNT = 32; // Total number of test frequencies
