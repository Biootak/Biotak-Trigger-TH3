//+------------------------------------------------------------------+
//| TestFindLastM1CandleInBlock.mq4                                   |
//| Test runner for FindLastM1CandleInBlock() unit tests              |
//+------------------------------------------------------------------+
#property copyright "Biotak Development Team"
#property link      ""
#property version   "1.00"
#property strict

#include "Biotak/Tests/TestFindLastM1CandleInBlock.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST RUNNER: FindLastM1CandleInBlock()                      ║");
    Print("║  Property 11: Correct M1 candle selection                    ║");
    Print("║  Validates: Requirements 5.1                                 ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    Print("");
    
    RunAllFindLastM1CandleTests();
    
    Print("");
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST EXECUTION COMPLETE                                      ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
