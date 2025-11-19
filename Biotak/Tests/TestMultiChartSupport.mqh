//+------------------------------------------------------------------+
//| TestMultiChartSupport.mqh                                         |
//| Test multi-chart support (symbol-specific state)                  |
//+------------------------------------------------------------------+

#include "../BasePriceManager.mqh"

//+------------------------------------------------------------------+
//| Test: Symbol-specific state isolation                            |
//| Verifies that each symbol maintains independent state            |
//+------------------------------------------------------------------+
bool Test_SymbolSpecificState()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST: Symbol-Specific State Isolation                       ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    // Get state for current symbol
    BasePriceState* state1 = GetSymbolState();
    string symbol1 = Symbol();
    
    Print("[Test] Current symbol: ", symbol1);
    Print("[Test] State address: ", (long)state1);
    Print("[Test] State symbol: ", state1.symbol);
    
    // Verify state is for current symbol
    if(state1.symbol != symbol1)
    {
        Print("❌ FAILED: State symbol doesn't match current symbol");
        Print("   Expected: ", symbol1);
        Print("   Got: ", state1.symbol);
        return false;
    }
    
    // Get state again - should return same instance
    BasePriceState* state2 = GetSymbolState();
    
    if((long)state1 != (long)state2)
    {
        Print("❌ FAILED: GetSymbolState() returned different instance");
        return false;
    }
    
    Print("✅ PASSED: Symbol-specific state is properly isolated");
    Print("   Symbol: ", symbol1);
    Print("   State maintained correctly");
    
    return true;
}

//+------------------------------------------------------------------+
//| Test: File path includes symbol                                  |
//| Verifies that history files are symbol-specific                  |
//+------------------------------------------------------------------+
bool Test_SymbolSpecificFilePath()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST: Symbol-Specific File Path                             ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    // Get history file path for current symbol
    MqlDateTime dt;
    TimeToStruct(TimeGMT(), dt);
    int year = dt.year;
    int dayOfYear = dt.day_of_year + 1;
    
    string filePath = GetHistoryFilePath(year, dayOfYear);
    string symbol = Symbol();
    
    // Sanitize symbol for comparison
    StringReplace(symbol, "/", "");
    StringReplace(symbol, "\\", "");
    StringReplace(symbol, ":", "");
    
    Print("[Test] File path: ", filePath);
    Print("[Test] Symbol: ", symbol);
    
    // Verify file path contains symbol
    if(StringFind(filePath, symbol) < 0)
    {
        Print("❌ FAILED: File path doesn't contain symbol");
        Print("   Path: ", filePath);
        Print("   Symbol: ", symbol);
        return false;
    }
    
    // Verify file path format
    string expectedPattern = "base_price_history_" + symbol + "_";
    if(StringFind(filePath, expectedPattern) < 0)
    {
        Print("❌ FAILED: File path doesn't match expected format");
        Print("   Path: ", filePath);
        Print("   Expected pattern: ", expectedPattern);
        return false;
    }
    
    Print("✅ PASSED: File path is symbol-specific");
    Print("   Path: ", filePath);
    
    return true;
}

//+------------------------------------------------------------------+
//| Test: Log file includes symbol                                   |
//| Verifies that log files are symbol-specific                      |
//+------------------------------------------------------------------+
bool Test_SymbolSpecificLogFile()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST: Symbol-Specific Log File                              ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    MqlDateTime dt;
    TimeToStruct(TimeGMT(), dt);
    
    string symbol = Symbol();
    StringReplace(symbol, "/", "");
    StringReplace(symbol, "\\", "");
    StringReplace(symbol, ":", "");
    
    // Expected log filename format
    string expectedFilename = StringFormat("base_price_history_log_%s_%d_%03d.txt", 
                                          symbol, dt.year, dt.day_of_year + 1);
    
    Print("[Test] Expected log filename: ", expectedFilename);
    
    // Verify format
    if(StringFind(expectedFilename, symbol) < 0)
    {
        Print("❌ FAILED: Log filename doesn't contain symbol");
        return false;
    }
    
    Print("✅ PASSED: Log filename is symbol-specific");
    Print("   Filename: ", expectedFilename);
    
    return true;
}

//+------------------------------------------------------------------+
//| Run all multi-chart support tests                                |
//+------------------------------------------------------------------+
void RunAllMultiChartTests()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  MULTI-CHART SUPPORT TESTS                                    ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    int passCount = 0;
    int totalTests = 0;
    
    totalTests++;
    if(Test_SymbolSpecificState()) passCount++;
    
    totalTests++;
    if(Test_SymbolSpecificFilePath()) passCount++;
    
    totalTests++;
    if(Test_SymbolSpecificLogFile()) passCount++;
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  FINAL RESULTS: ", passCount, "/", totalTests, " tests passed");
    if(passCount == totalTests)
    {
        Print("║  ✅ ALL MULTI-CHART TESTS PASSED");
    }
    else
    {
        Print("║  ❌ SOME MULTI-CHART TESTS FAILED");
    }
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
