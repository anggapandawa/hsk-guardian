# HSK Guardian — BUILD LOG

Project: HSK Guardian (Track 1 — AI Agent Trading on HSKSwap), HSK Chain Horizon Hackathon.
Deadline submit: **Thu 3 Dec 2026, 11:00 WIB** (13:00 KST). Demo Day 5 Dec, winners 6 Dec.
Go-ahead: aa, 27 Nov 2026 ~19:26 WIB ("eksekusi keduanya mulai dari sekarang").
Deployer (testnet-only, fresh): `0x22010f49a22dfA194FFb090688E89442A2E503c2` — key in `.env` (mode 600, gitignored).

## Day 1 — Verification (27 Nov 2026 evening)

### Testnet RPC — ✅ VERIFIED
- `https://testnet.hsk.xyz` responds: `eth_chainId` = `0x85` (133), latest block `0x229dc99` (~36.14M) at check time.
- SUPRA testnet oracle `0x443A0f4Da5d2fdC47de3eeD45Af41d399F0E5702` has code on-chain (bytecode confirmed via `cast code`).

### HSKSwap TESTNET addresses — ✅ FOUND + VERIFIED ON-CHAIN
Source: official npm SDK `@hskswap/sdk-core@1.0.3` (`CHAIN_TO_ADDRESSES_MAP[HASHKEY_TESTNET]`).
Mainnet entries in the same SDK match RESEARCH.md exactly, which validates the source.

| Contract | Testnet (133) | Code on-chain |
|---|---|---|
| V3 Factory | `0x2dC2c21D1049F786C535bF9d45F999dB5474f3A0` | yes (~49k bytes) |
| SwapRouter02 | `0xa6914E66690c6794244B5f66a09eAEbf66254237` | yes |
| QuoterV2 | `0x73820d9eE5Bf1BfcD429580320FC7A374E8fa1cC` | yes |
| NonfungiblePositionManager | `0x73dEc6bfa6751509b08480bd97f54b874E3b20e8` | yes |
| Multicall | `0x47F625Ec29637445AA1570d7008Cf78692CdA096` | yes |
| TickLens | `0x73942976823088508a2C6c8055DF71107DB1d8db` | yes |
| V3Migrator | `0x59fF56C0c051C281d56524bf39FC737f6b566258` | yes |

- Factory `owner()` returns `0x2d3Dcf542a3B026c0d358E3926CCb228B7f9aF68` (call works).
- Note: V3 factory has NO `poolCount()` (that is a V2 function) — `poolCount()` reverts as expected; pools are enumerated via `PoolCreated` events / `getPool`.
- WHSK testnet (from sdk-core WETH9 map): `0xCA8aAceEC5Db1e91B9Ed3a344bA026c4a2B3ebF6` (18 dec).

### Testnet pools — ✅ VERIFIED (live pools found)
- Factory `createPool` txs found on the testnet explorer (Blockscout API).
  Token identities verified on-chain via `symbol()`/`decimals()`:
  - `0x1F0B36…A9D` = **tWHSK** (18 dec), mint **onlyOwner** (owner `0x383D6e29…`) — cannot mint.
  - `0x9bE0a9…074` = **tUSDT** (6 dec, TestToken), mint onlyOwner — cannot mint.
  - `0x721E7F…e4cf` = **MockUSDT** (6 dec), mint **PUBLIC** (`mint(to,amount)` with no onlyOwner) — anyone can mint. ✅
  - `0x48BDf4…3eCE` = tWBTC (8 dec); `0xBb1f1B…674E` = tWETH (18 dec); others = TK3 test tokens.
  - `0xCA8aAc…ebF6` = **WHSK** (18 dec, wrapped native, `deposit()` works).
- Pools (fee 3000) verified via `factory.getPool` + `slot0` + `liquidity`:

