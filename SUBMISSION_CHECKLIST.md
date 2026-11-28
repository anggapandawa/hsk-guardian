# HSK Chain Horizon — Submission Checklist

**Deadline: Thu 3 Dec 2026, 13:00 KST = 11:00 WIB. Submit via DoraHacks.**
**Status: PREP ONLY — fill this in at build time. Nothing here is submitted yet.**

## Before submit (build days 1–5, see PLAN.md)
- [x] Testnet HSK claimed from faucet.hsk.xyz: **0.1 HSK** (button said "1 HSK", on-chain 0.1), tx `0x69687772c01361be344a333d81ce07f1e283524eacb9098b13af69344f73e180`; deployer `0x22010f49a22dfA194FFb090688E89442A2E503c2`
- [x] HSKSwap testnet addresses verified on explorer — ⚠️ router `0xa6914E66690c6794244B5f66a09eAEbf66254237` is UNUSABLE (V3 swap selectors absent from its bytecode); vault now swaps directly with the pool. QuoterV2 path-based quotes verified working.
- [x] AgentVault deployed on HSK testnet: **`0x6202c8789D79A591670237f51AeB65CdCe55B626`**, deploy tx `0xbc15dc2b72a584640ddc9e69e85b756eec4c4960ddc4e09fdf7e872f3318fde9` (v1 `0xd75d0004231A0e53Fa324A511d3ee96992439749` superseded — router-based, never funded). Funded 0.01 WHSK + 150 MockUSDT; slippage 500 bps.
- [x] ≥3 live testnet trades through the vault: **4 trades** — probe sell 0.0009 WHSK→69 USDT `0x74227f76…64af0` (block 36299592); sell 0.000819 WHSK→63 USDT `0x6ff8ee92…5abf7` (36299748); buy 38 USDT→WHSK `0x9766c6bd…72d6ede` (36299969); buy 35 USDT→WHSK `0xc49291e4…9ce3de` (36300125). Full log: `keeper/logs/decisions.jsonl`
- [x] ≥1 guardrail block demonstrated on-chain: oversized trade (0.002 WHSK, 20% > 10% cap) reverted `TradeTooLarge`, tx `0x65c0c28f7722df28bfc4356d01c375c1930610d474a49cd3e8464d9db9b21df9`, block 36299535, status 0
- [x] Keeper decision logs saved in `keeper/logs/` — `keeper/src/index.js` + `keeper/logs/decisions.jsonl` (22 cycles, 4 trades)
- [x] Dashboard shows live vault state — `app/index.html`: vault 1,069, 0.0092007 WHSK + 359 USDT, guardrails, 4 trades + guardrail block, live refresh via read-only eth_call (verified vs block 36302518, 27 Nov ~22:05 WIB)
- [x] Demo script written (≤3 min, target ~2:30) — `docs/DEMO_SCRIPT.md`, follows AutoSaver format; recording still needs aa (screen + voiceover)
- [x] README complete — rewritten with live status, architecture, contract table, live evidence, run instructions
- [ ] Repo public on GitHub: ___ (local git commit `92c8ca5` + new commits pending; push blocked on SSH/remote — see parent; GitHub username `anggapandawa` created, token 'Muse Push' needed for HTTPS push)
- [ ] Demo video recorded (≤3 min): ___ (script ready in `docs/DEMO_SCRIPT.md`; needs aa to record)

## Build progress (27 Nov evening)
- [x] Day 1 verification complete (RPC, HSKSwap testnet contracts, live WHSK/MockUSDT pool `0xe0f494…`, public-mint MockUSDT, SUPRA oracle code)
- [x] AgentVault.sol written + 13/13 unit tests pass + Deploy script + fork test written
- [x] Deploy to testnet (vault v2 live + funded)
- [x] Liquidity seeded (PositionManager mint, NFT 101, 4,535 USDT + ~0.06 WHSK; pool ~0.079 WHSK + 6,020 USDT)
- [x] Fork tests 2/2 pass (live trade on fork: 0.001 WHSK → 77 USDT)
- [x] Keeper live trades (Day 3, done 27 Nov evening — 4 live trades + 1 guardrail block, ahead of schedule)
- [x] Dashboard + demo script + README (Day 4, done 27 Nov evening, ~4 days ahead of 1 Dec plan — vault re-verified on-chain at block 36302518, all numbers match Day 3)

## Submit (Wed 3 Dec, before 11:00 WIB)
- [ ] DoraHacks project page: https://dorahacks.io/hackathon/hskchainseoul/detail
- [ ] Title, description, Git link, demo video link entered
- [ ] Track selected: AI Agent Trading
- [ ] Submission confirmed (screenshot + link saved here: ___)

## After submit
- [ ] Demo teams announced **4 Dec** — check DoraHacks + email
- [ ] IF selected for demo: aa decides on mainnet gas (deploy contracts to HSK mainnet
      is mandatory for demo teams) — gas cost must be checked live first
- [ ] Demo Day **5 Dec** — online presentation at assigned slot (or in-person if aa decides)
- [ ] Winners announced **6 Dec** — IF we win: mainnet deploy mandatory to claim prize
      (aa's gas decision again); prizes paid within 14 working days

## Decisions needing aa (see PLAN.md §4)
1. Mainnet gas if demo-selected / winning (amount unknown — check live first)
2. Demo Day attendance: online (allowed) vs in-person Seoul (prioritized)
3. GitHub username / empty repos for the public repo
4. Go / no-go if build start slips past 1 Dec (recommend: skip)
