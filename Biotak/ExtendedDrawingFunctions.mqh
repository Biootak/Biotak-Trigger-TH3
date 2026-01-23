//+------------------------------------------------------------------+
//|                                   ExtendedDrawingFunctions.mqh   |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property strict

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
    
    // Validate inputs FIRST (before cache check)
    if(highPrice <= 0 || lowPrice <= 0) {
        Print("CalculateFactorStepSize: Invalid prices - High=", highPrice, ", Low=", lowPrice);
        return 0;
    }
    if(highPrice <= lowPrice) {
        Print("CalculateFactorStepSize: Invalid range - High (", highPrice, ") must be greater than Low (", lowPrice, ")");
        return 0;
    }
    // Support 2 decimal places: minimum 0.01, maximum 10000
    if(factor < 0.01 || factor > 10000) {
        Print("CalculateFactorStepSize: Invalid factor (", factor, ") - must be 0.01-10000");
        return 0;
    }
    
    // Calculate relative tolerance based on price magnitude
    double priceTolerance = highPrice * FACTOR_CACHE_TOLERANCE;
    
    // FIX: Check cache with tolerance AND validate historical range hasn't changed
    bool rangeChanged = (MathAbs(highPrice - s_cachedFactorHigh) >= priceTolerance) || 
                        (MathAbs(lowPrice - s_cachedFactorLow) >= priceTolerance);
    
    if(!rangeChanged && 
       MathAbs(factor - s_cachedFactorValue) < 0.001 &&
       s_cachedFactorStepSize > 0) {
        return s_cachedFactorStepSize;
    }
    
    // Formula: Step = Range / (Factor × 2)
    // This divides the range into equal parts
    // Example: Factor=2.5 → divisions=5 → stepSize = range/5
    double range = highPrice - lowPrice;
    double divisions = factor * 2.0;
    
    // Safety check for division
    if(divisions <= 0) {
        Print("CalculateFactorStepSize: Invalid divisions calculated");
        return 0;
    }
    
    double stepSize = range / divisions;
    
    // Validate result
    if(stepSize <= 0) {
        Print("CalculateFactorStepSize: Invalid step size calculated: ", stepSize);
        return 0;
    }
    
    // Update cache
    s_cachedFactorHigh = highPrice;
    s_cachedFactorLow = lowPrice;
    s_cachedFactorValue = factor;
    s_cachedFactorStepSize = stepSize;
    
    return stepSize;
}

//+------------------------------------------------------------------+
//| Get default Factor value from Control step size                  |
//| دریافت مقدار پیش‌فرض فاکتور با فاصله Control                      |
//| Simple Formula: Step = Range / (Factor × 2)                      |
//| We want: Step = Control = (SS + LS) / 2 = TH × 1.75              |
//| So: TH × 1.75 = Range / (Factor × 2)                             |
//| Therefore: Factor = Range / (TH × 1.75 × 2)                      |
//+------------------------------------------------------------------+
double GetDefaultFactorValue(const double basePrice) {
    // Validate input
    if(basePrice <= 0) {
        Print("GetDefaultFactorValue: Invalid base price (", basePrice, "), using fallback");
        return 50.0;  // Fallback
    }
    
    // Validate historical range
    if(g_highestHigh <= 0 || g_lowestLow <= 0 || g_highestHigh <= g_lowestLow) {
        Print("GetDefaultFactorValue: Invalid historical range, using fallback");
        return 50.0;  // Fallback
    }
    
    // Get TH percentage for CURRENT timeframe
    double thPercentage = GetTimeframeTH();
    if(thPercentage <= 0) {
        Print("GetDefaultFactorValue: Invalid TH percentage (", thPercentage, "), using fallback");
        return 50.0;  // Fallback
    }
    
    // Calculate TH in price units
    double thPriceUnits = (basePrice * thPercentage) / 100.0;
    if(thPriceUnits <= 0) {
        Print("GetDefaultFactorValue: Invalid TH price units, using fallback");
        return 50.0;  // Fallback
    }
    
    // Calculate step size for Factor Auto mode
    // User requested: Step = (SS + LS) / 2 = Control (C)
    // SS = TH × 1.5, LS = TH × 2.0
    // Control = (1.5×TH + 2.0×TH) / 2 = 3.5×TH / 2 = TH × 1.75
    double stepSize = thPriceUnits * 1.75;  // Step = TH × 1.75 (Control)
    
    // Calculate range
    double range = g_highestHigh - g_lowestLow;
    if(range <= 0) {
        Print("GetDefaultFactorValue: Invalid range (", range, "), using fallback");
        return 50.0;
    }
    
    // CRITICAL: Check for potential division overflow BEFORE calculation
    double denominator = stepSize * 2.0;
    if(denominator <= 0) {
        Print("GetDefaultFactorValue: Invalid denominator, using fallback");
        return 50.0;
    }
    
    // Additional safety: Check if division will produce reasonable result
    double minDenominator = range / 10000.0;
    if(denominator < minDenominator) {
        Print("GetDefaultFactorValue: Step size too small (", DoubleToString(stepSize, 8), 
              "), would produce factor > 10000, clamping to 1000");
        return 1000.0;
    }
    
    // Calculate Factor so that step size equals Control (C)
    // Formula: Factor = Range / (Control × 2)
    double factor = range / denominator;
    
    // Range validation with intelligent clamping
    if(factor > 10000) {
        Print("GetDefaultFactorValue: Factor too large (", DoubleToString(factor, 2), 
              "), clamping to 1000 for usability");
        factor = 1000.0;
    } else if(factor < 0.01) {
        Print("GetDefaultFactorValue: Factor too small (", DoubleToString(factor, 4), 
              "), clamping to 1.0 for usability");
        factor = 1.0;
    }
    
    // Return value with 2 decimal places, minimum 0.01, maximum 10000
    double result = NormalizeDouble(MathMax(0.01, MathMin(10000, factor)), 2);
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("GetDefaultFactorValue: basePrice=", DoubleToString(basePrice, Digits), 
          ", TH%=", DoubleToString(thPercentage, 4),
          ", TH(price)=", DoubleToString(thPriceUnits, Digits),
          ", Range=", DoubleToString(range, Digits),
          ", Factor=", DoubleToString(result, 2));
    #endif
    
    return result;
}

//+------------------------------------------------------------------+
//| Helper function to check if Trigger Levels should be shown      |
//| Runtime toggle (hotkey T) can override input parameter          |
//+------------------------------------------------------------------+
bool IsTriggerLevelsEnabled() {
    // FIX: Runtime toggle (g_triggerLevelsEnabled) works independently
    // - If input parameter is ON: use runtime toggle state
    // - If input parameter is OFF: runtime toggle can still enable it
    // This allows hotkey T to work even when input parameter is disabled
    return g_triggerLevelsEnabled;
}

//+------------------------------------------------------------------+
//| Calculate Structure level interval based on base multiplier     |
//| محاسبه فاصله سطح ساختار بر اساس ضریب پایه                       |
//+------------------------------------------------------------------+
int CalculateStructureInterval(const int baseMultiplier, const int level) {
    // Defensive checks for invalid inputs
    if(baseMultiplier < 2 || baseMultiplier > 9) {
        Print("⚠️ Invalid base multiplier: ", baseMultiplier, " (must be 2-9)");
        return 0;
    }
    
    if(level < 1 || level > 5) {
        Print("⚠️ Invalid level: ", level, " (must be 1-5)");
        return 0;
    }
    
    // Calculate base^level using MathPow
    // Safe for our range: max value is 9^5 = 59049, well within int range
    return (int)MathPow(baseMultiplier, level);
}

