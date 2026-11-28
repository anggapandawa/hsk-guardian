# HSK Guardian — Demo Video Script (< 3 minutes)

**Format:** screen recording with voiceover. No face cam needed. **Total target:
~2:30, hard limit 3:00.** Every shot shows the real product (public testnet
explorer pages + the dashboard) — no slides pretending to be a demo, no fake
terminal.

**Key point:** all four live trades and the guardrail block are ALREADY on-chain
(27 Nov 2026, HSK Chain testnet). You do not need to run anything, spend
anything, or touch a wallet to record this. Just open the explorer links below
in browser tabs and narrate.

## Prep — do this before pressing record (5 min)

- [ ] Open these 7 tabs (copy-paste the URLs exactly):
  1. **Dashboard (local file or hosted copy of `app/index.html`):**
     open `app/index.html` in the browser — shows vault value 1,069, balances
     0.0092007 WHSK + 359 USDT, guardrails, and the 4-trade table.
  2. **Vault (HSK testnet explorer):**
     https://testnet-explorer.hskchain.net/address/0x6202c8789D79A591670237f51AeB65CdCe55B626
  3. **Trade 1 (probe sell):**
     https://testnet-explorer.hskchain.net/tx/0x74227f76f8b3f518fe66c448a13a50ade819738230b264dfc05492af83964af0
  4. **Trade 3 (buy):**
     https://testnet-explorer.hskchain.net/tx/0x9766c6bdc99a3a30deef11f960d1e63e286a5df1862f8e38dffebb53572d6ede
  5. **Guardrail block (reverted tx):**
     https://testnet-explorer.hskchain.net/tx/0x65c0c28f7722df28bfc4356d01c375c1930610d474a49cd3e8464d9db9b21df9
  6. **Pool (WHSK/MockUSDT):**
     https://testnet-explorer.hskchain.net/address/0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf
  7. **Repo README** (open the GitHub repo page once pushed, or the local
     README): shows "What it is" + the guardrail list + architecture diagram.
- [ ] Zoom the browser to 110–125% so text is readable on video.
- [ ] Close other tabs/notifications. Silence your phone.
- [ ] Do ONE dry run reading the narration out loud with a timer — if you
     pass 2:45, trim words, never rush the explorer shots.

## Shot-by-shot checklist

| Time | On screen (exact action) | Say this (narration) |
|---|---|---|
| 0:00–0:15 | Tab 7 (README). Point at the title "HSK Guardian" and the guardrail list. | "An AI trading agent that trades by itself — but cannot hurt you. HSK Guardian puts hard risk limits inside the vault contract, on-chain, so the agent can act autonomously without ever being able to blow up your money." |
| 0:15–0:35 | Tab 7, scroll to the architecture diagram. Walk through the three parts: keeper bot reads TWAP and oracle → vault enforces the rules → direct swap with the HSKSwap pool. | "The keeper watches the pool's TWAP price and decides when to trade. But it never touches the money directly — every trade goes through the vault, and the vault checks size, slippage, daily loss and cooldown before a single swap happens." |
| 0:35–0:55 | Tab 1 (dashboard). Point at vault value 1,069, the two balances, and the four guardrail cards (10% max trade, 5% slippage, 2% daily loss, 5-min cooldown). | "Here is the live vault on HSK testnet: one thousand sixty-nine USDT in value, nine-thousandths of a WHSK and three-fifty-nine USDT inside. And these four numbers are the whole story — no trade over ten percent, no slippage over five, no daily loss over two, five minutes between trades." |
| 0:55–1:25 | **Live trade evidence.** Tab 3 (trade 1): point at status Success and block 36299592. Switch to Tab 4 (trade 3): point at status Success, block 36299969, and the token transfer logs (38 USDT in, WHSK out). | "Watch it work: trade one sells nine ten-thousandths of a WHSK for sixty-nine USDT — success, block thirty-six-two-nine-nine-five-nine-two. Trade three buys back: thirty-eight USDT in, WHSK out, exactly at the TWAP quote. Four trades in total, all through the vault, all on-chain." |
| 1:25–1:50 | Tab 5 (guardrail block). Point at status **Failed** and block 36299535. Say the numbers: 0.002 WHSK is 20% of the vault, the cap is 10%, the contract reverted with `TradeTooLarge`. | "And here is the proof the guardrails are real, not a slide: an oversized trade — twenty percent of the vault, double the cap — was sent to the contract, and the contract refused it. Failed on-chain, balances untouched. The agent tried; the vault said no." |
| 1:50–2:10 | Tab 2 (vault) — scroll to the token balances / transactions. Then Tab 6 (pool) — point at the pool address and the liquidity. | "Everything is verifiable: the vault address, the pool, every transaction — all public on the HSK testnet explorer. Even the router the DEX ships is broken on testnet, so the vault swaps directly with the pool — the canonical Uniswap V3 pattern." |
| 2:10–2:30 | Closing card: type or show a plain text file with: repo link, the vault address, "An agent that trades by itself, but cannot hurt you." | "HSK Guardian: an agent that trades by itself, but cannot hurt you. Code, decision logs and full transaction evidence are in the repo." |

## After recording

- [ ] Watch it back once: total under 3:00, voiceover audible, every tx hash
      on screen matches `BUILD_LOG.md` (compare the four trade hashes + the
      revert hash).
- [ ] Upload as **YouTube Unlisted** (title: "HSK Guardian — Guardrailed Autonomous Trading Agent on HSK Chain (HSK Chain Horizon)").
- [ ] Paste the video link into `SUBMISSION_CHECKLIST.md` (submit section) and
      the DoraHacks submission form.
- [ ] If anything on screen looks wrong (a tab failed to load, a number
      doesn't match), re-record just that shot — don't fake it.

## All explorer links in one place (copy-paste)

- Vault: https://testnet-explorer.hskchain.net/address/0x6202c8789D79A591670237f51AeB65CdCe55B626
- Vault deploy tx: https://testnet-explorer.hskchain.net/tx/0xbc15dc2b72a584640ddc9e69e85b756eec4c4960ddc4e09fdf7e872f3318fde9
- Trade 1 (probe sell, 0.0009 WHSK → 69 USDT): https://testnet-explorer.hskchain.net/tx/0x74227f76f8b3f518fe66c448a13a50ade819738230b264dfc05492af83964af0
- Trade 2 (sell, 0.000819 WHSK → 63 USDT): https://testnet-explorer.hskchain.net/tx/0x6ff8ee926cf317ac45a09b4637eebdcd92c7e113d889194629477247e3f5abf7
- Trade 3 (buy, 38 USDT → 0.0004794 WHSK): https://testnet-explorer.hskchain.net/tx/0x9766c6bdc99a3a30deef11f960d1e63e286a5df1862f8e38dffebb53572d6ede
- Trade 4 (buy, 35 USDT → 0.0004403 WHSK): https://testnet-explorer.hskchain.net/tx/0xc49291e4804f9f4ce5697414f036934a5bcc213fdbcbdb479dc53f6a729ce3de
- Guardrail block (oversized trade reverted, TradeTooLarge): https://testnet-explorer.hskchain.net/tx/0x65c0c28f7722df28bfc4356d01c375c1930610d474a49cd3e8464d9db9b21df9
- Pool WHSK/MockUSDT: https://testnet-explorer.hskchain.net/address/0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf
- Hackathon: https://dorahacks.io/hackathon/hskchainseoul/detail
