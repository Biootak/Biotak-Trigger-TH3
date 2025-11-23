//+------------------------------------------------------------------+
//|                                              TestMarketHours.mq4 |
//|                                                                  |
//|  Test script for Market Hours Detection                          |
//+------------------------------------------------------------------+
#property copyright "Biotak"
#property version   "1.00"
#property strict
#property script_show_inputs

#include "Biotak/MarketHoursDetector.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  MARKET HOURS DETECTION TEST                                 ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    Print("");
    
    // Test current symbol
    string symbol = Symbol();
    ENUM_MARKET_TYPE marketType = DetectMarketType(symbol);
    int startHour = GetTradingDayStartHour(symbol);
    datetime currentTime = TimeGMT();
    datetime startOfDay = GetStartOfTradingDay(symbol, currentTime);
    
    Print("Current Symbol: ", symbol);
    Print("Market Type: ", GetMarketTypeName(marketType));
    Print("Trading Day Start Hour: ", startHour, ":00 GMT");
    Print("Current Time (GMT): ", TimeToString(currentTime, TIME_DATE|TIME_SECONDS));
    Print("Start of Trading Day: ", TimeToString(startOfDay, TIME_DATE|TIME_SECONDS));
    Print("");
    
    // Calculate expected blocks
    int totalMinutes = (int)((currentTime - startOfDay) / 60);
    int totalBlocks = totalMinutes / 30;
    
    Print("Minutes since start: ", totalMinutes);
    Print("Expected 30-min blocks: ", totalBlocks);
    Print("");
    
    // Test various symbols
    TestMarketDetection();
    
    Print("");
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST COMPLETED                                              ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
