//+------------------------------------------------------------------+
//| TestMergeHistoryLists.mqh                                         |
//| Unit tests for MergeHistoryLists() function                       |
//| Property 7: Deduplication on merge                                |
//+------------------------------------------------------------------+

#include "../BasePriceManager.mqh"

//+------------------------------------------------------------------+
//| Test: No overlap between existing and rebuilt history            |
//| Should combine all entries                                        |
//+------------------------------------------------------------------+
bool Test_MergeHistory_NoOverlap()
{
    Print("=== Test: MergeHistory_NoOverlap ===");
    
    // Create existing history (08:00, 08:30)
    string existing[2];
    existing[0] = "08:00|1.2345|1.2345|✅ INIT|0.00000|0.02567";
    existing[1] = "08:30|1.2350|1.2350|✅ OK Δ=0.400%|0.02567|0.02575";
    
    // Create rebuilt history (09:00, 09:30)
    string rebuilt[2];
    rebuilt[0] = "09:00|1.2355|1.2355|✅ OK Δ=0.400%|0.02575|0.02583";
    rebuilt[1] = "09:30|1.2360|1.2360|✅ OK Δ=0.400%|0.02583|0.02591";
    
    // Merge
    string merged[];
    int mergedCount = 0;
    MergeHistoryLists(existing, 2, rebuilt, 2, merged, mergedCount);
    
    // Verify: should have 4 entries
    if(mergedCount != 4)
    {
        Print("❌ FAILED: Expected 4 entries, got ", mergedCount);
        return false;
    }
    
    // Verify: entries should be sorted by time
    if(StringFind(merged[0], "08:00") != 0 ||
       StringFind(merged[1], "08:30") != 0 ||
       StringFind(merged[2], "09:00") != 0 ||
       StringFind(merged[3], "09:30") != 0)
    {
        Print("❌ FAILED: Entries not sorted correctly");
        return false;
    }
    
    Print("✅ PASSED: Merged 4 entries with no overlap");
    return true;
}

//+------------------------------------------------------------------+
//| Test: Complete overlap - existing entries should win             |
//+------------------------------------------------------------------+
bool Test_MergeHistory_CompleteOverlap()
{
    Print("=== Test: MergeHistory_CompleteOverlap ===");
    
    // Create existing history
    string existing[2];
    existing[0] = "08:00|1.2345|1.2345|✅ INIT|0.00000|0.02567";
    existing[1] = "08:30|1.2350|1.2350|✅ OK Δ=0.400%|0.02567|0.02575";
    
    // Create rebuilt history with same time blocks but different values
    string rebuilt[2];
    rebuilt[0] = "08:00|1.9999|1.9999|✅ INIT|0.00000|0.04167";
    rebuilt[1] = "08:30|1.9999|1.9999|✅ OK Δ=0.400%|0.04167|0.04175";
    
    // Merge
    string merged[];
    int mergedCount = 0;
    MergeHistoryLists(existing, 2, rebuilt, 2, merged, mergedCount);
    
    // Verify: should have only 2 entries (existing wins)
    if(mergedCount != 2)
    {
        Print("❌ FAILED: Expected 2 entries, got ", mergedCount);
        return false;
    }
    
    // Verify: existing entries should be preserved
    if(StringFind(merged[0], "1.2345") < 0 || StringFind(merged[1], "1.2350") < 0)
    {
        Print("❌ FAILED: Existing entries not preserved");
        Print("   Entry 0: ", merged[0]);
        Print("   Entry 1: ", merged[1]);
        return false;
    }
    
    // Verify: rebuilt entries should NOT be present
    if(StringFind(merged[0], "1.9999") >= 0 || StringFind(merged[1], "1.9999") >= 0)
    {
        Print("❌ FAILED: Rebuilt entries should not be present");
        return false;
    }
    
    Print("✅ PASSED: Existing entries won over rebuilt duplicates");
    return true;
}