//+------------------------------------------------------------------+
//| Helper function to determine if a step should be drawn          |
//| Matches Java's shouldDrawStep (line 231)                        |
//| OPTIMIZED: Takes triggerEnabled as parameter to avoid repeated calls |
//+------------------------------------------------------------------+
bool ShouldDrawStepOptimized(const int step, const bool triggerEnabled, const int baseMultiplier) {
    // Java logic (line 231-233): if trigger enabled, draw all; else draw only multiples of base
    if(triggerEnabled) return true;
    
    return (step % baseMultiplier == 0);
}

//+------------------------------------------------------------------+
//| Legacy wrapper for backward compatibility                       |
//| Use ShouldDrawStepOptimized in loops for better performance     |
//+------------------------------------------------------------------+
bool ShouldDrawStep(const int step) {
    // Java logic (line 231-233): if trigger enabled, draw all; else draw only multiples of base
    if(IsTriggerLevelsEnabled()) return true;
    
    // Use configurable base multiplier instead of hardcoded 4
    int baseMultiplier = inpStructureBaseMultiplier;
    if(baseMultiplier < 2 || baseMultiplier > 9) baseMultiplier = 3; // Fallback to default (matches Java)
    
    return (step % baseMultiplier == 0);
}

//+------------------------------------------------------------------+
//| Cache for structure intervals to avoid repeated MathPow() calls |
//| کش برای فواصل ساختار جهت جلوگیری از فراخوانی مکرر MathPow       |
//+------------------------------------------------------------------+
static int g_cachedBaseMultiplier = -1;
static int g_cachedIntervals[5]; // L1-L5

//+------------------------------------------------------------------+
//| Get cached structure intervals for the given base multiplier    |
//| Recalculates only if base multiplier changes                    |
//+------------------------------------------------------------------+
void GetCachedIntervals(const int baseMultiplier, int &intervals[]) {
    if(g_cachedBaseMultiplier != baseMultiplier) {
        // Recalculate intervals
        for(int i = 0; i < 5; i++) {
            g_cachedIntervals[i] = CalculateStructureInterval(baseMultiplier, i + 1);
        }
        g_cachedBaseMultiplier = baseMultiplier;
        
        #ifdef ENABLE_DEBUG_LOGS
        Print("📊 Structure intervals calculated for base ", baseMultiplier, 
              ": L1=", g_cachedIntervals[0], ", L2=", g_cachedIntervals[1], 
              ", L3=", g_cachedIntervals[2], ", L4=", g_cachedIntervals[3], 
              ", L5=", g_cachedIntervals[4]);
        #endif
    }
    
    // Copy to output array
    ArrayResize(intervals, 5);
    for(int i = 0; i < 5; i++) {
        intervals[i] = g_cachedIntervals[i];
    }
}

//+------------------------------------------------------------------+
//| Get path/style for level based on step count                    |
//| Matches Java's getPathForLevel (line 130)                       |
//| Returns true if level should be drawn with output parameters    |
//| Uses configurable base multiplier to calculate Structure levels |
//| OPTIMIZED VERSION: Takes triggerEnabled as parameter            |
//+------------------------------------------------------------------+
bool GetPathForLevelOptimized(const int stepCount, color &outColor, ENUM_LINE_STYLE &outStyle, int &outWidth, const bool triggerEnabled) {
    // First check structure levels (matching Java getPathForLevel line 131-136)
    if(inpShowStructureTHLines) {
        // Get base multiplier from settings (default: 3)
        int baseMultiplier = inpStructureBaseMultiplier;
        if(baseMultiplier < 2 || baseMultiplier > 9) baseMultiplier = 3; // Fallback to default (matches Java)
        
        // Get cached intervals (recalculates only if base changed)
        int intervals[];
        GetCachedIntervals(baseMultiplier, intervals);
        
        // Check from highest to lowest level to ensure priority
        // (e.g., step 16 with base=4 is both L2 and multiple of L1, but L2 takes priority)
        
        // Level 5: base^5
        if(intervals[4] > 0 && stepCount % intervals[4] == 0 && inpShowStructureTHLineLevel5) {
            outColor = inpQuintupleStructureTHLineColor;
            outStyle = inpQuintupleStructureTHLineStyle;
            outWidth = inpQuintupleStructureTHLineWidth;
            return true;
        }
        
        // Level 4: base^4
        if(intervals[3] > 0 && stepCount % intervals[3] == 0 && inpShowStructureTHLineLevel4) {
            outColor = inpQuadrupleStructureTHLineColor;
            outStyle = inpQuadrupleStructureTHLineStyle;
            outWidth = inpQuadrupleStructureTHLineWidth;
            return true;
        }
        
        // Level 3: base^3
        if(intervals[2] > 0 && stepCount % intervals[2] == 0 && inpShowStructureTHLineLevel3) {
            outColor = inpTripleStructureTHLineColor;
            outStyle = inpTripleStructureTHLineStyle;
            outWidth = inpTripleStructureTHLineWidth;
            return true;
        }
        
        // Level 2: base^2
        if(intervals[1] > 0 && stepCount % intervals[1] == 0 && inpShowStructureTHLineLevel2) {
            outColor = inpDoubleStructureTHLineColor;
            outStyle = inpDoubleStructureTHLineStyle;
            outWidth = inpDoubleStructureTHLineWidth;
            return true;
        }
        
        // Level 1: base^1
        if(intervals[0] > 0 && stepCount % intervals[0] == 0 && inpShowStructureTHLineLevel1) {
            outColor = inpStructureTHLineColor;
            outStyle = inpStructureTHLineStyle;
            outWidth = inpStructureTHLineWidth;
            return true;
        }
    }
    
    // If Trigger lines are enabled, all steps use trigger path (matching Java line 139-140)
    if(triggerEnabled) {
        outColor = inpTriggerTHLevelColor;
        outStyle = inpTriggerTHLevelStyle;
        outWidth = inpTriggerTHLevelWidth;
        return true;
    }
    
    // Don't draw anything if neither structure nor trigger lines are enabled (matching Java line 143)
    return false;
}

//+------------------------------------------------------------------+
//| Legacy wrapper for backward compatibility                       |
//| Use GetPathForLevelOptimized in loops for better performance    |
//+------------------------------------------------------------------+
bool GetPathForLevel(const int stepCount, color &outColor, ENUM_LINE_STYLE &outStyle, int &outWidth) {
    return GetPathForLevelOptimized(stepCount, outColor, outStyle, outWidth, IsTriggerLevelsEnabled());
}

