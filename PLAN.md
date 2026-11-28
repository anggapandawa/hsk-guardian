# HSK Chain Horizon — PLAN (prep only)

**Status: PREP ONLY — do NOT build until aa gives the go-ahead.**
Per aa's order (27 Nov 2026): HSK is built LAST, only after Gnome Tavern and AutoSaver
are successfully executed. This file is the complete build plan so execution can start
immediately when the go-ahead comes.

- Hackathon: HSK Chain Horizon Hackathon, Seoul (DoraHacks)
- Prize: 12,000 USDT total — 6,000 USDT per track; per track 1st 3,000 / 2nd 2,000 / 3rd 1,000 USDT; paid within 14 working days of the 6 Dec announcement.
- Deadline: **Thu 3 Dec 2026, 13:00 KST = 11:00 WIB** (submit demo video + Git link via DoraHacks).
- Demo Day: Sat 5 Dec 2026, Seoul (pitches 14:00–17:00 KST). Demo teams announced **4 Dec**. Winners 6 Dec.
- Full verified rules + technical brief: see `RESEARCH.md` in this folder.

## 1. Recommended build: TRACK 1 — AI Agent Trading on HSKSwap

### Choice: "HSK Guardian" — a guardrailed autonomous trading agent

An AI/keeper agent that trades on HSKSwap (Uniswap V3 fork) with hard risk controls
enforced **on-chain**, so the agent can act autonomously without ever being able to
blow up the vault. The demo story: "an agent that trades by itself, but cannot hurt
you" — exactly what the track asks for (monitor market/on-chain data, detect signals,
trade automatically, risk control + stop-loss).

### Why Track 1, not Track 2 (HSP payments)

| Factor | Track 1 (Trading / HSKSwap) | Track 2 (HSP payments) |
|---|---|---|
| Self-service? | Yes — RPC, faucet, V3 contracts, subgraph, oracles all public, no registration | No — needs `app_key`/`app_secret` by email to hsp_hackathon@hashkey.com |
| Docs/SDK state | SDKs on npm, standard V3 ABIs | HSP docs failed to fetch; SDK repo 404; manual only |
| Testnet money | Testnet HSK from faucet/bridge; MockUSDC deployable by us | Testnet USDC not guaranteed; others waited on HashKey |
| Schedule risk | Low — everything verifiable day 1 | High — external dependency (email reply) on a 5-day clock |
| Differentiation | Medium (several trading entries expected) | Higher (fewer teams will complete HSP integration) |
| Fit with our stack | Strong — we already build reactive/keeper contracts (AutoSaver) and Hardhat/Foundry flows | Weak — new centralized gateway to learn |

Track 2 has higher differentiation but its critical path depends on an email reply and
a 404'd SDK with ~5 days left — and HSK starts LAST, so the real window may be 3 days
or less. **Track 1 is the only choice that can be executed end-to-end without waiting
on anyone.** If HSP credentials + docs are verified working before build day 1, Track 2
can be reconsidered — but only if both are confirmed in hand.

### Architecture

```
                +------------------+
                |  Keeper bot (Node)|
                |  viem/ethers       |
                |  signal engine     |
                +---+------------+---+
                    | reads      | writes (signed tx)
        +-----------v--+   +-----v-----------+
        | HSKSwap V3   |   | AgentVault.sol  |
        | QuoterV2/    |   | (holds funds,   |
        | slot0 / TWAP |   | enforces rules) |
        | SUPRA oracle |   +--------+--------+
        +--------------+            | executes swaps
                          +---------v---------+
                          | HSKSwap SwapRouter|
                          | (exactInputSingle)|
                          +-------------------+
```

**On-chain — `contracts/src/AgentVault.sol`**
- Holds the vault funds (testnet HSK / MockUSDC / USDT).
- `keeper` role (only the bot's address) may call `executeTrade`; `owner` (aa's deployer) may pause, withdraw, change parameters.
- Hard guardrails enforced in the contract (not just in the bot):
  - Allowlisted tokens + pools only (USDT/WHSK, USDT/WETH on mainnet; testnet equivalents).
  - Max trade size per trade (e.g. 10% of vault).
  - Max daily loss (e.g. 2% of vault per 24h) — trades that would breach it revert.
  - Max slippage per trade (e.g. 1%) — enforced against QuoterV2 quote.
  - Cooldown between trades (e.g. 5 minutes).
  - Circuit breaker: `pause()` stops all trading; `stopLoss` auto-blocks new buys after a drawdown threshold.
