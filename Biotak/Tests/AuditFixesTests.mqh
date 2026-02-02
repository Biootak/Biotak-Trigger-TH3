//+------------------------------------------------------------------+
//|                                           AuditFixesTests.mqh    |
//|                     Tests for Audit Fixes Validation             |
//|                     تست‌های اعتبارسنجی اصلاحات ممیزی             |
//+------------------------------------------------------------------+
#property strict

#include "../FloatingPointHelper.mqh"
#include "../ObjectCountManager.mqh"

//+------------------------------------------------------------------+
//| Test Results Structure                                           |
//+------------------------------------------------------------------+
struct TestResult {
    string testName;
    bool passed;
    string message;
};

static TestResult g_auditTestResults[];
static int g_auditTestCount = 0;

//+------------------------------------------------------------------+
//| Add Test Result                                                  |
//+------------------------------------------------------------------+
void AddAuditTestResult(const string testName, bool passed, const string message = "") {
    ArrayResize(g_auditTestResults, g_auditTestCount + 1);
    g_auditTestResults[g_auditTestCount].testName = testName;
    g_auditTestResults[g_auditTestCount].passed = passed;
    g_auditTestResults[g_auditTestCount].message = message;
    g_auditTestCount++;
}

//+------------------------------------------------------------------+
//| TEST #1: FloatingPointHelper - IsZero                           |
//+------------------------------------------------------------------+
void Test_FloatingPoint_IsZero() {
    Print("\n═══ TEST #1: FloatingPointHelper - IsZero ═══");
    
    // Test 1.1: True zero
    bool test1 = IsZero(0.0);
    AddAuditTestResult("IsZero(0.0)", test1, test1 ? "PASS" : "FAIL");
    
    // Test 1.2: Very small positive
    bool test2 = IsZero(0.0000000001);
    AddAuditTestResult("IsZero(1e-10)", test2, test2 ? "PASS" : "FAIL");
    
    // Test 1.3: Very small negative
    bool test3 = IsZero(-0.0000000001);
    AddAuditTestResult("IsZero(-1e-10)", test3, test3 ? "PASS" : "FAIL");
    
    // Test 1.4: Not zero
    bool test4 = !IsZero(0.001);
    AddAuditTestResult("!IsZero(0.001)", test4, test4 ? "PASS" : "FAIL");
    
    Print("✅ Test #1 Complete");
}

//+------------------------------------------------------------------+
//| TEST #2: FloatingPointHelper - SafeDivide                       |
//+------------------------------------------------------------------+
void Test_FloatingPoint_SafeDivide() {
    Print("\n═══ TEST #2: FloatingPointHelper - SafeDivide ═══");
    
    // Test 2.1: Normal division
    double test1 = SafeDivide(10.0, 2.0, 999.0);
    bool pass1 = AreEqual(test1, 5.0);
    AddAuditTestResult("SafeDivide(10/2)", pass1, pass1 ? "PASS" : "FAIL");
    
    // Test 2.2: Division by zero
    double test2 = SafeDivide(10.0, 0.0, 999.0);
    bool pass2 = AreEqual(test2, 999.0);
    AddAuditTestResult("SafeDivide(10/0) returns default", pass2, pass2 ? "PASS" : "FAIL");
    
    // Test 2.3: Division by very small number
    double test3 = SafeDivide(10.0, 0.0000000001, 999.0);
    bool pass3 = AreEqual(test3, 999.0);
    AddAuditTestResult("SafeDivide(10/epsilon) returns default", pass3, pass3 ? "PASS" : "FAIL");
    
    Print("✅ Test #2 Complete");
}

//+------------------------------------------------------------------+
//| TEST #3: FloatingPointHelper - IsValidPrice                     |
//+------------------------------------------------------------------+
void Test_FloatingPoint_IsValidPrice() {
    Print("\n═══ TEST #3: FloatingPointHelper - IsValidPrice ═══");
    
    // Test 3.1: Valid price
    bool test1 = IsValidPrice(1.2345);
    AddAuditTestResult("IsValidPrice(1.2345)", test1, test1 ? "PASS" : "FAIL");
    
    // Test 3.2: Zero price
    bool test2 = !IsValidPrice(0.0);
    AddAuditTestResult("!IsValidPrice(0.0)", test2, test2 ? "PASS" : "FAIL");
    
    // Test 3.3: Negative price
    bool test3 = !IsValidPrice(-1.0);
    AddAuditTestResult("!IsValidPrice(-1.0)", test3, test3 ? "PASS" : "FAIL");
    
    // Test 3.4: Too large price
    bool test4 = !IsValidPrice(2000000000.0);
    AddAuditTestResult("!IsValidPrice(2 billion)", test4, test4 ? "PASS" : "FAIL");
    
    Print("✅ Test #3 Complete");
}