//+------------------------------------------------------------------+
//| Draw SS/LS levels with alternating pattern                      |
//+------------------------------------------------------------------+
void DrawSSLSLevels(const string objectPrefix, const double midpointPrice, 
                    const double ssValue, const double lsValue, const bool lsFirst,
                    const int maxLevelsAbove = 0, const int maxLevelsBelow = 0)
{
    if(ssValue <= 0 || lsValue <= 0) {
        Print("DrawSSLSLevels: Invalid SS/LS values");
        return;
    }
    
    // Note: ClearAllLevels is called in DrawLevelsBasedOnMode before this function
    
    double stepDistances[2];
    stepDistances[0] = lsFirst ? lsValue : ssValue;  // First step
    stepDistances[1] = lsFirst ? ssValue : lsValue;  // Second step
    
    // Use adaptive level counts if provided, otherwise use input parameters
    int effectiveMaxAbove = (maxLevelsAbove > 0) ? maxLevelsAbove : inpMaxTHLevelsAbove;
    int effectiveMaxBelow = (maxLevelsBelow > 0) ? maxLevelsBelow : inpMaxTHLevelsBelow;
    
    // OPTIMIZATION: Cache frequently called values BEFORE the loop
    bool triggerEnabled = IsTriggerLevelsEnabled();
    bool structureEnabled = inpShowStructureTHLines;
    int baseMultiplier = inpStructureBaseMultiplier;
    if(baseMultiplier < 2 || baseMultiplier > 9) baseMultiplier = 3; // Validate once
    bool checkCustomPrice = (g_thStartPointType != TH_START_POINT_CUSTOM_PRICE);
    
    // Draw level at midpoint (step 0)
    color midpointColor;
    ENUM_LINE_STYLE midpointStyle;
    int midpointWidth;
    if(GetPathForLevel(0, midpointColor, midpointStyle, midpointWidth)) {
        // Use structure/trigger path if available
    } else {
        // Use LS color for midpoint as it's the starting point
        midpointColor = inpLSLevelColor;
        midpointStyle = inpLSLevelStyle;
        midpointWidth = inpLSLevelWidth;
    }
    
    string midpointName = objectPrefix + "SSLS_Midpoint_0";
    if(ObjectFind(0, midpointName) < 0) {
        ObjectCreate(0, midpointName, OBJ_HLINE, 0, 0, midpointPrice);
    }
    ObjectSetInteger(0, midpointName, OBJPROP_COLOR, midpointColor);
    ObjectSetInteger(0, midpointName, OBJPROP_STYLE, midpointStyle);
    ObjectSetInteger(0, midpointName, OBJPROP_WIDTH, midpointWidth);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTED, false);
    ObjectSetDouble(0, midpointName, OBJPROP_PRICE, midpointPrice);
    ObjectSetString(0, midpointName, OBJPROP_TOOLTIP, 
                   "Midpoint (Start) - " + DoubleToString(midpointPrice, Digits));
    
    int drawnAbove = 0;
    int logicalStep = 0;
    double cumulative = 0;
    
    // Draw levels above midpoint
    while(drawnAbove < effectiveMaxAbove) {
        double dist = stepDistances[logicalStep % 2];
        cumulative += dist;
        logicalStep++;
        
        double priceLevel = midpointPrice + cumulative;
        
        // LOG FIRST LEVEL for debugging (GUARDED - compile-time)
        #ifdef ENABLE_DEBUG_LOGS
        if(logicalStep == 1) {
            Print("========== MT4 FIRST LEVEL DEBUG ==========");
            Print("Anchor (midpoint): ", DoubleToString(midpointPrice, 10));
            Print("Step distance (LS): ", DoubleToString(dist, 10));
            Print("First level price: ", DoubleToString(priceLevel, 10));
            Print("Formula: ", DoubleToString(midpointPrice, 10), " + ", DoubleToString(dist, 10), " = ", DoubleToString(priceLevel, 10));
            Print("===========================================");
            Print("🔵 MT4 FIRST LEVEL: ", DoubleToString(priceLevel, 10), " (LS=", DoubleToString(dist, 10), ")");
        }
        #endif
        
        // Check if we exceeded the highest high (only in non-Custom Price modes)
        // In Custom Price Mode, we draw exactly the requested number of levels
        if(checkCustomPrice) {
            if(priceLevel > g_highestHigh) break;
        }
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 184)
        // OPTIMIZATION: Use ShouldDrawStepOptimized with cached values
        if(structureEnabled || triggerEnabled) {
            if(!ShouldDrawStepOptimized(logicalStep, triggerEnabled, baseMultiplier)) {
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every baseMultiplier-th step
            if(logicalStep % baseMultiplier != 0) {
                continue;
            }
        }
        
        // Get path for this level (matching Java getPathForLevel line 187)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        bool isSS = ((logicalStep % 2 == 0) == lsFirst); // Determine if SS or LS
        
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        if(!GetPathForLevelOptimized(logicalStep, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            // Fall back to SS/LS specific paths when structure/trigger disabled (Java line 189-191)
            levelColor = isSS ? inpSSLevelColor : inpLSLevelColor;
            levelStyle = isSS ? inpSSLevelStyle : inpLSLevelStyle;
            levelWidth = isSS ? inpSSLevelWidth : inpLSLevelWidth;
        }
        
        string levelName = objectPrefix + "SSLS_Above_" + IntegerToString(logicalStep);
        
        // Create the level line
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceLevel);
        }
        
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceLevel);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                       (isSS ? "SS " : "LS ") + IntegerToString(logicalStep) + 
                       " (" + DoubleToString(priceLevel, Digits) + ")");
        
        drawnAbove++;
    }
    
    // Draw levels below midpoint
    int drawnBelow = 0;
    logicalStep = 0;
    cumulative = 0;
    
    while(drawnBelow < effectiveMaxBelow) {
        double dist = stepDistances[logicalStep % 2];
        cumulative += dist;
        logicalStep++;
        
        double priceLevel = midpointPrice - cumulative;
        
        // Check if we went below the lowest low (only in non-Custom Price modes)
        // In Custom Price Mode, we draw exactly the requested number of levels
        if(checkCustomPrice) {
            if(priceLevel < g_lowestLow) break;
        }
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 210)
        // OPTIMIZATION: Use ShouldDrawStepOptimized with cached values
        if(structureEnabled || triggerEnabled) {
            if(!ShouldDrawStepOptimized(logicalStep, triggerEnabled, baseMultiplier)) {
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every baseMultiplier-th step
            if(logicalStep % baseMultiplier != 0) {
                continue;
            }
        }
        
        // Get path for this level (matching Java getPathForLevel line 213)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        bool isSS = ((logicalStep % 2 == 0) == lsFirst); // Determine if SS or LS
        
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        if(!GetPathForLevelOptimized(logicalStep, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            // Fall back to SS/LS specific paths when structure/trigger disabled (Java line 215-216)
            levelColor = isSS ? inpSSLevelColor : inpLSLevelColor;
            levelStyle = isSS ? inpSSLevelStyle : inpLSLevelStyle;
            levelWidth = isSS ? inpSSLevelWidth : inpLSLevelWidth;
        }
        
        string levelName = objectPrefix + "SSLS_Below_" + IntegerToString(logicalStep);
        
        // Create the level line
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceLevel);
        }
        
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceLevel);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                       (isSS ? "SS " : "LS ") + IntegerToString(logicalStep) + 
                       " (" + DoubleToString(priceLevel, Digits) + ")");
        
        drawnBelow++;
    }
}

