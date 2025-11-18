//+------------------------------------------------------------------+
//| Add this debug logging to CalculateCommonStepData function      |
//| Insert after line 289 (after CalculateFractalValues)            |
//+------------------------------------------------------------------+

// DEBUG LOGGING - Detailed calculation values matching MotiveWave
static datetime s_lastDebugLogTime = 0;
datetime currentDebugTime = TimeCurrent();

// Log once per minute to avoid spam
if(currentDebugTime - s_lastDebugLogTime > 60) {
    Print("========== MT4 CALCULATION DEBUG (matching MotiveWave) ==========");
    Print("Base Price (dailyClosePrice): ", DoubleToString(dailyClosePrice, 10));
    Print("Timeframe Percentage: ", DoubleToString(timeframePercentage, 10));
    Print("TH Value (price units): ", DoubleToString(data.thValue, 10));
    Print("Structure Value: ", DoubleToString(data.structureValue, 10));
    Print("Pattern Value: ", DoubleToString(data.patternValue, 10));
    Print("Trigger Value: ", DoubleToString(data.triggerValue, 10));
    Print("Short Step (SS): ", DoubleToString(data.shortStep, 10));
    Print("Long Step (LS): ", DoubleToString(data.longStep, 10));
    Print("Midpoint Price: ", DoubleToString(data.midpointPrice, 10));
    Print("================================================================");
    
    s_lastDebugLogTime = currentDebugTime;
}
