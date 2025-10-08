//+------------------------------------------------------------------+
//|                                   ExtendedDrawingFunctions.mqh   |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property strict

//+------------------------------------------------------------------+
//| Helper function to determine if a step should be drawn          |
//| Matches Java's shouldDrawStep (line 231)                        |
//+------------------------------------------------------------------+
bool ShouldDrawStep(const int step) {
    // Java logic (line 231-233): if trigger enabled, draw all; else draw only multiples of 4
    if(inpShowTriggerTHLevels) return true;
    return (step % 4 == 0);
}

//+------------------------------------------------------------------+
//| Get path/style for level based on step count                    |
//| Matches Java's getPathForLevel (line 130)                       |
//| Returns true if level should be drawn with output parameters    |
//+------------------------------------------------------------------+
bool GetPathForLevel(const int stepCount, color &outColor, ENUM_LINE_STYLE &outStyle, int &outWidth) {
    // First check structure levels (matching Java getPathForLevel line 131-136)
    if(inpShowStructureTHLines) {
        if(stepCount % 128 == 0 && inpShowStructureTHLineLevel5) {
            outColor = inpQuintupleStructureTHLineColor;
            outStyle = inpQuintupleStructureTHLineStyle;
            outWidth = inpQuintupleStructureTHLineWidth;
            return true;
        }
        if(stepCount % 64 == 0 && inpShowStructureTHLineLevel4) {
            outColor = inpQuadrupleStructureTHLineColor;
            outStyle = inpQuadrupleStructureTHLineStyle;
            outWidth = inpQuadrupleStructureTHLineWidth;
            return true;
        }
        if(stepCount % 32 == 0 && inpShowStructureTHLineLevel3) {
            outColor = inpTripleStructureTHLineColor;
            outStyle = inpTripleStructureTHLineStyle;
            outWidth = inpTripleStructureTHLineWidth;
            return true;
        }
        if(stepCount % 16 == 0 && inpShowStructureTHLineLevel2) {
            outColor = inpDoubleStructureTHLineColor;
            outStyle = inpDoubleStructureTHLineStyle;
            outWidth = inpDoubleStructureTHLineWidth;
            return true;
        }
        if(stepCount % 4 == 0 && inpShowStructureTHLineLevel1) {
            outColor = inpStructureTHLineColor;
            outStyle = inpStructureTHLineStyle;
            outWidth = inpStructureTHLineWidth;
            return true;
        }
    }
    
    // If Trigger lines are enabled, all steps use trigger path (matching Java line 139-140)
    if(inpShowTriggerTHLevels) {
        outColor = inpTriggerTHLevelColor;
        outStyle = inpTriggerTHLevelStyle;
        outWidth = inpTriggerTHLevelWidth;
        return true;
    }
    
    // Don't draw anything if neither structure nor trigger lines are enabled (matching Java line 143)
    return false;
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
        
        // Check if we exceeded the highest high (only in non-Custom Price modes)
        // In Custom Price Mode, we draw exactly the requested number of levels
        if(g_thStartPointType != TH_START_POINT_CUSTOM_PRICE) {
            if(priceLevel > g_highestHigh) break;
        }
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 184)
        // IMPORTANT: If Structure/Trigger are both disabled, skip ShouldDrawStep check
        // and draw every 4th level by default
        bool shouldSkip = false;
        if(inpShowStructureTHLines || inpShowTriggerTHLevels) {
            if(!ShouldDrawStep(logicalStep)) {
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every 4th step
            if(logicalStep % 4 != 0) {
                continue;
            }
        }
        
        // Get path for this level (matching Java getPathForLevel line 187)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        bool isSS = ((logicalStep % 2 == 0) == lsFirst); // Determine if SS or LS
        
        if(!GetPathForLevel(logicalStep, levelColor, levelStyle, levelWidth)) {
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
        if(g_thStartPointType != TH_START_POINT_CUSTOM_PRICE) {
            if(priceLevel < g_lowestLow) break;
        }
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 210)
        // IMPORTANT: If Structure/Trigger are both disabled, skip ShouldDrawStep check
        // and draw every 4th level by default
        if(inpShowStructureTHLines || inpShowTriggerTHLevels) {
            if(!ShouldDrawStep(logicalStep)) {
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every 4th step
            if(logicalStep % 4 != 0) {
                continue;
            }
        }
        
        // Get path for this level (matching Java getPathForLevel line 213)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        bool isSS = ((logicalStep % 2 == 0) == lsFirst); // Determine if SS or LS
        
        if(!GetPathForLevel(logicalStep, levelColor, levelStyle, levelWidth)) {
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
    while(drawnAbove < effectiveMaxAbove && (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE || priceAbove <= g_highestHigh)) {
        bool isM = (logicalStep % 3 == 0); // Every 3rd level is M
        string label = isM ? "M" : "C";
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 270)
        // IMPORTANT: If Structure/Trigger are both disabled, skip ShouldDrawStep check
        // and draw every 4th level by default
        if(inpShowStructureTHLines || inpShowTriggerTHLevels) {
            if(!ShouldDrawStep(logicalStep)) {
                logicalStep++;
                priceAbove += controlDistance;
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every 4th step
            if(logicalStep % 4 != 0) {
                logicalStep++;
                priceAbove += controlDistance;
                continue;
            }
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 275-278)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(GetPathForLevel(logicalStep, levelColor, levelStyle, levelWidth)) {
            // Got path from structure levels
        } else if(inpShowTriggerTHLevels) {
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
    while(drawnBelow < effectiveMaxBelow && (g_thStartPointType == TH_START_POINT_CUSTOM_PRICE || priceBelow >= g_lowestLow)) {
        bool isM2 = (logicalStep % 3 == 0); // Every 3rd level is M
        string label2 = isM2 ? "M" : "C";
        
        // Check if this step should be drawn (matching Java shouldDrawStep line 297)
        // IMPORTANT: If Structure/Trigger are both disabled, skip ShouldDrawStep check
        // and draw every 4th level by default
        if(inpShowStructureTHLines || inpShowTriggerTHLevels) {
            if(!ShouldDrawStep(logicalStep)) {
                logicalStep++;
                priceBelow -= controlDistance;
                continue;
            }
        } else {
            // Neither structure nor trigger enabled - draw every 4th step
            if(logicalStep % 4 != 0) {
                logicalStep++;
                priceBelow -= controlDistance;
                continue;
            }
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 303-306)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(GetPathForLevel(logicalStep, levelColor, levelStyle, levelWidth)) {
            // Got path from structure levels
        } else if(inpShowTriggerTHLevels) {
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
    
    // Draw level at midpoint (step 0)
    color midpointColor;
    ENUM_LINE_STYLE midpointStyle;
    int midpointWidth;
    if(GetPathForLevel(0, midpointColor, midpointStyle, midpointWidth)) {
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
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(GetPathForLevel(stepCountAbove, levelColor, levelStyle, levelWidth)) {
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
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(GetPathForLevel(stepCountBelow, levelColor, levelStyle, levelWidth)) {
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
//| Draw custom step levels (DEPRECATED - use DrawTHLevelsWithStep) |
//+------------------------------------------------------------------+
void DrawCustomStepLevels(const string objectPrefix, const double midpointPrice, 
                         const double stepSizePrice, const string modeName)
{
    if(stepSizePrice <= 0) {
        Print("DrawCustomStepLevels: Invalid step size");
        return;
    }
    
    // Note: ClearAllLevels is called in DrawLevelsBasedOnMode before this function
    
    // Draw levels above midpoint
    int step = 1;
    double priceAbove = midpointPrice + stepSizePrice;
    
    while(priceAbove <= g_highestHigh && step <= inpMaxTHLevelsAbove) {
        string levelName = objectPrefix + modeName + "_Above_" + IntegerToString(step);
        
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceAbove);
        }
        
        // Get path for this level - check Structure first (matching Java line 410-413)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(!GetPathForLevel(step, levelColor, levelStyle, levelWidth)) {
            // Fall back to Structure L1 (matching Java - NOT Trigger!)
            levelColor = inpStructureTHLineColor;
            levelStyle = inpStructureTHLineStyle;
            levelWidth = inpStructureTHLineWidth;
        }
        
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceAbove);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                       modeName + " Level +" + IntegerToString(step) + 
                       " (" + DoubleToString(priceAbove, Digits) + ")");
        
        step++;
        priceAbove += stepSizePrice;
    }
    
    // Draw levels below midpoint
    step = 1;
    double priceBelow = midpointPrice - stepSizePrice;
    
    while(priceBelow >= g_lowestLow && step <= inpMaxTHLevelsBelow) {
        string levelName = objectPrefix + modeName + "_Below_" + IntegerToString(step);
        
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, priceBelow);
        }
        
        // Get path for this level - check Structure first (matching Java line 427-430)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(!GetPathForLevel(step, levelColor, levelStyle, levelWidth)) {
            // Fall back to Structure L1 (matching Java - NOT Trigger!)
            levelColor = inpStructureTHLineColor;
            levelStyle = inpStructureTHLineStyle;
            levelWidth = inpStructureTHLineWidth;
        }
        
        ObjectSetInteger(0, levelName, OBJPROP_COLOR, levelColor);
        ObjectSetInteger(0, levelName, OBJPROP_STYLE, levelStyle);
        ObjectSetInteger(0, levelName, OBJPROP_WIDTH, levelWidth);
        ObjectSetInteger(0, levelName, OBJPROP_SELECTABLE, false);  // Make non-selectable
        ObjectSetInteger(0, levelName, OBJPROP_SELECTED, false);    // Ensure not selected
        ObjectSetDouble(0, levelName, OBJPROP_PRICE, priceBelow);
        ObjectSetString(0, levelName, OBJPROP_TOOLTIP, 
                       modeName + " Level -" + IntegerToString(step) + 
                       " (" + DoubleToString(priceBelow, Digits) + ")");
        
        step++;
        priceBelow -= stepSizePrice;
    }
}

//+------------------------------------------------------------------+
//| Draw M levels with equal spacing                                |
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
    
    while(price <= g_highestHigh && step <= effectiveMaxAbove) {
        string levelName = objectPrefix + "MEq_Above_" + IntegerToString(step);
        
        // Create the level line
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, price);
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 347-351)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(!GetPathForLevel(step, levelColor, levelStyle, levelWidth)) {
            // Fall back: if Trigger is on, use Trigger; else use Structure L1 (matching Java)
            if(inpShowTriggerTHLevels) {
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
    
    while(price >= g_lowestLow && step <= effectiveMaxBelow) {
        string levelName = objectPrefix + "MEq_Below_" + IntegerToString(step);
        
        // Create the level line
        if(ObjectFind(0, levelName) < 0) {
            ObjectCreate(0, levelName, OBJ_HLINE, 0, 0, price);
        }
        
        // Get path for this level - check Structure first, then Trigger (matching Java line 364-368)
        color levelColor;
        ENUM_LINE_STYLE levelStyle;
        int levelWidth;
        
        if(!GetPathForLevel(step, levelColor, levelStyle, levelWidth)) {
            // Fall back: if Trigger is on, use Trigger; else use Structure L1 (matching Java)
            if(inpShowTriggerTHLevels) {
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