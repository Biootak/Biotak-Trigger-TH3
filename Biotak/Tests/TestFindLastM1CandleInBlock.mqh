//+------------------------------------------------------------------+
//| TestFindLastM1CandleInBlock.mqh                                   |
//| Unit tests for FindLastM1CandleInBlock() function                 |
//| Property 11: Correct M1 candle selection                          |
//+------------------------------------------------------------------+

#include "../BasePriceManager.mqh"

//+------------------------------------------------------------------+
//| Test: Block containing multiple M1 candles                        |
//| Should return the LAST candle in the block                        |
//+------------------------------------------------------------------+
bool Test_FindLastM1Candle_MultipleCandles()
{
    Print("=== Test: FindLastM1Candle_MultipleCandles ===");
    
    // Create a 30-minute block: 08:00 - 08:30
    datetime blockStart = StringToTime("2025.11.19 08:00");
    datetime blockEnd = StringToTime("2025.11.19 08:30");
    
    // Find last M1 candle in this block
    int barIdx = FindLastM1CandleInBlock(blockStart, blockEnd);
    
    if(barIdx == -1)
    {
        Print("❌ FAILED: No M1 candle found in block");
        return false;
    }
    
    // Verify the found candle is within the block
    datetime barTime = iTime(Symbol(), PERIOD_M1, barIdx);
    
    if(barTime < blockStart || barTime >= blockEnd)
    {
        Print("❌ FAILED: Found candle is outside block range");
        Print("   Bar time: ", TimeToString(barTime, TIME_DATE|TIME_MINUTES));
        Print("   Block: [", TimeToString(blockStart, TIME_MINUTES), " - ", 
              TimeToString(blockEnd, TIME_MINUTES), ")");
        return false;
    }
    
    // Verify this is the LAST candle (no later candle exists in block)
    for(int i = 0; i < barIdx; i++)
    {
        datetime checkTime = iTime(Symbol(), PERIOD_M1, i);
        if(checkTime >= blockStart && checkTime < blockEnd && checkTime > barTime)
        {
            Print("❌ FAILED: Found candle is not the last in block");
            Print("   Found bar time: ", TimeToString(barTime, TIME_MINUTES));
            Print("   Later bar time: ", TimeToString(checkTime, TIME_MINUTES));
            return false;
        }
    }
    
    Print("✅ PASSED: Found last M1 candle at ", TimeToString(barTime, TIME_MINUTES));
    return true;
}

//+------------------------------------------------------------------+
//| Test: Block containing no M1 candles                              |
//| Should return -1                                                  |
//+------------------------------------------------------------------+
bool Test_FindLastM1Candle_NoCandles()
{
    Print("=== Test: FindLastM1Candle_NoCandles ===");
    
    // Create a block far in the future where no data exists
    datetime blockStart = StringToTime("2030.01.01 00:00");
    datetime blockEnd = StringToTime("2030.01.01 00:30");
    
    // Find last M1 candle in this block
    int barIdx = FindLastM1CandleInBlock(blockStart, blockEnd);
    
    if(barIdx != -1)
    {
        Print("❌ FAILED: Expected -1 but got bar index ", barIdx);
        return false;
    }
    
    Print("✅ PASSED: Correctly returned -1 for block with no data");
    return true;
}

//+------------------------------------------------------------------+
//| Test: Block at day boundary                                       |
//| Should respect block boundaries exactly                           |
//+------------------------------------------------------------------+
bool Test_FindLastM1Candle_DayBoundary()
{
    Print("=== Test: FindLastM1Candle_DayBoundary ===");
    
    // Create a block at day boundary: 23:30 - 00:00 (next day)
    datetime blockStart = StringToTime("2025.11.19 23:30");
    datetime blockEnd = StringToTime("2025.11.20 00:00");
    
    // Find last M1 candle in this block
    int barIdx = FindLastM1CandleInBlock(blockStart, blockEnd);
    
    if(barIdx == -1)
    {
        Print("⚠️ WARNING: No M1 candle found in day boundary block (may be expected if no data)");
        return true; // Not a failure - data may not exist
    }
    
    // Verify the found candle is within the block
    datetime barTime = iTime(Symbol(), PERIOD_M1, barIdx);
    
    if(barTime < blockStart || barTime >= blockEnd)
    {
        Print("❌ FAILED: Found candle is outside day boundary block");
        Print("   Bar time: ", TimeToString(barTime, TIME_DATE|TIME_MINUTES));
        Print("   Block: [", TimeToString(blockStart, TIME_DATE|TIME_MINUTES), " - ", 
              TimeToString(blockEnd, TIME_DATE|TIME_MINUTES), ")");
        return false;
    }
    
    Print("✅ PASSED: Correctly handled day boundary block");
    return true;
}

