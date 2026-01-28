//+------------------------------------------------------------------+
//|                                                      TH3Tool.mqh |
//|                     TH3 Structure Tool (Proprietary Logic)       |
//|                     Supports: Steps Mode & AB=CD Pattern Mode    |
//+------------------------------------------------------------------+
#property strict

// Constants for magic numbers
#define ABCD_MIN_DISTANCE_POINTS 10
#define ABCD_DEBOUNCE_MS 300
#define ABCD_LABEL_OFFSET_PIPS 15.0
#define ABCD_MAX_PRICE_MULTIPLIER 10.0
#define ABCD_COLLINEARITY_THRESHOLD 0.0001

// Global state for TH3 Tool Drawing Mode
bool g_th3ToolEnabled = false;
bool g_isDrawingTH3 = false;
bool g_isDraggingTH3 = false;
string g_currentDrawingObject = "";
int g_th3DraggingHandle = -1;
string g_th3DraggingObject = "";

//+------------------------------------------------------------------+
//| Set active AB=CD pattern (for info label display)               |
//| تنظیم پترن فعال AB=CD (برای نمایش info label)                    |
//+------------------------------------------------------------------+
void SetActiveABCDPattern(string patternName)
{
    if(g_activeABCDPattern == patternName) return; // Already active
    
    // Hide old pattern's info label
    if(g_activeABCDPattern != "") {
        string oldInfoLabel = g_activeABCDPattern + "_Info";
        if(ObjectFind(0, oldInfoLabel) >= 0) {
            ObjectSetInteger(0, oldInfoLabel, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);
        }
    }
    
    // Set new active pattern
    g_activeABCDPattern = patternName;
    
    // Show new pattern's info label
    if(patternName != "") {
        string newInfoLabel = patternName + "_Info";
        if(ObjectFind(0, newInfoLabel) >= 0) {
            ObjectSetInteger(0, newInfoLabel, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);
        }
    }
    
    ChartRedraw();
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("📌 Active AB=CD pattern: ", patternName);
    #endif
}

//+------------------------------------------------------------------+
//| Get Current TH3 Frequency (with override support)               |
//+------------------------------------------------------------------+
double GetCurrentTH3Frequency() {
    if(g_th3FrequencyOverride > 0.0) return g_th3FrequencyOverride;
    
    // Validate input parameter
    if(inpTH3BaseStepPercent > 0.0 && inpTH3BaseStepPercent <= 100.0) {
        return inpTH3BaseStepPercent;
    }
    
    // Fallback to safe default
    return 28.125;
}

//+------------------------------------------------------------------+
//| Calculate AB=CD Point D (with 9-level validation)               |
//| محاسبه نقطه D با اعتبارسنجی 9 سطحی                              |
//| Rule: AB distance = CD distance (equal price movement)          |
//+------------------------------------------------------------------+
bool CalculateABCDPointD(datetime tA, double pA, datetime tB, double pB,
                         datetime tC, double pC, datetime &tD, double &pD)
{
    // 1. Validate input times
    if(tA <= 0 || tB <= 0 || tC <= 0) {
        Print("❌ AB=CD Error: Invalid time inputs");
        return false;
    }
    
    // 2. Validate input prices
    if(pA <= 0 || pB <= 0 || pC <= 0) {
        Print("❌ AB=CD Error: Invalid price inputs");
        return false;
    }
    
    // 3. Time ordering: A < B < C
    if(!(tA < tB && tB < tC)) {
        Print("❌ AB=CD Error: Time ordering violated (A < B < C required)");
        return false;
    }
    
    // 4. Minimum distance check (prevent micro-patterns)
    double AB_Distance = MathAbs(pB - pA);
    double BC_Distance = MathAbs(pC - pB);
    double minDistance = Point * ABCD_MIN_DISTANCE_POINTS;
    
    if(AB_Distance < minDistance) {
        Print("❌ AB=CD Error: AB distance too small (min: ", minDistance, ")");
        return false;
    }
    
    // RELAXED: BC can be any size (user might be adjusting)
    // BC میتونه هر اندازه‌ای باشه (کاربر ممکنه داره تنظیم میکنه)
    
    // 5. Pattern direction validation (RELAXED - allow any C position)
    // اعتبارسنجی جهت پترن (آزاد - C میتونه هر جایی باشه)
    bool isBullish = (pB > pA); // A to B is upward
    
    // REMOVED: Retracement check - C can be anywhere
    // حذف شد: چک retracement - C میتونه هر جایی باشه
    // This allows user to freely adjust C without pattern deletion
    // این به کاربر اجازه میده C رو آزادانه تنظیم کنه بدون حذف پترن
    
    // 6. Calculate D using AB=CD rule
    double CD_Distance = AB_Distance; // Equal distance
    
    if(isBullish) {
        pD = pC + CD_Distance; // Bullish: D above C
    } else {
        pD = pC - CD_Distance; // Bearish: D below C
    }
    
    // 7. Calculate D time (proportional to BC time)
    int BC_Bars = iBarShift(NULL, 0, tB) - iBarShift(NULL, 0, tC);
    if(BC_Bars < 1) BC_Bars = 1;
    
    int CD_Bars = BC_Bars; // Same time proportion
    int barD = iBarShift(NULL, 0, tC) - CD_Bars;
    if(barD < 0) barD = 0;
    
    tD = iTime(NULL, 0, barD);
    if(tD <= 0) tD = tC + (tC - tB); // Fallback
    
    // 8. Collinearity check (REMOVED - too restrictive)
    // چک collinearity حذف شد - خیلی محدود کننده بود
    // User should be free to place points anywhere
    // کاربر باید آزادانه بتونه نقاط رو جابجا کنه
    
    // 9. Final validation: D price must be reasonable (RELAXED)
    // اعتبارسنجی نهایی: قیمت D باید منطقی باشه (آزاد شده)
    if(pD <= 0) {
        Print("❌ AB=CD Error: Calculated D price is zero or negative");
        return false;
    }
    
    // RELAXED: Allow any D price (even if far from current price)
    // آزاد شده: D میتونه هر قیمتی باشه (حتی اگر از قیمت فعلی دور باشه)
    
    return true;
}

