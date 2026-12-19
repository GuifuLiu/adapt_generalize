# Response review

Source: all 136 JSON submissions currently in `hosting/private/responses` (reviewed 2026-12-19). There are 135 unique participants with complete test data (4,860 test trials). One additional submission has no trials and `failure_mode = audio_check_failed`; the same participant subsequently completed the study. The existing analysis includes all recorded trials without attention-based exclusions.

## Attention ratings

The existing export marks a response correct when it is within **20 percentage points inclusive** of the probability of the named color (orange uses 100 minus percentage blue). Failure means an absolute error greater than 20 points.

| Phase | Recorded checks | Failed | Failure rate | Participants with any failure |
| --- | ---: | ---: | ---: | ---: |
| Test | 1,221 | 80 | 6.55% | 43 / 135 (31.85%) |
| Exposure | 808 | 84 | 10.40% | 44 / 135 (32.59%) |
| Combined | 2,029 | 164 | 8.08% | 64 / 135 (47.41%) |

Two participants failed more than half of their combined checks. This is a descriptive count, not an exclusion rule. Check counts vary: three participants have 11 test checks instead of 9, and two have 5 exposure checks instead of 6. In each case the number of recorded ratings matches the number of flagged catch trials; these are not missing ratings on flagged trials.

## Notable comments

Exact comment text from the response JSON, including original spelling and literal escape sequences:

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
