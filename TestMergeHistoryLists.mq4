//+------------------------------------------------------------------+
//| TestMergeHistoryLists.mq4                                         |
//| Test runner for MergeHistoryLists() unit tests                    |
//+------------------------------------------------------------------+
#property copyright "Biotak Development Team"
#property link      ""
#property version   "1.00"
#property strict

#include "Biotak/Tests/TestMergeHistoryLists.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST RUNNER: MergeHistoryLists()                            ║");
    Print("║  Property 7: Deduplication on merge                          ║");
    Print("║  Validates: Requirements 3.2, 3.3                            ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    Print("");
    
    RunAllMergeHistoryTests();
    
    Print("");
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST EXECUTION COMPLETE                                      ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
