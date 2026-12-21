"""Export test responses and exposure/test attention checks. Percentages use 0–1."""
import csv
import json
from pathlib import Path

folder = Path(__file__).resolve().parent
with (folder / "test_response.csv").open("w", newline="") as test_file, (
    folder / "attention_rating.csv"
).open("w", newline="") as attention_file:
    test = csv.writer(test_file, lineterminator="\n")
    attention = csv.writer(attention_file, lineterminator="\n")
    test.writerow(["id", "modal1", "modal2", "rating1", "rating2", "rating_other",
                   "percentage", "speaker-condition", "condition", "color"])
    attention.writerow(["id", "modal1", "modal2", "attention_rating", "percentage", "correct"])
    for path in sorted((folder.parent / "hosting/private/responses").glob("*.json")):
        payload = json.loads(path.read_text())["payload"]
        data = payload["data"]
        participant = payload["prolific"]["PROLIFIC_PID"]
        for block in ("trials", "exp_trials"):
            for trial in data.get(block, []):
                blue = float(trial["percentage_blue"]) / 100
                percentage = blue if trial["color"] == "blue" else round(1 - blue, 10)
                modal1 = trial.get("modal1", trial.get("modal", ""))
                modal2 = trial.get("modal2", "")
                if block == "trials" and trial["post_exposure"] == 1:
                    test.writerow([participant, modal1, modal2, trial["rating1"],
                                   trial["rating2"], trial["rating_other"], percentage,
                                   data["speaker_condition"],
                                   {"probably": "confident", "might": "cautious"}[data["condition"]],
                                   trial["color"]])
                rating = trial.get("attention_rating")
                if rating is not None:
                    # Inclusive tolerance of 30 percentage points on the 0–100 scale.
                    correct = abs(rating - percentage * 100) <= 30 + 1e-9
                    attention.writerow([participant, modal1, modal2, rating, percentage, correct])
