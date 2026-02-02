//+------------------------------------------------------------------+
//|                                           THCalculations.mqh     |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property strict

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

// GOLD FIX #3: Enhanced epsilon-based validation with proper floating-point comparison
#define EPSILON_PRICE 1e-10
#define EPSILON_PERCENTAGE 1e-10
#define MAX_SAFE_PRICE 1000000.0
#define MAX_SAFE_PERCENTAGE 1000.0

double CalculateTH(const double price, const int digits, const double percentage) {
    // CRITICAL FIX: Use epsilon for floating-point comparison
    if(price < EPSILON_PRICE || percentage < EPSILON_PERCENTAGE) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ CalculateTH: Invalid input - price=", DoubleToString(price, 10), 
              ", percentage=", DoubleToString(percentage, 10));
        #endif
        return 0;
    }
    
    // SECURITY: Prevent overflow with proper bounds
    if(price > MAX_SAFE_PRICE) {
        Print("❌ CalculateTH: Price too large (", DoubleToString(price, 5), "), exceeds MAX_SAFE_PRICE");
        return 0;
    }
    
    // VALIDATION: Digits range check
    if(digits < 0 || digits > 8) {
        Print("❌ CalculateTH: Invalid digits (", digits, "), must be 0-8");
        return 0;
    }
    
    // VALIDATION: Percentage range with hard limit
    if(percentage > MAX_SAFE_PERCENTAGE) {
        Print("❌ CalculateTH: Percentage too large (", DoubleToString(percentage, 3), 
              "%), exceeds MAX_SAFE_PERCENTAGE");
        return 0;
    }
    
    // OPTIMIZATION: Enhanced cache with hash-based comparison
    static double s_lastPrice = 0.0;
    static int s_lastDigits = -1;
    static double s_lastPercentage = 0.0;
    static double s_lastResult = 0.0;
    
    // FIX: Use exact comparison with normalized values
    double normalizedPrice = NormalizeDouble(price, digits);
    double normalizedPercentage = NormalizeDouble(percentage, 6);
    
    if(normalizedPrice == s_lastPrice && digits == s_lastDigits && normalizedPercentage == s_lastPercentage) {
        return s_lastResult;
    }
    
    // Cache miss - calculate and update
    s_lastPrice = normalizedPrice;
    s_lastDigits = digits;
    s_lastPercentage = normalizedPercentage;
    
    // Formula matching MotiveWave EXACTLY:
    // thStepPriceUnits = (basePrice * percentage) / 100.0
    s_lastResult = (normalizedPrice * normalizedPercentage) / 100.0;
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
    
    // GOLD FIX: Use exact string comparison instead of StringFind
    // StringFind can cause false matches (e.g., "M1" matches "H1+M4")
    for(int i = 0; i < totalTimeframes; i++) {
        if(FRACTAL_TIMEFRAMES[i] == timeframe) {
            s_lastTimeframeTH = MODIFIED_FRACTAL_PERCENTAGES[i];
            return s_lastTimeframeTH;
        }
    }
    
    // Fallback: return 1.0% for unknown timeframes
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

double CalculateShortStep(const double thValue) {
    return thValue * SS_MULTIPLIER;
}

double CalculateLongStep(const double thValue) {
    return thValue * LS_MULTIPLIER;
}

double CalculateEStep(const double thValue) {
    // Formula from EventHandlers.mqh: E = TH * 0.75
    return thValue * 0.75;
}

double CalculateTPStep(const double eValue) {
    // Formula from EventHandlers.mqh: TP = E * 3
    return eValue * 3.0;
}

double CalculateControlValue(const double shortStep, const double longStep) {
    // Logic deduced from typical Biotak patterns
    return shortStep;
}

// Reconstructed CalculateSharedPatternStep
double CalculateSharedPatternStep(const double currentStructure, const double currentPattern,
                                 const double higherPatternStructure, const double higherPatternPattern) {
    #ifdef ENABLE_DEBUG_LOGS
    Print("CalculateSharedPatternStep: currentS=", currentStructure, 
          ", currentP=", currentPattern, ", higherS=", higherPatternStructure, 
          ", higherP=", higherPatternPattern);
    #endif
    
    // Return current SS only as fallback
    if(currentStructure > 0 && currentPattern > 0) {
        return (2 * currentStructure) - currentPattern;  // SS formula
    }
    return 0.0;
}

//+------------------------------------------------------------------+
//| Calculate Factor Step Size                                        |
//| محاسبه اندازه گام فاکتور                                          |
//| Simple Formula: Step = (High - Low) / (Factor × 2)               |
//| Factor=1 → 2 divisions → 1 internal level (midpoint)             |
//| Factor=2 → 4 divisions → 3 internal levels                       |
//| Factor=3 → 6 divisions → 5 internal levels                       |
//+------------------------------------------------------------------+

// Cache for Factor calculations to avoid recalculation on every tick
static double s_cachedFactorHigh = 0;
static double s_cachedFactorLow = 0;
static double s_cachedFactorValue = 0;
static double s_cachedFactorStepSize = 0;
static int s_cachedFactorPeriod = 0;  // Track timeframe for cache invalidation

// Tolerance for cache comparison (relative to price)
#define FACTOR_CACHE_TOLERANCE 0.0000001

