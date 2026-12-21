# Response review

## Current analysis inclusion (2026-12-21)

The plots and contrasts now include only participant IDs with **Pearson r ≥ 0.6** between test responses for blue and orange at the same target-color probability. Responses are matched by target probability, expression pair, and expression label, including each pair's `other` response, then pooled into one correlation per participant. Orange target probability is `1 - percentage_blue`. Slider order does not affect matching. Repeated cells are averaged before matching; unmatched cells are omitted from the correlation. Undefined correlations are excluded.

Of 161 participants with test data, **120 are included** (58 cautious, 62 confident), contributing 4,320 of 5,796 test trials. The other 41 are excluded (23 cautious, 18 confident). There are 54 matched response values per participant when all cells are present; seven participants have 42–51 matched values. Inclusion is determined once per participant and applies to both expression-pair analyses. Participants must also have **at least 70% correct attention checks**, pooled across all recorded test and exposure checks. A response is correct within **±30 percentage points inclusive** of the named color probability (absolute error ≤30 on the 0–100 scale). Participants with no recorded attention checks are excluded. Of the 121 participants passing the correlation criterion, one fails the attention criterion.

`participant_color_correlations.csv` records each ID's condition, matched response count, correlation, attention-check count, number correct, attention accuracy, separate criterion pass flags, and final inclusion decision. `test_response.csv` retains all exported test responses, with a `color` column, and `attention_rating.csv` retains all attention checks. Filtering happens in `plot_rating.R` before participant means, confidence intervals, and contrasts are calculated.

## Historical response-review snapshot (2026-12-19)

The attention counts and comments below describe the earlier, unfiltered snapshot, not the current included sample. Source: all 149 JSON submissions then in `hosting/private/responses` (reviewed 2026-12-19). There were 148 unique participants with complete test data (5,328 test trials). One additional submission had no trials and `failure_mode = audio_check_failed`; the same participant subsequently completed the study. At that time the analysis included all recorded trials without attention-based exclusions.

## Attention ratings

At the time of this historical snapshot, the export marked a response correct when it was within **20 percentage points inclusive** of the probability of the named color (orange uses 100 minus percentage blue). Failure in this historical table means an absolute error greater than 20 points; the current export uses the ±30-point tolerance described above.

| Phase | Recorded checks | Failed | Failure rate | Participants with any failure |
| --- | ---: | ---: | ---: | ---: |
| Test | 1,338 | 84 | 6.28% | 46 / 148 (31.08%) |
| Exposure | 884 | 99 | 11.20% | 53 / 148 (35.81%) |
| Combined | 2,222 | 183 | 8.24% | 73 / 148 (49.32%) |

2 participants failed more than half of their combined checks. This is a descriptive count, not an exclusion rule.

Recorded test checks per participant: 9 checks for 145 participants; 11 checks for 3 participants.

Recorded exposure checks per participant: 4 checks for 1 participants; 5 checks for 2 participants; 6 checks for 145 participants.

The number of recorded ratings matches the number of flagged catch trials for every participant and phase.

## `asses` responses

Denominator: completed participants.

| Response | Count | Percentage |
| --- | ---: | ---: |
| Yes | 143 | 96.62% |
| No | 5 | 3.38% |
| Confused | 0 | 0.00% |
| Missing | 0 | 0.00% |

The additional audio-check-failure submission has no `asses` value.

## Notable comments

Exact comment text from the response JSON, including original spelling and literal escape sequences. Newly reviewed responses add no further substantive concerns.

Participant `6a98706c1c22082957be55ae`:

```text
I was trying to guess what the guy would say based on the early videos, not what I would say.  

One of the slides only had a picture of the guy and not the gumball machine or girl, so I just hit the "something else slider 100%"
```

Participant `6aff5ce48b2de5501dfb6f30`:

```text
lear instructions and engaging scenarios; the gumball-machine probability sliders were a bit ambiguous when the machine was partially cropped
```

Participant `69a7aa6c12b3831864e65d8b`:

```text
In the second part of the study, I judged the meanings of the words being used that weren't the same as the ones the man spoke. For instance, "could" in place of "might" is not quite the same and doesn't carry the same meaning, so I would choose "something else" in that case.
```

Participant `695bd4f6bbdb5a636882ce78`:

```text
Not sure why you gave variously options to what the man would or could or possibly say, since in the preamble he only had three variations: might, probably, will.... am i supposed to assume he would vary from that? 
```

Participant `6afd26a1f27178f8f22b0b94`:

```text
For my, "something else" decisions, I considered options that were not necessarily listed, such as:
You probably won't get a blue one.
You might not get an orange one.
You can't get a blue one.
```

Participant `6a361c63a36b5d29c1443eac`:

```text
I wish there was a probably not option ha! I feel like that's easier than probably will. 
```

Participant `67197894611a27c0434adff7`:

```text
The sliders were difficult to land on the exact number I wanted but everything else was fine.
```

Participant `69e8b29dc4b30b861d3a0b5d`:

```text
It wasn't easy to adjust the scale to 100, it stuck at 99
```

Participant `6a0debeab8c9384b15df30c2`:

```text
I found the slider slightly fiddly to start with. But I think I got the hang of it and was able to get my exact guesses in. Thank you.
```

Participant `69a39ca44de9467d5d0aa615`:

```text
Just an FYI, some of the sliders were difficult to maneuver with precision. That's why you'll see percentage breakdowns like 89%/11% instead of 90%/10%, as I was trying to indicate, in my results.
```

Participant `69e7c7ae91e3de8ecf3693a8`:

```text
I wish I would have heard one example of what he might have said for a full orange gumball machine I assume it was the same as blue but you never know.
```

Participant `5f4d07b4fae27694de8f5af1`:

```text
Very repetitive
```

Participant `6a065afff114d6baf27407e4`:

```text
That was really tedious.
```

Regenerate the CSVs, PDFs, contrast table and HTML with `Rscript analysis/plot_rating.R` from the project directory (requires ggplot2 and svglite). This review is a snapshot and must be refreshed when responses change.
