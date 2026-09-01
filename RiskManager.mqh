#ifndef __MMEA_RISK_MANAGER_MQH__
#define __MMEA_RISK_MANAGER_MQH__
#include "Config.mqh"

//====================================================================
// Risk manager
//====================================================================
class CMMRiskManager
{
 private:
   double m_riskPercent;

 public:
   CMMRiskManager()
   {
      m_riskPercent = 1.0;
   }
   void SetRiskPercent(const double value)
   {
      m_riskPercent = MathMax(0.01, MathMin(100.0, value));
   }
   double RiskPercent() const
   {
      return m_riskPercent;
   }
   double RiskMoney() const
   {
      double balance = AccountInfoDouble(ACCOUNT_BALANCE);
      return balance * m_riskPercent / 100.0;
   }
   double NormalizeVolume(const double volume) const
   {
      double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double maxVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
      double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      if (step <= 0.0)
         return 0.0;
      if (volume < minVolume)
         return 0.0;
      double result = MathFloor(volume / step + 1e-10) * step;
      result = MathMin(result, maxVolume);
      if (result < minVolume)
         return 0.0;
      int digits = 0;
      double testStep = step;
      while (digits < 8 && MathAbs(testStep - NormalizeDouble(testStep, digits)) > 0.000000001)
      {
         digits++;
      }
      return NormalizeDouble(result, digits);
   }
   double CalculateLots(const ENUM_ORDER_TYPE direction,
                        const double entry,
                        const double sl) const
   {
      if (entry <= 0.0 || sl <= 0.0)
      {
         return 0.0;
      }
      double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      if (MathAbs(entry - sl) < point)
      {
         return 0.0;
      }
      double profit = 0.0;
      if (!OrderCalcProfit(direction, _Symbol, 1.0, entry, sl, profit))
      {
         return 0.0;
      }
      double lossPerLot = MathAbs(profit);
      if (lossPerLot <= 0.0)
         return 0.0;
      double rawLots = RiskMoney() / lossPerLot;
      return NormalizeVolume(rawLots);
   }
};
#endif