- Emits events for every trade, guardrail hit, and pause — the dashboard reads these.

**Off-chain — `keeper/src/` (Node.js 20 + viem)**
- Polls every ~60s: pool `slot0` + 5-min TWAP from HSKSwap subgraph, SUPRA/APRO oracle price.
- Signal (simple, explainable, no black box): trade only when TWAP deviates from the
  oracle price by more than X% (mean-reversion) AND the 5-min momentum agrees; size =
  min(cap, volatility-scaled size). Every decision (trade / no-trade + reason) is logged
  to `keeper/logs/` as JSON — the log IS the "AI agent reasoning" evidence for judges.
- Sends `executeTrade` via the keeper key (testnet deployer key in `.env`, never committed).
- Dry-run mode first (quotes only, no tx) so the demo can show decisions without spending.

**Frontend — `app/` (static page, no build step)**
- Minimal dashboard: vault balance, current positions, trade log (from vault events),
  guardrail status (caps, daily loss used, paused?), live TWAP vs oracle chart (text/table).
- Reads chain data via viem + public RPC; no backend server.

**Deliverables for submission**
- Public GitHub repo (needs aa's GitHub username or two empty repos — same open item as
  AutoSaver/AgentBoard; aa has not provided it yet).
- Demo video ≤3 min (no official length, keep to the 3-min standard): vault deploy →
  keeper decision log → live testnet trade → guardrail blocking an oversized trade →
  dashboard. Script in `docs/DEMO_SCRIPT.md` (to be written at build time).
- DoraHacks submission via the hackathon page (clicks by aa, or by agent only if aa
  explicitly approves the submit step at the time).

