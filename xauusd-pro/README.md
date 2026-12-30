# XAUUSD PRO

Hybrid Smart Money Concepts research indicator for **XAUUSD**.

## Target configuration
- Entry chart: 5-minute
- Higher-timeframe filter: 15-minute EMA 50 / EMA 200 trend alignment
- Style: liquidity sweep + market-structure break + fair-value-gap retest, with RSI and session filters
- Signal cap: 5 per day by default (a cap, not a promise of 3–5 signals)
- Intended use: historical backtesting and demo / paper trading only

## Files
- `tradingview/XAUUSD_PRO.pine` — Pine Script v6 strategy for TradingView Strategy Tester, with chart markers, dashboard and alert conditions.
- `metatrader5/XAUUSD_PRO.mq5` — MT5 custom indicator with BUY / SELL arrows.

## TradingView setup
1. Open TradingView → Pine Editor.
2. Paste `tradingview/XAUUSD_PRO.pine` and save it.
3. Add it to a **5-minute XAUUSD** chart.
4. Open Strategy Tester. Check the symbol feed, spread, commission and slippage assumptions.
5. Create alerts from **XAUUSD PRO BUY** and **XAUUSD PRO SELL** if desired.

## MetaTrader 5 setup
1. Open MetaEditor from MT5.
2. Create a custom indicator named `XAUUSD_PRO`.
3. Paste `metatrader5/XAUUSD_PRO.mq5`, compile, then attach it to a 5-minute XAUUSD chart.
4. Set the session hours to match the broker's server time. They are not automatically converted to London time.

## Important limitations
- The TradingView version uses confirmed pivots, so swing points are delayed by the pivot length.
- The 15-minute EMA filter uses completed / available 15-minute series values; verify behaviour on your broker's chart and replay.
- The MT5 implementation is a first-pass signal-marker port. Its session inputs use broker server time, and it does not yet reproduce TradingView strategy orders or its risk/reward backtest.
- The 3–5 daily setup target is not guaranteed. A strict filter can produce fewer signals, and loosening filters can reduce quality.
- Backtest across different market regimes and include realistic spread, commission, slippage and execution delays. Do not optimise only for one historical period.
- This software is educational and experimental, not financial advice or a promise of profit. Use demo / paper trading; never treat an arrow as an instruction to risk money.

## Next validation steps
1. Compile the MT5 file and resolve any broker-specific compatibility issues.
2. Run TradingView Strategy Tester on multiple date ranges.
3. Compare signals between TradingView and MT5 on the same broker feed.
4. Record at least 100 paper trades before considering any live use.