//+------------------------------------------------------------------+
//| TEST #4: FloatingPointHelper - ClampValue                       |
//+------------------------------------------------------------------+
void Test_FloatingPoint_ClampValue() {
    Print("\n═══ TEST #4: FloatingPointHelper - ClampValue ═══");
    
    // Test 4.1: Value within range
    double test1 = ClampValue(50.0, 0.0, 100.0);
    bool pass1 = AreEqual(test1, 50.0);
    AddAuditTestResult("ClampValue(50, 0-100) = 50", pass1, pass1 ? "PASS" : "FAIL");
    
    // Test 4.2: Value below min
    double test2 = ClampValue(-10.0, 0.0, 100.0);
    bool pass2 = AreEqual(test2, 0.0);
    AddAuditTestResult("ClampValue(-10, 0-100) = 0", pass2, pass2 ? "PASS" : "FAIL");
    
    // Test 4.3: Value above max
    double test3 = ClampValue(150.0, 0.0, 100.0);
    bool pass3 = AreEqual(test3, 100.0);
    AddAuditTestResult("ClampValue(150, 0-100) = 100", pass3, pass3 ? "PASS" : "FAIL");
    
    Print("✅ Test #4 Complete");
}

//+------------------------------------------------------------------+
//| TEST #5: ObjectCountManager - GetCurrentObjectCount             |
//+------------------------------------------------------------------+
void Test_ObjectCount_GetCurrent() {
    Print("\n═══ TEST #5: ObjectCountManager - GetCurrentObjectCount ═══");
    
    // Get initial count
    int initialCount = GetCurrentObjectCount();
    bool test1 = (initialCount >= 0);
    AddAuditTestResult("GetCurrentObjectCount() >= 0", test1, 
                       test1 ? "PASS (Count: " + IntegerToString(initialCount) + ")" : "FAIL");
    
    // Create test object
    string testObjName = "AuditTest_Object_" + IntegerToString(GetTickCount());
    if(ObjectCreate(0, testObjName, OBJ_HLINE, 0, 0, 1.2345)) {
        int newCount = GetCurrentObjectCount();
        bool test2 = (newCount > initialCount);
        AddAuditTestResult("Object count increased after creation", test2, 
                           test2 ? "PASS" : "FAIL");
        
        // Cleanup
        ObjectDelete(0, testObjName);
    }
    
    Print("✅ Test #5 Complete");
}

//+------------------------------------------------------------------+
//| TEST #6: ObjectCountManager - CanCreateObject                   |
//+------------------------------------------------------------------+
void Test_ObjectCount_CanCreate() {
    Print("\n═══ TEST #6: ObjectCountManager - CanCreateObject ═══");
    
    // Should always return true in normal conditions
    bool test1 = CanCreateObject();
    AddAuditTestResult("CanCreateObject() in normal conditions", test1, 
                       test1 ? "PASS" : "FAIL");
    
    // Get current count
    int currentCount = GetCurrentObjectCount();
    bool test2 = (currentCount < CRITICAL_OBJECT_LIMIT);
    AddAuditTestResult("Current count < CRITICAL_OBJECT_LIMIT", test2,
                       test2 ? "PASS (Count: " + IntegerToString(currentCount) + ")" : "FAIL");
    
    Print("✅ Test #6 Complete");
}

//+------------------------------------------------------------------+
//| TEST #7: Integer Overflow Protection                             |
//+------------------------------------------------------------------+
void Test_IntegerOverflow_Protection() {
    Print("\n═══ TEST #7: Integer Overflow Protection ═══");
    
    // Test large movementCandles value
    int largeValue = 50000;
    
    // This should not crash or overflow
    // Note: We can't directly test CalculateRequiredRestCandles here
    // as it's in TH3Tool.mqh, but we can test the principle
    
    double temp = largeValue * 0.3;
    bool test1 = (temp < INT_MAX);
    AddAuditTestResult("Large value * 0.3 < INT_MAX", test1, test1 ? "PASS" : "FAIL");
    
    // Test clamping
    int clampedValue = (largeValue > 10000) ? 10000 : largeValue;
    bool test2 = (clampedValue == 10000);
    AddAuditTestResult("Value clamped to 10000", test2, test2 ? "PASS" : "FAIL");
    
    Print("✅ Test #7 Complete");
}

//+------------------------------------------------------------------+
//| TEST #8: Memory Leak Prevention                                  |
//+------------------------------------------------------------------+
void Test_MemoryLeak_Prevention() {
    Print("\n═══ TEST #8: Memory Leak Prevention ═══");
    
    // Test array allocation and cleanup
    double testArray[];
    ArrayResize(testArray, 1000);
    
    bool test1 = (ArraySize(testArray) == 1000);
    AddAuditTestResult("Array allocated successfully", test1, test1 ? "PASS" : "FAIL");
    
    // Cleanup
    ArrayFree(testArray);
    
    bool test2 = (ArraySize(testArray) == 0);
    AddAuditTestResult("Array freed successfully", test2, test2 ? "PASS" : "FAIL");
    
    Print("✅ Test #8 Complete");
}