//+------------------------------------------------------------------+
//| Draw M levels based on Control ladder                           |
//+------------------------------------------------------------------+
void DrawMLevels(const string objectPrefix, const double midpointPrice, const double controlDistance,
                 const int maxLevelsAbove = 0, const int maxLevelsBelow = 0)
{
    if(controlDistance <= 0) {
        Print("DrawMLevels: Invalid control distance");
        return;
    }
    
    // Note: ClearAllLevels is called in DrawLevelsBasedOnMode before this function
    
    // Use adaptive level counts if provided, otherwise use input parameters
    int effectiveMaxAbove = (maxLevelsAbove > 0) ? maxLevelsAbove : inpMaxTHLevelsAbove;
    int effectiveMaxBelow = (maxLevelsBelow > 0) ? maxLevelsBelow : inpMaxTHLevelsBelow;
    
    // OPTIMIZATION: Cache frequently called values BEFORE the loop
    bool triggerEnabled = IsTriggerLevelsEnabled();
    bool structureEnabled = inpShowStructureTHLines;
    int baseMultiplier = inpStructureBaseMultiplier;
    if(baseMultiplier < 2 || baseMultiplier > 9) baseMultiplier = 3; // Validate once
    bool isCustomPriceMode = (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE);
    
    // Draw level at midpoint (step 0)
    color midpointColor;
    ENUM_LINE_STYLE midpointStyle;
    int midpointWidth;
    if(GetPathForLevel(0, midpointColor, midpointStyle, midpointWidth)) {
        // Use structure/trigger path if available
    } else {
        // Use C color for midpoint
        midpointColor = inpCLevelColor;
        midpointStyle = inpCLevelStyle;
        midpointWidth = inpCLevelWidth;
    }
    
    string midpointName = objectPrefix + "M_Midpoint_0";
    if(ObjectFind(0, midpointName) < 0) {
        ObjectCreate(0, midpointName, OBJ_HLINE, 0, 0, midpointPrice);
    }
    ObjectSetInteger(0, midpointName, OBJPROP_COLOR, midpointColor);
    ObjectSetInteger(0, midpointName, OBJPROP_STYLE, midpointStyle);
    ObjectSetInteger(0, midpointName, OBJPROP_WIDTH, midpointWidth);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTED, false);
    ObjectSetDouble(0, midpointName, OBJPROP_PRICE, midpointPrice);
    ObjectSetString(0, midpointName, OBJPROP_TOOLTIP, 
                   "Midpoint (Start) - " + DoubleToString(midpointPrice, Digits));
    
    // Draw levels above midpoint
    int logicalStep = 1; // Start with 1C
    int drawnAbove = 0;
    double priceAbove = midpointPrice + controlDistance;
    
    // In Custom Price Mode, ignore historical bounds and draw exact count
    // In other modes, respect historical high boundary
    while(drawnAbove < effectiveMaxAbove && (isCustomPriceMode || priceAbove <= g_highestHigh)) {
        bool isM = (logicalStep % 3 == 0); // Every 3rd level is M
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 270)
        // OPTIMIZATION: Use ShouldDrawStepOptimized with cached values
        if(structureEnabled || triggerEnabled) {
            if(!ShouldDrawStepOptimized(logicalStep, triggerEnabled, baseMultiplier)) {
                logicalStep++;
                priceAbove += controlDistance;
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every baseMultiplier-th step
            if(logicalStep % baseMultiplier != 0) {
                logicalStep++;
                priceAbove += controlDistance;
                continue;
            }
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 275-278)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        if(GetPathForLevelOptimized(logicalStep, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            // Got path from structure levels
        } else if(triggerEnabled) {
            // Use Trigger if enabled (matching Java line 276-278)
            levelColor = inpTriggerTHLevelColor;
            levelStyle = inpTriggerTHLevelStyle;
            levelWidth = inpTriggerTHLevelWidth;
        } else {
            // Neither Structure nor Trigger - use C/M specific colors
            levelColor = isM ? inpMLevelColor : inpCLevelColor;
            levelStyle = isM ? inpMLevelStyle : inpCLevelStyle;
            levelWidth = isM ? inpMLevelWidth : inpCLevelWidth;
        }
        
        // Always draw the level (matching Java line 279-283)
        {
            string levelName = objectPrefix + "M_Above_" + IntegerToString(logicalStep);
            
            // Create the level line
            if(ObjectFind(0, levelName) < 0) {
                ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceAbove);
            }
            
            ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
            ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
            ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
            ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
            ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceAbove);
            ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                           "Level " + IntegerToString(logicalStep) + 
                           " (" + DoubleToString(priceAbove, Digits) + ")");
            
            drawnAbove++;
        }
        
        // ALWAYS increment counters (matching Java line 285-286)
        logicalStep++;
        priceAbove += controlDistance;
    }
    
    // Draw levels below midpoint
    logicalStep = 1;
    int drawnBelow = 0;
    double priceBelow = midpointPrice - controlDistance;
    
    // In Custom Price Mode, ignore historical bounds and draw exact count
    // In other modes, respect historical low boundary
    while(drawnBelow < effectiveMaxBelow && (isCustomPriceMode || priceBelow >= g_lowestLow)) {
        bool isM2 = (logicalStep % 3 == 0); // Every 3rd level is M
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 297)
        // OPTIMIZATION: Use ShouldDrawStepOptimized with cached values
        if(structureEnabled || triggerEnabled) {
            if(!ShouldDrawStepOptimized(logicalStep, triggerEnabled, baseMultiplier)) {
                logicalStep++;
                priceBelow -= controlDistance;
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every baseMultiplier-th step
            if(logicalStep % baseMultiplier != 0) {
                logicalStep++;
                priceBelow -= controlDistance;
                continue;
            }
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 303-306)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        if(GetPathForLevelOptimized(logicalStep, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            // Got path from structure levels
        } else if(triggerEnabled) {
            // Use Trigger if enabled (matching Java line 304-306)
            levelColor = inpTriggerTHLevelColor;
            levelStyle = inpTriggerTHLevelStyle;
            levelWidth = inpTriggerTHLevelWidth;
        } else {
            // Neither Structure nor Trigger - use C/M specific colors
            levelColor = isM2 ? inpMLevelColor : inpCLevelColor;
            levelStyle = isM2 ? inpMLevelStyle : inpCLevelStyle;
            levelWidth = isM2 ? inpMLevelWidth : inpCLevelWidth;
        }
        
        // Always draw the level (matching Java line 307-311)
        {
            string levelName = objectPrefix + "M_Below_" + IntegerToString(logicalStep);
            
            // Create the level line
            if(ObjectFind(0, levelName) < 0) {
                ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceBelow);
            }
            
            ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
            ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
            ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
            ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
            ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceBelow);
            ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                           "Level " + IntegerToString(logicalStep) + 
                           " (" + DoubleToString(priceBelow, Digits) + ")");
            
            drawnBelow++;
        }
        
        // ALWAYS increment counters (matching Java line 313-314)
        logicalStep++;
        priceBelow -= controlDistance;
    }
}

