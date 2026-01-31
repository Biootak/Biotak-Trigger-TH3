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
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    int activeCount = 0;
    for(int i = 0; i < count; i++) {
        if(outClassifications[i].isActive) activeCount++;
    }
    Print("✅ ClassifyLevels: ", activeCount, " active levels out of ", count);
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
    
    // Find Midpoint and Initialize Trackers
    double lastActivePriceAbove = -1;
    double lastActivePriceBelow = -1;
    bool midpointFound = false;
    
    for(int i = 0; i < count; i++) {
        if(levels[i].logicalStep == 0) {
            lastActivePriceAbove = levels[i].price;
            lastActivePriceBelow = levels[i].price;
            midpointFound = true;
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
    
    for(int i = 0; i < count; i++) {
        outGeometries[i].isValid = false;
        outGeometries[i].linkedLevelIndex = i;
        
        // Skip if level is not active
        if(!classifications[i].isActive) continue;
        
        // Skip midpoint (no zone for midpoint itself)
        if(levels[i].logicalStep == 0) continue;
        
        // Determine Previous Price
        double prevPrice = 0;
        bool canCalculate = false;
        
        if(levels[i].logicalStep > 0) {
            // Above midpoint
            if(lastActivePriceAbove > 0) {  // FIXED: بررسی > 0 به جای != -1
                prevPrice = lastActivePriceAbove;
                canCalculate = true;
            }
            lastActivePriceAbove = levels[i].price;
        }
        else {
            // Below midpoint
            if(lastActivePriceBelow > 0) {  // FIXED: بررسی > 0 به جای != -1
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
            }
            else {
                #ifdef ENABLE_DEBUG_LOGS
                Print("⚠️ CalculateZoneGeometries: Invalid geometry at index ", i, 
                      ": ", validation.errorMessage);
                #endif
            }
        }
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("✅ CalculateZoneGeometries: ", validZoneCount, " valid zones calculated");
    #endif
}
