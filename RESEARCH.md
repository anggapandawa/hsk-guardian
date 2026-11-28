# HSK Chain Horizon Hackathon — Research (verified 27 Nov 2026)

PREP ONLY. HSK is built LAST per aa's order (after Gnome Tavern + AutoSaver succeed).
Research done 27 Nov 2026 ~16:52 WIB by two parallel researchers (rules + technical).
No registration, submission, payment, deployment, or account creation was done.

## 1. Verdict: STILL OPEN

- Event: 17 Nov–3 Des 2026. Registration + submission deadline: **Thu 3 Dec 2026, 13:00 KST = 04:00 UTC = 11:00 WIB**.
- Demo Day: **Sat 5 Dec 2026, Seoul** (11:00–19:30 KST; project pitches 14:00–17:00 KST). Demo teams announced **4 Dec 2026**. Winners announced **6 Dec 2026**.
- Venue: NOT officially announced ("to be announced; address shared with approved attendees only"). Aggregator claims (e.g. Spaceshare Gangnam Center) are NOT official — do not use.
- Sources: https://dorahacks.io/hackathon/hskchainseoul/detail · https://luma.com/mwn8lt3q (Korean details) · https://luma.com/oq14bltn (Demo Day)

## 2. Official rules (exact quotes)

- "Individuals and teams from any country may enter." — solo OK, worldwide, no team-size limit stated.
- "Entries must be original and built or rebuilt during the hackathon."
- "Build on HSK Chain for AI Agent Trading or Agent Payments & A2A Settlement."
- "Using the officially recommended products and frameworks earns bonus points."
- "Use HSP for the payment track. The HSP user manual is in the top menu at HashFans."
- "Teams selected for the demo must deploy their smart contracts to HSK Chain Mainnet."
- "Teams able to pitch in person in Seoul receive priority for demo selection."
- "Please provide a demo video and a Git link so we can better understand the project."
- "The organizer and its partners will never charge a fee, including for registration, review, deposits, services or handling."

NOT in the official rules (do not assume): judging weights, demo video length, team-size limit, gas amounts, KYC requirements. Judging is only described as: "Judges will review projects for a fair, comprehensive evaluation." Demo selection criteria (Korean page): completeness, technical maturity, innovation — no numeric weights.

## 3. Remote presentation — exact meaning

> "Participants selected for the demo who are based outside Korea may choose to present online."

Remote is explicitly allowed for demo teams based outside Korea. BUT:

> "Teams able to pitch in person in Seoul receive priority for demo selection."

In-person pitchers get priority in demo selection — a real competitive disadvantage for a remote team from Indonesia.

> "Online presenters must attend at their assigned time to retain their demo slot."

Online presenters who miss their assigned slot lose it.

## 4. Mainnet & gas — the key finding

- Mainnet is **NOT required to submit**. It is required at two later points:
  1. Demo-selected teams: "Teams selected for the demo must deploy their smart contracts to HSK Chain Mainnet."
  2. Winners: "Winning teams must deploy their projects on HSK Chain mainnet to claim a prize."
- **No gas amount is stated anywhere.** No HSK figure, no cost estimate.
- Implication: submit for free on testnet, but if selected for demo (announced 4 Dec), mainnet deploy becomes mandatory — with an unknown gas cost. This is a gas-cost item, which aa has set aside. The gas decision must be made BEFORE submitting, because demo selection is 4 Dec, one day after the submit deadline.

## 5. Prize & payout (verified)

- Total **12,000 USDT**; 6,000 USDT per track; per track **1st 3,000 / 2nd 2,000 / 3rd 1,000 USDT**.
- "Prizes are to be distributed within 14 working days" of the 6 Dec announcement.
- Prize currency: USDT (payout chain not specified).
- KYC: NOT mentioned anywhere in the official rules (does not mean it will never be asked later).

## 6. HSK Chain — technical brief