//+------------------------------------------------------------------+
//| Draw TH-style levels with step counter (for E and TP modes)     |
//| Matches Java drawTHLevels (line 76-122)                         |
//+------------------------------------------------------------------+
void DrawTHLevelsWithStep(const string objectPrefix, const double midpointPrice, 
                          const double stepSizePrice, const string modeName,
                          const int maxLevelsAbove = 0, const int maxLevelsBelow = 0)
{
    if(stepSizePrice <= 0) {
        Print("DrawTHLevelsWithStep: Invalid step size");
        return;
    }
    
    // Note: ClearAllLevels is called in DrawLevelsBasedOnMode before this function
    
    // Use adaptive level counts if provided, otherwise use input parameters
    int effectiveMaxAbove = (maxLevelsAbove > 0) ? maxLevelsAbove : inpMaxTHLevelsAbove;
    int effectiveMaxBelow = (maxLevelsBelow > 0) ? maxLevelsBelow : inpMaxTHLevelsBelow;
    
    // OPTIMIZATION: Cache IsTriggerLevelsEnabled() result BEFORE the loops
    bool triggerEnabled = IsTriggerLevelsEnabled();
    
    // Draw level at midpoint (step 0)
    color midpointColor;
    ENUM_LINE_STYLE midpointStyle;
    int midpointWidth;
    // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
    if(GetPathForLevelOptimized(0, midpointColor, midpointStyle, midpointWidth, triggerEnabled)) {
        // Use structure/trigger path if available
    } else {
        // Use default structure L1 style
        midpointColor = inpStructureTHLineColor;
        midpointStyle = inpStructureTHLineStyle;
        midpointWidth = inpStructureTHLineWidth;
    }
    
    string midpointName = objectPrefix + modeName + "_Midpoint_0";
    if(ObjectFind(0, midpointName) < 0) {
        ObjectCreate(0, midpointName, OBJ_HLINE, 0, 0, midpointPrice);
    }
    ObjectSetInteger(0, midpointName, OBJPROP_COLOR, midpointColor);
    ObjectSetInteger(0, midpointName, OBJPROP_STYLE, midpointStyle);
    ObjectSetInteger(0, midpointName, OBJPROP_WIDTH, midpointWidth);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTED, false);
    ObjectSetDouble(0, midpointName, OBJPROP_PRICE, midpointPrice);
    ObjectSetString(0, midpointName, OBJPROP_TOOLTIP, 
                   modeName + " Midpoint (Start) - " + DoubleToString(midpointPrice, Digits));
    
    // Draw levels above midpoint
    int stepCountAbove = 1;
    int levelCountAbove = 0;
    double priceAbove = midpointPrice + stepSizePrice;
    
    // In Custom Price Mode, ignore historical bounds and draw exact count
    // In other modes, respect historical high boundary
    while(levelCountAbove < effectiveMaxAbove && (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE || priceAbove <= g_highestHigh)) {
        // Get path for this level (matching Java line 97)
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(GetPathForLevelOptimized(stepCountAbove, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            string levelName = objectPrefix + modeName + "_Above_" + IntegerToString(stepCountAbove);
            
            if(ObjectFind(0, levelName) < 0) {
                ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceAbove);
            }
            
            ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
            ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
            ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);
            ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceAbove);
            ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                           modeName + " Level +" + IntegerToString(stepCountAbove) + 
                           " (" + DoubleToString(priceAbove, Digits) + ")");
            
            levelCountAbove++;
        }
        
        priceAbove += stepSizePrice;
        stepCountAbove++;
    }
    
    // Draw levels below midpoint
    int stepCountBelow = 1;
    int levelCountBelow = 0;
    double priceBelow = midpointPrice - stepSizePrice;
    
    // In Custom Price Mode, ignore historical bounds and draw exact count
    // In other modes, respect historical low boundary
    while(levelCountBelow < effectiveMaxBelow && (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE || priceBelow >= g_lowestLow)) {
        // Get path for this level (matching Java line 112)
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(GetPathForLevelOptimized(stepCountBelow, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            string levelName = objectPrefix + modeName + "_Below_" + IntegerToString(stepCountBelow);
            
            if(ObjectFind(0, levelName) < 0) {
                ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceBelow);
            }
            
            ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
            ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
            ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);
            ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceBelow);
            ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                           modeName + " Level -" + IntegerToString(stepCountBelow) + 
                           " (" + DoubleToString(priceBelow, Digits) + ")");
            
            levelCountBelow++;
        }
        
        priceBelow -= stepSizePrice;
        stepCountBelow++;
    }
}

//+------------------------------------------------------------------+
//| Draw M-Equal levels with equal spacing                          |
//+------------------------------------------------------------------+
void DrawMEqualLevels(const string objectPrefix, const double midpointPrice, const double mDistance,
                      const int maxLevelsAbove = 0, const int maxLevelsBelow = 0)
{
    if(mDistance <= 0) {
        Print("DrawMEqualLevels: Invalid M distance");
        return;
    }
    
    // Note: ClearAllLevels is called in DrawLevelsBasedOnMode before this function
    
    // Use adaptive level counts if provided, otherwise use input parameters
    int effectiveMaxAbove = (maxLevelsAbove > 0) ? maxLevelsAbove : inpMaxTHLevelsAbove;
    int effectiveMaxBelow = (maxLevelsBelow > 0) ? maxLevelsBelow : inpMaxTHLevelsBelow;
    
    // OPTIMIZATION: Cache IsTriggerLevelsEnabled() result BEFORE the loops
    bool triggerEnabled = IsTriggerLevelsEnabled();
    
    // Draw level at midpoint (step 0)
    color midpointColor;
    ENUM_LINE_STYLE midpointStyle;
    int midpointWidth;
    if(GetPathForLevel(0, midpointColor, midpointStyle, midpointWidth)) {
        // Use structure/trigger path if available
    } else {
        // Use M color for midpoint
        midpointColor = inpMLevelColor;
        midpointStyle = inpMLevelStyle;
        midpointWidth = inpMLevelWidth;
    }
    
    string midpointName = objectPrefix + "MEq_Midpoint_0";
    if(ObjectFind(0, midpointName) < 0) {
        ObjectCreate(0, midpointName, OBJ_HLINE, 0, 0, midpointPrice);
    }
    ObjectSetInteger(0, midpointName, OBJPROP_COLOR, midpointColor);
    ObjectSetInteger(0, midpointName, OBJPROP_STYLE, midpointStyle);
    ObjectSetInteger(0, midpointName, OBJPROP_WIDTH, midpointWidth);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, midpointName, OBJPROP_SELECTED, false);
    ObjectSetDouble(0, midpointName, OBJPROP_PRICE, midpointPrice);
    ObjectSetString(0, midpointName, OBJPROP_TOOLTIP, 
                   "M-Equal Midpoint (Start) - " + DoubleToString(midpointPrice, Digits));
    
    // Draw levels above midpoint
    int step = 1;
    double price = midpointPrice + mDistance;
    
    // In Custom Price Mode, ignore historical bounds and draw exact count
    // In other modes, respect historical high boundary
    while(step <= effectiveMaxAbove && (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE || price <= g_highestHigh)) {
        string levelName = objectPrefix + "MEq_Above_" + IntegerToString(step);
        
        // Create the level line
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, price);
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 347-351)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        if(!GetPathForLevelOptimized(step, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            // Fall back: if Trigger is on, use Trigger; else use Structure L1 (matching Java)
            // OPTIMIZATION: Use cached triggerEnabled instead of IsTriggerLevelsEnabled()
            if(triggerEnabled) {
                levelColor = inpTriggerTHLevelColor;
                levelStyle = inpTriggerTHLevelStyle;
                levelWidth = inpTriggerTHLevelWidth;
            } else {
                levelColor = inpStructureTHLineColor;
                levelStyle = inpStructureTHLineStyle;
                levelWidth = inpStructureTHLineWidth;
            }
        }
        
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, price);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                       "Level " + IntegerToString(step) + 
                       " (" + DoubleToString(price, Digits) + ")");
        
        step++;
        price += mDistance;
    }
    
    // Draw levels below midpoint
    step = 1;
    price = midpointPrice - mDistance;
    
    // In Custom Price Mode, ignore historical bounds and draw exact count
    // In other modes, respect historical low boundary
    while(step <= effectiveMaxBelow && (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE || price >= g_lowestLow)) {
        string levelName = objectPrefix + "MEq_Below_" + IntegerToString(step);
        
        // Create the level line
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, price);
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 364-368)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        // OPTIMIZATION: Use GetPathForLevelOptimized with cached triggerEnabled
        if(!GetPathForLevelOptimized(step, levelColor, levelStyle, levelWidth, triggerEnabled)) {
            // Fall back: if Trigger is on, use Trigger; else use Structure L1 (matching Java)
            // OPTIMIZATION: Use cached triggerEnabled instead of IsTriggerLevelsEnabled()
            if(triggerEnabled) {
                levelColor = inpTriggerTHLevelColor;
                levelStyle = inpTriggerTHLevelStyle;
                levelWidth = inpTriggerTHLevelWidth;
            } else {
                levelColor = inpStructureTHLineColor;
                levelStyle = inpStructureTHLineStyle;
                levelWidth = inpStructureTHLineWidth;
            }
        }
        
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, price);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                       "Level " + IntegerToString(step) + 
                       " (" + DoubleToString(price, Digits) + ")");
        
        step++;
        price -= mDistance;
    }
}