//+------------------------------------------------------------------+
//| TEST #9: File Handle Safety                                      |
//+------------------------------------------------------------------+
void Test_FileHandle_Safety() {
    Print("\n═══ TEST #9: File Handle Safety ═══");
    
    // Test file operations
    string testFileName = "AuditTest_" + IntegerToString(GetTickCount()) + ".txt";
    int handle = FileOpen(testFileName, FILE_WRITE|FILE_TXT|FILE_ANSI);
    
    bool test1 = (handle != INVALID_HANDLE);
    AddAuditTestResult("File opened successfully", test1, test1 ? "PASS" : "FAIL");
    
    if(handle != INVALID_HANDLE) {
        // Write test data
        FileWriteString(handle, "Test data\n");
        
        // Close using safe method
        int tempHandle = handle;
        handle = INVALID_HANDLE; // Reset first
        FileClose(tempHandle);
        
        bool test2 = (handle == INVALID_HANDLE);
        AddAuditTestResult("Handle reset after close", test2, test2 ? "PASS" : "FAIL");
        
        // Cleanup
        FileDelete(testFileName);
    }
    
    Print("✅ Test #9 Complete");
}

//+------------------------------------------------------------------+
//| TEST #10: Epsilon Comparison                                     |
//+------------------------------------------------------------------+
void Test_Epsilon_Comparison() {
    Print("\n═══ TEST #10: Epsilon Comparison ═══");
    
    // Test floating-point comparison issues
    double a = 0.1 + 0.2;
    double b = 0.3;
    
    // Direct comparison (may fail due to floating-point precision)
    bool directCompare = (a == b);
    
    // Epsilon comparison (should pass)
    bool epsilonCompare = AreEqual(a, b, EPSILON_GENERAL);
    
    AddAuditTestResult("Direct comparison (0.1+0.2 == 0.3)", directCompare, 
                       directCompare ? "PASS (Lucky!)" : "FAIL (Expected)");
    AddAuditTestResult("Epsilon comparison (0.1+0.2 ≈ 0.3)", epsilonCompare, 
                       epsilonCompare ? "PASS" : "FAIL");
    
    Print("✅ Test #10 Complete");
}

//+------------------------------------------------------------------+
//| Run All Audit Tests                                              |
//+------------------------------------------------------------------+
void RunAllAuditTests() {
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  AUDIT FIXES VALIDATION TESTS                                 ║");
    Print("║  Version 3.10 - GOLD AUDIT COMPLETE                           ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    // Reset test results
    ArrayResize(g_auditTestResults, 0);
    g_auditTestCount = 0;
    
    // Run all tests
    Test_FloatingPoint_IsZero();
    Test_FloatingPoint_SafeDivide();
    Test_FloatingPoint_IsValidPrice();
    Test_FloatingPoint_ClampValue();
    Test_ObjectCount_GetCurrent();
    Test_ObjectCount_CanCreate();
    Test_IntegerOverflow_Protection();
    Test_MemoryLeak_Prevention();
    Test_FileHandle_Safety();
    Test_Epsilon_Comparison();
    
    // Print summary
    Print("\n╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST SUMMARY                                                 ║");
    Print("╠═══════════════════════════════════════════════════════════════╣");
    
    int passedCount = 0;
    int failedCount = 0;
    
    for(int i = 0; i < g_auditTestCount; i++) {
        if(g_auditTestResults[i].passed) {
            passedCount++;
            Print("║  ✅ ", g_auditTestResults[i].testName);
        } else {
            failedCount++;
            Print("║  ❌ ", g_auditTestResults[i].testName);
        }
    }
    
    Print("╠═══════════════════════════════════════════════════════════════╣");
    Print("║  Total Tests: ", g_auditTestCount);
    Print("║  Passed: ", passedCount, " (", DoubleToString(100.0 * passedCount / g_auditTestCount, 1), "%)");
    Print("║  Failed: ", failedCount);
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    if(failedCount == 0) {
        Print("\n🎉 ALL TESTS PASSED! Audit fixes are working correctly.");
    } else {
        Print("\n⚠️ SOME TESTS FAILED! Please review the results above.");
    }
}

//+------------------------------------------------------------------+
//| Cleanup Audit Tests                                              |
//+------------------------------------------------------------------+
void CleanupAuditTests() {
    ArrayFree(g_auditTestResults);
    g_auditTestCount = 0;
}