//+------------------------------------------------------------------+
//| Invalidate Factor cache (call on timeframe/range change)         |
//| باطل کردن کش فاکتور (هنگام تغییر تایم‌فریم یا رنج صدا بزن)       |
//+------------------------------------------------------------------+
void InvalidateFactorCache() {
    s_cachedFactorHigh = 0;
    s_cachedFactorLow = 0;
    s_cachedFactorValue = 0;
    s_cachedFactorStepSize = 0;
    s_cachedFactorPeriod = 0;
}

double CalculateFactorStepSize(const double highPrice, const double lowPrice, const double factor) {
    // FIX: Invalidate cache if timeframe OR historical range changed
    if(s_cachedFactorPeriod != Period()) {
        InvalidateFactorCache();
        s_cachedFactorPeriod = Period();
    }
    
    // SECURITY: Enhanced validation with detailed error messages
    if(highPrice <= 0.0001 || lowPrice <= 0.0001) {
        Print("❌ CalculateFactorStepSize: Invalid prices - High=", DoubleToString(highPrice, Digits), 
              ", Low=", DoubleToString(lowPrice, Digits));
        return 0;
    }
    
    if(highPrice <= lowPrice) {
        Print("❌ CalculateFactorStepSize: Invalid range - High (", DoubleToString(highPrice, Digits), 
              ") must be greater than Low (", DoubleToString(lowPrice, Digits), ")");
        return 0;
    }
    
    // SECURITY: Minimum range check (prevent precision loss)
    double range = highPrice - lowPrice;
    double minRange = Point * 10; // At least 10 pips
    if(range < minRange) {
        Print("❌ CalculateFactorStepSize: Range too small (", DoubleToString(range, Digits), 
              ") - minimum ", DoubleToString(minRange, Digits), " required");
        return 0;
    }
    
    // CRITICAL FIX: Validate factor range BEFORE calculation to prevent overflow
    if(factor < 0.01) {
        Print("❌ CalculateFactorStepSize: Factor too small (", DoubleToString(factor, 2), 
              ") - minimum 0.01 required");
        return 0;
    }
    if(factor > 10000) {
        Print("❌ CalculateFactorStepSize: Factor too large (", DoubleToString(factor, 2), 
              ") - maximum 10000 allowed");
        return 0;
    }
    
    // CRITICAL FIX: Check for potential overflow BEFORE multiplication
    if(factor > 1000000000.0 / 2.0) {
        Print("❌ CalculateFactorStepSize: Factor would cause overflow in multiplication");
        return 0;
    }
    
    // Calculate relative tolerance based on price magnitude
    double priceTolerance = highPrice * FACTOR_CACHE_TOLERANCE;
    
    // Check cache with tolerance AND validate historical range hasn't changed
    bool rangeChanged = (MathAbs(highPrice - s_cachedFactorHigh) >= priceTolerance) || 
                        (MathAbs(lowPrice - s_cachedFactorLow) >= priceTolerance);
    
    if(!rangeChanged && 
       MathAbs(factor - s_cachedFactorValue) < 0.001 &&
       s_cachedFactorStepSize > 0) {
        return s_cachedFactorStepSize;
    }

    // Formula: (High - Low) / (Factor * 2)
    double divisions = factor * 2.0;
    
    // CRITICAL FIX: Validate divisions result for overflow/underflow
    if(divisions <= 0.0001) {
        Print("❌ CalculateFactorStepSize: Invalid divisions calculated (too small)");
        return 0;
    }
    if(divisions > 1000000.0) {
        Print("❌ CalculateFactorStepSize: Invalid divisions calculated (too large): ", divisions);
        return 0;
    }
    
    // Calculate step size
    double stepSize = range / divisions;
    
    // CRITICAL FIX: Validate result is reasonable
    if(stepSize <= 0) {
        Print("❌ CalculateFactorStepSize: Invalid step size result: ", stepSize);
        return 0;
    }
    if(stepSize < Point * 0.1) {
        Print("❌ CalculateFactorStepSize: Step size too small (", stepSize, ") - would create too many levels");
        return 0;
    }
    if(stepSize > range) {
        Print("❌ CalculateFactorStepSize: Step size (", stepSize, ") exceeds range (", range, ")");
        return 0;
    }
    
    // Cache validated values
    s_cachedFactorHigh = highPrice;
    s_cachedFactorLow = lowPrice;
    s_cachedFactorValue = factor;
    s_cachedFactorStepSize = stepSize;
    
    return s_cachedFactorStepSize;
}

//+------------------------------------------------------------------+
//| Calculate Fractal Values (Structure, Pattern, Trigger) from TH  |
//| محاسبه مقادیر فراکتال (ساختار، الگو، تریگر) از TH               |
//+------------------------------------------------------------------+
void CalculateFractalValues(const double thValue, double &structureValue, double &patternValue, double &triggerValue) {
    // In TH Basis, Structure = TH
    structureValue = thValue;
    
    // Pattern = 0.5 * Structure
    patternValue = structureValue * 0.5;
    
    // Trigger = 0.25 * Structure (half of Pattern)
    triggerValue = structureValue * 0.25;
}

//+------------------------------------------------------------------+
//| Calculate M Distance based on Control Value                      |
//| محاسبه فاصله M بر اساس مقدار کنترل                               |
//+------------------------------------------------------------------+
double CalculateMDistance(const double controlValue) {
    // M Distance is Control Value divided by ATR_FACTOR (3.0)
    // If Control Value is SS (1.5 * Structure), then M Distance = 0.5 * Structure (Pattern)
    return controlValue / ATR_FACTOR;
}