//+------------------------------------------------------------------+
//| Draw Factor boundary lines (Historical High/Low reference)       |
//| رسم خطوط مرجع High/Low تاریخی برای Factor mode                    |
//+------------------------------------------------------------------+
void DrawFactorBoundaryLines(const string objectPrefix, const double highPrice, 
                              const double lowPrice, const double factor, const double stepSize)
{
    // Calculate pip size for tooltip
    double pipSize = (Digits <= 3) ? 0.01 : 0.0001;
    double rangePips = (highPrice - lowPrice) / pipSize;
    double stepPips = stepSize / pipSize;
    
    // ========== Draw Historical HIGH line ==========
    string highLineName = objectPrefix + "Factor_High";
    if(ObjectFind(0, highLineName) < 0) {
        ObjectCreate(0, highLineName, OBJ_HLINE, 0, 0, highPrice);
    }
    ObjectSetDouble(0, highLineName, OBJPROP_PRICE, highPrice);
    ObjectSetInteger(0, highLineName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, highLineName, OBJPROP_STYLE, STYLE_DASH);
    ObjectSetInteger(0, highLineName, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, highLineName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, highLineName, OBJPROP_SELECTED, false);
    ObjectSetString(0, highLineName, OBJPROP_TOOLTIP, 
        StringFormat("Historical HIGH | %s | Range: %.0f pips", 
            DoubleToString(highPrice, Digits), rangePips));
    
    // ========== Draw Historical LOW line ==========
    string lowLineName = objectPrefix + "Factor_Low";
    if(ObjectFind(0, lowLineName) < 0) {
        ObjectCreate(0, lowLineName, OBJ_HLINE, 0, 0, lowPrice);
    }
    ObjectSetDouble(0, lowLineName, OBJPROP_PRICE, lowPrice);
    ObjectSetInteger(0, lowLineName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, lowLineName, OBJPROP_STYLE, STYLE_DASH);
    ObjectSetInteger(0, lowLineName, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, lowLineName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, lowLineName, OBJPROP_SELECTED, false);
    ObjectSetString(0, lowLineName, OBJPROP_TOOLTIP, 
        StringFormat("Historical LOW | %s | Range: %.0f pips", 
            DoubleToString(lowPrice, Digits), rangePips));
    
    // ========== Draw HIGH label ==========
    string highLabelName = objectPrefix + "Factor_High_Label";
    if(ObjectFind(0, highLabelName) < 0) {
        ObjectCreate(0, highLabelName, OBJ_TEXT, 0, TimeCurrent(), highPrice);
    }
    ObjectSetDouble(0, highLabelName, OBJPROP_PRICE, highPrice);
    ObjectSetInteger(0, highLabelName, OBJPROP_TIME, TimeCurrent());
    ObjectSetInteger(0, highLabelName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, highLabelName, OBJPROP_FONTSIZE, 8);
    ObjectSetInteger(0, highLabelName, OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
    ObjectSetString(0, highLabelName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, highLabelName, OBJPROP_TEXT, 
        StringFormat("  HIGH %s | Range: %.0f pips | F=%.2f | Step: %.1f pips", 
            DoubleToString(highPrice, Digits), rangePips, factor, stepPips));
    ObjectSetInteger(0, highLabelName, OBJPROP_SELECTABLE, false);
    
    // ========== Draw LOW label ==========
    string lowLabelName = objectPrefix + "Factor_Low_Label";
    if(ObjectFind(0, lowLabelName) < 0) {
        ObjectCreate(0, lowLabelName, OBJ_TEXT, 0, TimeCurrent(), lowPrice);
    }
    ObjectSetDouble(0, lowLabelName, OBJPROP_PRICE, lowPrice);
    ObjectSetInteger(0, lowLabelName, OBJPROP_TIME, TimeCurrent());
    ObjectSetInteger(0, lowLabelName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, lowLabelName, OBJPROP_FONTSIZE, 8);
    ObjectSetInteger(0, lowLabelName, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
    ObjectSetString(0, lowLabelName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, lowLabelName, OBJPROP_TEXT, 
        StringFormat("  LOW %s | Range: %.0f pips | F=%.2f | Step: %.1f pips", 
            DoubleToString(lowPrice, Digits), rangePips, factor, stepPips));
    ObjectSetInteger(0, lowLabelName, OBJPROP_SELECTABLE, false);
}

//+------------------------------------------------------------------+
//| Draw Factor levels with perfect equal spacing (aligned)          |
//| رسم سطوح فاکتور با فاصله‌گذاری کاملاً مساوی (تراز شده)            |
//| Ensures all spacing is equal including at chart boundaries       |
//+------------------------------------------------------------------+
void DrawFactorLevelsAligned(const string objectPrefix, const double highPrice, 
                             const double lowPrice, const double factor, const double stepSize)
{
    // Comprehensive input validation
    if(StringLen(objectPrefix) == 0) {
        Print("DrawFactorLevelsAligned: Empty object prefix");
        return;
    }
    if(highPrice <= 0 || lowPrice <= 0) {
        Print("DrawFactorLevelsAligned: Invalid prices - High=", highPrice, ", Low=", lowPrice);
        return;
    }
    if(highPrice <= lowPrice) {
        Print("DrawFactorLevelsAligned: Invalid range - High (", highPrice, ") must be greater than Low (", lowPrice, ")");
        return;
    }
    if(stepSize <= 0) {
        Print("DrawFactorLevelsAligned: Invalid step size: ", stepSize);
        return;
    }
    
    // Determine drawing direction based on current price position
    // GOAL: Put any unequal gap at the FARTHER boundary from current price
    // 
    // LOGIC:
    // - Starting from HIGH and going DOWN → last level ends near LOW
    // - Starting from LOW and going UP → last level ends near HIGH
    // - The "gap" (if any) appears where we END, not where we START
    // 
    // Therefore:
    // - To put gap at LOW (bottom) → start from HIGH (top)
    // - To put gap at HIGH (top) → start from LOW (bottom)
    // 
    // User wants gap at FARTHER boundary:
    // - If price closer to HIGH → gap should be at LOW → start from HIGH
    // - If price closer to LOW → gap should be at HIGH → start from LOW
    // 
    // CONCLUSION: Start from the boundary that is FARTHER from current price
    
    double currentPrice = Bid;
    double distToHigh = MathAbs(currentPrice - highPrice);
    double distToLow = MathAbs(currentPrice - lowPrice);
    
    // Start from FARTHER boundary so gap ends up at FARTHER side
    bool startFromHigh = (distToHigh > distToLow);
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("Factor Direction: Price=", DoubleToString(currentPrice, Digits),
          ", DistHigh=", DoubleToString(distToHigh, Digits),
          ", DistLow=", DoubleToString(distToLow, Digits),
          ", Start=", (startFromHigh ? "HIGH" : "LOW"));
    #endif
    
    // Calculate how many levels fit in the range
    // Formula: totalLevels = floor(range / stepSize)
    // Example: range=0.78, stepSize=0.09 → totalLevels = floor(8.67) = 8
    // This means we can fit 8 steps in the range
    // Since loop starts at i=1, we draw levels at: boundary + 1*step, boundary + 2*step, ..., boundary + 8*step
    double range = highPrice - lowPrice;
    int totalLevels = (int)MathFloor(range / stepSize);
    
    if(totalLevels <= 1) {
        Print("DrawFactorLevelsAligned: Not enough space (totalLevels=", totalLevels, 
              ", range=", DoubleToString(range, Digits), 
              ", stepSize=", DoubleToString(stepSize, Digits), ")");
        return;
    }
    
    // NOTE: We do NOT subtract 1 here!
    // The loop starts from i=1 (not i=0), so first level is at (boundary + stepSize)
    // This naturally avoids drawing ON the boundary itself
    // If we subtract 1, we lose one valid level that could fit in the range
    
    // Safety: Limit max levels to prevent performance issues
    const int MAX_FACTOR_LEVELS = 5000;
    if(totalLevels > MAX_FACTOR_LEVELS) {
        Print("DrawFactorLevelsAligned: WARNING - Too many levels (", totalLevels, 
              "), clamping to ", MAX_FACTOR_LEVELS);
        totalLevels = MAX_FACTOR_LEVELS;
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("DrawFactorLevelsAligned: High=", highPrice, ", Low=", lowPrice, 
          ", Factor=", factor, ", StepSize=", stepSize, ", TotalLevels=", totalLevels,
          ", StartFrom=", (startFromHigh ? "HIGH" : "LOW"));
    #endif
    
    // Draw levels starting from nearest boundary
    double startPrice = startFromHigh ? highPrice : lowPrice;
    double direction = startFromHigh ? -1.0 : 1.0;  // -1 = downward, +1 = upward
    
    int levelsDrawn = 0;
    
    for(int i = 1; i <= totalLevels; i++) {
        // Calculate price for this level (aligned to boundary)
        double levelPrice = startPrice + (direction * stepSize * i);
        
        // Validate level is within range
        if(levelPrice < lowPrice || levelPrice > highPrice) {
            continue;  // Skip levels outside range
        }
        
        // Normalize price to symbol's digits
        double normalizedPrice = NormalizeDouble(levelPrice, Digits);
        
        // Create level name
        string levelName = objectPrefix + "Factor_" + IntegerToString(i);
        
        // Check if object exists
        bool objectExists = (ObjectFind(0, levelName) >= 0);
        
        // Create or update level
        if(!objectExists) {
            if(!ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, normalizedPrice)) {
                Print("DrawFactorLevelsAligned: Failed to create level ", i, ", Error: ", GetLastError());
                continue;
            }
        }
        
        // Set level properties
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, normalizedPrice);
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, inpFactorLevelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, inpFactorLevelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, inpFactorLevelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);
        ObjectSetInteger(0, levelName, OBJPROP_BACK, false);
        ObjectSetInteger(0, levelName, OBJPROP_ZORDER, 0);
        
        // Set tooltip
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
            StringFormat("Factor Level %d | %s | F=%.2f", 
                i, DoubleToString(normalizedPrice, Digits), factor));
        
        levelsDrawn++;
    }
}

