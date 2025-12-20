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

// Step calculation modes (like MotiveWave implementation)
// Note: TP is not a separate mode - it's a sub-option of E_STEP via inpUseTPForEStep
enum ENUM_STEP_CALCULATION_MODE {
    TH_STEP = 0,        // Traditional TH step mode
    SS_LS_STEP = 1,     // Short Step / Long Step alternating mode
    M_STEP = 2,         // M levels mode (Control-based)
    E_STEP = 3,         // E levels mode (0.75 * TH) - can be TP via inpUseTPForEStep
    SHARED_PATTERN_STEP = 4  // Shared Pattern Step mode (SS_current + SS_pattern)
};

// SS/LS basis type
enum ENUM_SSLS_BASIS_TYPE {
    SSLS_BASIS_STRUCTURE = 0,   // Based on Structure TH
    SSLS_BASIS_PATTERN = 1,     // Based on Pattern TH
    SSLS_BASIS_TRIGGER = 2      // Based on Trigger TH
};

// M step basis type
enum ENUM_MSTEP_BASIS_TYPE {
    MSTEP_BASIS_C_BASED = 0,    // Control-based (C ladder with every 3rd as M)
    MSTEP_BASIS_M_EQUAL = 1     // Equal M spacing
};