### Mainnet
- Chain ID **177** (0xb1). Native token **HSK** (~$0.08 on 27 Nov 2026, total supply 1B).
- RPC: `https://mainnet.hsk.xyz` (alt: `https://hsk-mainnet.hashkey.com`, dRPC `https://hashkey.drpc.org`).
- Explorer: `https://hsk.blockscout.com` (also seen: `hashkey.blockscout.com`, `explorer.hsk.xyz` — docs are inconsistent; verify chain ID 177 before any tx).
- Architecture: Ethereum L2, OP Stack (op-reth + op-node), settles to Ethereum mainnet. Fully EVM-compatible; standard tooling (Hardhat/Foundry/Remix/ethers.js) works by swapping RPC. No specific Solidity version required — standard 0.8.x.
- Fee model: dual-fee (L2 execution fee + L1 security fee). Average ~**0.008 HSK/tx** (~$0.0006) over the last 24h on 27 Nov 2026; 47.9k tx/24h. One secondary source mentions gas set to 0.02 HSK via governance (Aug 2026) — NOT confirmed in official docs, do not use as a basis.
- DeFi TVL is tiny (~$1,214 chain-wide) — liquidity is thin everywhere.
- Sources: https://docs.hskchain.net/docs/Developer-QuickStart · https://docs.hskchain.net/docs/Build-on-HashKey-Chain/Tools/Wallet · https://docs.hskchain.net/docs/Build-on-HashKey-Chain/Fee · https://hsk.blockscout.com/stats · https://defillama.com/chain/hsk-chain

### Testnet (public)
- Name: HSKChain Testnet. Chain ID **133** (0x85). RPC: `https://testnet.hsk.xyz`. Explorer: `https://testnet-explorer.hskchain.net`.
- Companion L1: Ethereum Sepolia (11155111). Testnet HSK is bridged from Sepolia.
- Faucet: **https://faucet.hsk.xyz** — connect wallet on testnet, enter address, complete verification. **Amount per claim is NOT published** (docs only mention "rate limits"; large amounts require contacting the HSKChain team). No mainnet-balance or social-login requirement in the docs — only wallet connect + verification (likely captcha). Must be tried directly.
- Fallback for testnet HSK: Sepolia ETH from a Sepolia faucet → wrap to WETH (Sepolia contract `0x7b79995e5f793a07bc00c21412e50ecae098e7f9`) → bridge via **https://testnet-bridge.hashkeychain.net** → receive testnet HSK.
- Sources: https://docs.hskchain.net/docs/Developer-QuickStart · https://docs.hskchain.net/docs/Build-on-HashKey-Chain/Tools/Faucet

### HSKSwap DEX
- Uniswap V3 fork (confirmed via npm `@hskswap/sdk-core@1.0.3`, `@hskswap/smart-order-router@1.0.1`, deps on `@uniswap/v3-sdk` / `@uniswap/v3-periphery`).
- App: https://app.hskswap.com/#/swap — mainnet (chain 177); a testnet subgraph exists, so a testnet deployment exists.
- No official HSKSwap docs on docs.hskchain.net. GitHub repo `HashKeyChain/dex-v3-core` reported 404 (not public). Integration relies on npm SDKs + standard Uniswap V3 ABIs.
- Mainnet contracts (chain 177) — verified from npm source, consistent across two independent sources (Sentinel repo, Avow), NOT from official docs — re-verify on the explorer before production use:
  - V3 Factory `0x972cA9D1662F5e029cD18327D29026532E84c742`
  - SwapRouter02 `0x2c16f75b95Cf1390c328aB70e2CEE7f4b80bD8F3`
  - QuoterV2 `0x603f70466fDdbE3F238220B9a74FFF419a2BbFDD`
  - NonfungiblePositionManager `0xDF0A9b833Db0E4CeEa103A4408f3B68e7FC0cad5`
  - Multicall `0x7D0CBa43EbDD69ec2CE3B5AeAD3b0FbC796c565B`
  - TickLens `0x0BA7274A183d9f91a0387d45853613B2d626A590`
  - V3Migrator `0x4DaA3DaD4fe453767C5aeEFf2e2A15b0e85Fe62D`
  - WHSK `0xB210D2120d57b758EE163cFfb43e73728c471Cf1`