//+------------------------------------------------------------------+
//| Test: Partial overlap                                            |
//| Should merge correctly with existing entries taking precedence   |
//+------------------------------------------------------------------+
bool Test_MergeHistory_PartialOverlap()
{
    Print("=== Test: MergeHistory_PartialOverlap ===");
    
    // Create existing history (08:00, 08:30)
    string existing[2];
    existing[0] = "08:00|1.2345|1.2345|✅ INIT|0.00000|0.02567";
    existing[1] = "08:30|1.2350|1.2350|✅ OK Δ=0.400%|0.02567|0.02575";
    
    // Create rebuilt history (08:30, 09:00) - 08:30 overlaps
    string rebuilt[2];
    rebuilt[0] = "08:30|1.9999|1.9999|✅ OK Δ=0.400%|0.04167|0.04175";
    rebuilt[1] = "09:00|1.2355|1.2355|✅ OK Δ=0.400%|0.02575|0.02583";
    
    // Merge
    string merged[];
    int mergedCount = 0;
    MergeHistoryLists(existing, 2, rebuilt, 2, merged, mergedCount);
    
    // Verify: should have 3 entries (08:00, 08:30 from existing, 09:00 from rebuilt)
    if(mergedCount != 3)
    {
        Print("❌ FAILED: Expected 3 entries, got ", mergedCount);
        return false;
    }
    
    // Verify: 08:30 should be from existing (1.2350), not rebuilt (1.9999)
    bool found0800 = false;
    bool found0830Existing = false;
    bool found0900 = false;
    
    for(int i = 0; i < mergedCount; i++)
    {
        if(StringFind(merged[i], "08:00") == 0 && StringFind(merged[i], "1.2345") > 0)
            found0800 = true;
        if(StringFind(merged[i], "08:30") == 0 && StringFind(merged[i], "1.2350") > 0)
            found0830Existing = true;
        if(StringFind(merged[i], "09:00") == 0 && StringFind(merged[i], "1.2355") > 0)
            found0900 = true;
    }
    
    if(!found0800 || !found0830Existing || !found0900)
    {
        Print("❌ FAILED: Partial overlap not handled correctly");
        Print("   found0800=", found0800, ", found0830Existing=", found0830Existing, ", found0900=", found0900);
        for(int i = 0; i < mergedCount; i++)
        {
            Print("   Entry ", i, ": ", merged[i]);
        }
        return false;
    }
    
    Print("✅ PASSED: Partial overlap handled correctly");
    return true;
}

//+------------------------------------------------------------------+
//| Test: Empty existing history                                     |
//| Should use all rebuilt entries                                   |
//+------------------------------------------------------------------+
bool Test_MergeHistory_EmptyExisting()
{
    Print("=== Test: MergeHistory_EmptyExisting ===");
    
    // Create empty existing history
    string existing[];
    ArrayResize(existing, 0);
    
    // Create rebuilt history
    string rebuilt[2];
    rebuilt[0] = "08:00|1.2345|1.2345|✅ INIT|0.00000|0.02567";
    rebuilt[1] = "08:30|1.2350|1.2350|✅ OK Δ=0.400%|0.02567|0.02575";
    
    // Merge
    string merged[];
    int mergedCount = 0;
    MergeHistoryLists(existing, 0, rebuilt, 2, merged, mergedCount);
    
    // Verify: should have 2 entries from rebuilt
    if(mergedCount != 2)
    {
        Print("❌ FAILED: Expected 2 entries, got ", mergedCount);
        return false;
    }
    
    // Verify: entries should match rebuilt
    if(merged[0] != rebuilt[0] || merged[1] != rebuilt[1])
    {
        Print("❌ FAILED: Entries don't match rebuilt history");
        return false;
    }
    
    Print("✅ PASSED: Empty existing history handled correctly");
    return true;
}

//+------------------------------------------------------------------+
//| Test: Empty rebuilt history                                      |
//| Should keep all existing entries                                 |
//+------------------------------------------------------------------+
bool Test_MergeHistory_EmptyRebuilt()
{
    Print("=== Test: MergeHistory_EmptyRebuilt ===");
    
    // Create existing history
    string existing[2];
    existing[0] = "08:00|1.2345|1.2345|✅ INIT|0.00000|0.02567";
    existing[1] = "08:30|1.2350|1.2350|✅ OK Δ=0.400%|0.02567|0.02575";
    
    // Create empty rebuilt history
    string rebuilt[];
    ArrayResize(rebuilt, 0);
    
    // Merge
    string merged[];
    int mergedCount = 0;
    MergeHistoryLists(existing, 2, rebuilt, 0, merged, mergedCount);
    
    // Verify: should have 2 entries from existing
    if(mergedCount != 2)
    {
        Print("❌ FAILED: Expected 2 entries, got ", mergedCount);
        return false;
    }
    
    // Verify: entries should match existing
    if(merged[0] != existing[0] || merged[1] != existing[1])
    {
        Print("❌ FAILED: Entries don't match existing history");
        return false;
    }
    
    Print("✅ PASSED: Empty rebuilt history handled correctly");
    return true;
}

