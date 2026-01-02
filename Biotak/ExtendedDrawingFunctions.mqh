//+------------------------------------------------------------------+
//|                                   ExtendedDrawingFunctions.mqh   |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property strict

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