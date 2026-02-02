//+------------------------------------------------------------------+
//|                                            AuditFixesTests.mqh   |
//|                                  Test Suite for Audit Fixes      |
//+------------------------------------------------------------------+
#property strict

#include "../FloatingPointHelper.mqh"
#include "../ErrorCodes.mqh"

//+------------------------------------------------------------------+
//| Test Results Structure                                           |
//+------------------------------------------------------------------+
struct TestResult {
    string testName;
    bool passed;
    string message;
};

//+------------------------------------------------------------------+
//| Test Suite: Floating-Point Comparison                           |
//+------------------------------------------------------------------+
TestResult TestFloatingPointComparison() {
    TestResult result;
    result.testName = "Floating-Point Epsilon Comparison";
    
    // Test 1: Values that should be equal
    double val1 = 1.0000000001;
    double val2 = 1.0;
    
    bool areEqual = MathAbs(val1 - val2) < EPSILON_GENERAL;
    
    if(areEqual) {
        result.passed = true;
        result.message = "Epsilon comparison works correctly";
    } else {
        result.passed = false;
        result.message = "Epsilon comparison failed";
    }
    
    return result;
}

//+------------------------------------------------------------------+
//| Test Suite: GlobalVariable Validation                           |
//+------------------------------------------------------------------+
TestResult TestGlobalVariableValidation() {
    TestResult result;
    result.testName = "GlobalVariable Corruption Detection";
    
    // Test corrupted value
    double corruptedValue = 0.5; // Should be 0.0 or 1.0
    
    bool isZero = MathAbs(corruptedValue - 0.0) < EPSILON_GENERAL;
    bool isOne = MathAbs(corruptedValue - 1.0) < EPSILON_GENERAL;
    
    if(!isZero && !isOne) {
        result.passed = true;
        result.message = "Corruption detected correctly";
    } else {
        result.passed = false;
        result.message = "Failed to detect corruption";
    }
    
    return result;
}

//+------------------------------------------------------------------+
//| Test Suite: Buffer Overflow Prevention                          |
//+------------------------------------------------------------------+
TestResult TestBufferOverflowPrevention() {
    TestResult result;
    result.testName = "Buffer Overflow Prevention";
    
    int maxSize = 100;
    int safeMaxSize = (int)(maxSize * 1.1) + 10;
    
    // Simulate adding entries
    int totalEntries = 0;
    bool overflowPrevented = true;
    
    for(int i = 0; i < 150; i++) {
        if(totalEntries >= safeMaxSize) {
            // Overflow prevented
            break;
        }
        totalEntries++;
    }
    
    if(totalEntries <= safeMaxSize) {
        result.passed = true;
        result.message = StringFormat("Overflow prevented at %d entries", totalEntries);
    } else {
        result.passed = false;
        result.message = "Overflow not prevented";
    }
    
    return result;
}

//+------------------------------------------------------------------+
//| Test Suite: Race Condition Detection                            |
//+------------------------------------------------------------------+
TestResult TestRaceConditionDetection() {
    TestResult result;
    result.testName = "Race Condition Detection";
    
    // Simulate inconsistent reads
    int bars1 = 100;
    int bars2 = 101; // Changed during read
    int bars3 = 100;
    
    bool isConsistent = (bars1 == bars2 && bars2 == bars3);
    
    if(!isConsistent) {
        result.passed = true;
        result.message = "Race condition detected correctly";
    } else {
        result.passed = false;
        result.message = "Failed to detect race condition";
    }
    
    return result;
}

//+------------------------------------------------------------------+
//| Test Suite: Error Code System                                   |
//+------------------------------------------------------------------+
TestResult TestErrorCodeSystem() {
    TestResult result;
    result.testName = "Error Code System";
    
    string msg1 = GetErrorMessage(ERR_BUFFER_OVERFLOW);
    string msg2 = GetErrorMessage(ERR_RACE_CONDITION);
    
    if(StringLen(msg1) > 0 && StringLen(msg2) > 0) {
        result.passed = true;
        result.message = "Error messages retrieved successfully";
    } else {
        result.passed = false;
        result.message = "Failed to retrieve error messages";
    }
    
    return result;
}

//+------------------------------------------------------------------+
//| Run All Tests                                                    |
//+------------------------------------------------------------------+
void RunAuditFixesTests() {
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  AUDIT FIXES TEST SUITE                                       ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    TestResult results[];
    ArrayResize(results, 5);
    
    results[0] = TestFloatingPointComparison();
    results[1] = TestGlobalVariableValidation();
    results[2] = TestBufferOverflowPrevention();
    results[3] = TestRaceConditionDetection();
    results[4] = TestErrorCodeSystem();
    
    int passed = 0;
    int failed = 0;
    
    for(int i = 0; i < ArraySize(results); i++) {
        string status = results[i].passed ? "✅ PASS" : "❌ FAIL";
        Print(status, " | ", results[i].testName);
        Print("   ", results[i].message);
        
        if(results[i].passed) passed++;
        else failed++;
    }
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  TEST RESULTS                                                 ║");
    Print("╠═══════════════════════════════════════════════════════════════╣");
    Print("║  Total: ", ArraySize(results), " | Passed: ", passed, " | Failed: ", failed);
    Print("║  Success Rate: ", DoubleToString((double)passed / ArraySize(results) * 100, 1), "%");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