| Pool | Address | Liquidity | Price |
|---|---|---|---|
| **tWHSK / tUSDT** (24 Nov) | `0x2d13c92696d34249461aA1fd71e7d0cF7E046A7A` | 1.475e18 (largest) | ~0.079 USDT/WHSK (realistic) |
| tWBTC / MockUSDT | `0x313BE070B6851F74C17bb866C2F82A26f41cc9e8` | 1.32e10 | — |
| tWETH / MockUSDT | `0x4605627Af0621C90A74B2828E4Ee16d07cAD0d8c` | 5e15 | — |
| **WHSK / MockUSDT** | `0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf` | 5.32e9 (small) | ~0.078 USDT/WHSK (realistic) |

- **Chosen trading pair: WHSK ↔ MockUSDT on pool `0xe0f494…`** — the only pair we can
  fully fund ourselves (wrap native HSK → WHSK, public-mint MockUSDT). The big
  tWHSK/tUSDT pool is unusable for us: both its tokens are onlyOwner-mint by
  another address (`0x383D6e29…`) and there is no public faucet for them.
- Plan: after funding, add liquidity to the WHSK/MockUSDT pool via
  NonfungiblePositionManager so keeper trades have depth (current liquidity is
  small but usable for tiny demo trades).
- No separate MockUSDC deployment needed — the existing public-mint MockUSDT
  (`0x721E7F…`) serves as the vault's stablecoin.

### Day 1 verdict — ✅ VERIFICATION COMPLETE (except faucet funding)
All critical Day 1 items verified: RPC, HSKSwap testnet contracts, a usable
live pool, a fundable token path, SUPRA oracle code on-chain. **No fallback
needed** (no need to deploy our own V3 or a minimal AMM).
Remaining Day 1 item: faucet funding — **needs a browser task (parent)**.

## Day 2 — Contracts (27 Nov evening, started early)
- `contracts/src/AgentVault.sol` written: keeper role, allowlist (WHSK/MockUSDT
  + pool 3000), max 10% of vault per trade, max 1% slippage vs 5-min TWAP,
  max 2% daily loss vs day-start value, 5-min cooldown, owner pause.
- **Design decision (verified from @uniswap/v3-periphery source): QuoterV2 is
  an off-chain quoting tool — the vault does NOT call it on-chain.** The keeper
  quotes off-chain and passes `amountOutMinimum`; the vault verifies it against
  the on-chain TWAP (OracleLibrary math, vendored) and verifies the received
  amount via balance delta.