//+------------------------------------------------------------------+
//| Draw AB=CD Pattern with TH3-style Steps                         |
//| رسم پترن AB=CD با گام‌های TH3                                    |
//| User provides A, B, C → System calculates D                      |
//| Targets (Step1/3/5/7) start from C (not D)                       |
//+------------------------------------------------------------------+
void DrawABCDPattern(string mainObjName, datetime tA, double pA, datetime tB, double pB,
                     datetime tC, double pC)
{
    #ifdef ENABLE_DEBUG_LOGS
    Print("🎨 DrawABCDPattern called | Name: ", mainObjName);
    Print("   A: ", TimeToString(tA), " @ ", DoubleToString(pA, Digits));
    Print("   B: ", TimeToString(tB), " @ ", DoubleToString(pB, Digits));
    Print("   C: ", TimeToString(tC), " @ ", DoubleToString(pC, Digits));
    #endif
    
    datetime tD;
    double pD;
    
    if(!CalculateABCDPointD(tA, pA, tB, pB, tC, pC, tD, pD)) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ CalculateABCDPointD failed - cleaning up temp objects");
        #endif
        
        // Cleanup partial objects
        string pointNames[4] = {"A", "B", "C", "D"};
        for(int i = 0; i < 4; i++) {
            ObjectDelete(0, mainObjName + "_Point_" + pointNames[i]);
            ObjectDelete(0, mainObjName + "_Label_" + pointNames[i]);
        }
        ObjectDelete(0, mainObjName + "_Line_AB");
        ObjectDelete(0, mainObjName + "_Line_BC");
        ObjectDelete(0, mainObjName + "_Info");
        return;
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("✅ Point D calculated: ", TimeToString(tD), " @ ", DoubleToString(pD, Digits));
    #endif
    
    double AB_Distance = MathAbs(pB - pA);
    bool isBullish = (pB > pA);
    double frequency = GetCurrentTH3Frequency();
    double baseUnit = AB_Distance * (frequency / 100.0);
    
    double pipSize = (Digits == 3 || Digits == 5) ? Point * 10 : Point;
    double labelOffset = ABCD_LABEL_OFFSET_PIPS * pipSize;
    
    // Draw points A, B, C, D with smart label positioning
    string pointNames[4];
    pointNames[0] = "A";
    pointNames[1] = "B";
    pointNames[2] = "C";
    pointNames[3] = "D";
    
    datetime pointTimes[4];
    pointTimes[0] = tA;
    pointTimes[1] = tB;
    pointTimes[2] = tC;
    pointTimes[3] = tD;
    
    double pointPrices[4];
    pointPrices[0] = pA;
    pointPrices[1] = pB;
    pointPrices[2] = pC;
    pointPrices[3] = pD;
    
    // Draw visible drag points for A, B, C (small circles with smart positioning)
    // نقاط قابل کشیدن برای A، B، C (دایره‌های کوچک با موقعیت هوشمند)
    for(int i = 0; i < 3; i++) {
        string pointName = mainObjName + "_Point_" + pointNames[i];
        
        // SMART POSITIONING: Place point above/below candle based on price level
        // موقعیت‌یابی هوشمند: قرار دادن نقطه بالا/پایین کندل بر اساس سطح قیمت
        int barIndex = iBarShift(NULL, 0, pointTimes[i]);
        double pointPrice = pointPrices[i];
        
        if(barIndex >= 0) {
            double high = iHigh(NULL, 0, barIndex);
            double low = iLow(NULL, 0, barIndex);
            double mid = (high + low) / 2.0;
            
            // Determine if point is at top or bottom of candle
            // تشخیص اینکه نقطه در بالا یا پایین کندل هست
            bool isAtTop = (pointPrice >= mid);
            
            // Offset point slightly outside candle for visibility
            // جابجایی نقطه کمی خارج از کندل برای قابل مشاهده بودن
            double offset = (high - low) * 0.15; // 15% of candle range
            if(offset < Point * 10) offset = Point * 10; // Minimum offset
            
            if(isAtTop) {
                // Point at top - place above high
                pointPrice = high + offset;
            } else {
                // Point at bottom - place below low
                pointPrice = low - offset;
            }
        }
        
        // OPTIMIZED: Use small circle (ARROWCODE 159) - visible and draggable
        // استفاده از دایره کوچک - قابل مشاهده و کشیدن
        if(ObjectFind(0, pointName) < 0) {
            if(!ObjectCreate(0, pointName, OBJ_ARROW, 0, pointTimes[i], pointPrices[i])) {
                #ifdef ENABLE_DEBUG_LOGS
                Print("❌ Failed to create point ", pointNames[i], " | Error: ", GetLastError());
                #endif
            } else {
                #ifdef ENABLE_DEBUG_LOGS
                Print("✅ Created point ", pointNames[i], " at ", TimeToString(pointTimes[i]), " @ ", DoubleToString(pointPrices[i], Digits));
                #endif
            }
            
            // CRITICAL: Visible circle with smart positioning
            ObjectSetInteger(0, pointName, OBJPROP_COLOR, inpABCDPointColor);
            ObjectSetInteger(0, pointName, OBJPROP_ARROWCODE, 159); // Small filled circle
            ObjectSetInteger(0, pointName, OBJPROP_WIDTH, 3); // Medium size for easy clicking
            ObjectSetInteger(0, pointName, OBJPROP_SELECTABLE, true);
            ObjectSetInteger(0, pointName, OBJPROP_SELECTED, false);
            ObjectSetInteger(0, pointName, OBJPROP_BACK, false); // Draw on top
            ObjectSetInteger(0, pointName, OBJPROP_ZORDER, 10); // High priority
            ObjectSetString(0, pointName, OBJPROP_TOOLTIP, "📍 Point " + pointNames[i] + " | Drag to adjust");
        } else {
            // Update existing point position
            ObjectMove(0, pointName, 0, pointTimes[i], pointPrices[i]);
            #ifdef ENABLE_DEBUG_LOGS
            Print("🔄 Updated existing point ", pointNames[i]);
            #endif
        }
        
        // Smart label positioning
        if(inpABCDShowLabels) {
            string labelName = mainObjName + "_Label_" + pointNames[i];
            double labelPrice = pointPrices[i];
            ENUM_ANCHOR_POINT anchor = ANCHOR_CENTER;
            
            // Bullish: A/C below, B/D above
            // Bearish: A/C above, B/D below
            if(i == 0 || i == 2) { // A or C
                if(isBullish) {
                    labelPrice = pointPrices[i] - labelOffset;
                    anchor = ANCHOR_UPPER;
                } else {
                    labelPrice = pointPrices[i] + labelOffset;
                    anchor = ANCHOR_LOWER;
                }
            } else { // B or D
                if(isBullish) {
                    labelPrice = pointPrices[i] + labelOffset;
                    anchor = ANCHOR_LOWER;
                } else {
                    labelPrice = pointPrices[i] - labelOffset;
                    anchor = ANCHOR_UPPER;
                }
            }
            
            if(ObjectFind(0, labelName) < 0) {
                if(!ObjectCreate(0, labelName, OBJ_TEXT, 0, pointTimes[i], labelPrice)) {
                    #ifdef ENABLE_DEBUG_LOGS
                    Print("❌ Failed to create label ", pointNames[i], " | Error: ", GetLastError());
                    #endif
                } else {
                    #ifdef ENABLE_DEBUG_LOGS
                    Print("✅ Created label ", pointNames[i]);
                    #endif
                }
                ObjectSetString(0, labelName, OBJPROP_TEXT, pointNames[i]);
                ObjectSetInteger(0, labelName, OBJPROP_COLOR, inpABCDPointColor);
                ObjectSetInteger(0, labelName, OBJPROP_FONTSIZE, 10);
                ObjectSetString(0, labelName, OBJPROP_FONT, "Arial Bold");
                ObjectSetInteger(0, labelName, OBJPROP_ANCHOR, anchor);
                ObjectSetInteger(0, labelName, OBJPROP_SELECTABLE, false);
            } else {
                ObjectMove(0, labelName, 0, pointTimes[i], labelPrice);
                ObjectSetInteger(0, labelName, OBJPROP_ANCHOR, anchor);
                #ifdef ENABLE_DEBUG_LOGS
                Print("🔄 Updated existing label ", pointNames[i]);
                #endif
            }
        }
    }
    
    // Draw line AB (solid)
    string lineAB = mainObjName + "_Line_AB";
    if(ObjectFind(0, lineAB) < 0) {
        if(!ObjectCreate(0, lineAB, OBJ_TREND, 0, tA, pA, tB, pB)) {
            #ifdef ENABLE_DEBUG_LOGS
            Print("❌ Failed to create Line AB | Error: ", GetLastError());
            #endif
        } else {
            #ifdef ENABLE_DEBUG_LOGS
            Print("✅ Created Line AB");
            #endif
        }
        ObjectSetInteger(0, lineAB, OBJPROP_COLOR, inpABCDLineABColor);
        ObjectSetInteger(0, lineAB, OBJPROP_WIDTH, inpABCDLineWidth);
        ObjectSetInteger(0, lineAB, OBJPROP_STYLE, STYLE_SOLID);
        ObjectSetInteger(0, lineAB, OBJPROP_RAY_RIGHT, false);
        ObjectSetInteger(0, lineAB, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, lineAB, OBJPROP_BACK, false);
    } else {
        ObjectMove(0, lineAB, 0, tA, pA);
        ObjectMove(0, lineAB, 1, tB, pB);
    }
    
    // Draw line BC (dotted)
    string lineBC = mainObjName + "_Line_BC";
    if(ObjectFind(0, lineBC) < 0) {
        if(!ObjectCreate(0, lineBC, OBJ_TREND, 0, tB, pB, tC, pC)) {
            #ifdef ENABLE_DEBUG_LOGS
            Print("❌ Failed to create Line BC | Error: ", GetLastError());
            #endif
        } else {
            #ifdef ENABLE_DEBUG_LOGS
            Print("✅ Created Line BC");
            #endif
        }
        ObjectSetInteger(0, lineBC, OBJPROP_COLOR, clrGray);
        ObjectSetInteger(0, lineBC, OBJPROP_WIDTH, 1);
        ObjectSetInteger(0, lineBC, OBJPROP_STYLE, STYLE_DOT);
        ObjectSetInteger(0, lineBC, OBJPROP_RAY_RIGHT, false);
        ObjectSetInteger(0, lineBC, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, lineBC, OBJPROP_BACK, true);
    } else {
        ObjectMove(0, lineBC, 0, tB, pB);
        ObjectMove(0, lineBC, 1, tC, pC);
    }
    
    // Draw TH3-style targets (Step1, Step3, Step5, Step7) from C
    string targetNames[4] = {"Step1", "Step3", "Step5", "Step7"};
    color targetColors[4] = {clrDodgerBlue, clrOrangeRed, clrLimeGreen, clrGold};
    double targetLevels[4];
    
    if(isBullish) {
        targetLevels[0] = pC + (1.0 * baseUnit);
        targetLevels[1] = pC + (3.0 * baseUnit);
        targetLevels[2] = pC + (5.0 * baseUnit);
        targetLevels[3] = pC + (7.0 * baseUnit);
    } else {
        targetLevels[0] = pC - (1.0 * baseUnit);
        targetLevels[1] = pC - (3.0 * baseUnit);
        targetLevels[2] = pC - (5.0 * baseUnit);
        targetLevels[3] = pC - (7.0 * baseUnit);
    }
    
    double targetPips[4];
    for(int i = 0; i < 4; i++) {
        targetPips[i] = MathAbs(baseUnit * (i*2 + 1)) / pipSize;
    }
    
    datetime startTime = tC;
    int barShift = iBarShift(NULL, 0, startTime);
    datetime endTime = iTime(NULL, 0, MathMax(0, barShift - 100));
    double zoneHalfWidth = baseUnit * 0.125;
    
    for(int i = 0; i < 4; i++) {
        string lineName = mainObjName + "_Target_" + IntegerToString(i+1);
        double centerPrice = targetLevels[i];
        double upperZone = centerPrice + zoneHalfWidth;
        double lowerZone = centerPrice - zoneHalfWidth;
        color zoneColor = (inpTH3ZoneColor == clrNONE) ? targetColors[i] : inpTH3ZoneColor;
        
        if(ObjectFind(0, lineName) < 0) {
            ObjectCreate(0, lineName, OBJ_FIBO, 0, startTime, centerPrice, endTime, centerPrice);
            ObjectSetInteger(0, lineName, OBJPROP_COLOR, targetColors[i]);
            ObjectSetInteger(0, lineName, OBJPROP_LEVELCOLOR, targetColors[i]);
            ObjectSetInteger(0, lineName, OBJPROP_WIDTH, 2);
            ObjectSetInteger(0, lineName, OBJPROP_LEVELWIDTH, 2);
            ObjectSetInteger(0, lineName, OBJPROP_RAY_RIGHT, inpABCDExtendCD);
            ObjectSetInteger(0, lineName, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(0, lineName, OBJPROP_LEVELS, 1);
            ObjectSetDouble(0, lineName, OBJPROP_LEVELVALUE, 0, 0.0);
            
            if(inpTH3LabelPosition != TH3_LABEL_HIDDEN) {
                double zonePips = (zoneHalfWidth * 2.0) / pipSize;
                string labelText = StringFormat("%s (%.1f) ±%.1f", targetNames[i], targetPips[i], zonePips/2.0);
                ObjectSetString(0, lineName, OBJPROP_LEVELTEXT, 0, labelText);
            }
        } else {
            ObjectMove(0, lineName, 0, startTime, centerPrice);
            ObjectMove(0, lineName, 1, endTime, centerPrice);
        }
        
        // Zone lines
        string zoneUpperName = mainObjName + "_ZoneUpper_" + IntegerToString(i+1);
        string zoneLowerName = mainObjName + "_ZoneLower_" + IntegerToString(i+1);
        
        if(inpTH3ZoneStyle == TH3_ZONE_LINES) {
            if(ObjectFind(0, zoneUpperName) < 0) {
                ObjectCreate(0, zoneUpperName, OBJ_TREND, 0, startTime, upperZone, endTime, upperZone);
                ObjectSetInteger(0, zoneUpperName, OBJPROP_COLOR, zoneColor);
                ObjectSetInteger(0, zoneUpperName, OBJPROP_WIDTH, inpTH3ZoneBorderWidth);
                ObjectSetInteger(0, zoneUpperName, OBJPROP_STYLE, inpTH3ZoneBorderStyle);
                ObjectSetInteger(0, zoneUpperName, OBJPROP_RAY_RIGHT, inpABCDExtendCD);
                ObjectSetInteger(0, zoneUpperName, OBJPROP_SELECTABLE, false);
                ObjectSetInteger(0, zoneUpperName, OBJPROP_BACK, true);
            } else {
                ObjectMove(0, zoneUpperName, 0, startTime, upperZone);
                ObjectMove(0, zoneUpperName, 1, endTime, upperZone);
            }
            
            if(ObjectFind(0, zoneLowerName) < 0) {
                ObjectCreate(0, zoneLowerName, OBJ_TREND, 0, startTime, lowerZone, endTime, lowerZone);
                ObjectSetInteger(0, zoneLowerName, OBJPROP_COLOR, zoneColor);
                ObjectSetInteger(0, zoneLowerName, OBJPROP_WIDTH, inpTH3ZoneBorderWidth);
                ObjectSetInteger(0, zoneLowerName, OBJPROP_STYLE, inpTH3ZoneBorderStyle);
                ObjectSetInteger(0, zoneLowerName, OBJPROP_RAY_RIGHT, inpABCDExtendCD);
                ObjectSetInteger(0, zoneLowerName, OBJPROP_SELECTABLE, false);
                ObjectSetInteger(0, zoneLowerName, OBJPROP_BACK, true);
            } else {
                ObjectMove(0, zoneLowerName, 0, startTime, lowerZone);
                ObjectMove(0, zoneLowerName, 1, endTime, lowerZone);
            }
        }
    }
    
    // Info label (corner-based positioning - configurable)
    // لیبل اطلاعات (موقعیت گوشه‌ای - قابل تنظیم)
    // VISIBILITY: Only shown for active pattern
    // قابل مشاهده بودن: فقط برای پترن فعال نمایش داده میشه
    double pips_AB = AB_Distance / pipSize;
    double pips_BC = MathAbs(pC - pB) / pipSize;
    
    string infoText = StringFormat("AB=CD | AB:%.1f | BC:%.1f | Freq:%.1f%%", 
                                   pips_AB, pips_BC, frequency);
    
    string infoLabel = mainObjName + "_Info";
    
    // Determine visibility based on active pattern
    // تعیین قابل مشاهده بودن بر اساس پترن فعال
    bool isActive = (g_activeABCDPattern == mainObjName);
    
    if(ObjectFind(0, infoLabel) < 0) {
        ObjectCreate(0, infoLabel, OBJ_LABEL, 0, 0, 0);
        ObjectSetInteger(0, infoLabel, OBJPROP_CORNER, inpABCDInfoCorner);
        ObjectSetInteger(0, infoLabel, OBJPROP_XDISTANCE, inpABCDInfoXDistance);
        ObjectSetInteger(0, infoLabel, OBJPROP_YDISTANCE, inpABCDInfoYDistance);
        ObjectSetString(0, infoLabel, OBJPROP_TEXT, infoText);
        ObjectSetInteger(0, infoLabel, OBJPROP_COLOR, inpABCDInfoColor);
        ObjectSetInteger(0, infoLabel, OBJPROP_FONTSIZE, inpABCDInfoFontSize);
        ObjectSetString(0, infoLabel, OBJPROP_FONT, "Arial Bold");
        ObjectSetInteger(0, infoLabel, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, infoLabel, OBJPROP_HIDDEN, true);
        
        // Set visibility based on active state
        ObjectSetInteger(0, infoLabel, OBJPROP_TIMEFRAMES, isActive ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
    } else {
        // Update text and visibility
        ObjectSetString(0, infoLabel, OBJPROP_TEXT, infoText);
        ObjectSetInteger(0, infoLabel, OBJPROP_CORNER, inpABCDInfoCorner);
        ObjectSetInteger(0, infoLabel, OBJPROP_XDISTANCE, inpABCDInfoXDistance);
        ObjectSetInteger(0, infoLabel, OBJPROP_YDISTANCE, inpABCDInfoYDistance);
        ObjectSetInteger(0, infoLabel, OBJPROP_COLOR, inpABCDInfoColor);
        ObjectSetInteger(0, infoLabel, OBJPROP_FONTSIZE, inpABCDInfoFontSize);
        
        // Update visibility based on active state
        ObjectSetInteger(0, infoLabel, OBJPROP_TIMEFRAMES, isActive ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("🎨 DrawABCDPattern completed | Pattern: ", mainObjName);
    Print("   Objects: Points(3:A,B,C) + Labels(3) + Lines(2) + Targets(4) + Zones(8) + Info(1)");
    Print("   Note: Point D not shown - target levels indicate D zone");
    #endif
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Update All TH3 Objects (when frequency changes)                 |
//| آپدیت تمام اشیاء TH3 (وقتی فرکانس تغییر میکنه)                  |
//+------------------------------------------------------------------+
void UpdateAllTH3Objects() {
    int updatedCount = 0;
    
    // Update AB=CD patterns
    int totalTrend = ObjectsTotal(0, -1, OBJ_TREND);
    for(int i = 0; i < totalTrend; i++) {
        string name = ObjectName(0, i, -1, OBJ_TREND);
        
        // Find AB=CD pattern main line (Line_AB)
        if(StringFind(name, "ABCD_Pattern_") == 0 && StringFind(name, "_Line_AB") > 0) {
            string baseName = StringSubstr(name, 0, StringFind(name, "_Line_AB"));
            
            // Get points A, B, C from line endpoints
            string lineAB = baseName + "_Line_AB";
            string lineBC = baseName + "_Line_BC";
            
            if(ObjectFind(0, lineAB) < 0 || ObjectFind(0, lineBC) < 0) continue;
            
            datetime tA = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 0);
            double pA = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 0);
            datetime tB = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 1);
            double pB = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 1);
            datetime tC = (datetime)ObjectGetInteger(0, lineBC, OBJPROP_TIME, 1);
            double pC = ObjectGetDouble(0, lineBC, OBJPROP_PRICE, 1);
            
            int lastError = GetLastError();
            if(lastError != 0) {
                ResetLastError(); // CRITICAL FIX: Clear error for next iteration
                continue;
            }
            
            if(tA > 0 && tB > 0 && tC > 0 && pA > 0 && pB > 0 && pC > 0) {
                // Redraw entire AB=CD pattern with new frequency
                DrawABCDPattern(baseName, tA, pA, tB, pB, tC, pC);
                updatedCount++;
            }
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    if(updatedCount > 0) {
        Print("🔄 Updated ", updatedCount, " AB=CD patterns with frequency: ", 
              DoubleToString(GetCurrentTH3Frequency(), 3), "%");
    }
    #endif
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Handle AB=CD Mouse Events (3-point click workflow)              |
//| مدیریت رویدادهای موس برای AB=CD (کلیک 3 نقطه)                   |
//+------------------------------------------------------------------+
void OnABCDMouseEvent(int id, long lparam, double dparam, string sparam) {
    // Handle right-click cancel
    if(id == CHARTEVENT_MOUSE_MOVE) {
        int mouseState = (int)StringToInteger(sparam);
        bool rightButtonDown = (mouseState & 2) == 2;
        bool leftButtonDown = (mouseState & 1) == 1;
        
        if(rightButtonDown && g_abcdDrawing) {
            g_abcdDrawing = false;
            g_abcdPointCount = 0;
            
            ObjectDelete(0, "ABCD_Temp_A");
            ObjectDelete(0, "ABCD_Temp_B");
            ObjectDelete(0, "ABCD_Temp_C");
            ObjectDelete(0, "ABCD_Temp_Line_AB");
            ObjectDelete(0, "ABCD_Temp_Line_BC");
            
            ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
            ChartRedraw();
            Print("✖️ AB=CD creation cancelled");
            return;
        }
        
        // ALTERNATIVE CLICK DETECTION: Use mouse button state change
        // This is more reliable than CHARTEVENT_CLICK in MT4
        static bool s_lastLeftButtonState = false;
        
        if(g_abcdDrawing && leftButtonDown && !s_lastLeftButtonState) {
            // Left button just pressed (rising edge detection)
            s_lastLeftButtonState = true;
            
            #ifdef ENABLE_DEBUG_LOGS
            Print("🖱️ Left button pressed via MOUSE_MOVE | lparam=", lparam, " dparam=", dparam);
            #endif
            
            // Debounce check
            uint currentTime = GetTickCount();
            if(currentTime - g_abcdLastClickTime < ABCD_DEBOUNCE_MS) {
                #ifdef ENABLE_DEBUG_LOGS
                Print("⏱️ Click debounced (too fast)");
                #endif
                return;
            }
            g_abcdLastClickTime = currentTime;
            
            // Get click coordinates
            double mx = (double)lparam;
            double my = (double)dparam;
            
            int subWindow;
            datetime clickTime;
            double clickPrice;
            if(!ChartXYToTimePrice(0, (int)mx, (int)my, subWindow, clickTime, clickPrice)) {
                #ifdef ENABLE_DEBUG_LOGS
                Print("❌ ChartXYToTimePrice failed | mx=", mx, " my=", my);
                #endif
                return;
            }
            
            #ifdef ENABLE_DEBUG_LOGS
            Print("✅ Click detected | time=", TimeToString(clickTime), " price=", DoubleToString(clickPrice, Digits), " | pointCount=", g_abcdPointCount);
            #endif
            
            // Place point based on current count
            if(g_abcdPointCount == 0) {
                g_abcdTimeA = clickTime;
                g_abcdPriceA = clickPrice;
                g_abcdPointCount = 1;
                
                ObjectCreate(0, "ABCD_Temp_A", OBJ_TEXT, 0, clickTime, clickPrice);
                ObjectSetString(0, "ABCD_Temp_A", OBJPROP_TEXT, "A");
                ObjectSetInteger(0, "ABCD_Temp_A", OBJPROP_COLOR, clrYellow);
                ObjectSetInteger(0, "ABCD_Temp_A", OBJPROP_FONTSIZE, 10);
                ChartRedraw();
                Print("✓ Point A placed at ", TimeToString(clickTime), " price ", DoubleToString(clickPrice, Digits));
            }
            else if(g_abcdPointCount == 1) {
                g_abcdTimeB = clickTime;
                g_abcdPriceB = clickPrice;
                g_abcdPointCount = 2;
                
                ObjectCreate(0, "ABCD_Temp_B", OBJ_TEXT, 0, clickTime, clickPrice);
                ObjectSetString(0, "ABCD_Temp_B", OBJPROP_TEXT, "B");
                ObjectSetInteger(0, "ABCD_Temp_B", OBJPROP_COLOR, clrYellow);
                ObjectSetInteger(0, "ABCD_Temp_B", OBJPROP_FONTSIZE, 10);
                
                ObjectCreate(0, "ABCD_Temp_Line_AB", OBJ_TREND, 0, g_abcdTimeA, g_abcdPriceA, g_abcdTimeB, g_abcdPriceB);
                ObjectSetInteger(0, "ABCD_Temp_Line_AB", OBJPROP_COLOR, clrYellow);
                ObjectSetInteger(0, "ABCD_Temp_Line_AB", OBJPROP_STYLE, STYLE_DOT);
                ObjectSetInteger(0, "ABCD_Temp_Line_AB", OBJPROP_RAY_RIGHT, false);
                ChartRedraw();
                Print("✓ Point B placed at ", TimeToString(clickTime), " price ", DoubleToString(clickPrice, Digits));
            }
            else if(g_abcdPointCount == 2) {
                g_abcdTimeC = clickTime;
                g_abcdPriceC = clickPrice;
                
                Print("✓ Point C placed at ", TimeToString(clickTime), " price ", DoubleToString(clickPrice, Digits));
                
                string patternName = "ABCD_Pattern_" + IntegerToString((long)GetTickCount());
                DrawABCDPattern(patternName, g_abcdTimeA, g_abcdPriceA, g_abcdTimeB, g_abcdPriceB, g_abcdTimeC, g_abcdPriceC);
                
                ObjectDelete(0, "ABCD_Temp_A");
                ObjectDelete(0, "ABCD_Temp_B");
                ObjectDelete(0, "ABCD_Temp_C");
                ObjectDelete(0, "ABCD_Temp_Line_AB");
                ObjectDelete(0, "ABCD_Temp_Line_BC");
                
                g_abcdDrawing = false;
                g_abcdPointCount = 0;
                ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
                ChartRedraw();
                Print("✅ AB=CD pattern created: ", patternName);
            }
        }
        else if(!leftButtonDown && s_lastLeftButtonState) {
            // Left button released
            s_lastLeftButtonState = false;
        }
        
        return;
    }
    
    // Handle left-click to place points
    if(id == CHARTEVENT_CLICK && g_abcdDrawing) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("🔍 CHARTEVENT_CLICK received | lparam=", lparam, " dparam=", dparam, " sparam=", sparam, " | g_abcdPointCount=", g_abcdPointCount);
        #endif
        
        uint currentTime = GetTickCount();
        if(currentTime - g_abcdLastClickTime < ABCD_DEBOUNCE_MS) {
            #ifdef ENABLE_DEBUG_LOGS
            Print("⏱️ Click debounced (too fast)");
            #endif
            return;
        }
        g_abcdLastClickTime = currentTime;
        
        double mx = (double)lparam;
        double my = (double)dparam;
        
        int subWindow;
        datetime clickTime;
        double clickPrice;
        if(!ChartXYToTimePrice(0, (int)mx, (int)my, subWindow, clickTime, clickPrice)) {
            #ifdef ENABLE_DEBUG_LOGS
            Print("❌ ChartXYToTimePrice failed | mx=", mx, " my=", my);
            #endif
            return;
        }
        
        #ifdef ENABLE_DEBUG_LOGS
        Print("✅ ChartXYToTimePrice success | time=", TimeToString(clickTime), " price=", DoubleToString(clickPrice, Digits));
        #endif
        
        if(g_abcdPointCount == 0) {
            g_abcdTimeA = clickTime;
            g_abcdPriceA = clickPrice;
            g_abcdPointCount = 1;
            
            ObjectCreate(0, "ABCD_Temp_A", OBJ_TEXT, 0, clickTime, clickPrice);
            ObjectSetString(0, "ABCD_Temp_A", OBJPROP_TEXT, "A");
            ObjectSetInteger(0, "ABCD_Temp_A", OBJPROP_COLOR, clrYellow);
            ObjectSetInteger(0, "ABCD_Temp_A", OBJPROP_FONTSIZE, 10);
            ChartRedraw();
            Print("✓ Point A placed at ", TimeToString(clickTime), " price ", DoubleToString(clickPrice, Digits));
        }
        else if(g_abcdPointCount == 1) {
            g_abcdTimeB = clickTime;
            g_abcdPriceB = clickPrice;
            g_abcdPointCount = 2;
            
            ObjectCreate(0, "ABCD_Temp_B", OBJ_TEXT, 0, clickTime, clickPrice);
            ObjectSetString(0, "ABCD_Temp_B", OBJPROP_TEXT, "B");
            ObjectSetInteger(0, "ABCD_Temp_B", OBJPROP_COLOR, clrYellow);
            ObjectSetInteger(0, "ABCD_Temp_B", OBJPROP_FONTSIZE, 10);
            
            ObjectCreate(0, "ABCD_Temp_Line_AB", OBJ_TREND, 0, g_abcdTimeA, g_abcdPriceA, g_abcdTimeB, g_abcdPriceB);
            ObjectSetInteger(0, "ABCD_Temp_Line_AB", OBJPROP_COLOR, clrYellow);
            ObjectSetInteger(0, "ABCD_Temp_Line_AB", OBJPROP_STYLE, STYLE_DOT);
            ObjectSetInteger(0, "ABCD_Temp_Line_AB", OBJPROP_RAY_RIGHT, false);
            ChartRedraw();
            Print("✓ Point B placed at ", TimeToString(clickTime), " price ", DoubleToString(clickPrice, Digits));
        }
        else if(g_abcdPointCount == 2) {
            g_abcdTimeC = clickTime;
            g_abcdPriceC = clickPrice;
            
            Print("✓ Point C placed at ", TimeToString(clickTime), " price ", DoubleToString(clickPrice, Digits));
            
            string patternName = "ABCD_Pattern_" + IntegerToString((long)GetTickCount());
            DrawABCDPattern(patternName, g_abcdTimeA, g_abcdPriceA, g_abcdTimeB, g_abcdPriceB, g_abcdTimeC, g_abcdPriceC);
            
            // Set as active pattern
            SetActiveABCDPattern(patternName);
            
            ObjectDelete(0, "ABCD_Temp_A");
            ObjectDelete(0, "ABCD_Temp_B");
            ObjectDelete(0, "ABCD_Temp_C");
            ObjectDelete(0, "ABCD_Temp_Line_AB");
            ObjectDelete(0, "ABCD_Temp_Line_BC");
            
            g_abcdDrawing = false;
            g_abcdPointCount = 0;
            ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
            ChartRedraw();
            Print("✅ AB=CD pattern created: ", patternName);
        }
    }
    
    // Handle drag events for A, B, C points with smart magnet effect
    // مدیریت کشیدن نقاط A، B، C با افکت مگنت هوشمند
    if(id == CHARTEVENT_OBJECT_DRAG) {
        if(StringFind(sparam, "ABCD_Pattern_") == 0 && StringFind(sparam, "_Point_") > 0) {
            // Extract pattern name and point
            int pointPos = StringFind(sparam, "_Point_");
            string baseName = StringSubstr(sparam, 0, pointPos);
            string pointName = StringSubstr(sparam, pointPos + 7);
            
            // Only A, B, C are draggable
            if(pointName != "A" && pointName != "B" && pointName != "C") return;
            
            // CRITICAL: Set this pattern as active when user drags it
            // وقتی کاربر drag میکنه، این پترن رو فعال کن
            SetActiveABCDPattern(baseName);
            
            // SMART MAGNET: Snap to nearest candle high/low with threshold
            // مگنت هوشمند: چسبیدن به high/low نزدیک با آستانه
            string draggedPoint = baseName + "_Point_" + pointName;
            datetime newTime = (datetime)ObjectGetInteger(0, draggedPoint, OBJPROP_TIME, 0);
            double newPrice = ObjectGetDouble(0, draggedPoint, OBJPROP_PRICE, 0);
            
            int barIndex = iBarShift(NULL, 0, newTime);
            if(barIndex >= 0) {
                double high = iHigh(NULL, 0, barIndex);
                double low = iLow(NULL, 0, barIndex);
                double open = iOpen(NULL, 0, barIndex);
                double close = iClose(NULL, 0, barIndex);
                
                // Calculate distances in pips
                double pipSize = (Digits == 5 || Digits == 3) ? Point * 10 : Point;
                double distToHigh = MathAbs(newPrice - high) / pipSize;
                double distToLow = MathAbs(newPrice - low) / pipSize;
                double distToOpen = MathAbs(newPrice - open) / pipSize;
                double distToClose = MathAbs(newPrice - close) / pipSize;
                
                // THRESHOLD: Only snap if within 5 pips (industry standard)
                // آستانه: فقط اگر فاصله کمتر از 5 پیپ باشه snap میشه
                double snapThreshold = 5.0;
                
                // Find closest level within threshold
                double minDist = MathMin(MathMin(distToHigh, distToLow), MathMin(distToOpen, distToClose));
                
                if(minDist <= snapThreshold) {
                    // PRIORITY: High/Low > Open/Close (more significant levels)
                    // اولویت: High/Low > Open/Close (سطوح مهم‌تر)
                    if(minDist == distToHigh) {
                        newPrice = high;
                        #ifdef ENABLE_DEBUG_LOGS
                        Print("🧲 Snapped to HIGH (", DoubleToString(minDist, 1), " pips)");
                        #endif
                    } else if(minDist == distToLow) {
                        newPrice = low;
                        #ifdef ENABLE_DEBUG_LOGS
                        Print("🧲 Snapped to LOW (", DoubleToString(minDist, 1), " pips)");
                        #endif
                    } else if(minDist == distToClose) {
                        newPrice = close;
                        #ifdef ENABLE_DEBUG_LOGS
                        Print("🧲 Snapped to CLOSE (", DoubleToString(minDist, 1), " pips)");
                        #endif
                    } else if(minDist == distToOpen) {
                        newPrice = open;
                        #ifdef ENABLE_DEBUG_LOGS
                        Print("🧲 Snapped to OPEN (", DoubleToString(minDist, 1), " pips)");
                        #endif
                    }
                    
                    // Update point with snapped price
                    ObjectSetDouble(0, draggedPoint, OBJPROP_PRICE, newPrice);
                }
                // else: No snap - user has precise control beyond threshold
            }
            
            // Get updated positions
            string lineAB = baseName + "_Line_AB";
            string lineBC = baseName + "_Line_BC";
            
            if(ObjectFind(0, lineAB) < 0 || ObjectFind(0, lineBC) < 0) return;
            
            datetime tA = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 0);
            double pA = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 0);
            
            // Validate after each ObjectGet (CRITICAL FIX: prevent crash)
            if(ObjectFind(0, lineAB) < 0) return;
            
            datetime tB = (datetime)ObjectGetInteger(0, lineAB, OBJPROP_TIME, 1);
            double pB = ObjectGetDouble(0, lineAB, OBJPROP_PRICE, 1);
            
            if(ObjectFind(0, lineBC) < 0) return;
            
            datetime tC = (datetime)ObjectGetInteger(0, lineBC, OBJPROP_TIME, 1);
            double pC = ObjectGetDouble(0, lineBC, OBJPROP_PRICE, 1);
            
            // Update point position from drag
            if(pointName == "A") {
                tA = newTime;
                pA = newPrice;
            } else if(pointName == "B") {
                tB = newTime;
                pB = newPrice;
            } else if(pointName == "C") {
                tC = newTime;
                pC = newPrice;
            }
            
            // Redraw pattern with updated points (includes wave analysis)
            DrawABCDPattern(baseName, tA, pA, tB, pB, tC, pC);
        }
    }
    
    // Handle pattern deletion (only when main objects are deleted, not drag points)
    // Handle pattern deletion (only when main objects are deleted, not drag points)
    // مدیریت حذف پترن (فقط وقتی اشیاء اصلی حذف شدن، نه نقاط قابل کشیدن)
    if(id == CHARTEVENT_OBJECT_DELETE) {
        // Only cleanup if a main object (Line_AB, Line_BC, or Target) is deleted
        // NOT when invisible drag points are clicked/moved
        if(StringFind(sparam, "ABCD_Pattern_") == 0 && 
           (StringFind(sparam, "_Line_AB") > 0 || 
            StringFind(sparam, "_Line_BC") > 0 || 
            StringFind(sparam, "_Target_") > 0)) {
            
            // Extract base name from deleted object
            string baseName = sparam;
            
            // CRITICAL FIX: Safe string parsing
            int linePos = StringFind(baseName, "_Line_");
            int targetPos = StringFind(baseName, "_Target_");
            
            if(linePos > 0) {
                baseName = StringSubstr(baseName, 0, linePos);
            } else if(targetPos > 0) {
                baseName = StringSubstr(baseName, 0, targetPos);
            }
            
            #ifdef ENABLE_DEBUG_LOGS
            Print("🗑️ Deleting AB=CD pattern: ", baseName);
            #endif
            
            // COMPREHENSIVE CLEANUP: Delete ALL related objects
            // پاکسازی جامع: حذف همه اشیاء وابسته
            
            // 1. Delete drag points (A, B, C) and labels
            string pointNames[3] = {"A", "B", "C"};
            for(int i = 0; i < 3; i++) {
                ObjectDelete(0, baseName + "_Point_" + pointNames[i]);
                ObjectDelete(0, baseName + "_Label_" + pointNames[i]);
            }
            
            // 2. Delete lines
            ObjectDelete(0, baseName + "_Line_AB");
            ObjectDelete(0, baseName + "_Line_BC");
            
            // 3. Delete info label
            ObjectDelete(0, baseName + "_Info");
            
            // 4. Delete all target levels and zones
            for(int i = 1; i <= 4; i++) {
                ObjectDelete(0, baseName + "_Target_" + IntegerToString(i));
                ObjectDelete(0, baseName + "_ZoneUpper_" + IntegerToString(i));
                ObjectDelete(0, baseName + "_ZoneLower_" + IntegerToString(i));
            }
            
            // 5. Clear active pattern if this was the active one
            // پاکسازی پترن فعال اگر این پترن فعال بود
            if(g_activeABCDPattern == baseName) {
                SetActiveABCDPattern("");
            }
            
            #ifdef ENABLE_DEBUG_LOGS
            Print("✅ Pattern cleanup complete: ", baseName);
            #endif
            
            ChartRedraw();
        }
    }
}

//+------------------------------------------------------------------+
//| Toggle TH3 Tool (V key)                                         |
//| فعال/غیرفعال کردن ابزار TH3 (کلید V)                            |
//+------------------------------------------------------------------+
void ToggleTH3Tool() {
    if(!inpEnableTH3Tool) return;
    
    if(inpTH3DrawingMode == TH3_MODE_ABCD) {
        // AB=CD mode: Start 3-point input
        if(!g_abcdDrawing) {
            g_abcdDrawing = true;
            g_abcdPointCount = 0;
            g_abcdLastClickTime = 0;
            ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
            Print("🎯 AB=CD Mode: Click 3 points (A, B, C). Right-click to cancel.");
        } else {
            // Cancel current drawing
            g_abcdDrawing = false;
            g_abcdPointCount = 0;
            ObjectDelete(0, "ABCD_Temp_A");
            ObjectDelete(0, "ABCD_Temp_B");
            ObjectDelete(0, "ABCD_Temp_C");
            ObjectDelete(0, "ABCD_Temp_Line_AB");
            ObjectDelete(0, "ABCD_Temp_Line_BC");
            ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, false);
            ChartRedraw();
            Print("✖️ AB=CD creation cancelled");
        }
    }
}

