#ifndef __MMEA_RISK_MANAGER_MQH__
#define __MMEA_RISK_MANAGER_MQH__
#include "Config.mqh"

//====================================================================
// Risk manager
//====================================================================
class CMMRiskManager
{
 private:
   ENUM_MMEA_RISK_TYPE m_riskType;
   double m_riskValues[3];

 public:
   CMMRiskManager()
   {
      m_riskType = MMEA_RISK_PERCENT;
      m_riskValues[MMEA_RISK_LOTS] = 0.10;
      m_riskValues[MMEA_RISK_AMOUNT] = 10.0;
      m_riskValues[MMEA_RISK_PERCENT] = 0.5;
   }
   void SetRiskType(const ENUM_MMEA_RISK_TYPE type)
   {
      if (type >= MMEA_RISK_LOTS && type <= MMEA_RISK_PERCENT)
         m_riskType = type;
   }
   ENUM_MMEA_RISK_TYPE RiskType() const
   {
      return m_riskType;
   }
   void CycleRiskType()
   {
      if (m_riskType == MMEA_RISK_PERCENT)
         m_riskType = MMEA_RISK_LOTS;
      else if (m_riskType == MMEA_RISK_LOTS)
         m_riskType = MMEA_RISK_AMOUNT;
      else
         m_riskType = MMEA_RISK_PERCENT;
   }
   bool SetRiskValue(const double value)
   {
      if (value <= 0.0)
         return false;
      if (m_riskType == MMEA_RISK_PERCENT && value > 100.0)
         return false;
      if (m_riskType == MMEA_RISK_LOTS)
      {
         double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
         double maxVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
         if (value < minVolume || value > maxVolume)
            return false;
         double normalized = NormalizeVolume(value);
         if (normalized <= 0.0)
            return false;
         m_riskValues[m_riskType] = normalized;
         return true;
      }
      m_riskValues[m_riskType] = value;
      return true;
   }
   double RiskValue() const
   {
      return m_riskValues[m_riskType];
   }
   double RiskMoney() const
   {
      if (m_riskType == MMEA_RISK_AMOUNT)
         return m_riskValues[m_riskType];
      if (m_riskType == MMEA_RISK_PERCENT)
         return AccountInfoDouble(ACCOUNT_BALANCE) * m_riskValues[m_riskType] / 100.0;
      return 0.0;
   }
   double NormalizeVolume(const double volume) const
   {
      double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double maxVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
      double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      if (step <= 0.0 || volume < minVolume)
         return 0.0;
      double result = MathFloor(volume / step + 1e-10) * step;
      result = MathMin(result, maxVolume);
      if (result < minVolume)
         return 0.0;
      int digits = 0;
      double testStep = step;
      while (digits < 8 && MathAbs(testStep - NormalizeDouble(testStep, digits)) > 0.000000001)
         digits++;
      return NormalizeDouble(result, digits);
   }
   double CalculateRiskMoney(const ENUM_ORDER_TYPE direction,
                             const double entry,
                             const double sl,
                             const double lots) const
   {
      if (lots <= 0.0 || entry <= 0.0 || sl <= 0.0)
         return 0.0;
      double profit = 0.0;
      if (!OrderCalcProfit(direction, _Symbol, lots, entry, sl, profit))
         return 0.0;
      return MathAbs(profit);
   }
   double CalculateLots(const ENUM_ORDER_TYPE direction,
                        const double entry,
                        const double sl) const
   {
      if (entry <= 0.0 || sl <= 0.0 || MathAbs(entry - sl) < SymbolInfoDouble(_Symbol, SYMBOL_POINT))
         return 0.0;
      if (m_riskType == MMEA_RISK_LOTS)
         return NormalizeVolume(m_riskValues[m_riskType]);

      double profit = 0.0;
      if (!OrderCalcProfit(direction, _Symbol, 1.0, entry, sl, profit))
         return 0.0;
      double lossPerLot = MathAbs(profit);
      if (lossPerLot <= 0.0)
         return 0.0;
      return NormalizeVolume(RiskMoney() / lossPerLot);
   }
};
#endif