//+------------------------------------------------------------------+
//| TestBasePriceValidation.mq4                                       |
//| Test runner for base price validation                             |
//+------------------------------------------------------------------+
#property copyright "Biotak"
#property link      ""
#property version   "1.00"
#property strict

#include "Biotak/Tests/TestBasePriceValidation.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    RunBasePriceValidationTests();
}
