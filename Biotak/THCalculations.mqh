//+------------------------------------------------------------------+
//| DEPRECATED: These functions are kept for backward compatibility  |
//| Use simple multipliers instead:                                  |
//| - Short Step (SS) = structureTH * 1.5                           |
//| - Long Step (LS) = structureTH * 2.0                            |
//|                                                                  |
//| Note: When Pattern = 0.5 * Structure, the structural formulas   |
//| simplify to the same result as simple multipliers:              |
//| - SS = (2*S) - P = (2*S) - (0.5*S) = 1.5*S                     |
//| - LS = (3*S) - (2*P) = (3*S) - (2*0.5*S) = 2.0*S              |
//+------------------------------------------------------------------+

// Deprecated functions removed - use simple multipliers instead:
// - Short Step (SS) = structureTH * 1.5
// - Long Step (LS) = structureTH * 2.0

// OPTIMIZED: Cache TH calculations with better tolerance for price comparison
double CalculateTH(const double price, const int digits, const double percentage) {
    // OPTIMIZATION: Early validation to avoid unnecessary processing
    if(price <= 0 || percentage <= 0) {
        return 0;
    }
    if(digits < 0 || digits > 8) {
        return 0;
    }
    
    // OPTIMIZATION: Enhanced cache with tolerance for price comparison
    static double s_lastPrice = 0.0;
    static int s_lastDigits = -1;
    static double s_lastPercentage = 0.0;
    static double s_lastResult = 0.0;
    static datetime s_lastCacheTime = 0;
    
    // Cache hit check with tolerance (avoid floating point comparison issues)
    double priceDiff = MathAbs(price - s_lastPrice);
    double tolerance = price * 0.0000001; // 0.00001% tolerance
    
    if(priceDiff < tolerance && digits == s_lastDigits && percentage == s_lastPercentage) {
        return s_lastResult;
    }
    
    // Cache miss - calculate and update
    s_lastPrice = price;
    s_lastDigits = digits;
    s_lastPercentage = percentage;
    s_lastCacheTime = TimeCurrent();
    
    // Formula matching MotiveWave EXACTLY:
    // thStepPriceUnits = (basePrice * percentage) / 100.0
    // Note: percentage is already in percentage form (e.g., 0.0208 = 2.08%)
    s_lastResult = (price * percentage) / 100.0;
    return s_lastResult;
}

double CalculateTHPoints(const double price, const int digits, const double percentage) {
    if(price <= 0 || percentage <= 0) return 0;
    
    static double s_pointValue = 0.0;
    if(s_pointValue == 0.0) s_pointValue = GetSymbolPoint();
    if(s_pointValue == 0.0) return 0;
    
    // محاسبه با دقت کامل (بدون NormalizeDouble برای تطابق با MotiveWave)
    double thStepPriceUnits = (price * percentage) / 100.0;
    return thStepPriceUnits <= 0 ? 0 : (thStepPriceUnits / s_pointValue);
}

// Cache timeframe TH calculations
static string s_lastTimeframe = "";
static double s_lastTimeframeTH = 0.0;

double GetTimeframeTH() {
    return CalculateTimeframeTH(GetFractalTimeframeForCurrent());
}

double CalculateTimeframeTH(const string timeframe) {
    if(timeframe == s_lastTimeframe)
        return s_lastTimeframeTH;
        
    s_lastTimeframe = timeframe;
    int totalTimeframes = ArraySize(FRACTAL_TIMEFRAMES);
    
    for(int i = 0; i < totalTimeframes; i++) {
        if(StringFind(FRACTAL_TIMEFRAMES[i], timeframe) != -1) {
            s_lastTimeframeTH = MODIFIED_FRACTAL_PERCENTAGES[i];
            return s_lastTimeframeTH;
        }
    }
    
    s_lastTimeframeTH = 1.0;
    return s_lastTimeframeTH;
}

//+------------------------------------------------------------------+
//| New calculation functions for extended step modes                |
//+------------------------------------------------------------------+

// Constants for calculations (matching MotiveWave implementation)
#define SS_MULTIPLIER 1.5      // Short Step = 1.5 * TH
#define LS_MULTIPLIER 2.0      // Long Step = 2.0 * TH
#define ATR_FACTOR 3.0         // ATR factor for M calculations
#define TH_TO_M_FACTOR 5.25    // TH to M conversion factor
#define E_FACTOR 0.75          // E = 0.75 * TH
#define TP_FACTOR 3.0          // TP = 3.0 * E

// Calculate E step value (0.75 * TH)
double CalculateEStep(const double thValue) {
    if(thValue <= 0) return 0;
    return thValue * E_FACTOR;
}

// Calculate TP step value (3 * E)
double CalculateTPStep(const double eValue) {
    if(eValue <= 0) return 0;
    return eValue * TP_FACTOR;
}

// Calculate Control value based on SS and LS
// Control (C) = (SS + LS) / 2
// This matches Java formula (line 910 in BiotakTrigger.java)
double CalculateControlValue(const double shortStep, const double longStep) {
    if(shortStep <= 0 || longStep <= 0) return 0;
    // Formula: C = (SS + LS) / 2 = 1.75 × TH
    return (shortStep + longStep) / 2.0;
}

