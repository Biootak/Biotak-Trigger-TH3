//+------------------------------------------------------------------+
//|                                                      TH3Tool.mqh |
//|                     TH3 Structure Tool (Proprietary Logic)       |
//+------------------------------------------------------------------+
#property strict

// Global state for TH3 Tool Drawing Mode
bool g_th3ToolEnabled = false; // Is the TH3 tool currently enabled/active?
bool g_isDrawingTH3 = false; // Is user in "drawing mode" (after pressing V)?
bool g_isDraggingTH3 = false; // Is user currently dragging the mouse (drawing the line)?
string g_currentDrawingObject = ""; // Name of the object currently being drawn
int g_th3DraggingHandle = -1; // -1: None, 0: Start Point, 1: End Point
string g_th3DraggingObject = ""; // Name of the object being modified

//+------------------------------------------------------------------+
//| Get Magnet Price (Best UX - Multi-Level Priority System)        |
//| Returns: Always true (coordinates always valid)                  |
//| Ctrl key disables magnet snap                                    |
//| Algorithm: Swing Points > Bar Extremes > Close > Open            |
//+------------------------------------------------------------------+
bool GetMagnetPrice(double x, double y, datetime &snapTime, double &snapPrice)
{
    int subWindow = 0;
    datetime time = 0;
    double price = 0;
    
    // Convert mouse XY to time/price
    if(!ChartXYToTimePrice(0, (int)x, (int)y, subWindow, time, price)) {
        snapTime = 0;
        snapPrice = 0;
        return false;
    }
    
    // Find nearest bar to mouse
    int centerBar = iBarShift(NULL, 0, time);
    if(centerBar < 0) {
        snapTime = time;
        snapPrice = price;
        return true;
    }
    
    // Adaptive parameters based on chart zoom
    int searchRange = 10;  // Search 10 bars each side (21 total)
    int barsTotal = iBars(NULL, 0);
    double baseThreshold = 120.0;  // Base threshold in pixels
    
    // Calculate adaptive threshold based on visible bars
    int visibleBars = (int)ChartGetInteger(0, CHART_VISIBLE_BARS);
    double adaptiveThreshold = baseThreshold;
    if(visibleBars < 50) adaptiveThreshold = 150.0;  // Zoomed in
    else if(visibleBars > 200) adaptiveThreshold = 80.0;  // Zoomed out
    
    double minDistance = 999999.0;
    double bestPrice = price;
    datetime bestTime = time;
    bool foundSnap = false;
    int bestPriority = 999;
    
    // Priority levels:
    // 0 = Swing High/Low (local extremes in 5-bar window)
    // 1 = Bar High/Low
    // 2 = Close
    // 3 = Open
    
    // First pass: Find swing highs/lows (highest priority)
    for(int offset = -searchRange; offset <= searchRange; offset++) {
        int bar = centerBar + offset;
        if(bar < 2 || bar >= barsTotal - 2) continue;
        
        double high = iHigh(NULL, 0, bar);
        double low = iLow(NULL, 0, bar);
        datetime barTime = iTime(NULL, 0, bar);
        
        if(high <= 0 || low <= 0) continue;
        
        // Check if this is a swing high (higher than 2 bars on each side)
        bool isSwingHigh = (high > iHigh(NULL, 0, bar-1) && high > iHigh(NULL, 0, bar-2) &&
                           high > iHigh(NULL, 0, bar+1) && high > iHigh(NULL, 0, bar+2));
        
        // Check if this is a swing low (lower than 2 bars on each side)
        bool isSwingLow = (low < iLow(NULL, 0, bar-1) && low < iLow(NULL, 0, bar-2) &&
                          low < iLow(NULL, 0, bar+1) && low < iLow(NULL, 0, bar+2));
        
        if(isSwingHigh) {
            int xH, yH;
            if(ChartTimePriceToXY(0, 0, barTime, high, xH, yH)) {
                double dist = MathSqrt(MathPow(x - xH, 2) + MathPow(y - yH, 2));
                if(dist < adaptiveThreshold && (dist < minDistance || bestPriority > 0)) {
                    minDistance = dist;
                    bestPrice = high;
                    bestTime = barTime;
                    bestPriority = 0;
                    foundSnap = true;
                }
            }
        }
        
        if(isSwingLow) {
            int xL, yL;
            if(ChartTimePriceToXY(0, 0, barTime, low, xL, yL)) {
                double dist = MathSqrt(MathPow(x - xL, 2) + MathPow(y - yL, 2));
                if(dist < adaptiveThreshold && (dist < minDistance || bestPriority > 0)) {
                    minDistance = dist;
                    bestPrice = low;
                    bestTime = barTime;
                    bestPriority = 0;
                    foundSnap = true;
                }
            }
        }
    }
    
    // Second pass: Regular High/Low (if no swing point found nearby)
    if(bestPriority > 0) {
        for(int offset = -searchRange; offset <= searchRange; offset++) {
            int bar = centerBar + offset;
            if(bar < 0 || bar >= barsTotal) continue;
            
            double high = iHigh(NULL, 0, bar);
            double low = iLow(NULL, 0, bar);
            datetime barTime = iTime(NULL, 0, bar);
            
            if(high <= 0 || low <= 0) continue;
            
            // Check High
            int xH, yH;
            if(ChartTimePriceToXY(0, 0, barTime, high, xH, yH)) {
                double dist = MathSqrt(MathPow(x - xH, 2) + MathPow(y - yH, 2));
                if(dist < adaptiveThreshold && (dist < minDistance || bestPriority > 1)) {
                    minDistance = dist;
                    bestPrice = high;
                    bestTime = barTime;
                    bestPriority = 1;
                    foundSnap = true;
                }
            }
            
            // Check Low
            int xL, yL;
            if(ChartTimePriceToXY(0, 0, barTime, low, xL, yL)) {
                double dist = MathSqrt(MathPow(x - xL, 2) + MathPow(y - yL, 2));
                if(dist < adaptiveThreshold && (dist < minDistance || bestPriority > 1)) {
                    minDistance = dist;
                    bestPrice = low;
                    bestTime = barTime;
                    bestPriority = 1;
                    foundSnap = true;
                }
            }
        }
    }
    
    // Third pass: Close prices (if still no good snap)
    if(bestPriority > 1) {
        for(int offset = -searchRange; offset <= searchRange; offset++) {
            int bar = centerBar + offset;
            if(bar < 0 || bar >= barsTotal) continue;
            
            double close = iClose(NULL, 0, bar);
            datetime barTime = iTime(NULL, 0, bar);
            
            if(close <= 0) continue;
            
            int xC, yC;
            if(ChartTimePriceToXY(0, 0, barTime, close, xC, yC)) {
                double dist = MathSqrt(MathPow(x - xC, 2) + MathPow(y - yC, 2));
                if(dist < adaptiveThreshold && (dist < minDistance || bestPriority > 2)) {
                    minDistance = dist;
                    bestPrice = close;
                    bestTime = barTime;
                    bestPriority = 2;
                    foundSnap = true;
                }
            }
        }
    }
    
    // Fourth pass: Open prices (lowest priority)
    if(bestPriority > 2) {
        for(int offset = -searchRange; offset <= searchRange; offset++) {
            int bar = centerBar + offset;
            if(bar < 0 || bar >= barsTotal) continue;
            
            double open = iOpen(NULL, 0, bar);
            datetime barTime = iTime(NULL, 0, bar);
            
            if(open <= 0) continue;
            
            int xO, yO;
            if(ChartTimePriceToXY(0, 0, barTime, open, xO, yO)) {
                double dist = MathSqrt(MathPow(x - xO, 2) + MathPow(y - yO, 2));
                if(dist < adaptiveThreshold && dist < minDistance) {
                    minDistance = dist;
                    bestPrice = open;
                    bestTime = barTime;
                    bestPriority = 3;
                    foundSnap = true;
                }
            }
        }
    }
    
    // Return best snap point or raw mouse position
    if(foundSnap) {
        snapTime = bestTime;
        snapPrice = bestPrice;
    } else {
        snapTime = time;
        snapPrice = price;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Find Best Matching TH Timeframe                                  |
//| پیدا کردن بهترین تایم‌فریم TH مطابق با بازه                       |
//+------------------------------------------------------------------+
string FindBestTHTimeframe(double thValue, double basePrice)
{
    if(thValue <= 0 || basePrice <= 0) return "";
    
    // Calculate percentage: TH = (basePrice × percentage) / 100
    // So: percentage = (TH × 100) / basePrice
    double targetPercentage = (thValue * 100.0) / basePrice;
    
    // Find closest match in MODIFIED_FRACTAL_PERCENTAGES
    int bestIndex = -1;
    double minDiff = 999999.0;
    
    for(int i = 0; i < ArraySize(MODIFIED_FRACTAL_PERCENTAGES); i++)
    {
        double diff = MathAbs(MODIFIED_FRACTAL_PERCENTAGES[i] - targetPercentage);
        if(diff < minDiff)
        {
            minDiff = diff;
            bestIndex = i;
        }
    }
    
    if(bestIndex >= 0 && bestIndex < ArraySize(FRACTAL_TIMEFRAMES))
    {
        return GetShortTimeframeName(FRACTAL_TIMEFRAMES[bestIndex]);
    }
    
    return "";
}

//+------------------------------------------------------------------+
//| Update TH3 Pip Range Text (Enhanced with TH Analysis)           |
//| نمایش پیپ و تحلیل TH (بازه = 3 برابر کدوم TH؟)                   |
//+------------------------------------------------------------------+
void UpdateTH3PipRange(string mainObjName, datetime t1, double p1, datetime t2, double p2)
{
    string objName = mainObjName + "_Text";
    
    // Visibility Logic: Show only if Selected OR Creating (Dragging)
    bool isSelected = ObjectGetInteger(0, mainObjName, OBJPROP_SELECTED);
    
    // Also check if we are in the middle of drawing THIS object
    bool isCreatingThis = (g_isDrawingTH3 && mainObjName == g_currentDrawingObject);
    
    if(!isSelected && !isCreatingThis)
    {
        if(ObjectFind(0, objName) >= 0) ObjectDelete(0, objName);
        return;
    }

    // Calculate Pips
    double diff = MathAbs(p1 - p2);
    double pips = diff / Point;
    if(Digits == 3 || Digits == 5) pips /= 10.0;
    
    // Calculate TH Analysis: Range = 3 × TH (because Step3 target)
    // So: TH = Range / 3
    double unitTH = diff / 3.0;
    
    // Get current base price for percentage calculation
    double currentPrice = (p1 + p2) / 2.0; // Use midpoint as reference
    
    // Find best matching timeframe
    string bestTF = FindBestTHTimeframe(unitTH, currentPrice);
    
    // Position: At Point 2 (End Point)
    ENUM_ANCHOR_POINT anchor;
    if(p2 >= p1) {
        anchor = ANCHOR_LEFT_LOWER; 
        if(t2 < t1) anchor = ANCHOR_RIGHT_LOWER;
    } else {
        anchor = ANCHOR_LEFT_UPPER;
        if(t2 < t1) anchor = ANCHOR_RIGHT_UPPER;
    }
    
    if(ObjectFind(0, objName) < 0)
    {
        ObjectCreate(0, objName, OBJ_TEXT, 0, t2, p2);
        ObjectSetInteger(0, objName, OBJPROP_COLOR, inpTH3PipTextColor);
        ObjectSetInteger(0, objName, OBJPROP_FONTSIZE, 10);
        ObjectSetInteger(0, objName, OBJPROP_ANCHOR, anchor);
        ObjectSetInteger(0, objName, OBJPROP_HIDDEN, false);
        ObjectSetInteger(0, objName, OBJPROP_SELECTABLE, false); 
    }
    else
    {
        ObjectMove(0, objName, 0, t2, p2);
        ObjectSetInteger(0, objName, OBJPROP_ANCHOR, anchor);
    }
    
    // Build text with TH analysis
    string text = StringFormat("%.1f Pips", pips);
    if(bestTF != "")
    {
        text += " | TH: " + bestTF;
    }
    
    ObjectSetString(0, objName, OBJPROP_TEXT, text);
}

//+------------------------------------------------------------------+
//| Clear all TH3 Tool objects                                       |
//+------------------------------------------------------------------+
void ClearTH3Tool()
{
    // Deletes ALL TH3 objects
    ObjectsDeleteAll(0, "TH3_Structure_");
    
    g_isDrawingTH3 = false;
    g_isDraggingTH3 = false;
    g_currentDrawingObject = "";
    ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false); 
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Initialize TH3 Object                                            |
//+------------------------------------------------------------------+
void InitializeTH3Object(string name, datetime time, double price)
{
    if(!inpEnableTH3Tool) return;
    
    ObjectCreate(0, name, OBJ_FIBO, 0, time, price, time, price);
    
    // Configure Appearance
    ObjectSetInteger(0, name, OBJPROP_COLOR, inpTH3LevelColor);
    ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DOT);
    ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
    
    ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
    ObjectSetInteger(0, name, OBJPROP_SELECTED, true);
    ObjectSetInteger(0, name, OBJPROP_HIDDEN, false);
    
    // Configure Levels - Basic (0 and 100 only) - Targets are drawn separately
    double ratio[] = {0.0, 1.0};
    string levelNames[] = {"0.0%", "100.0%"};
    
    ObjectSetInteger(0, name, OBJPROP_LEVELS, ArraySize(ratio));
    ObjectSetInteger(0, name, OBJPROP_LEVELCOLOR, inpTH3LevelColor);
    ObjectSetInteger(0, name, OBJPROP_LEVELSTYLE, inpTH3LevelStyle);
    ObjectSetInteger(0, name, OBJPROP_LEVELWIDTH, inpTH3LevelWidth);
    
    for(int i = 0; i < ArraySize(ratio); i++)
    {
        ObjectSetDouble(0, name, OBJPROP_LEVELVALUE, i, ratio[i]);
        if(inpShowTH3Labels)
            ObjectSetString(0, name, OBJPROP_LEVELTEXT, i, levelNames[i]); 
        else
            ObjectSetString(0, name, OBJPROP_LEVELTEXT, i, "");
    }
    
    ChartRedraw();
    UpdateTH3PipRange(name, time, price, time, price);
    UpdateTH3Targets(name, time, price, time, price);
}

//+------------------------------------------------------------------+
//| Update TH3 Targets (Ray Lines - Forward Only, Conditional Display)|
//+------------------------------------------------------------------+
void UpdateTH3Targets(string mainObjName, datetime t1, double p1, datetime t2, double p2)
{
    // Visibility Logic: Show only if Selected OR Creating (same as Pip Range)
    bool isSelected = ObjectGetInteger(0, mainObjName, OBJPROP_SELECTED);
    bool isCreatingThis = (g_isDrawingTH3 && mainObjName == g_currentDrawingObject);
    
    // If not visible, delete all target objects and return
    if(!isSelected && !isCreatingThis)
    {
        for(int i = 1; i <= 4; i++)
        {
            string lineName = mainObjName + "_Target_" + IntegerToString(i);
            string labelName = mainObjName + "_TargetLabel_" + IntegerToString(i);
            if(ObjectFind(0, lineName) >= 0) ObjectDelete(0, lineName);
            if(ObjectFind(0, labelName) >= 0) ObjectDelete(0, labelName);
        }
        return;
    }
    
    // CORRECTIVE Logic (Targets opposite to trend direction):
    // If P2 > P1 (Up Trend/Bullish Draw) -> Show DESCENDING Targets (correction/pullback)
    // If P2 < P1 (Down Trend/Bearish Draw) -> Show ASCENDING Targets (correction/bounce)
    
    double range = MathAbs(p2 - p1);
    
    // Use current frequency (respects override from Q key)
    double currentFrequency = GetCurrentTH3Frequency();
    double baseUnit = range * (currentFrequency / 100.0);
    
    double targetLevels[4];
    bool isUpTrend = (p2 > p1);
    color fiboColor;
    
    if(isUpTrend)
    {
        // User drew Up (Low to High) -> Show DESCENDING Targets (correction downward)
        // Anchor from P2 (High) downwards
        targetLevels[0] = p2 - (1.0 * baseUnit); // 1x Down
        targetLevels[1] = p2 - (3.0 * baseUnit); // 3x Down
        targetLevels[2] = p2 - (5.0 * baseUnit); // 5x Down
        targetLevels[3] = p2 - (7.0 * baseUnit); // 7x Down
        fiboColor = clrDarkBlue; // Dark Blue for bullish structure
    }
    else
    {
        // User drew Down (High to Low) -> Show ASCENDING Targets (correction upward)
        // Anchor from P2 (Low) upwards
        targetLevels[0] = p2 + (1.0 * baseUnit); // 1x Up
        targetLevels[1] = p2 + (3.0 * baseUnit); // 3x Up
        targetLevels[2] = p2 + (5.0 * baseUnit); // 5x Up
        targetLevels[3] = p2 + (7.0 * baseUnit); // 7x Up
        fiboColor = clrRed; // Red for bearish structure
    }
    
    // Update main Fibo color and width based on trend direction
    ObjectSetInteger(0, mainObjName, OBJPROP_COLOR, fiboColor);
    ObjectSetInteger(0, mainObjName, OBJPROP_LEVELCOLOR, fiboColor);
    ObjectSetInteger(0, mainObjName, OBJPROP_LEVELWIDTH, 2); // Thicker lines for 0 and 100;
    
    string targetNames[4] = {"Step", "Step3", "Step5", "Step7"};
    color targetColors[4] = {clrDarkBlue, clrDarkRed, clrDarkGreen, clrMaroon}; // Dark colors for light background
    
    // Calculate pip values for each target
    double pipSize = (Digits == 3 || Digits == 5) ? Point * 10 : Point;
    double targetPips[4];
    targetPips[0] = MathAbs(baseUnit) / pipSize;       // 1x
    targetPips[1] = MathAbs(baseUnit * 3.0) / pipSize; // 3x
    targetPips[2] = MathAbs(baseUnit * 5.0) / pipSize; // 5x
    targetPips[3] = MathAbs(baseUnit * 7.0) / pipSize; // 7x
    
    // Use the rightmost time point as starting point for ray lines
    datetime startTime = (t2 > t1) ? t2 : t1;
    
    // Calculate end time (50 bars forward for visual reference)
    int barShift = iBarShift(NULL, 0, startTime);
    datetime endTime = iTime(NULL, 0, MathMax(0, barShift - 50));
    
    for(int i = 0; i < 4; i++)
    {
        string lineName = mainObjName + "_Target_" + IntegerToString(i+1);
        string labelName = mainObjName + "_TargetLabel_" + IntegerToString(i+1);
        
        // 1. Draw Trend Line with RAY_RIGHT (extends forward only)
        if(ObjectFind(0, lineName) < 0)
        {
            // Create trend line from start point, extending to the right (future)
            ObjectCreate(0, lineName, OBJ_TREND, 0, startTime, targetLevels[i], endTime, targetLevels[i]);
            ObjectSetInteger(0, lineName, OBJPROP_COLOR, targetColors[i]);
            ObjectSetInteger(0, lineName, OBJPROP_WIDTH, 1);  // Thin line (1 pixel)
            ObjectSetInteger(0, lineName, OBJPROP_STYLE, STYLE_DOT);  // Dotted style for minimal visual noise
            ObjectSetInteger(0, lineName, OBJPROP_RAY_RIGHT, true);  // Extend to right (future)
            ObjectSetInteger(0, lineName, OBJPROP_RAY_LEFT, false);  // Don't extend to left (past)
            ObjectSetInteger(0, lineName, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, lineName, OBJPROP_BACK, true);  // Draw in background
        }
        else
        {
            // Update both points to maintain horizontal line at new price level
            ObjectMove(0, lineName, 0, startTime, targetLevels[i]);
            ObjectMove(0, lineName, 1, endTime, targetLevels[i]);
        }

        // 2. Draw Label (OBJ_TEXT) - positioned ABOVE the line for better visibility
        // Determine anchor based on trend direction
        ENUM_ANCHOR_POINT anchor = isUpTrend ? ANCHOR_LEFT_LOWER : ANCHOR_LEFT_UPPER;
        
        // Create label text with pip value
        string labelText = StringFormat(" %s (%.1f)", targetNames[i], targetPips[i]);
        
        if(ObjectFind(0, labelName) < 0)
        {
            ObjectCreate(0, labelName, OBJ_TEXT, 0, startTime, targetLevels[i]);
            ObjectSetInteger(0, labelName, OBJPROP_COLOR, targetColors[i]);
            ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 9);
            ObjectSetInteger(0, labelName, OBJPROP_ANCHOR, anchor);
            ObjectSetInteger(0, labelName, OBJPROP_SELECTABLE, false);
            ObjectSetString(0, labelName, OBJPROP_TEXT, labelText);
        }
        else
        {
            // Update label position, anchor, and text
            ObjectMove(0, labelName, 0, startTime, targetLevels[i]);
            ObjectSetInteger(0, labelName, OBJPROP_ANCHOR, anchor);
            ObjectSetString(0, labelName, OBJPROP_TEXT, labelText);
        }
    }
}

