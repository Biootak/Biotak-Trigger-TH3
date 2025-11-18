static double g_highestHigh = EMPTY_VALUE;
static double g_lowestLow = EMPTY_VALUE;
static double g_currentPrice = 0.0;  // Close of last completed bar (matches MotiveWave's getBidClose)
static bool g_isHidden = false; // Toggles indicator visibility
static datetime g_lastCalculation = 0;
static datetime g_lastHistoricalUpdate = 0;
static bool g_initialized = false;
static bool g_calculatedOnce = false;
static double g_dailyClosePriceForTH = EMPTY_VALUE;
bool g_redrawTHLevelsNeeded = true;

// Performance tracking
static int g_objectCountLast = 0;
static datetime g_lastObjectCleanup = 0;

// TH basePrice half-hourly update (matching MotiveWave implementation)
// بیس پرایس یک دقیقه قبل از نیم‌ساعت‌های رند آپدیت میشه: 11:59, 12:29, 12:59, 13:29, ...
// Base price updates 1 minute BEFORE half-hour marks (11:59, 12:29, 12:59, 13:29, etc.)
static double g_cachedBasePriceForTH = EMPTY_VALUE;  // Cached basePrice for TH calculations (initialized to EMPTY_VALUE to match MotiveWave's NaN)
static long g_lastBasePriceHalfHour = -1;    // Track last half-hour block (in 30-min intervals)

// Custom price selection variables
static bool g_waitingForCustomPriceClick = false; // Flag to indicate waiting for chart click
// No vertical line needed as per user request
static string g_customPriceHorizontalLineName = "CustomPriceHorizontalLine"; // Name for horizontal line object
static bool g_customPriceLineCreated = false; // Flag to indicate if custom price line is created
static double g_customTHStartPrice = 0.0; // Store custom TH start price
static ENUM_TH_START_POINT_TYPE g_thStartPointType = TH_START_POINT_MIDPOINT; // Store TH start point type
static uint g_lastClickTickCount = 0; // For detecting double clicks using GetTickCount()
static bool g_customPriceLineDragging = false; // Track if custom price line is being dragged
static double g_lastCustomPriceLinePos = 0.0; // Last known position of custom price line

// Alert tracking to prevent spam
static datetime g_lastAlertTime = 0;
static string g_lastAlertLevel = "";

// Timeframe lock state (persisted via GlobalVariables)
static bool g_timeframeLocked = false;         // Whether timeframe is locked
static int g_lockedPeriod = 0;                 // ENUM_TIMEFRAMES value when locked (e.g., PERIOD_M15)

struct CacheEntry {
    double value;
    datetime lastUpdate;
    bool valid;
};
static CacheEntry g_thCache[];

struct TimeframeTH {
    string timeframeName;
    double thValue;
};
TimeframeTH g_storedTHs[];

struct LabelPosition {
    string name;
    int xPos;
    int yPos;
};
LabelPosition g_labelPositions[];

// Helper function to cleanup all GlobalVariables for this indicator
void CleanupAllGlobalVariables() {
    string chartIdStr = IntegerToString(ChartID());
    string symbolName = Symbol();
    
    // Clean up each GlobalVariable individually (MQL4 doesn't support dynamic arrays)
    string gvar1 = "Biotak_isHidden_" + chartIdStr;
    string gvar2 = "Biotak_CustomPrice_" + symbolName;
    string gvar3 = "Biotak_LockTF_" + chartIdStr;
    string gvar4 = "Biotak_LockTFPeriod_" + chartIdStr;
    
    if(GlobalVariableCheck(gvar1)) GlobalVariableDel(gvar1);
    if(GlobalVariableCheck(gvar2)) GlobalVariableDel(gvar2);
    if(GlobalVariableCheck(gvar3)) GlobalVariableDel(gvar3);
    if(GlobalVariableCheck(gvar4)) GlobalVariableDel(gvar4);
}
