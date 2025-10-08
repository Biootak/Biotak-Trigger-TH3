//+------------------------------------------------------------------+
//| Dynamic Color Functions for TH Levels                              |
//+------------------------------------------------------------------+
// ⚠️ WARNING: THIS FILE IS INCOMPLETE AND NOT USED
// This file references undefined input variables:
//   - inpEnableDynamicColors
//   - inpColorChangeThreshold
//   - inpUpMoveColor
//   - inpDownMoveColor
// These inputs do NOT exist in PropertiesAndInputs.mqh
// DO NOT include this file - it will cause compilation errors.
// See README.txt for details.
//+------------------------------------------------------------------+

double g_lastPrice = 0.0;
int g_priceMovementCounter = 0;

color GetDynamicColor(double currentPrice) {
    if(!inpEnableDynamicColors) return inpTriggerTHLevelColor;
    
    if(g_lastPrice == 0.0) {
        g_lastPrice = currentPrice;
        return inpTriggerTHLevelColor;
    }
    
    if(currentPrice > g_lastPrice) {
        g_priceMovementCounter++;
    } else if(currentPrice < g_lastPrice) {
        g_priceMovementCounter--;
    }
    
    g_lastPrice = currentPrice;
    
    if(g_priceMovementCounter >= inpColorChangeThreshold) {
        g_priceMovementCounter = inpColorChangeThreshold;
        return inpUpMoveColor;
    } else if(g_priceMovementCounter <= -inpColorChangeThreshold) {
        g_priceMovementCounter = -inpColorChangeThreshold;
        return inpDownMoveColor;
    }
    
    return inpTriggerTHLevelColor;
}

void ResetDynamicColorState() {
    g_lastPrice = 0.0;
    g_priceMovementCounter = 0;
}