- Functions: standard Uniswap V3 — `exactInputSingle` / `exactInput` / `exactOutput` via SwapRouter02, quotes via QuoterV2, liquidity via NonfungiblePositionManager (NFT positions), `slot0` + 5-min TWAP for price.
- Subgraphs: mainnet `https://graphnode.hashkeychain.net/subgraphs/name/hskswap`; testnet `https://graphnode-testnet.hashkeychain.net/subgraphs/name/uniswap-v3/hsk-test`.
- Confirmed mainnet pools (0.30% fee): USDT/WETH `0xb92b79…304C16`, USDT/WBTC `0xd9EA2c…61449A`, USDT/WHSK `0x4ff515…8905dC`. Combined liquidity of the three pools ~$530k USDT (Nov 2026) — very thin; big orders slip badly.
- Mainnet tokens: USDT `0xF1B50eD67A9e2CC94Ad3c477779E2d4cBfFf9029` (6 decimals), WETH `0xefd4bC…eCdfd0`, WBTC `0x6119CA…565b14`, USDC.e `0x054ed45810DbBAb8B27668922D110669c9D88D0a` (6 decimals, bridged USDC — the only stablecoin supporting EIP-3009; HSK USDT is OptimismMintableERC20 and does NOT support EIP-3009).
- Sources: https://github.com/steve2009729/sentinel/blob/HEAD/PHASE_9_PROGRESS.md · https://www.avow.world/how · https://github.com/Akanimoh12/Breeja

### HSP — HashKey Settlement Platform
- What it is: on-chain settlement protocol for the AI-agent economy, built on Google's **AP2 (Agent Payments Protocol)**. Two core modules: Master Account (on-chain aggregation/distribution of merchant funds) and Settlement Protocol (transaction authorization verification standard, native on-chain AML). Supports autonomous A2A payments; fiat off-ramp via licensed partners (e.g. ONERWAY).
- Agent flow: Payment Agent takes payment terms from the receiving agent → creates a **Payment Mandate** → after **wallet signature** (EIP-712, `TransferWithAuthorization` / PermitTransferFrom) → **HSP Gateway** verifies and executes the payment on-chain. Tools used by other participants: `create_order` → Cart Mandate → `prepare_payment` → sign EIP-712 → `finalize_payment` → `submit_payment` → `query_payment` (poll status).
- Docs & SDK:
  - HSP docs (hackathon): **https://hsp-hackathon.hashkeymerchant.com/docs** — FAILED to fetch during this research; verify access immediately if the HSP track is chosen.
  - MCP server (QA): **https://mcp-qa.hashkeymerchant.com/** — tools: `get_chain_config`, `create_order`, `prepare_payment`, `finalize_payment`, `submit_payment`, `query_payment`.
  - SDK GitHub: **https://github.com/project-hsp/hsp** — **returns 404 as of 27 Nov 2026**; possibly private/moved. Do not rely on it.
  - HSP user manual: top menu at **https://hashfans.io/**
  - Credentials: register by email **hsp_hackathon@hashkey.com** to get `app_key` / `app_secret` (QA/staging/prod via `HSP_API_BASE`). **HSP access requires manual registration — not instant self-service.**
- Testnet? Yes, QA/staging exists. But other participants report their first QA payment was delayed waiting for HashKey testnet USDC — canonical testnet USDC on HSK Chain is NOT guaranteed; others used their own MockUSDC because "no verified canonical USDC on HSK testnet". For the HSP track, ask about testnet USDC/credentials ASAP via hsp_hackathon@hashkey.com.
- Important: HSP is a centralized API/gateway (HashKey Merchant), not a public smart contract — no public HSP contract address was found. Settlement itself is on-chain (USDC, EIP-3009).
- Sources: https://dorahacks.io/hackathon/hskchainseoul/detail · https://www.prnewswire.com/news-releases/hashkey-settlement-platform-hsp-and-onerway-announce-strategic-partnership-to-shape-the-future-of-on-chain-payments-and-support-cross-border-commerce-development-302868883.html · https://www.hackathonradar.com/database/hackathon/hashkey-chain-horizon-hackathon-india-2026 · https://githubhelp.com/Eshan276/concord-a2a · https://split-settl.vercel.app/hsp-status

