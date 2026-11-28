# NEXUS AI iOS 1.1 — sideload build candidate
Native SwiftUI shell, original dashboard in WebKit, on-device JSON persistence via native bridge, native export sheet, HTTPS-only server selection, app icon. No private keys included. iOS 17+; iPhone only. Bundle ID `com.nexusai.commandcenter` (keep stable for updates; sideloader may adjust it).

## Build from GitHub (no Mac)
1. Create a private repository, e.g. `nexus-ai-ios`, initialize with README. Grant your ChatGPT GitHub integration access if using it to upload files. Upload this archive's extracted contents at repository root, **including the hidden `.github/workflows/build-ios.yml`**. Do not upload only the zip. No secrets in source.
2. In GitHub Actions, enable workflows if prompted, choose **Build NEXUS IPA**, then **Run workflow** (or push to main). The macOS runner generates the Xcode project, runs backend tests, builds an unsigned device archive and checks the IPA contents.
3. Open the successful run, download `NEXUS-AI-iOS` artifact. Unzip in Files; select `NEXUS-AI.ipa` in SideStore. Sign with your own Apple developer account. Enable Developer Mode if required by iOS. No `.p12` is needed for the unsigned CI build itself. Signing/install compatibility depends on sideloader.
4. Update by rebuilding and installing over existing installation using the same signing identity and bundle identifier. Back up before updating.

## Modes
On-device mode: persistent local tasks, memory, rule-based routing and foreground-only scheduling. Native JSON export; no import/sync. iOS file protection and excluded from iCloud backup; not production-grade client storage. Server mode: native Server button accepts your private HTTPS origin, prompts for existing backend token. Server session is ephemeral; reload may require token again. No JavaScript bridge is registered for remote pages. Top-level navigation is restricted to same HTTPS origin. Server mode uses the dashboard served by backend; native export is local-mode only. Server health/auth failure may show the web dashboard's fallback; check its mode banner. Backend needs an always-on Node host and persistent disk (see backend/README.md). AI keys live on server. Nothing deployed.

## Verification status
Linux environment: Swift syntax parse, bundled JavaScript syntax and backend tests can be checked; Xcode compilation, simulator/device UI, signing and install must be verified on macOS runner or device. This package is build source, not an IPA. Do not use sensitive client records until production security is implemented. No external tools or file OCR are connected.
