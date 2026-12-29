# Local LingoTurk hosting

This deployment serves `experiment/experiment-cond-0.html` through
`experiment/experiment-cond-3.html` and the existing video,
image, JavaScript and CSS resources from this machine. A custom LingoTurk Java
controller saves the complete HTML experiment payload as an immutable JSON file.

## Current public URL: temporary Cloudflare tunnel

The temporary public study address is:

```
https://chemical-wives-wellness-features.trycloudflare.com/experiment/experiment-cond-0.html
```

Paste this full URL into Prolific when recording IDs through URL parameters:

```
https://chemical-wives-wellness-features.trycloudflare.com/experiment/experiment-cond-0.html?PROLIFIC_PID={{%PROLIFIC_PID%}}&STUDY_ID={{%STUDY_ID%}}&SESSION_ID={{%SESSION_ID%}}
```

All four conditions reuse the same JavaScript submission adapter, LingoTurk
controller, local response directory, tunnel and completion redirect:

| Condition | Exposure profile | Speaker | Public study link | Trial participants |
| --- | --- | --- | --- | --- |
| 0 | `probably` | Female (`f`) | [experiment-cond-0.html](https://chemical-wives-wellness-features.trycloudflare.com/experiment/experiment-cond-0.html) | 2 |
| 1 | `might` | Female (`f`) | [experiment-cond-1.html](https://chemical-wives-wellness-features.trycloudflare.com/experiment/experiment-cond-1.html) | 3 |
| 2 | `probably` | Male (`m`) | [experiment-cond-2.html](https://chemical-wives-wellness-features.trycloudflare.com/experiment/experiment-cond-2.html) | 3 |
| 3 | `might` | Male (`m`) | [experiment-cond-3.html](https://chemical-wives-wellness-features.trycloudflare.com/experiment/experiment-cond-3.html) | 2 |

For any link, append this same Prolific parameter suffix:

```text
?PROLIFIC_PID={{%PROLIFIC_PID%}}&STUDY_ID={{%STUDY_ID%}}&SESSION_ID={{%SESSION_ID%}}
```

Every condition redirects to
`https://app.prolific.com/submissions/complete?cc=CSKF5QPH` after a successful
completed submission has been saved. Failed audio/comprehension checks are saved
without the successful completion redirect, as in condition 0.

## Hosting recovery and slider update (28 December 2026)

The existing detached Cloudflare container was found stopped. Its logs show a
graceful shutdown after SIGTERM on 22 December at 20:45 UTC; they do not establish
who sent the signal. Restarting that same container issued the new public address
above. The previous `pcs-ant-hunter-avenue.trycloudflare.com` address is obsolete;
update recruitment links to the new hostname. The web, LingoTurk and database
containers were kept running throughout, and existing participant responses were
preserved. Both documented systemd-managed screen log viewers are active again.
All four service containers retain Docker's `unless-stopped` restart policy.

The mounted source now includes the sentence-slider correction: live readouts use
the proposed value from the slide event, the 100-point limit clamps before the
widget commits its value, and trial resets destroy the old widget and clear the
readouts. Response values retain their existing 0–1 scale. No backend rebuild or
restart was needed for these JavaScript changes.

Public HTTPS checks confirmed that all four condition pages and both changed
JavaScript files exactly match the local source. The existing API and full
browser verification scripts passed for all four conditions, including all
25 exposure and 36 test trials, video playback, exact saved attention ratings,
participant IDs, interrupted-save recovery, completion redirects, and failed-audio
saving. The scripts removed their synthetic response files after verification.
The focused slider regression can also run against public hosting by setting
`STUDY_BASE_URL` when invoking `experiment/tests/check_sliders.py` from the
repository root; it exercises mouse/keyboard input without submitting responses.
That focused regression also passed through public HTTPS for all four conditions.

## How the conditions differ

The design crosses two exposure profiles with two speakers. Each participant
gets **25 shuffled exposure trials** followed by **36 shuffled test trials**.
The exposure distribution, taken from `experiment/js/stims.js`, is:

| Profile (conditions) | 10 exposure trials | 10 exposure trials | 5 exposure trials |
| --- | --- | --- | --- |
| `probably` (0, 2) | “probably” at 60% target-colour probability | “might” at 25% target-colour probability | Bare “You'll get a … one” at 100% |
| `might` (1, 3) | “might” at 60% target-colour probability | “probably” at 90% target-colour probability | Bare “You'll get a … one” at 100% |

Target colour is randomly chosen as blue or orange independently for each
exposure trial, so the colour counts need not be equal. The stored
`percentage_blue` is the blue proportion: an orange target's probability is
`100 - percentage_blue`. In the `probably` profile, the current code sets
blue-target “might” scenes to 25% blue and orange-target scenes to 75% blue,
so both give **25% of the requested colour**. The nearby source comment saying
75% is outdated; the existing trial generation was preserved.

The six exposure attention questions appear at evenly spaced positions inside
the 25 trials. They do not add six extra trials. Conditions 0/1 use female videos,
a female still image and matching instructions; conditions 2/3 use their male
counterparts.

The test block is identical in make-up across all four conditions:
**2 sentence pairs × 9 blue percentages × 2 target colours = 36 trials**.
The pairs are `might`/`probably` and `could`/`think`; the blue percentages are
0, 10, 25, 40, 50, 60, 75, 90 and 100. Participants distribute 100 points across
the two sentences and “something else.” Nine randomly selected test trials also
ask the separate likelihood question. Trial order is shuffled, and sentence
display order is randomized once per participant. Attention questions are sampled
only from scenes whose target-colour probability is greater than 0%; the full
36-trial sentence task still includes impossible target scenes.

New response files identify the exact page in `payload.study`
(`adapt-generalize-cond-0` through `adapt-generalize-cond-3`) and record
`data.condition_id` (0–3), `data.condition` (`probably` or `might`), and
`data.speaker_condition` (`f` or `m`). CSV exports include those identifiers.
Existing condition 0 response files are preserved as saved. Pending submission
storage is isolated between conditions, while retaining condition 0's existing
retry key for compatibility.

The **Prolific ID entered on the first screen** is captured when Start Experiment
is clicked, with surrounding whitespace removed. It is saved in each response
JSON as `payload.data.prolific_id` and, for manual entry, also as
`payload.prolific.PROLIFIC_PID`. When Prolific supplies `PROLIFIC_PID` in the URL,
the first-screen field is prefilled and read-only; that same ID is saved in both
locations. These fields are retained in the pending payload during save retries
and page reloads. No participant ID is needed in the JSON filename: the filename
remains the unique submission UUID, and the ID is inside the file.

Manual first-screen ID entry was verified through a full public browser run for
each of conditions 0–3 on 15 December 2026: both fields in the saved file matched
the entered ID, including after an interrupted save and reload. The four existing
non-test response files were also checked; all contained matching IDs in both
locations. To repeat the manual-entry browser test, set `STUDY_MANUAL_ID=1`
alongside `STUDY_CONDITION_ID` when running `verify_browser.py`.

This tunnel was explicitly selected on 9 December 2026 after direct university
access timed out. The HTTP traffic passes through Cloudflare; responses are saved
in the same `private/responses/` directory described below. It forwards only the
study web listener and does not expose LingoTurk administration or PostgreSQL.

Docker runs the hosting and tunnel services detached from all terminals. Two
screen sessions provide live log viewers:

```bash
screen -r adapt-study         # LingoTurk, PostgreSQL and Caddy
screen -r adapt-study-tunnel  # Cloudflare tunnel
```

Detach with **Ctrl+A**, then **D**. The corresponding entry scripts are
`host-public.sh` and `host-tunnel.sh`. Tunnel logs are in
`private/tunnel-screen.log`. The screens are launched by the user systemd manager,
outside the command session that configured them. Restart the viewers with
`./start-screens.sh` if necessary. Starting `host-tunnel.sh` while the tunnel is
running follows its logs without restarting it or changing its URL.

Both launchers start containers detached and then run `docker logs --follow` or
`docker compose logs --follow`. Closing, interrupting, or killing a log viewer
does not stop the containers. Docker's `unless-stopped` restart policy handles
unexpected container exits. The screen units are transient user services and are
not configured to start at boot; Docker's own boot startup is enabled.

On 10 December 2026, both old screen processes were found dead and the tunnel
had exited at 21:14 Berlin time on 9 December with exit code 129, consistent
with SIGHUP. The logs do not identify who sent the signal. The previous initial
launcher used foreground `docker run`, which could forward terminal signals to
the tunnel. It was replaced with detached startup. Restarting both new screen
service groups was tested: all four container PIDs and start times stayed
unchanged. This addresses terminal-related shutdowns without promising a
permanent Quick Tunnel URL.

The URL changes if the **tunnel process** restarts. Detached Docker operation
keeps it independent of SSH and screen; it does not preserve the address across process or machine
restarts. Quick Tunnels are intended for testing, have no uptime guarantee, and
allow at most 200 in-flight requests. Use a named tunnel or university reverse
proxy for a stable recruitment URL. See
[Cloudflare Quick Tunnel limitations](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/).

To retrieve the current URL after a process restart:

```bash
docker logs adapt-study-tunnel 2>&1 | rg -o 'https://[a-z0-9-]+\.trycloudflare\.com' | tail -1
```

Update the Prolific study link if the URL changes. To stop the tunnel explicitly,
run `docker stop adapt-study-tunnel`; do not restart it during participant sessions.

## Local access

Open on the server:

```
http://127.0.0.1:9080/experiment/experiment-cond-0.html
```

From your own computer, forward the port over your usual SSH connection:

```bash
ssh -L 9080:127.0.0.1:9080 guiliu@jones-2.coli.uni-saarland.de
```

Then open that same localhost URL in your browser. You may need the university
VPN for SSH. Localhost addresses are for testing and cannot be used by Prolific
participants on other computers.

## Start, stop and rebuild

```bash
cd /scratch/guiliu/adapt_generalize/hosting
docker compose -p adapt-study up -d
docker compose -p adapt-study ps
docker compose -p adapt-study logs --tail=80 lingoturk
docker compose -p adapt-study down
```

The source checkout is `/scratch/guiliu/Lingoturk/lingoturk` at upstream commit
`024f8e820fb83a77b5f0ce9803cd655bb9a69bde`. Its Java 8 and sbt 0.13.15 runtimes
are isolated in Docker. The build disables the obsolete Activator UI plugin
(`project/sbt-ui.sbt`), whose retired dependency prevents a clean upstream build.
PostgreSQL is private to the Docker network. LingoTurk's
administration port is bound to `127.0.0.1:9000`. The public web configuration
exposes only the study assets and two study API routes. The stock administration
username is `admin`; its initial random password is stored as
`LINGOTURK_ADMIN_PASSWORD` in the private `.env` file. The build patches the stock
initializer to use this password when creating the first administrator. Later
password changes go through Settings; changing `.env` does not reset an existing
database user. The HTML experiment itself does not need an administrator login.

After changing the controller overlay:

```bash
./build.sh
docker compose -p adapt-study up -d --force-recreate lingoturk
```

`build.sh` reapplies the controller and routes to the source checkout before
building. The credentials in `.env` are generated locally and excluded from Git.
The overlay includes Ebean's initial schema migration so a new production
database can initialize without running a development server.
Do not delete or regenerate `.env` for an existing PostgreSQL data directory.
Containers restart automatically when Docker restarts, unless explicitly stopped.
Play's PID file is disabled because Docker owns the process lifecycle, preventing
a stale PID file from blocking recovery after an interrupted shutdown.

## Response storage

On 18 December 2026, the attention checks were updated in the served files without
restarting hosting or the Cloudflare tunnel. Exposure likelihood sliders remain
disabled until the video ends. Continue/Next requires an explicit likelihood
answer on attention trials; test trials also require the sentence points to be
allocated. Unanswered likelihoods start as `null` with a blank display; a deliberate
0 is accepted and saved as 0. The question now starts “How likely is it…”.

A browser regression test reproduced an exposure recording bug in the previous
code: reinitializing the slider could invoke the previous trial's callback with
0 and overwrite an already logged exposure response. The updated code destroys
the previous widget before initialization, ignores programmatic resets, and logs
a copy of each exposure response. Existing saved response files were not changed;
their overwritten values cannot be recovered from those files alone.

Full browser runs through the unchanged public URL passed for all four conditions
after this update. Real keyboard and mouse responses of 0, 1, 50, 99 and 100
matched the saved exposure and test `attention_rating` fields exactly, including
after subsequent trial resets and the existing interrupted-save/reload retry.
The checks also verified disabled controls before video completion, rejection of
unanswered attention trials in both button handlers, six exposure and nine test
checks with positive target probabilities, and the revised question wording.
Synthetic verification records were removed afterward.

Completed responses are saved on this host under:

```
/scratch/guiliu/adapt_generalize/hosting/private/responses/<submission UUID>.json
```

Each record contains `received_at` (UTC), `storage_version`, and `payload`, with
the Prolific participant/study/session IDs and all fields produced by the existing
experiment: exposure trials, test ratings, attention ratings, questionnaire,
condition, timing, browser information and any failure reason. Audio and
comprehension check failures are also saved, without a successful Prolific
completion redirect.

On this machine, `/scratch` is mounted from the university's NFS server
(`134.96.104.21:/scratch`). These files stay in your university filesystem;
this path is not a physical disk inside `jones-2`. No cloud response-storage
service is used.

The controller writes a temporary file, syncs its contents, atomically renames it,
and syncs the directory before acknowledging success. Retrying an identical UUID
and payload returns success without creating another record. A different payload
with the same UUID is rejected. Each record has file mode `0600`; the parent
private directory is `0700`. Response files are not reachable through the web
server. Database state lives separately under `private/postgres/`.

The browser retains an unconfirmed final payload in session storage when available
and offers a retry after a save error. A reload in the same tab retries that
pending payload. Closing a tab before confirmation can lose an unsubmitted final
payload; this implementation does not autosave every trial or resume an
unfinished study. The save guarantee covers acknowledged final submissions and
normal process/container restarts, not disk failure. Back up `private/` outside
this machine according to your research data policy; no off-machine backup is
configured here.

Export without changing the saved originals:

```bash
python3 export_responses.py > private/responses.jsonl
python3 export_responses.py --csv > private/trials.csv
```

## Prolific URL and HTTPS

Public hosting was approved and activated on 9 December 2026 inside the detached
GNU screen session `adapt-study`. `compose.public.yaml` and `Caddyfile.public`
publish TCP ports 80/443; the administration and database services remain private.
Check or attach to the screen session with:

```bash
screen -ls
screen -r adapt-study
```

Detach with **Ctrl+A**, then **D**. Ctrl+C stops only the log viewer. Its log is
`private/public-screen.log`. To start the stack and screen viewers:

```bash
./start-screens.sh
```

The current session runs `host-public.sh`, which starts Compose detached and
then follows logs. Docker's restart policies additionally preserve running
containers across daemon restarts. To manage the same public configuration directly, use:

```bash
docker compose -p adapt-study -f compose.yaml -f compose.public.yaml up -d
```

Caddy requests a public TLS certificate for the existing DNS name
`jones-2.coli.uni-saarland.de`. The university firewall must allow inbound
80/443; DNS alone does not establish public reachability. **The university URL is
not live yet:** both Let's Encrypt HTTP validation on port 80 and TLS validation
on port 443 timed out from outside the university on 9 December 2026. Requests
from this server reach Caddy, and the host listens on both public ports, but
external access is blocked somewhere in the host or university network. This
account cannot change the firewall through sudo without administrator credentials.

Ask university IT to allow inbound TCP ports **80 and 443** from the public
internet to **134.96.105.132** (`jones-2.coli.uni-saarland.de`), including the
host firewall's `public` zone on interface `eno1`, or provide a managed HTTPS
reverse proxy for this study. Caddy will retry certificate issuance automatically
once access is allowed. No message to IT has been sent by this setup.

If the university
requires a managed reverse proxy instead, have it forward the approved public
HTTPS URL to this machine's study web listener. Do not expose port 9000 or the
PostgreSQL port.

The candidate Prolific study URL, **only after public HTTPS is verified**, is:

```
https://jones-2.coli.uni-saarland.de/experiment/experiment-cond-0.html?PROLIFIC_PID={{%PROLIFIC_PID%}}&STUDY_ID={{%STUDY_ID%}}&SESSION_ID={{%SESSION_ID%}}
```

Select URL parameters for recording IDs in Prolific and use its preview to confirm
they are substituted. The configured completion redirect is:

```
https://app.prolific.com/submissions/complete?cc=CSKF5QPH
```

The completion URL comes from the server configuration, and is returned only
after local saving succeeds. Participants who fail an eligibility check retain
the existing instructions to return their submission.

Sources: [LingoTurk setup](https://github.com/FlorianPusse/Lingoturk/wiki),
[Prolific compatibility and completion](https://researcher-help.prolific.com/en/articles/445178-what-survey-experimental-software-is-compatible-with-prolific),
[Prolific URL parameter syntax](https://docs.prolific.com/api-reference/studies/create-study).

## Verification

The production build and synthetic API/browser checks passed on 9 December 2026:
25 exposure trials and 36 test trials, real video playback, Prolific ID capture,
complete local response payload, interrupted-save recovery after reload,
redirect only after saving, and audio-check failure saving without a completion
redirect. API checks cover concurrent identical retries, conflicting UUID reuse,
invalid input, file permissions, and private path isolation. Test response files
are removed after successful verification.
The saved response also survived a complete database, LingoTurk and web server
stop/start, and its identical retry did not change the stored file.

Rerun the local checks with the service running:

```bash
python3 verify_api.py
PYTHONPATH="$PWD/runtime/python" PLAYWRIGHT_BROWSERS_PATH="$PWD/runtime/browsers" python3 verify_browser.py
```

`python3 verify_restart.py` checks persistence by stopping and restarting the
entire local stack. Run it when no participants are using the study.

The browser tools are installed only in the ignored `runtime/` directory. The
browser check uses synthetic IDs and intercepts the external Prolific completion
page; it does not create a Prolific submission. The API and full browser checks
also passed through the public Cloudflare HTTPS URL on 9 December 2026, including
video playback, local file contents, retry recovery and the completion redirect.
All synthetic response files were removed after verification. A real Prolific
preview remains for the researcher to perform. Direct university HTTPS certificate
issuance remains blocked by external connectivity, separately from the working
Cloudflare URL.

To repeat the browser check through the public tunnel, prefix its command with
`STUDY_BASE_URL=https://chemical-wives-wellness-features.trycloudflare.com`.

After the 10 December recovery, the API and full browser checks passed again
through the current public URL: video playback, all 25 exposure and 36 test
trials, on-disk submission contents, save retry after reload, and the completion
redirect. The screen lifecycle test also passed without restarting any container.

On 15 December 2026, conditions 1–3 were enabled using the same hosting and save
code. The public API and full browser checks passed separately for **all four
conditions**, including the exact exposure distributions above, speaker-specific
videos and still images, six exposure and nine test attention questions, 25
exposure and 36 test responses, condition/speaker identifiers on disk, save retry
after reload, failed-audio saving without a completion redirect, and the shared
`CSKF5QPH` completion redirect. Synthetic response files were removed after the
checks. The tunnel process was not restarted, and its hostname stayed unchanged.

To check a specific condition, set `STUDY_CONDITION_ID` to 0, 1, 2 or 3 for
`verify_api.py` and `verify_browser.py`. It defaults to 0. For example:

```bash
STUDY_CONDITION_ID=3 STUDY_BASE_URL=https://chemical-wives-wellness-features.trycloudflare.com python3 verify_api.py
STUDY_CONDITION_ID=3 STUDY_BASE_URL=https://chemical-wives-wellness-features.trycloudflare.com PYTHONPATH="$PWD/runtime/python" PLAYWRIGHT_BROWSERS_PATH="$PWD/runtime/browsers" python3 verify_browser.py
```

## All-pages previews and missing-scene investigation (18 December 2026)

Open `experiment/experiment-0.html` through `experiment/experiment-3.html`
from the filesystem to preview the corresponding `experiment-cond-N.html`.
Each preview shows all instructions, 25 exposure trials, 36 test trials and the
questionnaire together, with the correct exposure profile and speaker. Order,
colours and attention-check assignment are randomized on reload, as in the
study; these pages do not reconstruct an individual participant's sequence.
Video controls and sliders are available for inspection; navigation/submission
buttons are disabled and the hosting submission adapter is omitted. These are
local previews; the public server's existing route allowlist does not serve them.

The reported male-photo-only test scene was investigated without changing the
live experiment. All 18 scene GIFs decode locally, and a public recheck using
GET requests returned HTTP 200 and valid GIF headers for all 18 scene URLs. Chromium rendered all
36 test backgrounds at 600 × 450 in each of the four conditions (144 cases).
There was no reproducible missing asset or trial-specific path/layout error.

Blocking scene GIF downloads in Chromium reproduced the reported appearance:
the male portrait remained, but the machine, girl and speech bubble disappeared.
The portrait is a separate `<img>` in the HTML; `js/template.js` sets the rest
of the scene as the `#post-canvas` CSS background. No background-load check,
retry or scene-ready requirement protects the test response. In addition,
`_shared/preload.js` calls undefined `$z.log` on image errors, raising a JavaScript
error and stopping that preload worker instead of continuing its queue.
These are code weaknesses in handling download failures. The participant's exact
failure cannot be attributed to their device, network or the tunnel without
browser/network evidence from that session; current successful checks cannot
rule out an earlier transient delivery failure.

All four new preview pages passed browser checks for 25/36 trials, six/nine
attention questions, matching speaker portraits, unique element IDs and no
JavaScript errors or study API requests. No synthetic participant responses
were submitted during these image/preview checks.