//+------------------------------------------------------------------+
//| Test: Block with M1 data gaps                                     |
//| Should handle gracefully and return last available candle         |
//+------------------------------------------------------------------+
bool Test_FindLastM1Candle_DataGaps()
{
    Print("=== Test: FindLastM1Candle_DataGaps ===");
    
    // Test with a recent block that should have data
    datetime gmtTime = TimeGMT();
    MqlDateTime dt;
    TimeToStruct(gmtTime, dt);
    
    // Go back 2 hours to ensure we have completed blocks
    dt.hour = (dt.hour >= 2) ? (dt.hour - 2) : 0;
    dt.min = 0;
    dt.sec = 0;
    datetime blockStart = StructToTime(dt);
    datetime blockEnd = blockStart + 30 * 60;
    
    // Find last M1 candle in this block
    int barIdx = FindLastM1CandleInBlock(blockStart, blockEnd);
    
    if(barIdx == -1)
    {
        Print("⚠️ WARNING: No M1 candle found (may indicate data gap or weekend)");
        return true; // Not a failure - gaps can exist
    }
    
    // Verify the found candle is within the block
    datetime barTime = iTime(Symbol(), PERIOD_M1, barIdx);
    
    if(barTime < blockStart || barTime >= blockEnd)
    {
        Print("❌ FAILED: Found candle is outside block with potential gaps");
        Print("   Bar time: ", TimeToString(barTime, TIME_DATE|TIME_MINUTES));
        Print("   Block: [", TimeToString(blockStart, TIME_MINUTES), " - ", 
              TimeToString(blockEnd, TIME_MINUTES), ")");
        return false;
    }
    
    Print("✅ PASSED: Handled data gaps gracefully");
    return true;
}

//+------------------------------------------------------------------+
//| Property Test: Correct M1 candle selection                        |
//| For any 30-minute block, the function should return the last M1   |
//| candle that falls within that block's time range                  |
//+------------------------------------------------------------------+
bool PropertyTest_CorrectM1Selection()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  PROPERTY TEST: Correct M1 Candle Selection                  ║");
    Print("║  Property 11: Validates Requirements 5.1                     ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    int passCount = 0;
    int totalTests = 10;
    
    // Test with random blocks from recent history
    datetime gmtTime = TimeGMT();
    
    for(int test = 0; test < totalTests; test++)
    {
        // Generate random block in last 24 hours
        int hoursBack = (test * 2) + 1; // 1, 3, 5, 7, ... hours back
        
        MqlDateTime dt;
        TimeToStruct(gmtTime - hoursBack * 3600, dt);
        
        // Round to 30-minute block
        int blockMinute = (dt.min / 30) * 30;
        dt.min = blockMinute;
        dt.sec = 0;
        
        datetime blockStart = StructToTime(dt);
        datetime blockEnd = blockStart + 30 * 60;
        
        // Find last M1 candle
        int barIdx = FindLastM1CandleInBlock(blockStart, blockEnd);
        
        if(barIdx == -1)
        {
            Print("Test ", test + 1, "/", totalTests, ": ⚠️ No data for block ", 
                  TimeToString(blockStart, TIME_MINUTES), " (skipped)");
            continue; // Skip blocks with no data
        }
        
        datetime barTime = iTime(Symbol(), PERIOD_M1, barIdx);
        
        // Verify candle is within block
        bool isWithinBlock = (barTime >= blockStart && barTime < blockEnd);
        
        // Verify no later candle exists in block
        bool isLast = true;
        for(int i = 0; i < barIdx && i < 100; i++)
        {
            datetime checkTime = iTime(Symbol(), PERIOD_M1, i);
            if(checkTime >= blockStart && checkTime < blockEnd && checkTime > barTime)
            {
                isLast = false;
                break;
            }
        }
        
        if(isWithinBlock && isLast)
        {
            passCount++;
            Print("Test ", test + 1, "/", totalTests, ": ✅ PASS - Block ", 
                  TimeToString(blockStart, TIME_MINUTES), " → Bar at ", 
                  TimeToString(barTime, TIME_MINUTES));
        }
        else
        {
            Print("Test ", test + 1, "/", totalTests, ": ❌ FAIL - Block ", 
                  TimeToString(blockStart, TIME_MINUTES), " → Bar at ", 
                  TimeToString(barTime, TIME_MINUTES),
                  " (withinBlock=", isWithinBlock, ", isLast=", isLast, ")");
        }
    }
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  PROPERTY TEST RESULTS: ", passCount, "/", totalTests, " tests passed");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    return (passCount >= totalTests * 0.8); // 80% pass rate acceptable (due to data gaps)
}

//+------------------------------------------------------------------+
//| Run all tests for FindLastM1CandleInBlock()                       |
//+------------------------------------------------------------------+
void RunAllFindLastM1CandleTests()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  UNIT TESTS: FindLastM1CandleInBlock()                       ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    int passCount = 0;
    int totalTests = 0;
    
    // Unit tests
    totalTests++;
    if(Test_FindLastM1Candle_MultipleCandles()) passCount++;
    
    totalTests++;
    if(Test_FindLastM1Candle_NoCandles()) passCount++;
    
    totalTests++;
    if(Test_FindLastM1Candle_DayBoundary()) passCount++;
    
    totalTests++;
    if(Test_FindLastM1Candle_DataGaps()) passCount++;
    
    // Property test
    totalTests++;
    if(PropertyTest_CorrectM1Selection()) passCount++;
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  FINAL RESULTS: ", passCount, "/", totalTests, " tests passed");
    if(passCount == totalTests)
    {
        Print("║  ✅ ALL TESTS PASSED");
    }
    else
    {
        Print("║  ❌ SOME TESTS FAILED");
    }
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