//+------------------------------------------------------------------+
//| Cleanup Orphaned TH3 Labels                                      |
//+------------------------------------------------------------------+
void CleanupOrphanedTH3Labels()
{
    // Scan all objects to find orphaned labels/targets
    int total = ObjectsTotal(0, -1, -1);
    for(int i = total - 1; i >= 0; i--)
    {
        string name = ObjectName(0, i, -1, -1);
        
        // Identify potential TH3 child objects
        if(StringFind(name, "TH3_Structure_") == 0)
        {
             string parentName = "";
             int idx = -1;
             
             if((idx = StringFind(name, "_Text")) > 0)
                 parentName = StringSubstr(name, 0, idx);
             else if((idx = StringFind(name, "_Target_")) > 0)
                 parentName = StringSubstr(name, 0, idx);
             else if((idx = StringFind(name, "_TargetLabel_")) > 0)
                 parentName = StringSubstr(name, 0, idx);
                 
             if(parentName != "" && ObjectFind(0, parentName) < 0)
             {
                 ObjectDelete(0, name);
             }
        }
    }
}

//+------------------------------------------------------------------+
//| Handle TH3 Mouse Events                                          |
//+------------------------------------------------------------------+
void OnTH3MouseEvent(int id, long lparam, double dparam, string sparam)
{
    // Robust Cleanup (Event-Based, No Polling Overhead)
    if(id == CHARTEVENT_OBJECT_DELETE)
    {
        // Check if the deleted object is a TH3 Structure
        if(StringFind(sparam, "TH3_Structure_") == 0)
        {
            // Construct the corresponding text label name
            string textName = sparam + "_Text";
            
            // Blindly try to delete it (O(1) operation)
            ObjectDelete(0, textName);
            
            // Delete Targets as well
            for(int i = 1; i <= 4; i++) {
                ObjectDelete(0, sparam + "_Target_" + IntegerToString(i));
                ObjectDelete(0, sparam + "_TargetLabel_" + IntegerToString(i));
            }
            
            // Force redraw to update UI immediately
            ChartRedraw();
        }
        return;
    }
    
    // Cleanup on Click (Fallback for rare edge cases, still O(N) but rare)
    if(id == CHARTEVENT_OBJECT_CLICK)
    {
         // Optional: Only run this if we suspect orphans? 
         // For now, let's keep it minimal or remove it to save perf.
         // Actually, let's just do a quick check if the clicked object is a TH3 text without parent.
         if(StringFind(sparam, "_Text") > 0 && StringFind(sparam, "TH3_Structure_") == 0)
         {
             string parentName = StringSubstr(sparam, 0, StringLen(sparam) - 5);
             if(ObjectFind(0, parentName) < 0) {
                 ObjectDelete(0, sparam);
                 ChartRedraw();
             }
         }
    }

    // 0. Handle Selection Change (Click)
    if(id == CHARTEVENT_OBJECT_CLICK)
    {
        if(StringFind(sparam, "TH3_Structure_") == 0)
        {
             bool isSelected = ObjectGetInteger(0, sparam, OBJPROP_SELECTED);
             
             // Enable mouse move tracking when object is selected
             if(isSelected) {
                 ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
             }
             
             // Update Pip Range visibility
             datetime t1 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 0);
             double p1 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 0);
             datetime t2 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 1);
             double p2 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 1);
             UpdateTH3PipRange(sparam, t1, p1, t2, p2);
             UpdateTH3Targets(sparam, t1, p1, t2, p2);
             ChartRedraw();
        }
        else {
            // Clicked on something else - check if we should disable mouse move
            // Only disable if not drawing and no TH3 objects are selected
            if(!g_isDrawingTH3) {
                bool anySelected = false;
                int total = ObjectsTotal(0, -1, OBJ_FIBO);
                for(int i = 0; i < total; i++) {
                    string name = ObjectName(0, i, -1, OBJ_FIBO);
                    if(StringFind(name, "TH3_Structure_") == 0 && ObjectGetInteger(0, name, OBJPROP_SELECTED)) {
                        anySelected = true;
                        break;
                    }
                }
                if(!anySelected) {
                    ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
                }
            }
        }
    }

    // 1. Handle Native Object Drag (MT4 handles the dragging automatically)
    // This is the CORRECT way - let MT4 do the heavy lifting
    if(id == CHARTEVENT_OBJECT_DRAG && StringFind(sparam, "TH3_Structure_") == 0)
    {
        datetime t1 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 0);
        double p1 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 0);
        datetime t2 = (datetime)ObjectGetInteger(0, sparam, OBJPROP_TIME, 1);
        double p2 = ObjectGetDouble(0, sparam, OBJPROP_PRICE, 1);
        UpdateTH3PipRange(sparam, t1, p1, t2, p2);
        UpdateTH3Targets(sparam, t1, p1, t2, p2);
        ChartRedraw();
        return;
    }

    // 2. Mouse Move Handler (ONLY for Creation Mode)
    // ========================================================================
    // IMPORTANT: We do NOT use MOUSE_MOVE for modification/dragging
    // MT4's native OBJECT_DRAG handles that automatically (like Fibonacci tool)
    // ========================================================================
    if(id == CHARTEVENT_MOUSE_MOVE)
    {
        int mouseState = (int)StringToInteger(sparam);
        bool leftButtonDown = (mouseState & 1) == 1;
        bool rightButtonDown = (mouseState & 2) == 2;
        bool ctrlPressed = (mouseState & 8) == 8;
        double mx = (double)lparam;
        double my = (double)dparam;

        // Block if right button is down (chart scrolling)
        if(rightButtonDown) {
            // Cancel creation if in progress
            if(g_isDrawingTH3 && g_isDraggingTH3) {
                if(g_currentDrawingObject != "" && ObjectFind(0, g_currentDrawingObject) >= 0) {
                    ObjectDelete(0, g_currentDrawingObject);
                    ObjectDelete(0, g_currentDrawingObject + "_Text");
                }
                g_isDraggingTH3 = false;
                g_currentDrawingObject = "";
            }
            return;
        }

        // ONLY handle Creation Mode (not modification)
        if(g_isDrawingTH3)
        {
            // 1. Start Drawing
            if(leftButtonDown && !g_isDraggingTH3)
            {
                datetime snapT = 0;
                double snapP = 0.0;
                
                if(ctrlPressed) {
                    int sub;
                    if(!ChartXYToTimePrice(0, (int)mx, (int)my, sub, snapT, snapP)) return;
                } else {
                    if(!GetMagnetPrice(mx, my, snapT, snapP)) return;
                }
                
                g_currentDrawingObject = "TH3_Structure_" + IntegerToString((long)GetTickCount());
                InitializeTH3Object(g_currentDrawingObject, snapT, snapP);
                g_isDraggingTH3 = true;
            }
            // 2. Dragging
            else if(leftButtonDown && g_isDraggingTH3)
            {
                if(ObjectFind(0, g_currentDrawingObject) < 0) {
                    g_isDraggingTH3 = false;
                    g_currentDrawingObject = "";
                    return;
                }
                
                datetime snapT = 0;
                double snapP = 0.0;
                
                if(ctrlPressed) {
                    int sub;
                    if(!ChartXYToTimePrice(0, (int)mx, (int)my, sub, snapT, snapP)) return;
                } else {
                    if(!GetMagnetPrice(mx, my, snapT, snapP)) return;
                }
                
                ObjectMove(0, g_currentDrawingObject, 1, snapT, snapP);
                
                datetime tStart = (datetime)ObjectGetInteger(0, g_currentDrawingObject, OBJPROP_TIME, 0);
                double pStart = ObjectGetDouble(0, g_currentDrawingObject, OBJPROP_PRICE, 0);
                UpdateTH3PipRange(g_currentDrawingObject, tStart, pStart, snapT, snapP);
                UpdateTH3Targets(g_currentDrawingObject, tStart, pStart, snapT, snapP);
                ChartRedraw();
            }
            // 3. Finish Drawing
            else if(!leftButtonDown && g_isDraggingTH3)
            {
                g_isDrawingTH3 = false;
                g_isDraggingTH3 = false;
                g_currentDrawingObject = "";
                
                ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
                ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
                
                string labelName = "TH3_Status_Label";
                if(ObjectFind(0, labelName) >= 0) {
                    ObjectSetString(0, labelName, OBJPROP_TEXT, "TH3 Tool: Created");
                    EventSetTimer(2);
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Toggle TH3 Tool visibility                                       |
//+------------------------------------------------------------------+
void ToggleTH3Tool()
{
    if(!inpEnableTH3Tool) return;
    
    string labelName = "TH3_Status_Label";

    // 1. If currently drawing, Cancel Drawing
    if(g_isDrawingTH3)
    {
        g_isDrawingTH3 = false;
        g_isDraggingTH3 = false;
        ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
        ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
        
        // Remove partial object if exists
        if(g_currentDrawingObject != "" && ObjectFind(0, g_currentDrawingObject) >= 0) {
            ObjectDelete(0, g_currentDrawingObject);
            ObjectDelete(0, g_currentDrawingObject + "_Text");
        }
        g_currentDrawingObject = "";
        
        ObjectCreate(0, labelName, OBJ_LABEL, 0, 0, 0);
        ObjectSetString(0, labelName, OBJPROP_TEXT, "TH3 Tool: Canceled");
        ObjectSetInteger(0, labelName, OBJPROP_COLOR, inpLabelTextColor);
        ObjectSetInteger(0, labelName, OBJPROP_XDISTANCE, 20);
        ObjectSetInteger(0, labelName, OBJPROP_YDISTANCE, 20);
        ObjectSetInteger(0, labelName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
        ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 12);
        EventSetTimer(2);
        ChartRedraw();
        return;
    }
    
    // 2. Start Creation Mode (Always, unless user wants to clear)
    // NOTE: Previous logic toggled OFF. Now we just enter creation mode.
    // User can delete objects manually.
    
    g_th3ToolEnabled = true;
    g_isDrawingTH3 = true;
    g_isDraggingTH3 = false;
    
    ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
    ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
    
    ObjectCreate(0, labelName, OBJ_LABEL, 0, 0, 0);
    ObjectSetString(0, labelName, OBJPROP_TEXT, "TH3 Tool: Magnet ON - Click & Drag");
    ObjectSetInteger(0, labelName, OBJPROP_COLOR, inpLabelTextColor);
    ObjectSetInteger(0, labelName, OBJPROP_XDISTANCE, 20);
    ObjectSetInteger(0, labelName, OBJPROP_YDISTANCE, 20);
    ObjectSetInteger(0, labelName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 12);
}


//+------------------------------------------------------------------+
//| Update All TH3 Objects with New Frequency (Optimized & Safe)    |
//| بروزرسانی همه ابجکت‌های TH3 با فرکانس جدید (بهینه و ایمن)        |
//+------------------------------------------------------------------+
void UpdateAllTH3Objects() {
    // Performance optimization: Only iterate TH3 FIBO objects (main structure, not target lines)
    int total = ObjectsTotal(0, -1, OBJ_FIBO); // Only FIBO objects (TH3 main structure)
    int updatedCount = 0;
    
    for(int i = 0; i < total; i++) {
        string name = ObjectName(0, i, -1, OBJ_FIBO);
        
        // Check if this is a TH3 structure object (main FIBO, not child objects)
        if(StringFind(name, "TH3_Structure_") == 0 && 
           StringFind(name, "_Text") < 0 && 
           StringFind(name, "_Target") < 0 &&
           StringFind(name, "_TargetLabel") < 0) {
            
            // Verify object still exists (race condition protection)
            if(ObjectFind(0, name) < 0) continue;
            
            // Get object coordinates with error handling
            datetime t1 = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
            double p1 = ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
            datetime t2 = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 1);
            double p2 = ObjectGetDouble(0, name, OBJPROP_PRICE, 1);
            
            // Check for errors after getting properties
            int error = GetLastError();
            if(error != 0) {
                #ifdef ENABLE_DEBUG_LOGS
                Print("⚠️ Error getting TH3 object properties: ", error, " for ", name);
                #endif
                continue;
            }
            
            // Validate coordinates before update (defensive programming)
            if(t1 > 0 && t2 > 0 && p1 > 0 && p2 > 0) {
                // Update targets with new frequency (this will update the TREND lines)
                UpdateTH3Targets(name, t1, p1, t2, p2);
                updatedCount++;
            }
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    if(updatedCount > 0) {
        Print("🔄 Updated ", updatedCount, " TH3 objects with new frequency: ", 
              DoubleToString(GetCurrentTH3Frequency(), 3), "%");
    } else {
        Print("ℹ️ No TH3 objects found to update");
    }
    #endif
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Cycle to Next TH3 Frequency (with full validation & error handling) |
//| چرخش به فرکانس بعدی TH3 (با اعتبارسنجی کامل و مدیریت خطا)       |
//+------------------------------------------------------------------+
void CycleTH3Frequency() {
    // Validate current index (safety check for corrupted state)
    if(g_th3FrequencyIndex < 0 || g_th3FrequencyIndex >= TH3_FREQUENCY_COUNT) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ Invalid frequency index detected: ", g_th3FrequencyIndex, " - resetting to 24 (28.125%)");
        #endif
        g_th3FrequencyIndex = 24; // Reset to default frequency (28.125%)
    }
    
    // Move to next frequency in the array (with bounds check)
    g_th3FrequencyIndex = (g_th3FrequencyIndex + 1) % TH3_FREQUENCY_COUNT;
    
    // Validate array access (defensive programming)
    if(g_th3FrequencyIndex >= 0 && g_th3FrequencyIndex < TH3_FREQUENCY_COUNT) {
        // Set override to new frequency
        g_th3FrequencyOverride = TH3_TEST_FREQUENCIES[g_th3FrequencyIndex];
    } else {
        // Fallback: use default frequency (should never happen due to modulo)
        #ifdef ENABLE_DEBUG_LOGS
        Print("🔴 CRITICAL: Array bounds check failed! Index: ", g_th3FrequencyIndex);
        #endif
        g_th3FrequencyOverride = 28.125;
        g_th3FrequencyIndex = 24; // Reset to default (28.125%)
    }
    
    // Persist state per chart with error handling
    string freqGvarName = "Biotak_TH3Freq_" + IntegerToString(ChartID());
    if(!GlobalVariableSet(freqGvarName, g_th3FrequencyOverride)) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ Failed to save frequency to GlobalVariable. Error: ", GetLastError());
        #endif
    }
    GlobalVariableTemp(freqGvarName); // Ignore failure - not critical
    
    string indexGvarName = "Biotak_TH3FreqIdx_" + IntegerToString(ChartID());
    if(!GlobalVariableSet(indexGvarName, g_th3FrequencyIndex)) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ Failed to save frequency index to GlobalVariable. Error: ", GetLastError());
        #endif
    }
    GlobalVariableTemp(indexGvarName); // Ignore failure - not critical
    
    // Update label on chart
    UpdateTH3FrequencyLabel(g_th3FrequencyOverride);
    
    // Force redraw of all TH3 objects with new frequency
    UpdateAllTH3Objects();
}

//+------------------------------------------------------------------+
//| Increase TH3 Frequency (Key 4 - Next Frequency)                  |
//| افزایش فرکانس TH3 (کلید 4 - فرکانس بعدی)                        |
//+------------------------------------------------------------------+
void IncreaseTH3Frequency() {
    // Same as CycleTH3Frequency - move to next frequency
    CycleTH3Frequency();
}

//+------------------------------------------------------------------+
//| Decrease TH3 Frequency (Key 3 - Previous Frequency)              |
//| کاهش فرکانس TH3 (کلید 3 - فرکانس قبلی)                          |
//+------------------------------------------------------------------+
void DecreaseTH3Frequency() {
    // Validate current index (safety check for corrupted state)
    if(g_th3FrequencyIndex < 0 || g_th3FrequencyIndex >= TH3_FREQUENCY_COUNT) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ Invalid frequency index detected: ", g_th3FrequencyIndex, " - resetting to 24 (28.125%)");
        #endif
        g_th3FrequencyIndex = 24; // Reset to default frequency (28.125%)
    }
    
    // Move to previous frequency in the array (with wrap-around)
    g_th3FrequencyIndex = (g_th3FrequencyIndex - 1 + TH3_FREQUENCY_COUNT) % TH3_FREQUENCY_COUNT;
    
    // Validate array access (defensive programming)
    if(g_th3FrequencyIndex >= 0 && g_th3FrequencyIndex < TH3_FREQUENCY_COUNT) {
        // Set override to new frequency
        g_th3FrequencyOverride = TH3_TEST_FREQUENCIES[g_th3FrequencyIndex];
    } else {
        // Fallback: use default frequency (should never happen due to modulo)
        #ifdef ENABLE_DEBUG_LOGS
        Print("🔴 CRITICAL: Array bounds check failed! Index: ", g_th3FrequencyIndex);
        #endif
        g_th3FrequencyOverride = 28.125;
        g_th3FrequencyIndex = 24; // Reset to default (28.125%)
    }
    
    // Persist state per chart with error handling
    string freqGvarName = "Biotak_TH3Freq_" + IntegerToString(ChartID());
    if(!GlobalVariableSet(freqGvarName, g_th3FrequencyOverride)) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ Failed to save frequency to GlobalVariable. Error: ", GetLastError());
        #endif
    }
    GlobalVariableTemp(freqGvarName); // Ignore failure - not critical
    
    string indexGvarName = "Biotak_TH3FreqIdx_" + IntegerToString(ChartID());
    if(!GlobalVariableSet(indexGvarName, g_th3FrequencyIndex)) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ Failed to save frequency index to GlobalVariable. Error: ", GetLastError());
        #endif
    }
    GlobalVariableTemp(indexGvarName); // Ignore failure - not critical
    
    // Update label on chart with longer duration (5 seconds for frequency changes)
    UpdateTH3FrequencyLabel(g_th3FrequencyOverride);
    
    // Force redraw of all TH3 objects with new frequency
    UpdateAllTH3Objects();
}
