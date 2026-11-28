# HSK Guardian — Guardrailed Autonomous Trading Agent on HSK Chain

**Hackathon:** HSK Chain Horizon Hackathon (Seoul, DoraHacks) — Track 1: AI Agent Trading
**Prize:** 12,000 USDT total (6,000 USDT per track; per track 1st 3,000 / 2nd 2,000 / 3rd 1,000 USDT)
**Deadline:** Thu 3 Dec 2026, 13:00 KST (11:00 WIB)
**Status:** ✅ LIVE on HSK testnet — vault deployed, 4 live trades, 1 guardrail block proven on-chain (27 Nov 2026). Demo script + dashboard done (Day 4). Repo: https://github.com/anggapandawa/hsk-guardian (public, pushed 28 Nov 2026). Remaining: demo video recording, DoraHacks submit.

## What it is

An autonomous trading agent that trades on HSKSwap (Uniswap V3 fork) with hard risk
controls enforced **on-chain**. The agent decides, but the vault decides what it is
allowed to do:

- Allowlisted pools/tokens only (WHSK + MockUSDT, one pool)
- Max trade size per trade — 10% of vault value
- Max daily loss — 2% of vault value per 24h (breaching trades revert)
- Max slippage per trade — 5% vs the 5-min TWAP quote
- Cooldown between trades — 5 minutes
- Circuit breaker: owner can pause all trading instantly

Every decision — trade or no-trade, and why — is logged as JSON by the keeper bot
(`keeper/logs/decisions.jsonl`, 22 cycles).

## Architecture

```
                +------------------+
                |  Keeper bot (Node)|
                |  viem — signal     |
                |  TWAP vs 30-min    |
                |  TWAP, mean-rev.   |
                +---+------------+---+
                    | reads      | writes (signed tx)
        +-----------v--+   +-----v-----------+
        | HSKSwap V3   |   | AgentVault.sol  |
        | pool slot0 / |   | (holds funds,   |
        | TWAP /       |   | enforces rules) |
        | QuoterV2     |   +--------+--------+
        +--------------+            | swaps DIRECTLY
                          +---------v---------+
                          | HSKSwap V3 pool   |
                          | (pool.swap +      |
                          |  callback)        |
                          +-------------------+
```

Signal: mean-reversion — trade when spot deviates ≥5 ticks (0.05%) from the
30-min TWAP; size 9% of the sold token's balance (under the 10% cap); minOut =
95% of the TWAP quote. The 30-min TWAP is used because the 5-min TWAP fully
absorbs a trade within one 5-min cooldown, leaving no signal for the next cycle.

**Why direct pool swaps:** the deployed HSKSwap testnet SwapRouter02
(`0xa6914E66690c6794244B5f66a09eAEbf66254237`) has no V3 swap selectors in its
bytecode, so it is unusable. The vault swaps directly with the pool
(`pool.swap` + `uniswapV3SwapCallback`) — the canonical V3 pattern. The quoter
only supports path-based `quoteExactInput`, which the keeper uses for its spot
sanity-check.

## Live contracts (HSK Chain testnet, chain 133)

