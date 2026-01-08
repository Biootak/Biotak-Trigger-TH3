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
// حالت محاسبه فاکتور (خودکار یا دستی)
enum ENUM_FACTOR_MODE {
    FACTOR_MODE_AUTO = 0,    // Auto (based on current TF's TH) - خودکار بر اساس TH تایم فعلی
    FACTOR_MODE_MANUAL = 1   // Manual (user-defined value) - دستی (مقدار تعیین شده توسط کاربر)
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