//+------------------------------------------------------------------+
//| DEPRECATED: Use DrawFactorLevelsAligned instead                 |
//| Draw Factor levels between Historical High and Low               |
//| رسم سطوح فاکتور بین High و Low تاریخی                            |
//| Divides the range into (Factor × 2) equal parts                  |
//| NOTE: This function is kept for backward compatibility only      |
//+------------------------------------------------------------------+

// Track last drawn level count for cleanup
static int s_lastFactorLevelCount = 0;

void DrawFactorLevels(const string objectPrefix, const double highPrice, 
                      const double lowPrice, const double factor)
{
    // Comprehensive input validation
    if(StringLen(objectPrefix) == 0) {
        Print("DrawFactorLevels: Empty object prefix");
        return;
    }
    if(highPrice <= 0 || lowPrice <= 0) {
        Print("DrawFactorLevels: Invalid prices - High=", highPrice, ", Low=", lowPrice);
        return;
    }
    if(highPrice <= lowPrice) {
        Print("DrawFactorLevels: Invalid range - High (", highPrice, ") must be greater than Low (", lowPrice, ")");
        return;
    }
    // Support 2 decimal places: minimum 0.01, maximum 10000
    if(factor < 0.01 || factor > 10000) {
        Print("DrawFactorLevels: Invalid factor (", DoubleToString(factor, 2), ") - must be 0.01-10000");
        return;
    }
    
    // Calculate step size
    double stepSize = CalculateFactorStepSize(highPrice, lowPrice, factor);
    if(stepSize <= 0) {
        Print("DrawFactorLevels: Invalid step size calculated");
        return;
    }
    
    // IMPROVED: Calculate exact number of levels that fit in the range
    // Instead of using Factor × 2 - 1, we calculate how many complete steps fit
    double range = highPrice - lowPrice;
    int totalLevels = (int)MathFloor(range / stepSize) - 1;  // -1 to exclude boundaries
    
    if(totalLevels <= 0) {
        Print("DrawFactorLevels: No levels to draw (totalLevels=", totalLevels, 
              ", factor=", DoubleToString(factor, 2), ", stepSize=", stepSize, ")");
        return;
    }
    
    // Note: This ensures all levels are equally spaced
    // The last level might not reach exactly to High, but all steps are equal
    
    // CRITICAL: Prevent object overflow (MT4 limit ~64K objects)
    // Maximum safe levels per indicator: 5000 (leaves room for other objects)
    const int MAX_FACTOR_LEVELS = 5000;
    if(totalLevels > MAX_FACTOR_LEVELS) {
        Print("DrawFactorLevels: WARNING - Too many levels (", totalLevels, 
              "), clamping to ", MAX_FACTOR_LEVELS, " for safety");
        totalLevels = MAX_FACTOR_LEVELS;
    }
    
    // Get Point value safely for tooltip
    // Calculate pip size based on Digits (works for ALL symbols)
    // Digits <= 3 (JPY pairs, some metals): 1 pip = 0.01
    // Digits >= 4 (most forex pairs): 1 pip = 0.0001
    // This handles: EURUSD(5), USDJPY(3), XAUUSD(2), indices, etc.
    double pipSize;
    if(Digits <= 3) {
        pipSize = 0.01;  // JPY pairs, Gold (2 digits), etc.
    } else {
        pipSize = 0.0001;  // Standard forex pairs (4 or 5 digits)
    }
    
    // Calculate range in pips (using correct pip size)
    double rangePips = (highPrice - lowPrice) / pipSize;
    double stepPips = stepSize / pipSize;
    
    // CLEANUP: Delete stale objects if level count decreased
    if(s_lastFactorLevelCount > totalLevels) {
        for(int i = totalLevels + 1; i <= s_lastFactorLevelCount; i++) {
            string staleName = objectPrefix + "Factor_" + IntegerToString(i);
            if(ObjectFind(0, staleName) >= 0) {
                ObjectDelete(0, staleName);
            }
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("DrawFactorLevels: High=", highPrice, ", Low=", lowPrice, ", Factor=", factor,
          ", StepSize=", stepSize, ", TotalLevels=", totalLevels);
    #endif
    
    // ========== Draw Historical HIGH line ==========
    string highLineName = objectPrefix + "Factor_High";
    if(ObjectFind(0, highLineName) < 0) {
        ObjectCreate(0, highLineName, OBJ_HLINE, 0, 0, highPrice);
    }
    ObjectSetDouble(0, highLineName, OBJPROP_PRICE, highPrice);
    ObjectSetInteger(0, highLineName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, highLineName, OBJPROP_STYLE, STYLE_DASH);
    ObjectSetInteger(0, highLineName, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, highLineName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, highLineName, OBJPROP_SELECTED, false);
    ObjectSetString(0, highLineName, OBJPROP_TOOLTIP, 
        StringFormat("Historical HIGH | %s | Range: %.0f pips", 
            DoubleToString(highPrice, Digits), rangePips));
    
    // ========== Draw Historical LOW line ==========
    string lowLineName = objectPrefix + "Factor_Low";
    if(ObjectFind(0, lowLineName) < 0) {
        ObjectCreate(0, lowLineName, OBJ_HLINE, 0, 0, lowPrice);
    }
    ObjectSetDouble(0, lowLineName, OBJPROP_PRICE, lowPrice);
    ObjectSetInteger(0, lowLineName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, lowLineName, OBJPROP_STYLE, STYLE_DASH);
    ObjectSetInteger(0, lowLineName, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, lowLineName, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, lowLineName, OBJPROP_SELECTED, false);
    ObjectSetString(0, lowLineName, OBJPROP_TOOLTIP, 
        StringFormat("Historical LOW | %s | Range: %.0f pips", 
            DoubleToString(lowPrice, Digits), rangePips));
    
    // ========== Draw HIGH label ==========
    string highLabelName = objectPrefix + "Factor_High_Label";
    if(ObjectFind(0, highLabelName) < 0) {
        ObjectCreate(0, highLabelName, OBJ_TEXT, 0, TimeCurrent(), highPrice);
    }
    ObjectSetDouble(0, highLabelName, OBJPROP_PRICE, highPrice);
    ObjectSetInteger(0, highLabelName, OBJPROP_TIME, TimeCurrent());
    ObjectSetInteger(0, highLabelName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, highLabelName, OBJPROP_FONTSIZE, 8);
    ObjectSetInteger(0, highLabelName, OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
    ObjectSetString(0, highLabelName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, highLabelName, OBJPROP_TEXT, 
        StringFormat("  HIGH %s | Range: %.0f pips | F=%.2f | Step: %.1f pips", 
            DoubleToString(highPrice, Digits), rangePips, factor, stepPips));
    ObjectSetInteger(0, highLabelName, OBJPROP_SELECTABLE, false);
    
    // ========== Draw LOW label ==========
    string lowLabelName = objectPrefix + "Factor_Low_Label";
    if(ObjectFind(0, lowLabelName) < 0) {
        ObjectCreate(0, lowLabelName, OBJ_TEXT, 0, TimeCurrent(), lowPrice);
    }
    ObjectSetDouble(0, lowLabelName, OBJPROP_PRICE, lowPrice);
    ObjectSetInteger(0, lowLabelName, OBJPROP_TIME, TimeCurrent());
    ObjectSetInteger(0, lowLabelName, OBJPROP_COLOR, clrRed);
    ObjectSetInteger(0, lowLabelName, OBJPROP_FONTSIZE, 8);
    ObjectSetInteger(0, lowLabelName, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
    ObjectSetString(0, lowLabelName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, lowLabelName, OBJPROP_TEXT, 
        StringFormat("  LOW %s | Range: %.0f pips | F=%.2f | Step: %.1f pips", 
            DoubleToString(lowPrice, Digits), rangePips, factor, stepPips));
    ObjectSetInteger(0, lowLabelName, OBJPROP_SELECTABLE, false);
    
    // Draw levels from nearest boundary (High or Low) towards the other
    // FIX: Start from whichever is closer to current price
    double currentPrice = Bid;
    double distanceToHigh = MathAbs(currentPrice - highPrice);
    double distanceToLow = MathAbs(currentPrice - lowPrice);
    
    // Determine starting point and direction
    bool startFromLow = (distanceToLow <= distanceToHigh);
    double startPrice = startFromLow ? lowPrice : highPrice;
    double endPrice = startFromLow ? highPrice : lowPrice;
    int direction = startFromLow ? 1 : -1;  // 1 = up, -1 = down
    
    // FIX: Use multiplication instead of accumulation to avoid floating point errors
    int levelNumber = 0;  // Start from 0 so first level is at startPrice + stepSize
    // FIX: Better bound calculation - use small epsilon relative to step size
    double epsilon = stepSize * 0.001;  // 0.1% of step size
    
    while(levelNumber < totalLevels) {
        levelNumber++;  // Increment first so we start from 1
        
        // FIX: Calculate price using multiplication (more accurate than accumulation)
        // This prevents floating point error accumulation
        double levelPrice = startPrice + (stepSize * levelNumber * direction);
        
        // Check bounds with proper tolerance
        if(startFromLow) {
            // Going up: check if we exceeded high
            if(levelPrice >= (highPrice - epsilon)) break;
        } else {
            // Going down: check if we went below low
            if(levelPrice <= (lowPrice + epsilon)) break;
        }
        
        string levelName = objectPrefix + "Factor_" + IntegerToString(levelNumber);
        
        // Normalize price for consistency
        double normalizedPrice = NormalizeDouble(levelPrice, Digits);
        
        // Create or update level
        bool objectExists = (ObjectFind(0, levelName) >= 0);
        
        if(!objectExists) {
            if(!ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, normalizedPrice)) {
                Print("DrawFactorLevels: Failed to create level ", levelNumber, ", Error: ", GetLastError());
                levelNumber++;
                continue;
            }
            
            // Set properties only for new objects
            color levelColor = (g_factorColorOverride >= 0) ? (color)g_factorColorOverride : inpFactorLevelColor;
            ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
            ObjectSetInteger(0, levelName, OBJPROP_STYLE, inpFactorLevelStyle);
            ObjectSetInteger(0, levelName, OBJPROP_WIDTH, inpFactorLevelWidth);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);
            ObjectSetInteger(0, levelName, OBJPROP_BACK, false);
            ObjectSetInteger(0, levelName, OBJPROP_HIDDEN, false);
        } else {
            // OPTIMIZATION: Only update price if it changed significantly
            double oldPrice = ObjectGetDouble(0, levelName, OBJPROP_PRICE);
            if(MathAbs(oldPrice - normalizedPrice) > Point * 0.1) {
                ObjectSetDouble(0, levelName, OBJPROP_PRICE, normalizedPrice);
            }
        }
        
        // Tooltip always updated (lightweight operation)
        string tooltip = StringFormat("Factor %d/%d | Price: %s | Step: %.1f pips", 
            levelNumber, totalLevels, 
            DoubleToString(normalizedPrice, Digits),
            stepPips);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, tooltip);
        
        levelNumber++;
    }
    
    // Update last level count for next cleanup
    s_lastFactorLevelCount = levelNumber - 1;
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("DrawFactorLevels: Drew ", s_lastFactorLevelCount, " levels");
    #endif
}

//+------------------------------------------------------------------+
//| Clear all Factor level objects                                    |
//| پاکسازی همه آبجکت‌های سطوح فاکتور                                 |
//+------------------------------------------------------------------+
void ClearFactorLevels(const string objectPrefix)
{
    // Delete High/Low lines and labels first
    string highLineName = objectPrefix + "Factor_High";
    string lowLineName = objectPrefix + "Factor_Low";
    string highLabelName = objectPrefix + "Factor_High_Label";
    string lowLabelName = objectPrefix + "Factor_Low_Label";
    
    if(ObjectFind(0, highLineName) >= 0) ObjectDelete(0, highLineName);
    if(ObjectFind(0, lowLineName) >= 0) ObjectDelete(0, lowLineName);
    if(ObjectFind(0, highLabelName) >= 0) ObjectDelete(0, highLabelName);
    if(ObjectFind(0, lowLabelName) >= 0) ObjectDelete(0, lowLabelName);
    
    // Use ObjectsTotal with all 3 parameters to avoid ambiguous call
    int totalObjects = ObjectsTotal(0, -1, -1);
    string factorPrefix = objectPrefix + "Factor_";
    
    // Delete from end to start to avoid index issues
    for(int i = totalObjects - 1; i >= 0; i--) {
        string objName = ObjectName(0, i);
        if(StringFind(objName, factorPrefix) == 0) {
            ObjectDelete(0, objName);
        }
    }
}
