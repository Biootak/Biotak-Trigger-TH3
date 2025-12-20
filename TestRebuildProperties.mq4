//+------------------------------------------------------------------+
//| TestRebuildProperties.mq4                                         |
//| Test runner for RebuildHistoryFromStartOfDay() property tests     |
//+------------------------------------------------------------------+
#property copyright "Biotak Development Team"
#property link      ""
#property version   "1.00"
#property strict

#include "Biotak/Tests/TestRebuildProperties.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST RUNNER: RebuildHistoryFromStartOfDay() Properties      ║");
    Print("║  Properties 1-5, 8, 9                                        ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    Print("");
    
    // First, trigger a rebuild to have data to test
    Print("═══ STEP 1: Triggering history rebuild ═══");
    InitializeBasePriceSystem();
    
    Print("");
    Print("═══ STEP 2: Running property tests ═══");
    RunAllRebuildPropertyTests();
    
    Print("");
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST EXECUTION COMPLETE                                      ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
