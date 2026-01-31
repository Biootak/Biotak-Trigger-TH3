//+------------------------------------------------------------------+
//|                                              DrawingPipeline.mqh |
//|                                  Copyright 2025, Biotak Project  |
//|                                          Pipeline Architecture   |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Biotak Project"
#property link      "https://www.mql5.com"
#property strict

// Include definitions
#include "ConstantsAndEnums.mqh"
#include "ObjectFunctions.mqh" // For Object creation helpers

//+------------------------------------------------------------------+
//| CLASS: CDrawingPipeline                                          |
//| Purpose: Implements the Separation of Concerns pattern           |
//| 1. Calculation (Math)                                            |
//| 2. Style Resolution (Logic)                                      |
//| 3. Rendering (MT4 Objects)                                       |
//+------------------------------------------------------------------+
class CDrawingPipeline
{
public:
    // ======================================================================
    // LAYER 1: CALCULATORS (Math Only)
    // ======================================================================
    
    // Calculate Linear Levels (Standard, E, TP, M-Equal)
    // Added safety limits for high/low prices
    static void CalculateLinearLevels(double startPrice, double stepSize, 
                                     int countAbove, int countBelow, 
                                     double maxPriceLimit, double minPriceLimit,
                                     bool ignoreLimits,
                                     SLevelRawData &outLevels[])
    {
        // Estimate max size to avoid frequent resizing
        int estimatedSize = countAbove + countBelow + 1;
        ArrayResize(outLevels, estimatedSize);
        
        int validCount = 0;
        
        // 1. Midpoint (Always included)
        outLevels[validCount].price = startPrice;
        outLevels[validCount].logicalStep = 0;
        outLevels[validCount].stepTypeIndex = 0;
        validCount++;
        
        // 2. Above (Ascending)
        for(int i = 1; i <= countAbove; i++) {
            double price = startPrice + (i * stepSize);
            
            // Safety Check: Stop if out of bounds (unless custom mode)
            if(!ignoreLimits && maxPriceLimit > 0 && price > maxPriceLimit) break;
            
            outLevels[validCount].price = price;
            outLevels[validCount].logicalStep = i;
            outLevels[validCount].stepTypeIndex = 0;
            validCount++;
        }
        
        // 3. Below (Descending)
        for(int i = 1; i <= countBelow; i++) {
            double price = startPrice - (i * stepSize);
            
            // Safety Check: Stop if out of bounds
            if(!ignoreLimits && minPriceLimit > 0 && price < minPriceLimit) break;
            
            outLevels[validCount].price = price;
            outLevels[validCount].logicalStep = -i;
            outLevels[validCount].stepTypeIndex = 0;
            validCount++;
        }
        
        // Resize to actual count
        ArrayResize(outLevels, validCount);
    }
    
    // ======================================================================
    // LAYER 2: STYLE RESOLVER (Business Logic)
    // ======================================================================
    
