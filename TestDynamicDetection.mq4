//+------------------------------------------------------------------+
//|                                        TestDynamicDetection.mq4 |
//|                                                                  |
//|  Test script for Dynamic Trading Day Detection                  |
//+------------------------------------------------------------------+
#property copyright "Biotak"
#property version   "1.00"
#property strict
#property script_show_inputs

#include "Biotak/DynamicTradingDayDetector.mqh"
#include "Biotak/MarketHoursDetector.mqh"

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  DYNAMIC TRADING DAY DETECTION TEST                          ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    Print("");
    
    // Test 1: Current Symbol
    string symbol = Symbol();
    datetime currentTime = TimeGMT();
    
    Print("═══ Test 1: Current Symbol ═══");
    Print("Symbol: ", symbol);
    Print("Current Time (GMT): ", TimeToString(currentTime, TIME_DATE|TIME_SECONDS));
    Print("");
    
    // Test 2: Dynamic Detection
    Print("═══ Test 2: Dynamic Detection ═══");
    datetime dynamicStart = FindCurrentSessionStart(PERIOD_M1);
    Print("Dynamic Session Start: ", TimeToString(dynamicStart, TIME_DATE|TIME_SECONDS));
    Print("");
    
    // Test 3: Static Detection
    Print("═══ Test 3: Static Detection (Market Type) ═══");
    ENUM_MARKET_TYPE marketType = DetectMarketType(symbol);
    int startHour = GetTradingDayStartHour(symbol);
    Print("Market Type: ", GetMarketTypeName(marketType));
    Print("Default Start Hour: ", startHour, ":00 GMT");
    
    MqlDateTime dt;
    TimeToStruct(currentTime, dt);
    dt.hour = startHour;
    dt.min = 0;
    dt.sec = 0;
    datetime staticStart = StructToTime(dt);
    
    if(startHour == 22 && currentTime < staticStart)
        staticStart -= 24 * 60 * 60;
    
    Print("Static Session Start: ", TimeToString(staticStart, TIME_DATE|TIME_SECONDS));
    Print("");
    
    // Test 4: Comparison
    Print("═══ Test 4: Comparison ═══");
    int diffMinutes = (int)((dynamicStart - staticStart) / 60);
    Print("Difference: ", diffMinutes, " minutes");
    
    if(diffMinutes == 0)
        Print("✅ Dynamic and Static match perfectly!");
    else if(MathAbs(diffMinutes) <= 30)
        Print("✅ Dynamic and Static are close (within 30 min)");
    else
        Print("⚠️ Dynamic and Static differ significantly");
    Print("");
    
    // Test 5: Market Status
    Print("═══ Test 5: Market Status ═══");
    bool marketOpen = IsMarketOpen();
    Print("Market Status: ", marketOpen ? "OPEN" : "CLOSED");
    Print("");
    
    // Test 6: Session Statistics
    Print("═══ Test 6: Session Statistics ═══");
    string stats = GetSessionStatistics();
    Print(stats);
    
    // Test 7: Block Count
    Print("═══ Test 7: 30-Minute Blocks ═══");
    datetime blocks[];
    GetAllBlocksForCurrentSession(blocks, currentTime);
    Print("Total Blocks: ", ArraySize(blocks));
    
    if(ArraySize(blocks) > 0)
    {
        Print("First Block: ", TimeToString(blocks[0], TIME_DATE|TIME_MINUTES));
        Print("Last Block: ", TimeToString(blocks[ArraySize(blocks)-1], TIME_DATE|TIME_MINUTES));
    }
    Print("");
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST COMPLETED                                              ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