//+------------------------------------------------------------------+
//| Cycle TH3 Frequency (Keys 3 and 4)                              |
//| چرخش فرکانس TH3 (کلیدهای 3 و 4)                                 |
//+------------------------------------------------------------------+
void CycleTH3Frequency() {
    if(g_th3FrequencyIndex < 0 || g_th3FrequencyIndex >= TH3_FREQUENCY_COUNT) {
        g_th3FrequencyIndex = 16; // Reset to default (28.125% at index 16)
    }
    
    g_th3FrequencyIndex = (g_th3FrequencyIndex + 1) % TH3_FREQUENCY_COUNT;
    g_th3FrequencyOverride = TH3_TEST_FREQUENCIES[g_th3FrequencyIndex];
    
    UpdateAllTH3Objects();
    
    Print("🔄 TH3 Frequency: ", DoubleToString(g_th3FrequencyOverride, 3), "%");
}

void DecrementTH3Frequency() {
    if(g_th3FrequencyIndex < 0 || g_th3FrequencyIndex >= TH3_FREQUENCY_COUNT) {
        g_th3FrequencyIndex = 16; // Reset to default (28.125% at index 16)
    }
    
    g_th3FrequencyIndex = (g_th3FrequencyIndex - 1 + TH3_FREQUENCY_COUNT) % TH3_FREQUENCY_COUNT;
    g_th3FrequencyOverride = TH3_TEST_FREQUENCIES[g_th3FrequencyIndex];
    
    UpdateAllTH3Objects();
    
    Print("🔄 TH3 Frequency: ", DoubleToString(g_th3FrequencyOverride, 3), "%");
}
