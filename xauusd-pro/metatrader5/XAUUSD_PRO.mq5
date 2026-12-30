//+------------------------------------------------------------------+
//| XAUUSD PRO Hybrid SMC - MetaTrader 5 custom indicator             |
//| v1.0: 5m sweep + structure break + FVG retest, 15m EMA bias       |
//| Educational research tool. Signals are not guaranteed profitable. |
//+------------------------------------------------------------------+
#property version   "1.00"
#property indicator_chart_window
#property indicator_buffers 2
#property indicator_plots   2
#property indicator_type1   DRAW_ARROW
#property indicator_color1  clrLime
#property indicator_label1  "Potential BUY"
#property indicator_type2   DRAW_ARROW
#property indicator_color2  clrTomato
#property indicator_label2  "Potential SELL"

input int InpPivotLen=3;
input int InpMaxSignalsPerDay=5;
input int InpFastEMA=50;
input int InpSlowEMA=200;
input int InpRSIPeriod=14;
input double InpMinBodyATR=0.55;
input double InpSLBufferATR=0.20;
input bool InpUseSessionFilter=true;
input int InpLondonStartHour=7;  // broker server time; adjust to broker
input int InpLondonEndHour=11;
input int InpNYStartHour=13;     // broker server time; adjust to broker
input int InpNYEndHour=16;

double BuyBuffer[];
double SellBuffer[];
int hFast=INVALID_HANDLE, hSlow=INVALID_HANDLE, hRSI=INVALID_HANDLE, hATR=INVALID_HANDLE;

int OnInit()
{
   if(_Period!=PERIOD_M5) { Print("XAUUSD PRO is designed for M5 charts."); }
   SetIndexBuffer(0,BuyBuffer,INDICATOR_DATA);
   SetIndexBuffer(1,SellBuffer,INDICATOR_DATA);
   PlotIndexSetInteger(0,PLOT_ARROW,233);
   PlotIndexSetInteger(1,PLOT_ARROW,234);
   ArraySetAsSeries(BuyBuffer,true);
   ArraySetAsSeries(SellBuffer,true);
   hFast=iMA(_Symbol,PERIOD_M15,InpFastEMA,0,MODE_EMA,PRICE_CLOSE);
   hSlow=iMA(_Symbol,PERIOD_M15,InpSlowEMA,0,MODE_EMA,PRICE_CLOSE);
   hRSI=iRSI(_Symbol,PERIOD_M5,InpRSIPeriod,PRICE_CLOSE);
   hATR=iATR(_Symbol,PERIOD_M5,14);
   if(hFast==INVALID_HANDLE || hSlow==INVALID_HANDLE || hRSI==INVALID_HANDLE || hATR==INVALID_HANDLE)
      return INIT_FAILED;
   IndicatorSetString(INDICATOR_SHORTNAME,"XAUUSD PRO Hybrid SMC v1.0");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(hFast!=INVALID_HANDLE) IndicatorRelease(hFast);
   if(hSlow!=INVALID_HANDLE) IndicatorRelease(hSlow);
   if(hRSI!=INVALID_HANDLE) IndicatorRelease(hRSI);
   if(hATR!=INVALID_HANDLE) IndicatorRelease(hATR);
}

