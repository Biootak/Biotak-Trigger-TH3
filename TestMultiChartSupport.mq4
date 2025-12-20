//+------------------------------------------------------------------+
//| TestMultiChartSupport.mq4                                         |
//| Test runner for multi-chart support                               |
//+------------------------------------------------------------------+
#property copyright "Biotak Development Team"
#property link      ""
#property version   "1.00"
#property strict

#include "Biotak/Tests/TestMultiChartSupport.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST RUNNER: Multi-Chart Support                            ║");
    Print("║  Verifies symbol-specific state isolation                    ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    Print("");
    
    RunAllMultiChartTests();
    
    Print("");
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST EXECUTION COMPLETE                                      ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