// Calculate M distance for equal M spacing
// M = 3 × Control (matching Java M_STEP logic)
double CalculateMDistance(const double controlValue) {
    if(controlValue <= 0) return 0;
    return controlValue * ATR_FACTOR;
}

// NOTE: GetBaseTHForSSLS, CalculateSSValue, and CalculateLSValue are now obsolete.
//
// SS and LS calculation depends on the mode:
// - In SS/LS_STEP mode: Simple multipliers are used
//   SS = 1.5 * structureTH
//   LS = 2.0 * structureTH
//
// - In M_STEP mode: Control and M values are calculated as follows:
//   SS = 1.5 × TH
//   LS = 2.0 × TH
//   Control (C) = (SS + LS) / 2 = 1.75 × TH
//   M = 3 × Control = 5.25 × TH
//
//   Two drawing modes:
//   1. C_BASED: Draws C, C, C, M, C, C, C, M, ... (every 3rd level is M)
//   2. M_EQUAL: Draws M with equal spacing of (M distance)
//
// This matches the MotiveWave Java implementation where:
// - buildStepValuesMap uses simple multipliers for ruler matching
// - M_STEP mode uses the Control formula: C = (SS + LS) / 2 (line 910)

// Calculate fractal values for different timeframes
//+------------------------------------------------------------------+
//| Calculate fractal values for different timeframes               |
//| محاسبه مقادیر فراکتال برای تایم‌فریم‌های مختلف                   |
//|                                                                  |
//| FRACTAL RELATIONSHIP (نسبت فراکتالی):                           |
//| بازار فراکتال است - تایم فعلی میتونه:                           |
//| - تریگر باشه برای تایم‌های بالاتر از خودش                        |
//| - ساختار باشه برای تایم‌های پایین‌تر از خودش                      |
//|                                                                  |
//| From current timeframe perspective (از دید تایم‌فریم فعلی):     |
//| - Structure = TH of current TF (ساختار = TH تایم فعلی)          |
//| - Pattern = 0.5 × Structure (پترن = نصف ساختار)                 |
//| - Trigger = 0.25 × Structure (تریگر = یک‌چهارم ساختار)          |
//|                                                                  |
//| Example on M15 (مثال روی M15):                                   |
//| - Structure = M15 TH                                             |
//| - Pattern = M15 TH × 0.5 (equivalent to ~H1 trigger)            |
//| - Trigger = M15 TH × 0.25 (equivalent to ~M4 structure)         |
//+------------------------------------------------------------------+
void CalculateFractalValues(const double currentTH, double &structureValue, double &patternValue, double &triggerValue) {
    // Structure = TH (current timeframe)
    structureValue = currentTH;
    
    // Pattern = 0.5 * Structure
    patternValue = structureValue * 0.5;
    
    // Trigger = 0.25 * Structure  
    triggerValue = structureValue * 0.25;
}

//+------------------------------------------------------------------+
//| Calculate Shared Pattern Step by combining current and higher   |
//| pattern timeframe SS values (one fractal level up = 4x duration)|
//| محاسبه گام مشترک پترن با ترکیب SS تایم‌فریم فعلی و بالاتر      |
//+------------------------------------------------------------------+
double CalculateSharedPatternStep(
    const double currentStructure,
    const double currentPattern,
    const double higherPatternStructure,
    const double higherPatternPattern
) {
    // Validate inputs - بررسی ورودی‌ها
    if(currentStructure <= 0 || currentPattern <= 0 || 
       higherPatternStructure <= 0 || higherPatternPattern <= 0) {
        Print("CalculateSharedPatternStep: Invalid input values - currentS=", currentStructure,
              ", currentP=", currentPattern, ", higherS=", higherPatternStructure, 
              ", higherP=", higherPatternPattern);
        // Return current SS only as fallback
        if(currentStructure > 0 && currentPattern > 0) {
            return (2 * currentStructure) - currentPattern;  // SS formula
        }
        return 0.0;
    }
    
    // Calculate SS for current timeframe - محاسبه SS برای تایم‌فریم فعلی
    double currentSS = (2 * currentStructure) - currentPattern;
    
    // Calculate SS for higher pattern timeframe - محاسبه SS برای تایم‌فریم پترن بالاتر
    double higherPatternSS = (2 * higherPatternStructure) - higherPatternPattern;
    
    // Calculate Shared Pattern Step - محاسبه گام مشترک پترن
    double sharedStep = currentSS + higherPatternSS;
    
    // Validate result - بررسی نتیجه
    if(sharedStep <= 0) {
        Print("CalculateSharedPatternStep: Calculated Shared Pattern Step is zero or negative: ", 
              sharedStep, " (currentSS=", currentSS, ", higherPatternSS=", higherPatternSS, ")");
        // Return current SS only as fallback
        return currentSS > 0 ? currentSS : 0.0;
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("Shared Pattern Step calculated: ", sharedStep, 
          " (currentSS=", currentSS, " + higherPatternSS=", higherPatternSS, ")");
    #endif
    
    return sharedStep;
}
