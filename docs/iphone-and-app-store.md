# Getting In onto your iPhone, from a Windows PC

No Mac and no software to install. Almost everything happens in your browser. One session
in a browser-based terminal (GitHub Codespaces) does the steps that need your Apple sign-in.
After that, new versions reach your phone through TestFlight without you doing anything.

**What it costs:** the Apple Developer Program is $99 a year. Expo's free plan and GitHub
Codespaces' free hours are enough to start.

**Time:** about 45 minutes the first time, mostly waiting for Apple and the build. Apple's
approval of your developer account can take a day or two, so start with step 1.

## 1. Accounts (once)

### Apple Developer Program

1. Go to [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/)
   and sign in with your Apple ID. Two-factor authentication must be on.
2. Choose how to enroll:
   - **Organization** (recommended for a company): the App Store shows your company's
     name as the seller. You need the company's legal name, a website and a free D-U-N-S
     number (Apple's enrollment page links to the lookup; getting one can take a few days).
   - **Individual**: quickest, but the App Store shows your personal name as the seller.
3. Pay the $99 fee. Apple emails you when the membership is active, usually within a day
   or two.
4. Once active, sign in at [appstoreconnect.apple.com](https://appstoreconnect.apple.com/)
   and accept any agreement shown in the banner at the top. Apple blocks uploads until the
   latest agreement is accepted.

### Expo

Sign up at [expo.dev/signup](https://expo.dev/signup) with an email and password. Expo builds
the app on its servers.

### TestFlight

On your iPhone, install [TestFlight](https://apps.apple.com/app/testflight/id899247664) from
the App Store. It's Apple's app for installing apps before they're public.

## 2. The first build (once, in your browser)

1. Sign in to GitHub and open
   [github.com/michelangelovecchio8731-commits/IN](https://github.com/michelangelovecchio8731-commits/IN).
2. Click the green **Code** button, open the **Codespaces** tab, and click
   **Create codespace on main**.
3. Wait two or three minutes while it installs everything. It's ready when this guide opens
   and the terminal at the bottom shows a prompt. If you don't see a terminal, open the
   menu (☰) and choose **Terminal → New Terminal**.
4. Run the commands below one at a time: paste each into the terminal (right-click →
   Paste) and press Enter.

   Go to the app's folder:

   ```bash
   cd apps/ios
   ```

   Sign in to Expo with the email and password you just created:

   ```bash
   eas login --no-browser
   ```

   Create the app's project on Expo. When asked whether to create a project, answer **Yes**:

   ```bash
   eas init
   ```

   Save the project link to GitHub, so I can see it:

   ```bash
   git add app.json && git commit -m "Link the Expo project" && git push
   ```

   Build the app and send it to TestFlight:

   ```bash
   eas build --platform ios --profile production --auto-submit
   ```

5. The build command asks a few questions. Answer like this:

   | It asks                                        | Answer                                                                                              |
   | ---------------------------------------------- | --------------------------------------------------------------------------------------------------- |
   | Do you want to log in to your Apple account?   | **Yes**, then your Apple ID email and password, then the six-digit code that appears on your iPhone |
   | Which team? (only if you have more than one)   | Your new developer team                                                                             |
   | Generate a new Apple Distribution Certificate? | **Yes**                                                                                             |
   | Generate a new Apple Provisioning Profile?     | **Yes**                                                                                             |
   | Anything about an App Store Connect API key    | **Yes** (generate a new one). This lets Expo send future builds to TestFlight without you.          |
   | Anything else                                  | **Yes**, the default                                                                                |

6. Along the way it creates the app in App Store Connect as **In: Private Travel Club**.
   If that name is taken, it picks a similar one; you can rename it any time before
   release. When it says the build is queued and shows a link, you can close the tab. The
   build runs on Expo's servers: on the free plan it can wait in a queue before starting,
   then takes about 15 minutes, and Expo uploads it to Apple when it's done. Expo emails
   you as each step finishes.

The Codespace stops by itself after 30 minutes without use, so it won't use up your free
hours. You won't need it again for normal updates.

## 3. Install it on your iPhone

1. Apple checks the upload first, usually within 5 to 15 minutes. Then you get an email
   from TestFlight saying the app is available to test. Expo has already added you to a
   testing group called **Team (Expo)**, which receives every new build.
2. On your iPhone, open **TestFlight** and tap **Install** next to the app. (Or open the
   email on your iPhone and tap **View in TestFlight**.)
3. In TestFlight, open the app's page and turn on **Automatic Updates**, so each new version
   installs itself.

You should see a dark splash with "In", then five tabs (Home, Explore, Requests, Trips,
Profile) with large serif titles. Each tab says which milestone fills it.

**Don't see it after an hour?** In App Store Connect, open the app, then **TestFlight →
Team (Expo)**, and check you're listed under **Testers**. Add yourself if not.

## 4. Let Expo build automatically (once, two minutes)

So that every milestone reaches your phone without you running anything:

1. On [expo.dev](https://expo.dev), open **Account settings → Connections** and connect
   your GitHub account.
2. Open the **in** project, go to its **GitHub** settings, install the **Expo GitHub app**
   when asked, and give it access to the **IN** repository.
3. Link the repository and set **Base directory** to `apps/ios`. Save.

Tell me when that's done. From then on, at the end of each milestone I push a tag (such
as `ios-m4`); Expo builds that version and sends it to TestFlight, and your phone updates.

## 5. The App Store (milestone 8)

Not yet: until milestone 8 the app is unfinished, and TestFlight is how you and your team
use it. Up to 100 people on your App Store Connect team can test it, with no Apple review
needed.

For the public release we'll prepare the listing (screenshots, description, keywords),
the privacy policy and support pages (built in milestone 3), Apple's privacy questionnaire,
the age rating, and the demo account and notes for App Review. Then you press **Submit for
Review** in App Store Connect; review usually takes a day or two. If you'd rather the app
didn't show up in App Store search, Apple's **Unlisted App distribution** makes it
installable only by link, which suits an invitation-only club.

## If something goes wrong

- **"You have not accepted the latest agreement"**: accept it in App Store Connect (step 1.4),
  then run the build command again.
- **The Apple code doesn't arrive**: on your iPhone, go to **Settings → your name →
  Sign-In & Security → Get Verification Code**.
- **"Bundle identifier is not available"**: another team already uses
  `com.inmembers.app`. Tell me and I'll change it.
- **The build waits in a queue**: normal on the free plan. It starts by itself.
- **Anything else**: copy the last lines from the terminal and send them to me.
