//+------------------------------------------------------------------+
//|                                               ZoneCalculator.mqh |
//|                                  Copyright 2025, Biotak Project  |
//|                                Zone Geometry Calculations         |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Biotak Project"
#property link      "https://www.mql5.com"
#property strict

#include "ConstantsAndEnums.mqh"
#include "ZoneValidator.mqh"

//+------------------------------------------------------------------+
//| Helper: Check if Structure Level                                 |
//| کمک: بررسی سطح ساختاری                                           |
//+------------------------------------------------------------------+
bool IsStructureLevel(int step, int baseMult)
{
    if(baseMult <= 1) return true;
    return (step % baseMult == 0);
}

//+------------------------------------------------------------------+
//| Classify Levels (Active/Inactive, Structure/Trigger)            |
//| طبقه‌بندی سطوح (فعال/غیرفعال، ساختار/تریگر)                      |
//+------------------------------------------------------------------+
void ClassifyLevels(
    const SLevelRawData &levels[],
    const SStyleConfig &config,
    SLevelClassification &outClassifications[])
{
    int count = ArraySize(levels);
    ArrayResize(outClassifications, count);
    
    // DIAGNOSTIC LOG: Configuration State
    Print("═══════════════════════════════════════════════════════════");
    Print("🔍 ZONE CLASSIFICATION DIAGNOSTIC");
    Print("═══════════════════════════════════════════════════════════");
    Print("📋 Config State:");
    Print("   showStructure: ", config.showStructure ? "TRUE" : "FALSE");
    Print("   showTrigger: ", config.showTrigger ? "TRUE" : "FALSE");
    Print("   baseMultiplier: ", config.baseMultiplier);
    Print("   structColorL1: ", ColorToString(config.structColorL1));
    Print("   triggerColor: ", ColorToString(config.triggerColor));
    Print("───────────────────────────────────────────────────────────");
    
    for(int i = 0; i < count; i++) {
        // Determine if Structure Level
        bool isStructure = (levels[i].logicalStep == 0) || 
                          IsStructureLevel(levels[i].logicalStep, config.baseMultiplier);
        
        outClassifications[i].isStructure = isStructure;
        
        // Determine if Active (should be included in calculations)
        bool isActive = false;
        color levelColor = clrNONE;
        int style = STYLE_SOLID;
        int width = 1;
        
        if(config.showStructure && isStructure) {
            isActive = true;
            levelColor = config.structColorL1;
            style = config.structStyleL1;
            width = config.structWidthL1;
        }
        else if(config.showTrigger && !isStructure) {
            isActive = true;
            levelColor = config.triggerColor;
            style = config.triggerStyle;
            width = config.triggerWidth;
        }
        
        outClassifications[i].isActive = isActive;
        outClassifications[i].levelColor = levelColor;
        outClassifications[i].style = style;
        outClassifications[i].width = width;
        
        // DIAGNOSTIC LOG: Per-Level Classification
        if(isActive) {
            Print("📍 Level ", i, " [Step ", levels[i].logicalStep, "]:");
            Print("   Price: ", DoubleToString(levels[i].price, Digits));
            Print("   Type: ", isStructure ? "STRUCTURE" : "TRIGGER");
            Print("   Color: ", ColorToString(levelColor));
            Print("   Active: ", isActive ? "YES" : "NO");
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    int activeCount = 0;
    int structureCount = 0;
    int triggerCount = 0;
    for(int i = 0; i < count; i++) {
        if(outClassifications[i].isActive) {
            activeCount++;
            if(outClassifications[i].isStructure) structureCount++;
            else triggerCount++;
        }
    }
    Print("───────────────────────────────────────────────────────────");
    Print("✅ ClassifyLevels Summary:");
    Print("   Total Levels: ", count);
    Print("   Active Levels: ", activeCount);
    Print("   Structure Levels: ", structureCount);
    Print("   Trigger Levels: ", triggerCount);
    Print("═══════════════════════════════════════════════════════════");
    #endif
}

//+------------------------------------------------------------------+
//| Calculate Zone Geometries                                        |
//| محاسبه هندسه زون‌ها                                              |
//+------------------------------------------------------------------+
void CalculateZoneGeometries(
    const SLevelRawData &levels[],
    const SLevelClassification &classifications[],
    double zoneHeight,
    SZoneGeometry &outGeometries[])
{
    int count = ArraySize(levels);
    int classCount = ArraySize(classifications);
    
    // CRITICAL: Array size validation
    if(classCount != count) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ CalculateZoneGeometries: Array size mismatch - levels=", count, 
              ", classifications=", classCount);
        #endif
        ArrayResize(outGeometries, 0);
        return;
    }
    
    ArrayResize(outGeometries, count);
    
    // DIAGNOSTIC LOG: Start
    Print("═══════════════════════════════════════════════════════════");
    Print("🔍 ZONE GEOMETRY CALCULATION DIAGNOSTIC");
    Print("═══════════════════════════════════════════════════════════");
    Print("📋 Input Parameters:");
    Print("   Total Levels: ", count);
    Print("   Zone Height: ", DoubleToString(zoneHeight, Digits));
    Print("───────────────────────────────────────────────────────────");
    
    // Find Midpoint and Initialize Trackers
    double lastActivePriceAbove = -1;
    double lastActivePriceBelow = -1;
    bool midpointFound = false;
    
    for(int i = 0; i < count; i++) {
        if(levels[i].logicalStep == 0) {
            lastActivePriceAbove = levels[i].price;
            lastActivePriceBelow = levels[i].price;
            midpointFound = true;
            Print("📍 Midpoint Found at Index ", i, ": ", DoubleToString(levels[i].price, Digits));
            break;
        }
    }
    
    // CRITICAL: بررسی وجود midpoint
    if(!midpointFound) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ CalculateZoneGeometries: Midpoint not found in levels array");
        #endif
        ArrayResize(outGeometries, 0);
        return;
    }
    
    // Calculate Zone Geometries
    int validZoneCount = 0;
    
    Print("───────────────────────────────────────────────────────────");
    Print("🎨 Zone Calculation Process:");
    
    for(int i = 0; i < count; i++) {
        outGeometries[i].isValid = false;
        outGeometries[i].linkedLevelIndex = i;
        
        // Skip if level is not active
        if(!classifications[i].isActive) {
            Print("⏭️ Level ", i, " [Step ", levels[i].logicalStep, "]: SKIPPED (Inactive)");
            continue;
        }
        
        // Skip midpoint (no zone for midpoint itself)
        if(levels[i].logicalStep == 0) {
            Print("⏭️ Level ", i, " [Step 0]: SKIPPED (Midpoint - no zone)");
            continue;
        }
        
        // Determine Previous Price
        double prevPrice = 0;
        bool canCalculate = false;
        
        if(levels[i].logicalStep > 0) {
            // Above midpoint
            if(lastActivePriceAbove > 0) {
                prevPrice = lastActivePriceAbove;
                canCalculate = true;
            }
            lastActivePriceAbove = levels[i].price;
        }
        else {
            // Below midpoint
            if(lastActivePriceBelow > 0) {
                prevPrice = lastActivePriceBelow;
                canCalculate = true;
            }
            lastActivePriceBelow = levels[i].price;
        }
        
        // Calculate Zone Boundaries
        if(canCalculate) {
            // Validate geometry before calculating
            SZoneValidationResult validation = 
                ValidateZoneGeometry(prevPrice, levels[i].price, zoneHeight);
            
            if(validation.isValid) {
                double midPoint = (prevPrice + levels[i].price) / 2.0;
                double topPrice = midPoint + zoneHeight;
                double bottomPrice = midPoint - zoneHeight;
                
                outGeometries[i].isValid = true;
                outGeometries[i].topPrice = NormalizeDouble(topPrice, Digits);
                outGeometries[i].bottomPrice = NormalizeDouble(bottomPrice, Digits);
                outGeometries[i].midPoint = NormalizeDouble(midPoint, Digits);
                validZoneCount++;
                
                // DIAGNOSTIC LOG: Zone Created
                Print("✅ Zone ", validZoneCount, " [Level ", i, ", Step ", levels[i].logicalStep, "]:");
                Print("   Between: ", DoubleToString(prevPrice, Digits), " → ", DoubleToString(levels[i].price, Digits));
                Print("   Zone Top: ", DoubleToString(topPrice, Digits));
                Print("   Zone Mid: ", DoubleToString(midPoint, Digits));
                Print("   Zone Bottom: ", DoubleToString(bottomPrice, Digits));
                Print("   Color: ", ColorToString(classifications[i].levelColor));
            }
            else {
                Print("❌ Level ", i, " [Step ", levels[i].logicalStep, "]: Invalid Geometry - ", validation.errorMessage);
            }
        }
        else {
            Print("⏭️ Level ", i, " [Step ", levels[i].logicalStep, "]: Cannot Calculate (No Previous Price)");
        }
    }
    
    Print("───────────────────────────────────────────────────────────");
    Print("✅ CalculateZoneGeometries Summary:");
    Print("   Valid Zones Created: ", validZoneCount);
    Print("═══════════════════════════════════════════════════════════");
}