bool PivotHigh(const double &high[],int i,int len,int total)
{
   if(i-len<0 || i+len>=total) return false;
   for(int k=1;k<=len;k++) if(high[i]<=high[i-k] || high[i]<high[i+k]) return false;
   return true;
}
bool PivotLow(const double &low[],int i,int len,int total)
{
   if(i-len<0 || i+len>=total) return false;
   for(int k=1;k<=len;k++) if(low[i]>=low[i-k] || low[i]>low[i+k]) return false;
   return true;
}

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],
                const double &open[],const double &high[],const double &low[],const double &close[],
                const long &tick_volume[],const long &volume[],const int &spread[])
{
   if(rates_total<300) return 0;
   ArraySetAsSeries(time,true); ArraySetAsSeries(open,true); ArraySetAsSeries(high,true);
   ArraySetAsSeries(low,true); ArraySetAsSeries(close,true);
   ArraySetAsSeries(BuyBuffer,true); ArraySetAsSeries(SellBuffer,true);

   double fast[],slow[],rsi[],atr[];
   ArraySetAsSeries(fast,true); ArraySetAsSeries(slow,true); ArraySetAsSeries(rsi,true); ArraySetAsSeries(atr,true);
   int need=MathMin(rates_total,1500);
   if(CopyBuffer(hFast,0,0,need,fast)<=0 || CopyBuffer(hSlow,0,0,need,slow)<=0 ||
      CopyBuffer(hRSI,0,0,need,rsi)<=0 || CopyBuffer(hATR,0,0,need,atr)<=0) return prev_calculated;

   int limit=(prev_calculated==0 ? need-1 : MathMin(need-1,rates_total-prev_calculated+InpPivotLen+5));
   for(int i=limit;i>=0;i--) { BuyBuffer[i]=EMPTY_VALUE; SellBuffer[i]=EMPTY_VALUE; }

   // Rebuild state chronologically across the available history for stable historical arrows.
   double swingH=0,swingL=0,sweepLow=0,sweepHigh=0,zoneTop=0,zoneBottom=0;
   bool bullSweep=false,bearSweep=false,bullBreak=false,bearBreak=false,bullZone=false,bearZone=false;
   int dayCount=0; int lastDay=-1;
   for(int i=need-1-InpPivotLen;i>=1;i--)
   {
      MqlDateTime dt; TimeToStruct(time[i],dt);
      int dayKey=dt.year*1000+dt.day_of_year;
      if(dayKey!=lastDay) { dayCount=0; lastDay=dayKey; }
      int pivotIndex=i+InpPivotLen;
      if(PivotHigh(high,pivotIndex,InpPivotLen,need)) swingH=high[pivotIndex];
      if(PivotLow(low,pivotIndex,InpPivotLen,need)) swingL=low[pivotIndex];

      bool sessionOK=true;
      if(InpUseSessionFilter)
      {
         int hr=dt.hour;
         sessionOK=((hr>=InpLondonStartHour && hr<InpLondonEndHour) || (hr>=InpNYStartHour && hr<InpNYEndHour));
      }
      bool bullBias=(fast[i]>slow[i] && close[i]>fast[i]);
      bool bearBias=(fast[i]<slow[i] && close[i]<fast[i]);
      bool newBull=(swingL>0 && low[i]<swingL && close[i]>swingL);
      bool newBear=(swingH>0 && high[i]>swingH && close[i]<swingH);
      if(newBull) { bullSweep=true; bullBreak=false; sweepLow=low[i]; bullZone=false; }
      if(newBear) { bearSweep=true; bearBreak=false; sweepHigh=high[i]; bearZone=false; }
      double body=MathAbs(close[i]-open[i]);
      bool bullDisp=(close[i]>open[i] && body>=atr[i]*InpMinBodyATR);
      bool bearDisp=(close[i]<open[i] && body>=atr[i]*InpMinBodyATR);
      if(bullSweep && !bullBreak && swingH>0 && close[i]>swingH && bullDisp) bullBreak=true;
      if(bearSweep && !bearBreak && swingL>0 && close[i]<swingL && bearDisp) bearBreak=true;
      if(bullBreak && i+2<need && low[i]>high[i+2]) { zoneTop=low[i]; zoneBottom=high[i+2]; bullZone=true; }
      if(bearBreak && i+2<need && high[i]<low[i+2]) { zoneTop=low[i+2]; zoneBottom=high[i]; bearZone=true; }
      bool longSignal=(bullZone && low[i]<=zoneTop && close[i]>zoneBottom && close[i]>open[i] && bullBias && rsi[i]>50 && sessionOK);
      bool shortSignal=(bearZone && high[i]>=zoneBottom && close[i]<zoneTop && close[i]<open[i] && bearBias && rsi[i]<50 && sessionOK);
      if(dayCount<InpMaxSignalsPerDay)
      {
         if(longSignal) { BuyBuffer[i]=low[i]-atr[i]*0.25; dayCount++; bullSweep=false; bullBreak=false; bullZone=false; }
         else if(shortSignal) { SellBuffer[i]=high[i]+atr[i]*0.25; dayCount++; bearSweep=false; bearBreak=false; bearZone=false; }
      }
   }
   return rates_total;
}
