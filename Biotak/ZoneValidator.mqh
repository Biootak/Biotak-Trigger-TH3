//+------------------------------------------------------------------+
//|                                                ZoneValidator.mqh |
//|                                  Copyright 2025, Biotak Project  |
//|                                    Zone Validation & Safety      |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Biotak Project"
#property link      "https://www.mql5.com"
#property strict

#include "ConstantsAndEnums.mqh"
#include "ZoneConstants.mqh"

//+------------------------------------------------------------------+
//| Validate Input Arrays                                            |
//| اعتبارسنجی آرایه‌های ورودی                                        |
//+------------------------------------------------------------------+
bool ValidateInputArrays(const SLevelRawData &levels[], int &outCount)
{
    outCount = ArraySize(levels);
    
    if(outCount <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateInputArrays: Empty levels array");
        #endif
        return false;
    }
    
    // Check for NULL prices
    for(int i = 0; i < outCount; i++) {
        if(levels[i].price <= 0) {
            #ifdef ENABLE_DEBUG_LOGS
            Print("❌ ValidateInputArrays: Invalid price at index ", i, ": ", levels[i].price);
            #endif
            return false;
        }
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate Step Size                                               |
//| اعتبارسنجی اندازه گام                                             |
//+------------------------------------------------------------------+
bool ValidateStepSize(double stepSize)
{
    if(stepSize <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateStepSize: Invalid stepSize=", stepSize);
        #endif
        return false;
    }
    
    // Check for unreasonably large step (> 50% of typical price)
    double typicalPrice = (Bid + Ask) / 2.0;
    if(typicalPrice > 0 && stepSize > typicalPrice * 0.5) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ ValidateStepSize: Suspiciously large stepSize=", stepSize, 
              " (> 50% of price=", typicalPrice, ")");
        #endif
        // Don't fail, just warn
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate Style Config                                            |
//| اعتبارسنجی تنظیمات استایل                                         |
//+------------------------------------------------------------------+
bool ValidateStyleConfig(const SStyleConfig &config)
{
    // Validate zone height percent
    if(config.zoneHeightPercent < 0 || config.zoneHeightPercent > 1.0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateStyleConfig: Invalid zoneHeightPercent=", config.zoneHeightPercent,
              " (must be 0.0-1.0)");
        #endif
        return false;
    }
    
    // Validate transparency
    if(config.zoneTransparency < 0 || config.zoneTransparency > 100) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateStyleConfig: Invalid zoneTransparency=", config.zoneTransparency,
              " (must be 0-100)");
        #endif
        return false;
    }
    
    // Validate base multiplier (CRITICAL: prevent division by zero)
    if(config.baseMultiplier < 1) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateStyleConfig: Invalid baseMultiplier=", config.baseMultiplier,
              " (must be >= 1)");
        #endif
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate Zone Height                                             |
//| اعتبارسنجی ارتفاع زون                                            |
//+------------------------------------------------------------------+
bool ValidateZoneHeight(double zoneHeight, double stepSize)
{
    if(zoneHeight <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateZoneHeight: Invalid zoneHeight=", zoneHeight);
        #endif
        return false;
    }
    
    // Zone height should not exceed step size
    if(zoneHeight > stepSize) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ ValidateZoneHeight: Zone height (", zoneHeight, 
              ") exceeds step size (", stepSize, ")");
        #endif
        // Don't fail, just warn
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate Zone Geometry                                           |
//| اعتبارسنجی هندسه زون                                             |
//+------------------------------------------------------------------+
SZoneValidationResult ValidateZoneGeometry(
    double prevPrice, 
    double currentPrice,
    double zoneHeight)
{
    SZoneValidationResult result;
    result.isValid = false;
    result.errorCode = ZONE_ERROR_NONE;
    result.errorMessage = "";
    
    // Check for invalid prices
    if(prevPrice <= 0 || currentPrice <= 0) {
        result.errorCode = ZONE_ERROR_INVALID_PRICES;
        result.errorMessage = "Invalid prices: prev=" + DoubleToString(prevPrice, Digits) +
                            ", current=" + DoubleToString(currentPrice, Digits);
        return result;
    }
    
    // Check for equal prices
    if(MathAbs(prevPrice - currentPrice) < Point) {
        result.errorCode = ZONE_ERROR_EQUAL_PRICES;
        result.errorMessage = "Prices are equal (no zone needed)";
        return result;
    }
    
    // Check zone height
    if(zoneHeight <= 0) {
        result.errorCode = ZONE_ERROR_INVALID_HEIGHT;
        result.errorMessage = "Invalid zone height: " + DoubleToString(zoneHeight, Digits);
        return result;
    }
    
    // Calculate midpoint and boundaries
    double midPoint = (prevPrice + currentPrice) / 2.0;
    double topPrice = midPoint + zoneHeight;
    double bottomPrice = midPoint - zoneHeight;
    
    // Check for inverted bounds
    if(topPrice <= bottomPrice) {
        result.errorCode = ZONE_ERROR_INVERTED_BOUNDS;
        result.errorMessage = "Inverted bounds: top=" + DoubleToString(topPrice, Digits) +
                            ", bottom=" + DoubleToString(bottomPrice, Digits);
        return result;
    }
    
    // Check for reasonable range (not too far from current price)
    // استفاده از cached market price برای بهینه‌سازی
    double currentMarketPrice = GetCachedMarketPrice();
    if(currentMarketPrice > 0) {
        double maxReasonableDistance = currentMarketPrice * 2.0; // 200% of current price
        
        if(MathAbs(topPrice - currentMarketPrice) > maxReasonableDistance ||
           MathAbs(bottomPrice - currentMarketPrice) > maxReasonableDistance) {
            result.errorCode = ZONE_ERROR_OUT_OF_RANGE;
            result.errorMessage = "Zone too far from current price";
            // Don't fail, just warn
            #ifdef ENABLE_DEBUG_LOGS
            Print("⚠️ ValidateZoneGeometry: ", result.errorMessage);
            #endif
        }
    }
    
    // All checks passed
    result.isValid = true;
    return result;
}

//+------------------------------------------------------------------+
//| Validate Complete Configuration                                  |
//| اعتبارسنجی کامل تنظیمات                                          |
//+------------------------------------------------------------------+
bool ValidateCompleteConfig(
    const SLevelRawData &levels[],
    double stepSize,
    const SStyleConfig &config,
    int &outCount,
    double &outZoneHeight)
{
    // PERF FIX: Single-pass validation (avoid redundant checks)
    outCount = ArraySize(levels);
    
    // Combined validation in one pass
    if(outCount <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateCompleteConfig: Empty levels array");
        #endif
        return false;
    }
    
    if(stepSize <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateCompleteConfig: Invalid stepSize=", stepSize);
        #endif
        return false;
    }
    
    // Validate config (inline for performance)
    if(config.zoneHeightPercent < 0 || config.zoneHeightPercent > 1.0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateCompleteConfig: Invalid zoneHeightPercent=", config.zoneHeightPercent);
        #endif
        return false;
    }
    
    if(config.zoneTransparency < 0 || config.zoneTransparency > 100) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateCompleteConfig: Invalid zoneTransparency=", config.zoneTransparency);
        #endif
        return false;
    }
    
    if(config.baseMultiplier < 1) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateCompleteConfig: Invalid baseMultiplier=", config.baseMultiplier);
        #endif
        return false;
    }
    
    // Check for NULL prices (quick scan)
    for(int i = 0; i < outCount; i++) {
        if(levels[i].price <= 0) {
            #ifdef ENABLE_DEBUG_LOGS
            Print("❌ ValidateCompleteConfig: Invalid price at index ", i, ": ", levels[i].price);
            #endif
            return false;
        }
    }
    
    // Calculate and validate zone height
    outZoneHeight = stepSize * config.zoneHeightPercent * 0.5;
    if(outZoneHeight <= 0) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ ValidateCompleteConfig: Invalid zoneHeight=", outZoneHeight);
        #endif
        return false;
    }
    
    #ifdef ENABLE_DEBUG_LOGS
    Print("✅ ValidateCompleteConfig: All validations passed");
    Print("   Count=", outCount, ", StepSize=", DoubleToString(stepSize, Digits),
          ", ZoneHeight=", DoubleToString(outZoneHeight, Digits));
    #endif
    
    return true;
}