### Tech stack
- Solidity 0.8.x, Foundry (forge) — contracts, tests, deploy scripts.
- Node.js 20 + viem — keeper bot.
- HSK Chain testnet (chain 133) for build/demo; mainnet (chain 177) only if demo-selected
  or winning (aa's gas decision — see §4).
- HSKSwap V3 contracts via npm SDKs (`@hskswap/sdk-core`, `@hskswap/smart-order-router`)
  + standard Uniswap V3 ABIs. All mainnet addresses in `RESEARCH.md` § HSKSwap.
- No new accounts, no paid services, no mainnet spend during build.

### File layout (scaffolded in this folder)
```
hsk-horizon/
  PLAN.md                  — this file
  RESEARCH.md              — verified rules + technical brief + sources
  SUBMISSION_CHECKLIST.md  — submit steps (to be filled at build time)
  README.md                — project overview (public-repo ready)
  contracts/
    src/AgentVault.sol     — vault + guardrails (TO BUILD)
    test/AgentVault.t.sol  — guardrail tests (TO BUILD)
    script/Deploy.s.sol    — testnet deploy script (TO BUILD)
    foundry.toml           — (TO BUILD)
  keeper/
    src/index.ts           — keeper entry (TO BUILD)
    src/signal.ts          — signal engine (TO BUILD)
    src/config.ts          — pools, caps, RPC (TO BUILD)
    logs/                  — decision logs (runtime)
    package.json           — (TO BUILD)
  app/
    index.html             — dashboard (TO BUILD)
  docs/
    DEMO_SCRIPT.md         — (TO BUILD at build time)
```

## 2. Day-by-day build plan (5 build days: Fri 28 Nov – Wed 3 Dec)

Assumes the go-ahead comes on 28 Nov. All times WIB. Submit deadline is 3 Dec 11:00 WIB —
the last morning is buffer + submit only, no new code.

| Day | Date | Work | Done when… |
|---|---|---|---|
| 1 | Fri 28 Nov | **Verify + scaffold.** Claim testnet HSK from faucet.hsk.xyz (fallback: Sepolia bridge). Discover HSKSwap TESTNET contract addresses via the testnet subgraph + testnet explorer; if unusable, decide fallback (deploy V3 core+periphery ourselves vs minimal AMM — see §3). Init Foundry project, deploy MockUSDC + fund test vault. | Faucet balance confirmed on-chain; testnet router address verified on explorer; `forge build` green on empty scaffold. |
| 2 | Sat 29 Nov | **Contracts.** Write `AgentVault.sol` (caps, daily-loss, slippage, cooldown, pause, keeper role) + full Foundry tests for every guardrail (oversized trade reverts, daily-loss reverts, slippage reverts, non-keeper reverts). Deploy to testnet, verify on explorer. | All guardrail tests pass; vault live on testnet with address + explorer link. |
| 3 | Sun 30 Nov | **Keeper.** Signal engine (TWAP vs oracle, momentum filter, sizing) + dry-run mode + decision JSON logs. Wire keeper → vault `executeTrade` on testnet; run live for several hours; tune thresholds from real logs. | ≥3 real testnet trades executed through the vault + ≥1 guardrail block demonstrated (oversized trade rejected on-chain). |
| 4 | Mon 1 Dec | **Dashboard + polish.** Static dashboard reading vault events + balances; README; demo script; record demo video (≤3 min). Push to aa's GitHub repo. | Repo public with README; video recorded; dashboard shows live vault state. |
| 5 | Tue 2 Dec | **Buffer + submit prep.** Re-run full loop end-to-end on a fresh vault; fix anything broken; prepare DoraHacks submission text (title, description, links). | Submission package complete and reviewed; nothing left but the submit clicks. |
| — | Wed 3 Dec 11:00 | **SUBMIT.** DoraHacks submission (demo video + Git link) before 11:00 WIB. | Submission confirmed (screenshot + DoraHacks link saved). |

### Compressed fallback (if the go-ahead comes late)
- **Start 30 Nov (3 days):** Day 1 = verify + contracts (skip separate dashboard — use explorer + logs as the demo surface); Day 2 = keeper + live trades; Day 3 = video + submit. Dashboard becomes optional.
- **Start 1 Dec (2 days):** minimal viable build only — vault + keeper + 1 live trade + video. No dashboard, no polish.
- **Start after 1 Dec: DO NOT START.** A rushed submission with no live trades and no video
  will not place, and it burns the capacity needed for Gnome Tavern (deadline 18 Dec).
  Recommend skipping HSK in that case.

## 3. Open verifications (must be closed on build Day 1)

1. HSKSwap **testnet** contract addresses (Router/Factory/Quoter/pools) — only the testnet
   subgraph is confirmed. Discover via the testnet subgraph + testnet explorer.
   Fallback if unusable: (a) deploy Uniswap V3 core + periphery on HSK testnet ourselves
   (~half a day, standard code); (b) minimal constant-product AMM for the demo (weaker —
   loses the "use recommended products" bonus points).
2. Faucet amount per claim + cooldown at faucet.hsk.xyz (unpublished).
3. HSP docs/MCP reachability — only needed if Track 2 is reconsidered (see §1).

## 4. Decisions that need aa (do NOT decide these myself)

1. **Mainnet gas if demo-selected (announced 4 Dec) or if we win.** Rule: demo teams MUST
   deploy contracts to HSK mainnet; winners MUST deploy to claim the prize. Gas amount is
   unpublished; on-chain averages suggest ~0.008 HSK/tx (~$0.0006), so a few contract
   deploys would likely cost well under 1 HSK — but that is NOT verified and the real cost
   must be checked at deploy time. This is a gas-cost item: aa decides at the time, with
   the real number in front of him. Until then, everything is testnet-only and free.
2. **Demo Day attendance (Sat 5 Dec) if selected.** Remote presentation is explicitly
   allowed for non-Korea teams, but in-person pitchers get priority in demo selection.
   If selected, aa decides: present online (must attend the assigned slot or lose it) —
   travel to Seoul is NOT on the table unless aa says so.
3. **GitHub username or empty repos** for the public repo (same open item as AutoSaver and
   AgentBoard — aa has not provided it yet). Needed by build Day 4 at the latest.
4. **Go / no-go if the start slips past 1 Dec** (see compressed fallback above) — recommend
   skipping in that case.
5. **Track switch to HSP (Track 2)** — only if HSP credentials + docs are verified working
   before build Day 1; aa decides with the verified facts.

## 5. Risks (honest)

- **Time:** HSK starts LAST. The 5-day plan needs the go-ahead by 28 Nov; every day of
  delay eats the buffer. After 1 Dec, do not start.
- **Remote disadvantage:** in-person Seoul pitchers get demo-selection priority; a remote
  Indonesian team is at a real disadvantage for the demo slots (only 6 prizes total).
- **Thin liquidity:** HSKSwap pools are ~$530k combined; the demo must use small sizes and
  acknowledge slippage — the guardrails ARE the story, not a weakness.
- **Mainnet gate:** selection/win = mandatory mainnet deploy = aa's gas decision. If aa
  declines gas at that point, the prize cannot be claimed even if we win.
- **Testnet unknowns:** HSKSwap testnet addresses and faucet amounts are unverified until
  build Day 1 (see §3).
