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

// بهینه‌سازی شده برای سرعت و امنیت بیشتر
double CalculateTH(const double price, const int digits, const double percentage) {
    // بررسی اعتبار پارامترهای ورودی با پیام‌های خطای مناسب
    if(price <= 0) {
        Print("CalculateTH: Invalid price value: ", price, ". Must be positive.");
        return 0;
    }
    if(percentage <= 0) {
        Print("CalculateTH: Invalid percentage value: ", percentage, ". Must be positive.");
        return 0;
    }
    if(digits < 0 || digits > 8) {
        Print("CalculateTH: Invalid digits value: ", digits, ". Must be between 0 and 8.");
        return 0;
    }
    
    // استفاده از کش برای بهبود کارایی
    static double s_lastPrice = 0.0;
    static int s_lastDigits = -1;
    static double s_lastPercentage = 0.0;
    static double s_lastResult = 0.0;
    
    // بررسی کش - اگر پارامترها تغییر نکرده‌اند، از نتیجه کش شده استفاده کنید
    if(price == s_lastPrice && digits == s_lastDigits && percentage == s_lastPercentage)
        return s_lastResult;
    
    // محاسبه مقدار پایه با توجه به تعداد ارقام اعشار
    double baseValue = price;
    switch(digits) {
        case 0: baseValue /= 100.0; break;
        case 1: baseValue /= 10.0; break;
        case 2: break; // مقدار پیش‌فرض
        case 3: baseValue /= 10.0; break;
        case 4:
        case 5: baseValue *= 100.0; break;
        case 6: baseValue *= 1000.0; break;
        case 7:
        case 8: baseValue *= 10000.0; break;
        default: break; // برای ایمنی بیشتر
    }
    
    // به‌روزرسانی مقادیر کش
    s_lastPrice = price;
    s_lastDigits = digits;
    s_lastPercentage = percentage;
    
    // محاسبه و نرمال‌سازی نتیجه
    s_lastResult = NormalizeDouble((baseValue * percentage) / 10.0, digits);
    return s_lastResult;
}

double CalculateTHPoints(const double price, const int digits, const double percentage) {
    if(price <= 0 || percentage <= 0) return 0;
    
    static double s_pointValue = 0.0;
    if(s_pointValue == 0.0) s_pointValue = GetSymbolPoint();
    if(s_pointValue == 0.0) return 0;
    
    double thStepPriceUnits = NormalizeDouble((price * percentage) / 100.0, Digits);
    return thStepPriceUnits <= 0 ? 0 : NormalizeDouble(thStepPriceUnits / s_pointValue, 1);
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
void CalculateFractalValues(const double currentTH, double &structureValue, double &patternValue, double &triggerValue) {
    // Structure = TH (current timeframe)
    structureValue = currentTH;
    
    // Pattern = 0.5 * Structure
    patternValue = structureValue * 0.5;
    
    // Trigger = 0.25 * Structure  
    triggerValue = structureValue * 0.25;
}