- Vendored `TickMath`/`FullMath` (solc 0.8.20) in `contracts/src/libraries/`
  — the periphery library targets solc <0.8 and cannot compile with 0.8.20.
  Two 0.8 fixes applied (int24→uint256 cast, `-denominator` → two's complement).
- `contracts/script/Deploy.s.sol` written (real testnet addresses).
- `contracts/test/AgentVaultFork.t.sol` written (fork test vs real testnet
  contracts; skipped unless `RUN_FORK_TESTS=1`).
- **Unit tests: 13/13 PASS** (`forge test`): non-keeper revert, oversized
  revert, max-size trade, cooldown block + expiry, bad-minOut revert, pause
  block, daily-loss block after drawdown, daily-loss reset next day,
  deposit/withdraw access, setKeeper, vaultValue, event emission.
- Local git repo initialized; commit `92c8ca5` (Day 1–2). Secret check clean:
  `.env` + `.wallet-new.txt` gitignored and untracked (a first commit briefly
  included `.wallet-new.txt` — caught and removed via amend before any push;
  no push has happened).

### Faucet — NEEDS BROWSER TASK (blocker for parent)
- `https://faucet.hsk.xyz`: "Send Me 1 HSK" button, **1 HSK per 24h per address**, Google Captcha mentioned in FAQ ("VPN can trigger Google's security mechanisms"). Wallet-connect + address entry.
- Deployer address to fund: `0x22010f49a22dfA194FFb090688E89442A2E503c2`.
- As a subagent I cannot run a browser task — the parent must run it (browser + captcha if it appears; aa may need to solve the captcha like the Gno faucet).
- Fallback if faucet fails: Sepolia ETH → WETH → testnet bridge (see RESEARCH.md §6).
- Note: 1 HSK/24h is enough for testnet deploys at HSK gas prices, but if more is needed, claim with additional fresh addresses (1 HSK each per 24h).

### Subgraph — UNREACHABLE FROM SANDBOX
- Testnet subgraph `https://graphnode-testnet.hashkeychain.net/subgraphs/name/uniswap-v3/hsk-test` returns empty from this sandbox (curl blocked/timed out twice). Do NOT rely on it; use direct RPC calls (`cast`) + Blockscout API instead.

## Day 2 — Contracts (27 Nov evening, done ahead of schedule)

### Funding — ✅ 0.1 HSK RECEIVED (faucet said "1 HSK", on-chain 0.1)
- Faucet tx `0x69687772c01361be344a333d81ce07f1e283524eacb9098b13af69344f73e180`.
- Deployer `0x22010f49a22dfA194FFb090688E89442A2E503c2` holds **0.1 HSK** — budget gas
  carefully. Next claim for this address only after 24h; fresh addresses can
  claim 1 per 24h each.

### Liquidity seeded in WHSK/MockUSDT pool — ✅
- Wrap 0.06 HSK → WHSK tx `0x6313e81c6660c358f503c910b37be17f04780a960037177f87a3b9bac4227e05`;
  public-mint 10,000 MockUSDT tx `0x2898777f74c37ff170e55a924988b00f1757cfbfe6fa5265fb30e60975e97a4d`.
- PositionManager mint tx `0x005bfadbd87ee79587f6ccb9a3c79d09a2b0bbdeeedee15b7c17297f97870900`
  (block 36299006): NFT tokenId 101, ticks 301320–302520, 4,535 MockUSDT + ~0.06 WHSK.
- Pool now holds ~0.079 WHSK + 6,020 MockUSDT, liquidity 5.63e11 (was 5.32e9 dust).
- Quoter (path-based `quoteExactInput`) confirms depth: 0.001 WHSK → 77 USDT,
  0.005 → 384, 0.01 → 766, 0.02 → 1,526 — price impact <1.2% at our sizes.

### ⚠️ ROUTER DISCOVERY — HSKSwap testnet SwapRouter02 is UNUSABLE (27 Nov ~20:20 WIB)
- The deployed router `0xa6914E66…` is verified on Blockscout as SwapRouter02
  (v0.7.6), but its bytecode does NOT contain the V3 swap selectors:
  `exactInputSingle` (0x414bf389), `exactInput` (0xc04b8d59),
  `exactOutputSingle` (0xdb3e2198) are all absent from the dispatcher (39
  selectors found; `multicall`, `uniswapV3SwapCallback`, `factory`, `WETH9`
  present). Direct `exactInputSingle` calls revert instantly (~225 gas).
- The pool itself is fine: path-based `quoteExactInput` works, direct swaps work.
- The big tWHSK/tUSDT pool is confirmed unusable too: both token owners are
  `0x383D6e29…`, an EOA (no code) — minting is manual by a person, no faucet.
- **Fix: the vault now swaps DIRECTLY with the pool** (`pool.swap` +
  `uniswapV3SwapCallback`, the canonical V3 pattern) — no router dependency.
  Two more issues found and fixed while reworking: (1) the pool rejects
  `sqrtPriceLimitX96 = 0` with `SPL` — the vault now passes the widest
  allowed limit (MIN+1 / MAX-1, as the periphery router does internally);
  (2) `Stack too deep` — the swap was extracted into an internal `_swap()`.
  The quoter also lacks `quoteExactInputSingle`; the keeper uses path-based
  `quoteExactInput` instead.

### Vault v1 — ⚠️ SUPERSEDED (never funded, router-based)
- Deployed 27 Nov: `0xd75d0004231A0e53Fa324A511d3ee96992439749`
  (tx `0x2c79d2b2e9df925c70cbe9fbc10cb49ea35f6707c235b8c3546c726df3cc77dc`,
  block 36300805). Abandoned: its immutable router is the broken one.
  No funds were ever deposited into it.

### Vault v2 (direct pool swap) — ✅ DEPLOYED + FUNDED
- Deploy tx `0xbc15dc2b72a584640ddc9e69e85b756eec4c4960ddc4e09fdf7e872f3318fde9`.
  **AgentVault: `0x6202c8789D79A591670237f51AeB65CdCe55B626`**
  Explorer: https://testnet-explorer.hskchain.net/address/0x6202c8789D79A591670237f51AeB65CdCe55B626
  Pool: `0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf`, keeper = deployer.
- `setMaxSlippageBps(500)` tx `0x53a2ec6ce5456f24c0f55cc011e14192386ce082ab6287288f99c348e2eb3bcd`
  (5% band — kept because at ~15–77-unit quotes a 1% band is narrower than
  integer rounding; the 5% band still blocks manipulated quotes).
- Funded: wrap 0.008 HSK tx `0xd6c21d16a6dc66ed93fab8879d3621d00f6adf960be95cdceaea34fbcb25e16f`;
  deposit 0.01 WHSK tx `0x1329b5ad3874284121d0cedbd3edb19c24515b30fd03fdce5b0b5a320c60b3ba`;
  deposit 150 MockUSDT tx `0x08d8c36ca2462c1c6ccad1f850d5c2c660d07479327fa00e2883458433f95452`.
  Vault now holds **0.01 WHSK + 150 MockUSDT**, `vaultValue()` = 922 USDT units.
- **Tests: unit 13/13 PASS, fork 2/2 PASS** — `test_forkLiveTrade` executed a
  real direct swap on the fork: 0.001 WHSK → **77 USDT received** (exactly the
  TWAP quote); `test_forkOversizedTradeReverts` passes.
- **Guardrail block proven LIVE on-chain:** oversized trade (0.002 WHSK =
  20% of vault, cap 10%) reverted with `TradeTooLarge` —
  tx `0x65c0c28f7722df28bfc4356d01c375c1930610d474a49cd3e8464d9db9b21df9`,
  block 36299535, status 0 (failed). Vault balances unchanged afterwards.
- HSK balance after deploy + funding: **~0.0243 HSK** (deployer).

## Day 3 — Keeper (27 Nov evening, in progress)
- Keeper built: `keeper/src/index.js` (Node 24 + viem 2.58.8). Polls every 60s,
  reads pool `slot0` + vault 5-min TWAP + pool 30-min TWAP (`observe([1800,0])`),
  trades mean-reversion when spot deviates ≥5 ticks (0.05%) from the 30-min
  TWAP, sizes at 9% of the sold token's balance (under the 10% cap), minOut =
  95% of TWAP quote, spot sanity-check via path-based QuoterV2.
  JSON decision log: `keeper/logs/decisions.jsonl` (one line per cycle).
  Flags: `--dry-run`, `--probe` (one probe sell on cycle 0 when the flat pool
  gives no signal), `--max-trades N`, `--run-minutes N`.
- Signal uses the 30-min TWAP, not the 5-min TWAP: the 5-min TWAP fully
  absorbs a trade within one 5-min cooldown, leaving no signal for the next
  cycle; the 30-min TWAP lags and keeps the deviation alive.
- Dry-run validated: probe decision computed correctly (0.0009 WHSK in,
  TWAP 69, spot quote 69, minOut 66).
- **Live run started 27 Nov ~20:23 WIB** (`--probe --max-trades 3 --run-minutes 25`,
  pid 24801): probe sell first, then mean-reversion trades. Needs ≥10 min
  (5-min cooldowns between trades).
- **⚠️ Signal inversion found + fixed live (27 Nov ~20:35 WIB):** the first
  keeper version had the tick direction backwards — in V3, price =
  1.0001^tick = WHSK per USDT, so a HIGHER tick means WHSK is CHEAPER, not
  more expensive. The first two trades therefore sold the dip (probe sell +
  one more sell). The keeper was stopped before a third wrong-direction trade,
  the branches were swapped in `keeper/src/index.js` (with the convention
  documented in the header comment), and the keeper was restarted.
  Cost of the bug: vault value 922 → 921 (1 USDT unit) — negligible, and the
  log preserves the full record including the fix.
- **⚠️ Buy-side fixed loss (measured 27 Nov ~20:35 WIB):** buys lose a fixed
  ~1.3e13 WHSK raw (~0.000013 WHSK) vs the TWAP quote at any size (quoter
  returns 0 for 1 USDT, 20% low at 5 USDT, 5.3% low at 19 USDT, 1% low at
  100 USDT) — a tick-crossing effect, not the 0.3% fee. Sells match the TWAP
  almost exactly. Consequence: buys must be ≥~25 USDT to clear the vault's
  5% slippage band. Fix applied: deposited 150 more MockUSDT
  (tx `0x566b4fd06b0df47fa1eb8ff18aee23c3c35b78e78b8f29838b828c0292cbadc4`,
  vault → 0.008281 WHSK + 432 USDT, value 1071) so 9% buys are ~38 USDT
  and clear minOut with ~2.4% margin. The 5% guardrail band was NOT widened.
- **Live trades — ✅ 4 EXECUTED (requirement was ≥3):**

| # | Signal | Trade | Tx | Block |
|---|---|---|---|---|
| 1 | PROBE_SELL | 0.0009 WHSK → 69 USDT (TWAP 69, minOut 66) | `0x74227f76f8b3f518fe66c448a13a50ade819738230b264dfc05492af83964af0` | 36299592 |
| 2 | SELL (wrong dir) | 0.000819 WHSK → 63 USDT (TWAP 63, minOut 60) | `0x6ff8ee926cf317ac45a09b4637eebdcd92c7e113d889194629477247e3f5abf7` | 36299748 |
| 3 | BUY (fixed) | 38 USDT → WHSK (TWAP 4.924e14, spot 4.794e14, minOut 4.678e14) | `0x9766c6bdc99a3a30deef11f960d1e63e286a5df1862f8e38dffebb53572d6ede` | 36299969 |
| 4 | BUY (fixed) | 35 USDT → WHSK (TWAP 4.534e14, spot 4.403e14, minOut 4.307e14) | `0xc49291e4804f9f4ce5697414f036934a5bcc213fdbcbdb479dc53f6a729ce3de` | 36300125 |

  After trade 4 the deviation decayed to 0/−1 ticks → keeper correctly HOLDs.
  Run 2 stopped after trade 4 (signal gone; requirement met).
- Final vault state: **0.0092007 WHSK + 359 USDT, value 1069** (started 922,
  +150 USDT deposit → 1071, net −2 units across 4 trades from fees/slippage).
  Deployer HSK left: **~0.0234 HSK**.
- Decision log: `keeper/logs/decisions.jsonl` (22 cycles: 4 trades, cooldown
  skips, HOLDs — the full reasoning record for the judges).

## Day 4 — Dashboard + demo (27 Nov evening, done ahead of schedule — planned 1 Dec)

### On-chain re-verification (before writing the dashboard — no invented numbers)
- `cast` vs `https://testnet.hsk.xyz`, latest block **36302518**:
  - `vaultValue()` = **1069**; WHSK balance raw 9200721582633539 = **0.0092007 WHSK**;
    MockUSDT balance **359** — exactly the Day 3 final state, unchanged (keeper stopped, no new trades).
  - `paused()` = false; keeper = `0x22010f49a22dfA194FFb090688E89442A2E503c2`;
    `maxTradeBps` 1000 / `maxSlippageBps` 500 / `maxDailyLossBps` 200 /
    `cooldownSeconds` 300 / `dayStartValue` 922 / `meanTick` 301934 /
    `lastTradeAt` 1795786906 (27 Nov 2026 13:41:46 UTC = trade 4).
  - Pool `0xe0f494…`, token0 MockUSDT, token1 WHSK, fee 3000, `twapSeconds` 300.
- All 5 tx receipts re-checked: 4 trades status 0x1 at blocks 36299592 / 36299748 /
  36299969 / 36300125; guardrail block tx status 0x0, block 36299535.
- Dashboard's live-refresh path also tested: plain JSON-RPC POST `eth_call`
  from Node returns the same values (vaultValue 1069) — the browser fetch in
  `app/index.html` uses the identical request shape.

### Dashboard — ✅ `app/index.html` (static, no build step, no wallet)
- Shows: vault value 1,069, balances 0.0092007 WHSK + 359 USDT, paused status,
  keeper/owner, pool + mean tick, 4 guardrail cards (10% / 5% / 2% / 5 min),
  4-trade table with explorer links, guardrail-block proof card, keeper
  strategy notes (30-min TWAP, tick convention, buy-side fixed loss, bug fix).
- Live refresh: read-only `eth_call` to the public testnet RPC for
  vaultValue/paused/balances/params/lastTradeAt/meanTick; badge switches
  SNAPSHOT → LIVE on success. If the RPC is unreachable it keeps the verified
  snapshot (block 36302518). JS validated with `node --check`; all 6 tx hashes
  + vault + pool addresses asserted present in the file.

### Demo script — ✅ `docs/DEMO_SCRIPT.md` (<3 min, target ~2:30)
- Follows the AutoSaver `DEMO_SCRIPT.md` format: prep tab list (7 tabs),
  shot-by-shot table with exact narration, after-recording checklist, all
  explorer links in one place. All shots use already-on-chain evidence —
  nothing needs to be run or spent to record it.
- **Butuh aa:** recording the video itself (screen record + voiceover) — agent
  cannot record aa's voice/screen; script is ready to follow.

### README — ✅ rewritten (was PREP ONLY)
- Live status, architecture diagram, full contract address table, live vault
  state with verification block, 4-trade + guardrail evidence tables, run
  instructions (forge test / keeper dry-run + live flags / dashboard), chain
  notes, docs index. No secrets in it (only public addresses + tx hashes).

### Day 4 verdict — ✅ DASHBOARD + DEMO SCRIPT + README DONE
Day 4 finished 27 Nov evening, ~4 days ahead of the 1 Dec plan date.
Nothing new was deployed and no wallet was signed — read-only verification only.

## Day 5 — Buffer + submit prep (1–2 Dec)
- (pending — mostly done already: full loop verified end-to-end on the live
  vault; remaining is submission text + final re-check closer to the deadline)

## Submit (3 Dec before 11:00 WIB)
- (pending)

### Butuh aa (open items, unchanged)
1. **GitHub token 'Muse Push' (repo scope)** — push repo (local commits pending;
   GitHub username `anggapandawa` already created). Same open item as AutoSaver.
2. **Demo video recording** — script ready (`docs/DEMO_SCRIPT.md`); needs aa's
   screen + voiceover (or aa's approval for an agent-recorded silent version).
3. **DoraHacks submit clicks** — before 3 Dec 11:00 WIB (form + video + Git link).
4. **Mainnet gas decision** — only IF demo-selected (announced 4 Dec) or winning;
   mainnet deploy is mandatory then, gas cost must be checked live first.

## Day 5 — Buffer + submit prep (1–2 Dec)
- (pending)

## Submit (3 Dec before 11:00 WIB)
- (pending)
