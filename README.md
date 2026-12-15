# Start My Session

A macOS menu bar app that sends a short "Hello" through Claude Code and Codex on independent schedules. Each greeting starts a fresh CLI conversation. The provider decides when a usage window starts or resets.

## Install

[Download Start My Session for macOS](https://github.com/vlaloban/start-my-session/releases/latest/download/Start-My-Session.zip) (Apple silicon and Intel, macOS 14 or later).

Unzip the download, drag **Start My Session.app** to Applications and open it. Click the speech bubbles in the menu bar. Starting with version 1.0.1, the release ZIP contains a Developer ID signed app notarized by Apple.

Install Claude Code, Codex, or both. The app looks in Homebrew's standard locations, `~/.local/bin`, and Node installations managed by nvm. Use a Claude subscription or ChatGPT login with access to your chosen model.

## Build from source

Skip this step if you downloaded the app. Run `xcode-select --install` if you need the Xcode Command Line Tools. From the project directory, run

```sh
./build.sh
open "$HOME/Applications/Start My Session.app"
```

The build script compiles for your Mac and signs the app locally. Click the speech bubbles in the menu bar to open it.

## Set a schedule

The app picks up existing CLI logins. Click **Connect** to reuse a login or start sign-in in Terminal. A green dot means the CLI reported a supported login. If you see **CLI missing**, install the corresponding CLI and reopen the menu.

Both schedules start enabled. The first automatic greeting is due 5 hours and 10 minutes after the first launch. The default models are GPT-6 Luna and Claude Haiku.

Click the interval under a provider, choose the first local start time and repeat interval, then click **Done**. The next three times appear below the controls. For example, a 19:30 start with a 5h 10m interval gives 19:30, 00:40 +1 and 05:50 +1. The suffix counts days from today. Hover over a time for the full date.

| Control | Action |
| --- | --- |
| Paper plane | Send one greeting without moving the next scheduled time. |
| Pause or play | Stop or resume automatic greetings for one provider. Manual sends still work while paused. |
| Minus | Disconnect the provider in this app. The CLI stays signed in. |
| Power | Quit the app and stop both schedules. |

Keep the app running for scheduled sends. It does not wake your Mac. After sleep or a relaunch, it sends at most one overdue greeting per active provider and returns to the original schedule.

## Accounts and usage

Before each send, the app checks the CLI login and skips the request if it cannot verify a supported account. It starts the CLI with a clean environment and does not pass API keys. The CLI handles sign-in and stores credentials. The app keeps schedules, model choices and the last result in macOS preferences.

Each greeting uses account capacity, including the CLI's own context. Paid credits or extra usage can apply after included limits run out. Check your provider's billing settings if you want to avoid extra charges.

## Development

Run `./check.sh` to test scheduling, pause, disconnect and preference storage without sending messages. To update the installed app, quit it, run `./build.sh` again and reopen it.

The OpenAI and Anthropic icons come from [Lobe Icons](https://github.com/lobehub/lobe-icons). Their [MIT license](Resources/LICENSE) is included.

## Sign and notarize a release

Use Xcode and a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) with its private key in Keychain. Check available identities with `security find-identity -v -p codesigning`. If you have several Developer ID Application certificates, set `SIGNING_IDENTITY` to the full certificate name.

Create a local Keychain profile once. Follow the prompts for an App Store Connect API key or an Apple Account, team ID and app-specific password.

```sh
xcrun notarytool store-credentials start-my-session
```

Choose the release version and run the script.

```sh
./notarize.sh 1.0.1
```

The script tests the app, builds both architectures, signs with the hardened runtime and submits a ZIP to [Apple's notary service](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution/). After acceptance it attaches the ticket and checks the extracted app with Gatekeeper. The final line gives the checksum and path of the ZIP for GitHub Releases. Publishing remains a separate step.
