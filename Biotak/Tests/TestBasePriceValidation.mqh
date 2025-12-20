//+------------------------------------------------------------------+
//| TestBasePriceValidation.mqh                                       |
//| Property-based tests for base price validation                    |
//+------------------------------------------------------------------+

#include "../BasePriceManager.mqh"

//+------------------------------------------------------------------+
//| Property 1: Validation threshold enforcement                      |
//| Feature: mt4-base-price-sanity-check, Property 1                 |
//| For any restored base price and current bid price, the           |
//| validation function should accept the restored price if and      |
//| only if the percentage difference is <= 10%                      |
//+------------------------------------------------------------------+
bool TestProperty_ValidationThresholdEnforcement()
{
    Print("========================================");
    Print("Property Test 1: Validation Threshold Enforcement");
    Print("========================================");
    
    int testCount = 100;  // Run 100 random test cases
    int passCount = 0;
    int failCount = 0;
    
    for(int i = 0; i < testCount; i++)
    {
        // Generate random base price (between 0.5 and 5000.0)
        double basePrice = 0.5 + (MathRand() / 32767.0) * 4999.5;
        
        // Generate random percentage difference (-20% to +20%)
        double percentDiff = -20.0 + (MathRand() / 32767.0) * 40.0;
        
        // Calculate bid price based on percentage difference
        double bidPrice = basePrice * (1.0 + percentDiff / 100.0);
        
        // Call validation function
        double validatedPrice = 0.0;
        bool result = ValidateRestoredBasePrice(basePrice, bidPrice, validatedPrice);
        
        // Calculate actual percentage difference
        double actualDiff = MathAbs((basePrice - bidPrice) / bidPrice) * 100.0;
        
        // Expected result: accept if diff <= 10%, reject if diff > 10%
        bool expectedResult = (actualDiff <= 10.0);
        
        // Verify result matches expectation
        if(result == expectedResult)
        {
            // Verify validated price is correct
            double expectedPrice = expectedResult ? basePrice : bidPrice;
            if(MathAbs(validatedPrice - expectedPrice) < 0.00001)
            {
                passCount++;
            }
            else
            {
                Print("❌ FAIL: Test ", i, " - Validated price incorrect");
                Print("   Base: ", DoubleToString(basePrice, 5), 
                      ", Bid: ", DoubleToString(bidPrice, 5),
                      ", Diff: ", DoubleToString(actualDiff, 2), "%");
                Print("   Expected price: ", DoubleToString(expectedPrice, 5),
                      ", Got: ", DoubleToString(validatedPrice, 5));
                failCount++;
            }
        }
        else
        {
            Print("❌ FAIL: Test ", i, " - Validation result incorrect");
            Print("   Base: ", DoubleToString(basePrice, 5), 
                  ", Bid: ", DoubleToString(bidPrice, 5),
                  ", Diff: ", DoubleToString(actualDiff, 2), "%");
            Print("   Expected: ", (expectedResult ? "ACCEPT" : "REJECT"),
                  ", Got: ", (result ? "ACCEPT" : "REJECT"));
            failCount++;
        }
    }
    
    Print("========================================");
    Print("Property Test 1 Results:");
    Print("  Total: ", testCount);
    Print("  Passed: ", passCount);
    Print("  Failed: ", failCount);
    Print("========================================");
    
    return (failCount == 0);
}

//+------------------------------------------------------------------+
//| Edge case test: Zero bid price                                   |
//+------------------------------------------------------------------+
bool TestEdgeCase_ZeroBidPrice()
{
    Print("Test: Zero Bid Price");
    
    double restoredPrice = 100.0;
    double bidPrice = 0.0;
    double validatedPrice = 0.0;
    
    bool result = ValidateRestoredBasePrice(restoredPrice, bidPrice, validatedPrice);
    
    // Should accept restored price as fallback
    bool pass = (result == true && MathAbs(validatedPrice - restoredPrice) < 0.00001);
    
    Print(pass ? "✅ PASS" : "❌ FAIL");
    return pass;
}

//+------------------------------------------------------------------+
//| Edge case test: Zero restored price                              |
//+------------------------------------------------------------------+
bool TestEdgeCase_ZeroRestoredPrice()
{
    Print("Test: Zero Restored Price");
    
    double restoredPrice = 0.0;
    double bidPrice = 100.0;
    double validatedPrice = 0.0;
    
    bool result = ValidateRestoredBasePrice(restoredPrice, bidPrice, validatedPrice);
    
    // Should reject and use bid price
    bool pass = (result == false && MathAbs(validatedPrice - bidPrice) < 0.00001);
    
    Print(pass ? "✅ PASS" : "❌ FAIL");
    return pass;
}

//+------------------------------------------------------------------+
//| Edge case test: Negative prices                                  |
//+------------------------------------------------------------------+
bool TestEdgeCase_NegativePrices()
{
    Print("Test: Negative Prices");
    
    bool pass1 = true;
    bool pass2 = true;
    
    // Test negative restored price
    double validatedPrice1 = 0.0;
    bool result1 = ValidateRestoredBasePrice(-100.0, 100.0, validatedPrice1);
    pass1 = (result1 == false && MathAbs(validatedPrice1 - 100.0) < 0.00001);
    
    // Test negative bid price
    double validatedPrice2 = 0.0;
    bool result2 = ValidateRestoredBasePrice(100.0, -100.0, validatedPrice2);
    pass2 = (result2 == true && MathAbs(validatedPrice2 - 100.0) < 0.00001);
    
    bool pass = pass1 && pass2;
    Print(pass ? "✅ PASS" : "❌ FAIL");
    return pass;
}