    // Improved Resolve for Linear Levels with CORRECT Zone Logic
    static void ResolveStylesLinear(const SLevelRawData &levels[], 
                                   double stepSize,
                                   const SStyleConfig &config,
                                   const string objectPrefix,
                                   SLineRenderInfo &outLines[],
                                   SZoneRenderInfo &outZones[])
    {
        int count = ArraySize(levels);
        ArrayResize(outLines, count);
        ArrayResize(outZones, count); 
        
        // Calculate Zone Height (fixed based on step size)
        double zoneHeight = (stepSize / 2.0) * config.zoneHeightPercent;
        
        int zoneCount = 0;
        
        // Track last visible levels for correct zone placement
        // Initialize with Midpoint (which is usually index 0, but let's find it)
        double lastVisiblePriceAbove = -1;
        double lastVisiblePriceBelow = -1;
        
        // Find midpoint price first (logicalStep == 0)
        for(int i=0; i<count; i++) {
            if(levels[i].logicalStep == 0) {
                lastVisiblePriceAbove = levels[i].price;
                lastVisiblePriceBelow = levels[i].price;
                break;
            }
        }
        
        for(int i=0; i<count; i++) {
            // --- Line Logic ---
            outLines[i].isVisible = false;
            
            // Determine if it is a structure level
            bool isStructure = (levels[i].logicalStep == 0) || IsStructureLevel(levels[i].logicalStep, config.baseMultiplier);
            
            // Track if this level is active (would be drawn if lines were enabled)
            bool isLevelActive = false;

            // Priority Logic
            if(config.showStructure && isStructure) {
                isLevelActive = true;
                outLines[i].clr = config.structColorL1; 
                outLines[i].style = config.structStyleL1;
                outLines[i].width = config.structWidthL1;
            }
            else if(config.showTrigger) {
                isLevelActive = true;
                outLines[i].clr = config.triggerColor;
                outLines[i].style = config.triggerStyle;
                outLines[i].width = config.triggerWidth;
            }
            
            // If level is active, prepare it and check for zones
            if(isLevelActive) {
                // Apply Global Visibility Switch
                outLines[i].isVisible = config.globalShowLines;
                // Configure Line Object
                string suffix = (levels[i].logicalStep >= 0) ? "Above_" : "Below_";
                if(levels[i].logicalStep == 0) suffix = "Midpoint_"; // Special case
                
                int absStep = MathAbs(levels[i].logicalStep);
                
                outLines[i].name = objectPrefix + "Level_" + suffix + IntegerToString(absStep);
                outLines[i].price = levels[i].price;
                outLines[i].tooltip = "Level " + IntegerToString(levels[i].logicalStep);
                outLines[i].selectable = false;
                
                // --- Zone Logic ---
                // Zone is drawn between LAST VISIBLE level and CURRENT level
                if(config.showZones && levels[i].logicalStep != 0) {
                    double prevPrice = 0;
                    bool canDrawZone = false;
                    
                    if(levels[i].logicalStep > 0) {
                        // Above Loop
                        if(lastVisiblePriceAbove != -1) {
                            prevPrice = lastVisiblePriceAbove;
                            canDrawZone = true;
                        }
                        // Update last visible for NEXT iteration
                        lastVisiblePriceAbove = levels[i].price;
                    } 
                    else {
                        // Below Loop
                        if(lastVisiblePriceBelow != -1) {
                            prevPrice = lastVisiblePriceBelow;
                            canDrawZone = true;
                        }
                        // Update last visible for NEXT iteration
                        lastVisiblePriceBelow = levels[i].price;
                    }
                    
                    if(canDrawZone) {
                        // Calculate Zone Geometry (Centered between prev and current)
                        // Logic matches CreateGenericMidZone
                        double midPoint = (prevPrice + levels[i].price) / 2.0;
                        double topPrice = midPoint + zoneHeight;
                        double bottomPrice = midPoint - zoneHeight;
                        
                        SZoneRenderInfo zone;
                        zone.isVisible = true;
                        zone.name = objectPrefix + "Zone_" + suffix + IntegerToString(absStep);
                        
                        // Zone Color Logic (Inherit from current level)
                        zone.clr = outLines[i].clr; 
                        zone.transparency = config.zoneTransparency;
                        zone.filled = true;
                        zone.topPrice = topPrice;
                        zone.bottomPrice = bottomPrice;
                        
                        outZones[zoneCount++] = zone;
                    }
                }
            }
        }
        
        // Resize zones array to actual count
        ArrayResize(outZones, zoneCount);
    }
    
    // Helper: Check structure level
    static bool IsStructureLevel(int step, int baseMult) {
        if(baseMult <= 1) return true;
        return (step % baseMult == 0);
    }
    
    // ======================================================================
    // LAYER 3: RENDERER (MT4 Commands)
    // ======================================================================
    
    static void RenderBatch(const SLineRenderInfo &lines[], const SZoneRenderInfo &zones[])
    {
        // 1. Render Zones first (Background)
        for(int i=0; i<ArraySize(zones); i++) {
            if(!zones[i].isVisible) continue;
            
            if(ObjectFind(0, zones[i].name) < 0) {
                ObjectCreate(0, zones[i].name, OBJ_RECTANGLE, 0, 0, zones[i].topPrice, 0, zones[i].bottomPrice);
            }
            else {
                ObjectSetDouble(0, zones[i].name, OBJPROP_PRICE1, zones[i].topPrice);
                ObjectSetDouble(0, zones[i].name, OBJPROP_PRICE2, zones[i].bottomPrice);
            }
            
            ObjectSetInteger(0, zones[i].name, OBJPROP_COLOR, zones[i].clr);
            ObjectSetInteger(0, zones[i].name, OBJPROP_BACK, true);
            ObjectSetInteger(0, zones[i].name, OBJPROP_SELECTABLE, false);
            // Simulate transparency with color if needed, or rely on user settings
        }
        
        // 2. Render Lines (Foreground)
        for(int i=0; i<ArraySize(lines); i++) {
            if(!lines[i].isVisible) {
                // Delete if exists but hidden
                if(ObjectFind(0, lines[i].name) >= 0) ObjectDelete(0, lines[i].name);
                continue;
            }
            
            if(ObjectFind(0, lines[i].name) < 0) {
                ObjectCreate(0, lines[i].name, OBJ_HLINE, 0, 0, lines[i].price);
            }
            else {
                ObjectSetDouble(0, lines[i].name, OBJPROP_PRICE, lines[i].price);
            }
            
            ObjectSetInteger(0, lines[i].name, OBJPROP_COLOR, lines[i].clr);
            ObjectSetInteger(0, lines[i].name, OBJPROP_STYLE, lines[i].style);
            ObjectSetInteger(0, lines[i].name, OBJPROP_WIDTH, lines[i].width);
            ObjectSetInteger(0, lines[i].name, OBJPROP_SELECTABLE, lines[i].selectable);
            ObjectSetString(0, lines[i].name, OBJPROP_TOOLTIP, lines[i].tooltip);
        }
    }
    
    // Clean up helper
    static void Cleanup(string prefix) {
        ObjectsDeleteAll(0, prefix, -1, -1);
    }
};
