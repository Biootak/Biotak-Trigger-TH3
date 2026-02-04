//+------------------------------------------------------------------+
//|                                              test_constants.mq5 |
//|                                    MT5 Constants Validation Test |
//+------------------------------------------------------------------+
#property copyright "Biotak"
#property version   "1.00"
#property strict

#include "Biotak/ConstantsAndEnums.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    // Test that all constants are accessible
    Print("MAX_LINES = ", MAX_LINES);
    Print("CACHE_TIMEOUT = ", CACHE_TIMEOUT);
    Print("MAX_SAFE_LEVELS = ", MAX_SAFE_LEVELS);
    
    // Test enums
    ENUM_TH_START_POINT_TYPE startType = TH_START_POINT_MIDPOINT;
    ENUM_STEP_CALCULATION_MODE stepMode = TH_STEP;
    ENUM_FACTOR_MODE factorMode = FACTOR_MODE_AUTO;
    
    // Test arrays
    Print("FRACTAL_TIMEFRAMES count = ", ArraySize(FRACTAL_TIMEFRAMES));
    Print("MODIFIED_FRACTAL_PERCENTAGES count = ", ArraySize(MODIFIED_FRACTAL_PERCENTAGES));
    Print("TH3_TEST_FREQUENCIES count = ", ArraySize(TH3_TEST_FREQUENCIES));
    
    // Test structures
    SLevelRawData levelData;
    levelData.price = 1.2345;
    levelData.logicalStep = 1;
    
    SLineRenderInfo lineInfo;
    lineInfo.isVisible = true;
    lineInfo.width = 2;
    
    // Test MT5-specific constants
    Print("OBJPROP_BOLD = ", OBJPROP_BOLD);
    Print("OBJPROP_LEVELS = ", OBJPROP_LEVELS);
    
    Print("MT5 Constants validation completed successfully!");
}