### Developer tooling
- Docs hub: https://docs.hskchain.net/ (older domain docs.hashkeychain.net redirects to the same content). Main docs in English; some community/hackathon material in Korean.
- Quickstart: https://docs.hskchain.net/docs/Developer-QuickStart — Hardhat, Foundry (`forge create --rpc-url=https://testnet.hsk.xyz --chain-id 133`), Truffle, Remix + MetaMask, ethers.js.
- GitHub org: **https://github.com/HashKeyChain** — relevant repos: `fullnode-sync` (Docker Compose fullnode, op-reth + op-node), `optimism` fork, `go-ethereum`. **No official starter template/scaffold found.** Old org https://github.com/hashkey-chain is inactive (PlatON fork, last updated 2023) — do not use. Docs repo: https://github.com/hashkeyhsk/documentation
- Wallet: MetaMask and OKX Wallet fully supported (add network manually; chain IDs 177/133). WalletConnect / viem / wagmi work — viem already has `hashkey` (177) and `hashkeyTestnet` (133) chain definitions. No special wallet required.
- Oracles (useful for the trading track): SUPRA Pull Oracle (mainnet `0x16f70cAD28dd621b0072B5A8a8c392970E87C3dD`, testnet `0x443A0f4Da5d2fdC47de3eeD45Af41d399F0E5702`), APRO price feeds (BTC/USD, HSK/USD, USDT/USD, USDC/USD), Chainlink Streams verifier (mainnet `0x3278e7a582B94d82487d4B99b31A511CbAe2Cd54`). Source: https://docs.hskchain.net/docs/Build-on-HashKey-Chain/Tools/Oracle
- Bridge: mainnet bridge + testnet bridge `https://testnet-bridge.hashkeychain.net`; OP Stack L2 Standard Bridge `0x4200000000000000000000000000000000000010`.
- Subgraph: Goldsky supports HSK Chain mainnet; HSKSwap subgraphs on HashKey graphnode (see § HSKSwap).
- Jovian upgrade: chain is undergoing hardfork upgrades Fjord → Granite → Holocene → Isthmus → Jovian (mainnet from 29 Jul 2026; GasPriceOracle & L1Block system contracts updated). Only matters if running your own node (op-node v1.16.5+ required); minimal impact when using public RPC, but watch for fee-model changes. Source: https://docs.hskchain.net/docs/Notices/Jovian-Upgrade

## 7. Gotchas / risks (consolidated)

1. **Mainnet mandatory for demo + prize** — demo teams must deploy on mainnet (chain 177, gas paid in real HSK ~$0.08). Budget real HSK if selected; testnet alone is not enough.
2. **HSKSwap liquidity is extremely thin** (~$530k across the 3 main pools; whole-chain TVL ~$1,200). Any trading strategy must account for slippage and self price-impact; real arbitrage barely exists. Testnet pools are reportedly quiet — other participants had to move prices themselves (staged).
3. **HSP is not self-service** — needs `app_key`/`app_secret` via email; SDK repo 404; HSP docs failed to fetch during research. Verify access on day 1, never on H-1.
4. **Testnet USDC is scarce** — no verified canonical USDC on HSK testnet; others used MockUSDC. For the HSP track, ask about testnet USDC together with the credential request.
5. **Faucet amount unpublished** — have the Sepolia → bridge fallback ready.
6. **Explorer/RPC inconsistencies in docs** — always verify chain ID 177/133 in the wallet before any transaction.
7. **No official HSKSwap docs** — contract addresses come from npm source + other participants' projects, not HashKey docs. Re-verify every address on the explorer before production use.
8. **No official starter template** — start from a standard Foundry/Hardhat scaffold + the addresses above.
9. **Tight deadline** — submit 3 Dec 13:00 KST (11:00 WIB); Demo Day 5 Dec Seoul (remote allowed, in-person prioritized).
10. **Testnet HSKSwap contract addresses NOT found** — only the testnet subgraph is confirmed. Must be discovered via the testnet subgraph/explorer before building the trading integration; fallback is deploying Uniswap V3 core+periphery on testnet ourselves, or a minimal constant-product AMM for the demo (weaker for judging).

## 8. Corrections to the scout summary (27 Nov)

1. Scout was correct on all dates, prizes, and the 14-working-day payout — no contradictions.
2. **Mainnet correction:** scout did not spell it out — mainnet is NOT a submit requirement; it IS required for demo-selected teams AND to claim a prize. Anyone can submit on testnet, but selection = mandatory mainnet deploy (gas amount unpublished).
3. **Remote correction:** "remote accepted" is true, but the official page explicitly gives **demo-selection priority to teams pitching in person in Seoul** — a real competitive disadvantage for a team from Indonesia.
4. **Not in the official rules (do not assume):** judging weights, demo video length, team-size limit, gas/deploy cost, KYC terms.
5. **Demo Day venue not officially announced** (approved attendees only); aggregator venue claims are not official.
6. **No organizer contact listed** on the official pages (no email/Discord/Telegram link); the only Telegram link circulating comes from a secondary aggregator and is unverified.