| Contract | Address | Explorer |
|---|---|---|
| **AgentVault (v2)** | `0x6202c8789D79A591670237f51AeB65CdCe55B626` | [explorer](https://testnet-explorer.hskchain.net/address/0x6202c8789D79A591670237f51AeB65CdCe55B626) |
| WHSK/MockUSDT pool (fee 3000) | `0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf` | [explorer](https://testnet-explorer.hskchain.net/address/0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf) |
| WHSK | `0xCA8aAceEC5Db1e91B9Ed3a344bA026c4a2B3ebF6` | |
| MockUSDT (public mint) | `0x721E7Fa9FB2446Be07AB4a708254f4adcb70e4cf` | |
| HSKSwap V3 Factory | `0x2dC2c21D1049F786C535bF9d45F999dB5474f3A0` | |
| HSKSwap QuoterV2 | `0x73820d9eE5Bf1BfcD429580320FC7A374E8fa1cC` | |

Vault v1 (`0xd75d0004231A0e53Fa324A511d3ee96992439749`) is superseded — it was
router-based and never funded. Vault v2 deploy tx:
`0xbc15dc2b72a584640ddc9e69e85b756eec4c4960ddc4e09fdf7e872f3318fde9`.

**Live vault state (verified on-chain 27 Nov 2026 ~22:05 WIB, block 36302518):**
0.0092007 WHSK + 359 MockUSDT, `vaultValue()` = 1,069 USDT units, not paused,
keeper = deployer `0x22010f49a22dfA194FFb090688E89442A2E503c2`, guardrails
maxTrade 1000 bps / maxSlippage 500 bps / maxDailyLoss 200 bps / cooldown 300s,
day-start value 922, mean tick 301934, last trade 27 Nov 2026 13:41:46 UTC.

## Live evidence — 4 trades + 1 guardrail block (27 Nov 2026)

| # | Signal | Trade | Tx | Block |
|---|---|---|---|---|
| 1 | PROBE_SELL | 0.0009 WHSK → 69 USDT | [`0x74227f76…64af0`](https://testnet-explorer.hskchain.net/tx/0x74227f76f8b3f518fe66c448a13a50ade819738230b264dfc05492af83964af0) | 36299592 |
| 2 | SELL | 0.000819 WHSK → 63 USDT | [`0x6ff8ee92…5abf7`](https://testnet-explorer.hskchain.net/tx/0x6ff8ee926cf317ac45a09b4637eebdcd92c7e113d889194629477247e3f5abf7) | 36299748 |
| 3 | BUY | 38 USDT → 0.0004794 WHSK | [`0x9766c6bd…72d6ede`](https://testnet-explorer.hskchain.net/tx/0x9766c6bdc99a3a30deef11f960d1e63e286a5df1862f8e38dffebb53572d6ede) | 36299969 |
| 4 | BUY | 35 USDT → 0.0004403 WHSK | [`0xc49291e4…9ce3de`](https://testnet-explorer.hskchain.net/tx/0xc49291e4804f9f4ce5697414f036934a5bcc213fdbcbdb479dc53f6a729ce3de) | 36300125 |

**Guardrail proof:** an oversized trade (0.002 WHSK = 20% of vault, cap 10%)
reverted with `TradeTooLarge` —
[`0x65c0c28f…b21df9`](https://testnet-explorer.hskchain.net/tx/0x65c0c28f7722df28bfc4356d01c375c1930610d474a49cd3e8464d9db9b21df9),
block 36299535, status 0 (failed). Vault balances unchanged afterwards.

Vault history: funded 0.01 WHSK + 150 MockUSDT (value 922), topped up +150 USDT
so 9% buys (~38 USDT) clear the 5% slippage band — buys lose a fixed ~0.000013
WHSK vs the TWAP quote (tick-crossing effect, not the 0.3% fee). Net −2 units
across the 4 trades from fees/slippage. An early signal-inversion bug (tick
direction backwards) sold the dip twice before it was fixed live; cost 1 USDT
unit, and the full record — including the fix — is preserved in the decision log.

Tests: unit 13/13 PASS, fork 2/2 PASS (live trade on fork: 0.001 WHSK → 77 USDT,
exactly the TWAP quote).

## Structure

```
contracts/   Foundry project — AgentVault.sol (vault + guardrails), tests, deploy scripts
keeper/      Node.js + viem — signal engine, trade executor, decision logs (logs/decisions.jsonl)
app/         Static dashboard (index.html) — live vault state, trades, guardrail proof
docs/        Demo script (DEMO_SCRIPT.md, <3 min)
PLAN.md      Full build plan (day-by-day, 28 Nov–3 Dec)
RESEARCH.md  Verified official rules + technical brief with sources
BUILD_LOG.md Day-by-day build log with every tx hash
SUBMISSION_CHECKLIST.md  Submit steps
```

## Run it yourself (testnet only)

```bash
# Contracts — unit tests (fork tests need RUN_FORK_TESTS=1)
cd contracts && forge test

# Keeper — needs a .env with the testnet keeper key (never committed)
cd keeper && npm install
node src/index.js --dry-run            # quotes + decisions only, no tx
node src/index.js --probe --max-trades 3 --run-minutes 25   # live run (as demoed)

# Dashboard — open app/index.html in a browser.
# It refreshes live from the public testnet RPC (read-only eth_call, no wallet);
# if the RPC is unreachable it shows the verified snapshot from 27 Nov 2026.
```

## Chain

- Build/demo: HSK Chain testnet (chain ID 133, RPC https://testnet.hsk.xyz,
  explorer https://testnet-explorer.hskchain.net)
- Mainnet (chain ID 177) only if demo-selected or winning — per hackathon rules,
  and only on aa's decision (gas cost). Demo teams MUST deploy to mainnet;
  winners MUST deploy to claim the prize.

## Docs

- `PLAN.md` — full build plan (day-by-day, 28 Nov–3 Dec)
- `RESEARCH.md` — verified official rules + technical brief with sources
- `BUILD_LOG.md` — day-by-day build log with every tx hash
- `SUBMISSION_CHECKLIST.md` — submit steps
- `docs/DEMO_SCRIPT.md` — demo video script (<3 min)

## License

MIT
