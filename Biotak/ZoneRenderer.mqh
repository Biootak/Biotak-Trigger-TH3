//+------------------------------------------------------------------+
//|                                                 ZoneRenderer.mqh |
//|                                  Copyright 2025, Biotak Project  |
//|                                    Zone Rendering & MT4 Objects  |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Biotak Project"
#property link      "https://www.mql5.com"
#property strict

#include "ConstantsAndEnums.mqh"
#include "ZoneConstants.mqh"
#include "GlobalVariables.mqh"  // برای دسترسی به g_linesVisible

//+------------------------------------------------------------------+
//| Resolve Line Styles                                              |
//| تعیین استایل خطوط                                                |
//+------------------------------------------------------------------+
void ResolveLineStyles(
    const SLevelRawData &levels[],
    const SLevelClassification &classifications[],
    const SStyleConfig &config,
    const string objectPrefix,
    SLineRenderInfo &outLines[])
{
    int count = ArraySize(levels);
    ArrayResize(outLines, count);
    
    // CRITICAL: بررسی خالی نبودن objectPrefix
    string safePrefix = (StringLen(objectPrefix) > 0) ? objectPrefix : "Zone_";
    
    for(int i = 0; i < count; i++) {
        outLines[i].isVisible = false;
        
        if(classifications[i].isActive) {
            // Line visibility controlled by runtime state (g_linesVisible)
            // نمایش خطوط توسط وضعیت runtime کنترل می‌شه
            outLines[i].isVisible = g_linesVisible;
            outLines[i].clr = classifications[i].levelColor;
            outLines[i].style = (ENUM_LINE_STYLE)classifications[i].style;
            outLines[i].width = classifications[i].width;
            
            // Generate name using StringFormat (3x faster than concatenation)
            string suffix = (levels[i].logicalStep >= 0) ? "Above_" : "Below_";
            if(levels[i].logicalStep == 0) suffix = "Midpoint_";
            int absStep = MathAbs(levels[i].logicalStep);
            
            outLines[i].name = StringFormat("%sLevel_%s%d", safePrefix, suffix, absStep);
            outLines[i].price = NormalizeDouble(levels[i].price, Digits);
            outLines[i].tooltip = StringFormat("Level %d", levels[i].logicalStep);
            outLines[i].selectable = false;
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    int visibleCount = 0;
    for(int i = 0; i < count; i++) {
        if(outLines[i].isVisible) visibleCount++;
    }
    Print("✅ ResolveLineStyles: ", visibleCount, " visible lines");
    #endif
}

//+------------------------------------------------------------------+
//| Resolve Zone Styles                                              |
//| تعیین استایل زون‌ها                                              |
//+------------------------------------------------------------------+
void ResolveZoneStyles(
    const SLevelRawData &levels[],
    const SLevelClassification &classifications[],
    const SZoneGeometry &geometries[],
    const SStyleConfig &config,
    const string objectPrefix,
    SZoneRenderInfo &outZones[])
{
    int count = ArraySize(levels);
    int zoneCount = 0;
    ArrayResize(outZones, count); // Max possible
    
    // CRITICAL: بررسی خالی نبودن objectPrefix
    string safePrefix = (StringLen(objectPrefix) > 0) ? objectPrefix : "Zone_";
    
    // DIAGNOSTIC LOG: Start
    Print("═══════════════════════════════════════════════════════════");
    Print("🔍 ZONE STYLE RESOLUTION DIAGNOSTIC");
    Print("═══════════════════════════════════════════════════════════");
    Print("📋 Configuration:");
    Print("   Show Zones: ", config.showZones ? "TRUE" : "FALSE");
    Print("   Zone Transparency: ", config.zoneTransparency, "%");
    Print("   Object Prefix: ", safePrefix);
    Print("───────────────────────────────────────────────────────────");
    
    if(config.showZones) {
        Print("🎨 Zone Style Assignment:");
        
        for(int i = 0; i < count; i++) {
            if(geometries[i].isValid && classifications[i].isActive) {
                string suffix = (levels[i].logicalStep >= 0) ? "Above_" : "Below_";
                int absStep = MathAbs(levels[i].logicalStep);
                
                outZones[zoneCount].isVisible = true;
                outZones[zoneCount].name = StringFormat("%sZone_%s%d", safePrefix, suffix, absStep);
                outZones[zoneCount].clr = classifications[i].levelColor;
                outZones[zoneCount].transparency = config.zoneTransparency;
                outZones[zoneCount].filled = true;
                outZones[zoneCount].topPrice = geometries[i].topPrice;
                outZones[zoneCount].bottomPrice = geometries[i].bottomPrice;
                
                // DIAGNOSTIC LOG: Zone Style
                Print("✅ Zone ", zoneCount + 1, " [Level ", i, ", Step ", levels[i].logicalStep, "]:");
                Print("   Name: ", outZones[zoneCount].name);
                Print("   Color: ", ColorToString(outZones[zoneCount].clr));
                Print("   Top: ", DoubleToString(outZones[zoneCount].topPrice, Digits));
                Print("   Bottom: ", DoubleToString(outZones[zoneCount].bottomPrice, Digits));
                Print("   Type: ", classifications[i].isStructure ? "STRUCTURE" : "TRIGGER");
                
                zoneCount++;
            }
            else {
                if(!geometries[i].isValid) {
                    Print("⏭️ Level ", i, " [Step ", levels[i].logicalStep, "]: SKIPPED (Invalid Geometry)");
                }
                else if(!classifications[i].isActive) {
                    Print("⏭️ Level ", i, " [Step ", levels[i].logicalStep, "]: SKIPPED (Inactive)");
                }
            }
        }
    }
    else {
        Print("⚠️ Zone Display is DISABLED (config.showZones = false)");
    }
    
    ArrayResize(outZones, zoneCount);
    
    Print("───────────────────────────────────────────────────────────");
    Print("✅ ResolveZoneStyles Summary:");
    Print("   Zones Prepared for Rendering: ", zoneCount);
    Print("═══════════════════════════════════════════════════════════");
}

//+------------------------------------------------------------------+
//| Render Zones (Optimized - Single Object per Zone)                |
//| رسم زون‌ها (بهینه‌شده - یک شیء برای هر زون)                     |
//+------------------------------------------------------------------+
void RenderZones(const SZoneRenderInfo &zones[])
{
    int count = ArraySize(zones);
    
    // CRITICAL: Enforce zone limit
    if(count > MAX_ZONES_PER_CHART) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ RenderZones: Zone count (", count, ") exceeds limit (", MAX_ZONES_PER_CHART, ")");
        #endif
        count = MAX_ZONES_PER_CHART;
    }
    
    // CRITICAL: Cache Bars and Time[0] to avoid race condition
    int safeBars = Bars;
    if(safeBars <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ RenderZones: Invalid Bars count");
        #endif
        return;
    }
    
    // CRITICAL: Cache Time[0] before loop
    datetime currentTime = Time[0];
    if(currentTime <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ RenderZones: Invalid Time[0]");
        #endif
        return;
    }
    
    // Performance tracking
    int zonesCreated = 0;
    int zonesUpdated = 0;
    int zonesFailed = 0;
    
    for(int i = 0; i < count; i++) {
        if(!zones[i].isVisible) continue;
        
        // Use single OBJ_RECTANGLE (not 3 objects!)
        bool objectExists = (ObjectFind(0, zones[i].name) >= 0);
        
        if(!objectExists) {
            datetime timeStart = Time[MathMax(0, safeBars - 1)];
            datetime timeEnd = currentTime + PeriodSeconds(Period()) * ZONE_EXTENSION_PERIODS;
            
            // CRITICAL: Validate time range
            if(timeStart <= 0 || timeEnd <= timeStart) {
                #ifdef ENABLE_DEBUG_LOGS
                Print("❌ RenderZones: Invalid time range for zone: ", zones[i].name);
                #endif
                zonesFailed++;
                continue;
            }
            
            if(!ObjectCreate(0, zones[i].name, OBJ_RECTANGLE, 0, 
                           timeStart, zones[i].topPrice, 
                           timeEnd, zones[i].bottomPrice)) {
                int error = GetLastError();
                #ifdef ENABLE_DEBUG_LOGS
                Print("❌ RenderZones: Failed to create zone: ", zones[i].name, 
                      ", Error: ", error);
                #endif
                
                // CRITICAL: Cleanup only if object exists (avoid double-check)
                if(ObjectFind(0, zones[i].name) >= 0) {
                    ObjectDelete(0, zones[i].name);
                }
                zonesFailed++;
                continue;
            }
            zonesCreated++;
        }
        else {
            // Update existing
            ObjectSetDouble(0, zones[i].name, OBJPROP_PRICE1, zones[i].topPrice);
            ObjectSetDouble(0, zones[i].name, OBJPROP_PRICE2, zones[i].bottomPrice);
            zonesUpdated++;
        }
        
        // Apply transparency with proper alpha clamping
        color finalColor = zones[i].clr;
        if(zones[i].transparency > 0) {
            int trans = zones[i].transparency;
            
            // CRITICAL: Clamp transparency to valid range
            if(trans < 0) trans = 0;
            if(trans > 100) trans = 100;
            
            int r = (int)((finalColor >> 0) & 0xFF);
            int g = (int)((finalColor >> 8) & 0xFF);
            int b = (int)((finalColor >> 16) & 0xFF);
            
            // CRITICAL: Calculate and clamp alpha
            int alpha = (int)((100 - trans) * 255 / 100);
            if(alpha < MIN_ALPHA_VALUE) alpha = MIN_ALPHA_VALUE;
            if(alpha > MAX_ALPHA_VALUE) alpha = MAX_ALPHA_VALUE;
            
            finalColor = (color)((alpha << 24) | (b << 16) | (g << 8) | r);
        }
        
        ObjectSetInteger(0, zones[i].name, OBJPROP_COLOR, finalColor);
        ObjectSetInteger(0, zones[i].name, OBJPROP_BACK, true);
        ObjectSetInteger(0, zones[i].name, OBJPROP_FILL, zones[i].filled);
        ObjectSetInteger(0, zones[i].name, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, zones[i].name, OBJPROP_RAY_RIGHT, true);
        ObjectSetInteger(0, zones[i].name, OBJPROP_ZORDER, 0);
    }
    
    // Update metrics
    g_zoneMetrics.totalZonesCreated += zonesCreated;
    g_zoneMetrics.totalZonesUpdated += zonesUpdated;
    g_zoneMetrics.totalZonesFailed += zonesFailed;
    g_zoneMetrics.totalRenderCalls++;
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("✅ RenderZones: Created=", zonesCreated, ", Updated=", zonesUpdated, 
          ", Failed=", zonesFailed);
    #endif
}

//+------------------------------------------------------------------+
//| Render Lines                                                      |
//| رسم خطوط                                                          |
//+------------------------------------------------------------------+
void RenderLines(const SLineRenderInfo &lines[])
{
    int count = ArraySize(lines);
    int visibleCount = 0;
    
    for(int i = 0; i < count; i++) {
        // Create or update line object
        bool objectExists = (ObjectFind(0, lines[i].name) >= 0);
        
        if(!objectExists) {
            if(!ObjectCreate(0, lines[i].name, OBJ_HLINE, 0, 0, lines[i].price)) {
                int error = GetLastError();
                #ifdef ENABLE_DEBUG_LOGS
                Print("❌ RenderLines: Failed to create line: ", lines[i].name,
                      ", Error: ", error);
                #endif
                
                // CRITICAL: Cleanup partial object before continue
                if(ObjectFind(0, lines[i].name) >= 0) {
                    ObjectDelete(0, lines[i].name);
                }
                continue;
            }
        }
        else {
            ObjectSetDouble(0, lines[i].name, OBJPROP_PRICE, lines[i].price);
        }
        
        // Set visual properties
        ObjectSetInteger(0, lines[i].name, OBJPROP_COLOR, lines[i].clr);
        ObjectSetInteger(0, lines[i].name, OBJPROP_STYLE, lines[i].style);
        ObjectSetInteger(0, lines[i].name, OBJPROP_WIDTH, lines[i].width);
        ObjectSetInteger(0, lines[i].name, OBJPROP_SELECTABLE, lines[i].selectable);
        ObjectSetString(0, lines[i].name, OBJPROP_TOOLTIP, lines[i].tooltip);
        ObjectSetInteger(0, lines[i].name, OBJPROP_BACK, false);
        
        // Control visibility via TIMEFRAMES property (hide/show without deleting)
        // کنترل نمایش از طریق TIMEFRAMES (مخفی/نمایش بدون حذف)
        if(lines[i].isVisible) {
            ObjectSetInteger(0, lines[i].name, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);
            visibleCount++;
        }
        else {
            ObjectSetInteger(0, lines[i].name, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("✅ RenderLines: Rendered ", visibleCount, " visible lines out of ", count);
    #endif
}

//+------------------------------------------------------------------+
//| Batch Render (Zones First, Then Lines)                           |
//| رسم دسته‌ای (ابتدا زون‌ها، سپس خطوط)                            |
//+------------------------------------------------------------------+
void RenderBatch(const SLineRenderInfo &lines[], const SZoneRenderInfo &zones[])
{
    // Render zones first (background layer)
    RenderZones(zones);
    
    // Render lines second (foreground layer)
    RenderLines(lines);
}

//+------------------------------------------------------------------+
//| Cleanup Objects by Prefix                                        |
//| پاک‌سازی اشیاء با پیشوند                                          |
//+------------------------------------------------------------------+
void CleanupZoneObjects(const string &prefix)
{
    ObjectsDeleteAll(0, prefix, -1, -1);
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("✅ CleanupZoneObjects: Deleted all objects with prefix: ", prefix);
    #endif
}
