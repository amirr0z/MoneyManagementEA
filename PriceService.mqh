#ifndef __MMEA_PRICE_SERVICE_MQH__
#define __MMEA_PRICE_SERVICE_MQH__
#include "Config.mqh"

//====================================================================
// Price service
//====================================================================
class CMMPriceService
{
 private:
   double m_point;
   int m_digits;

 public:
   CMMPriceService()
   {
      m_point = 0.0;
      m_digits = 0;
   }
   bool Initialize()
   {
      m_point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      m_digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
      return m_point > 0.0;
   }
   double Normalize(const double price) const
   {
      return NormalizeDouble(price, m_digits);
   }
   double Bid() const
   {
      return SymbolInfoDouble(_Symbol, SYMBOL_BID);
   }
   double Ask() const
   {
      return SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   }
   double Point() const
   {
      return m_point;
   }
   int Digits() const
   {
      return m_digits;
   }
   double SpreadPoints() const
   {
      if (InpSpreadMode == MMEA_SPREAD_IGNORE)
      {
         return 0.0;
      }
      if (InpSpreadMode == MMEA_SPREAD_MANUAL)
      {
         return MathMax(0.0, InpManualSpreadPoints);
      }
      double bid = Bid();
      double ask = Ask();
      if (bid <= 0.0 || ask <= 0.0)
      {
         return 0.0;
      }
      return MathMax(0.0,
                     (ask - bid) / Point());
   }
   double SpreadDistance() const
   {
      return SpreadPoints() * Point();
   }
   double StopsLevelDistance() const
   {
      long stops = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
      return MathMax(0.0,
                     (double)stops * Point());
   }
   double FreezeLevelDistance() const
   {
      long freeze = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL);
      return MathMax(0.0,
                     (double)freeze * Point());
   }
};
#endif