//+------------------------------------------------------------------+
//| Property Test: Deduplication on merge                            |
//| For any merge operation, the result should contain no duplicates |
//+------------------------------------------------------------------+
bool PropertyTest_Deduplication()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  PROPERTY TEST: Deduplication on Merge                       ║");
    Print("║  Property 7: Validates Requirements 3.2, 3.3                 ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    int passCount = 0;
    int totalTests = 5;
    
    // Test 1: Random overlapping histories
    for(int test = 0; test < totalTests; test++)
    {
        // Generate random existing history (3 entries)
        string existing[3];
        existing[0] = StringFormat("08:00|1.%04d|1.%04d|✅ INIT|0.00000|0.02567", test * 100, test * 100);
        existing[1] = StringFormat("08:30|1.%04d|1.%04d|✅ OK|0.02567|0.02575", test * 100 + 10, test * 100 + 10);
        existing[2] = StringFormat("09:00|1.%04d|1.%04d|✅ OK|0.02575|0.02583", test * 100 + 20, test * 100 + 20);
        
        // Generate random rebuilt history (3 entries, 2 overlap)
        string rebuilt[3];
        rebuilt[0] = StringFormat("08:30|1.9999|1.9999|✅ OK|0.04167|0.04175"); // Duplicate
        rebuilt[1] = StringFormat("09:00|1.9999|1.9999|✅ OK|0.04175|0.04183"); // Duplicate
        rebuilt[2] = StringFormat("09:30|1.%04d|1.%04d|✅ OK|0.02583|0.02591", test * 100 + 30, test * 100 + 30);
        
        // Merge
        string merged[];
        int mergedCount = 0;
        MergeHistoryLists(existing, 3, rebuilt, 3, merged, mergedCount);
        
        // Verify: should have 4 unique entries (08:00, 08:30, 09:00, 09:30)
        if(mergedCount != 4)
        {
            Print("Test ", test + 1, "/", totalTests, ": ❌ FAIL - Expected 4 entries, got ", mergedCount);
            continue;
        }
        
        // Verify: no duplicate time blocks
        bool hasDuplicates = false;
        for(int i = 0; i < mergedCount - 1; i++)
        {
            string time_i = StringSubstr(merged[i], 0, 5);
            for(int j = i + 1; j < mergedCount; j++)
            {
                string time_j = StringSubstr(merged[j], 0, 5);
                if(time_i == time_j)
                {
                    hasDuplicates = true;
                    break;
                }
            }
            if(hasDuplicates) break;
        }
        
        if(hasDuplicates)
        {
            Print("Test ", test + 1, "/", totalTests, ": ❌ FAIL - Found duplicate time blocks");
            continue;
        }
        
        // Verify: existing entries should win (check 08:30 and 09:00)
        bool existingWon = true;
        for(int i = 0; i < mergedCount; i++)
        {
            if(StringFind(merged[i], "08:30") == 0 && StringFind(merged[i], "1.9999") > 0)
                existingWon = false;
            if(StringFind(merged[i], "09:00") == 0 && StringFind(merged[i], "1.9999") > 0)
                existingWon = false;
        }
        
        if(!existingWon)
        {
            Print("Test ", test + 1, "/", totalTests, ": ❌ FAIL - Existing entries didn't win");
            continue;
        }
        
        passCount++;
        Print("Test ", test + 1, "/", totalTests, ": ✅ PASS - No duplicates, existing entries won");
    }
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  PROPERTY TEST RESULTS: ", passCount, "/", totalTests, " tests passed");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    return (passCount == totalTests);
}

//+------------------------------------------------------------------+
//| Run all tests for MergeHistoryLists()                            |
//+------------------------------------------------------------------+
void RunAllMergeHistoryTests()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  UNIT TESTS: MergeHistoryLists()                             ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    int passCount = 0;
    int totalTests = 0;
    
    // Unit tests
    totalTests++;
    if(Test_MergeHistory_NoOverlap()) passCount++;
    
    totalTests++;
    if(Test_MergeHistory_CompleteOverlap()) passCount++;
    
    totalTests++;
    if(Test_MergeHistory_PartialOverlap()) passCount++;
    
    totalTests++;
    if(Test_MergeHistory_EmptyExisting()) passCount++;
    
    totalTests++;
    if(Test_MergeHistory_EmptyRebuilt()) passCount++;
    
    // Property test
    totalTests++;
    if(PropertyTest_Deduplication()) passCount++;
    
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
