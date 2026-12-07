#ifndef __MMEA_TRADE_SETUP_MQH__
#define __MMEA_TRADE_SETUP_MQH__
#include "Config.mqh"

//====================================================================
// Trade setup
//====================================================================
class CMMTradeSetup
{
 public:
   bool HasSL;
   bool HasEntry;
   double SL;
   double Entry;
   double TP;
   double ActualSL;
   double ActualTP;
   double Lots;
   ENUM_MMEA_RISK_TYPE RiskType;
   double RiskValue;
   double RiskPercent;
   double RiskMoney;
   double RiskDistance;
   double SpreadPoints;
   ENUM_MMEA_SETUP_DIRECTION Direction;
   ENUM_ORDER_TYPE OrderType;
   bool Valid;
   string Error;
   CMMTradeSetup()
   {
      Reset();
   }
   void Reset()
   {
      HasSL = false;
      HasEntry = false;
      SL = 0.0;
      Entry = 0.0;
      TP = 0.0;
      ActualSL = 0.0;
      ActualTP = 0.0;
      Lots = 0.0;
      RiskType = MMEA_RISK_PERCENT;
      RiskValue = 0.0;
      RiskPercent = 0.0;
      RiskMoney = 0.0;
      RiskDistance = 0.0;
      SpreadPoints = 0.0;
      Direction = MMEA_DIRECTION_NONE;
      OrderType = (ENUM_ORDER_TYPE)-1;
      Valid = false;
      Error = "";
   }
};
#endif