//+------------------------------------------------------------------+
//| Boundary test: Exactly 10% difference                            |
//+------------------------------------------------------------------+
bool TestBoundary_Exactly10Percent()
{
    Print("Test: Exactly 10% Difference");
    
    double restoredPrice = 100.0;
    double bidPrice = 110.0;  // Exactly 10% higher
    double validatedPrice = 0.0;
    
    bool result = ValidateRestoredBasePrice(restoredPrice, bidPrice, validatedPrice);
    
    // Should accept (threshold is <=10%)
    bool pass = (result == true && MathAbs(validatedPrice - restoredPrice) < 0.00001);
    
    Print(pass ? "✅ PASS" : "❌ FAIL");
    return pass;
}

//+------------------------------------------------------------------+
//| Property 2: M1 power consistency                                  |
//| Feature: mt4-base-price-sanity-check, Property 2                 |
//| For any validated base price, the calculated M1 power should     |
//| equal the base price multiplied by 0.0208 (2.08%)               |
//+------------------------------------------------------------------+
bool TestProperty_M1PowerConsistency()
{
    Print("========================================");
    Print("Property Test 2: M1 Power Consistency");
    Print("========================================");
    
    int testCount = 100;  // Run 100 random test cases
    int passCount = 0;
    int failCount = 0;
    
    for(int i = 0; i < testCount; i++)
    {
        // Generate random base price (between 0.1 and 10000.0)
        double basePrice = 0.1 + (MathRand() / 32767.0) * 9999.9;
        
        // Calculate M1 power using the function
        double calculatedM1 = CalculateM1PowerForBasePrice(basePrice);
        
        // Expected M1 power: basePrice * 0.0208
        double expectedM1 = basePrice * 0.0208;
        
        // Verify they match (with small tolerance for floating point)
        double tolerance = 0.0000001;
        if(MathAbs(calculatedM1 - expectedM1) < tolerance)
        {
            passCount++;
        }
        else
        {
            Print("❌ FAIL: Test ", i);
            Print("   Base Price: ", DoubleToString(basePrice, 5));
            Print("   Expected M1: ", DoubleToString(expectedM1, 8));
            Print("   Calculated M1: ", DoubleToString(calculatedM1, 8));
            Print("   Difference: ", DoubleToString(MathAbs(calculatedM1 - expectedM1), 10));
            failCount++;
        }
    }
    
    Print("========================================");
    Print("Property Test 2 Results:");
    Print("  Total: ", testCount);
    Print("  Passed: ", passCount);
    Print("  Failed: ", failCount);
    Print("========================================");
    
    return (failCount == 0);
}

//+------------------------------------------------------------------+
//| Test M1 power consistency after validation                       |
//+------------------------------------------------------------------+
bool TestM1PowerAfterValidation()
{
    Print("Test: M1 Power After Validation");
    
    // Test case 1: Accepted restored price
    double restoredPrice = 100.0;
    double bidPrice = 105.0;  // Within 10%
    double validatedPrice = 0.0;
    
    ValidateRestoredBasePrice(restoredPrice, bidPrice, validatedPrice);
    double m1Power = CalculateM1PowerForBasePrice(validatedPrice);
    double expectedM1 = validatedPrice * 0.0208;
    
    bool pass1 = (MathAbs(m1Power - expectedM1) < 0.0000001);
    
    // Test case 2: Rejected restored price (use bid)
    restoredPrice = 100.0;
    bidPrice = 150.0;  // More than 10%
    validatedPrice = 0.0;
    
    ValidateRestoredBasePrice(restoredPrice, bidPrice, validatedPrice);
    m1Power = CalculateM1PowerForBasePrice(validatedPrice);
    expectedM1 = validatedPrice * 0.0208;
    
    bool pass2 = (MathAbs(m1Power - expectedM1) < 0.0000001);
    
    bool pass = pass1 && pass2;
    Print(pass ? "✅ PASS" : "❌ FAIL");
    return pass;
}

//+------------------------------------------------------------------+
//| Run all validation tests                                         |
//+------------------------------------------------------------------+
void RunBasePriceValidationTests()
{
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  BASE PRICE VALIDATION TESTS                                  ║");
    Print("╚═══════════════════════════════════════════════════════════════╝");
    
    int totalTests = 0;
    int passedTests = 0;
    
    // Property tests
    totalTests++;
    if(TestProperty_ValidationThresholdEnforcement()) passedTests++;
    
    totalTests++;
    if(TestProperty_M1PowerConsistency()) passedTests++;
    
    totalTests++;
    if(TestM1PowerAfterValidation()) passedTests++;
    
    // Edge case tests
    totalTests++;
    if(TestEdgeCase_ZeroBidPrice()) passedTests++;
    
    totalTests++;
    if(TestEdgeCase_ZeroRestoredPrice()) passedTests++;
    
    totalTests++;
    if(TestEdgeCase_NegativePrices()) passedTests++;
    
    // Boundary test
    totalTests++;
    if(TestBoundary_Exactly10Percent()) passedTests++;
    
    Print("╔═══════════════════════════════════════════════════════════════╗");
    Print("║  FINAL RESULTS: ", passedTests, "/", totalTests, " tests passed");
    Print("╚═══════════════════════════════════════════════════════════════╝");
}
