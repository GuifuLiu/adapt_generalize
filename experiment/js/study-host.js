/* Shared local LingoTurk submission adapter for experiment conditions 0–3. */
(function () {
  "use strict";
  var params = new URLSearchParams(location.search);
  var conditionId = Number(/experiment-cond-([0-3])\.html$/.exec(location.pathname)[1]);
  var studyName = "adapt-generalize-cond-" + conditionId;
  // Preserve condition 0's existing retry key; isolate the other conditions.
  var key = "adapt-generalize-pending:" + (conditionId === 0 ? "" : studyName + ":")
      + (params.get("SESSION_ID") || "manual");
  var pending;
  var saving = false;
  var saved = false;

  function statusBox() {
    var box = document.getElementById("save-status");
    if (!box) {
      box = document.createElement("div");
      box.id = "save-status";
      box.setAttribute("role", "status");
      box.style.cssText = "max-width:650px;margin:20px auto;padding:20px;background:white;text-align:center";
      document.body.appendChild(box);
    }
    return box;
  }

  function message(text) {
    var box = statusBox();
    box.textContent = text;
    return box;
  }

  function submit(data) {
    if (saving || saved) return;
    if (!pending) {
      pending = {
        submission_id: crypto.randomUUID(),
        study: studyName,
        prolific: {
          PROLIFIC_PID: params.get("PROLIFIC_PID") || data.prolific_id,
          STUDY_ID: params.get("STUDY_ID") || "",
          SESSION_ID: params.get("SESSION_ID") || ""
        },
        data: data
      };
      try { sessionStorage.setItem(key, JSON.stringify(pending)); } catch (e) { /* Retry remains available in memory. */ }
    }
    saving = true;
    message("Saving your responses. Please keep this page open.");
    var controller = new AbortController();
    var timeout = setTimeout(function () { controller.abort(); }, 30000);
    fetch("/study-api/submit", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(pending),
      signal: controller.signal
    }).then(function (response) {
      if (!response.ok) throw new Error("Save failed: " + response.status);
      return response.json();
    }).then(function (result) {
      if (result.saved !== true || result.submission_id !== pending.submission_id) throw new Error("Missing save confirmation");
      saved = true;
      try { sessionStorage.removeItem(key); } catch (e) {}
      var box = message("Your responses have been saved. Thank you!");
      if (pending.data.failure_mode) {
        box.appendChild(document.createTextNode(" Please return your submission on Prolific as described above."));
      } else if (result.completion_url) {
        var link = document.createElement("a");
        link.href = result.completion_url;
        link.textContent = " Return to Prolific";
        box.appendChild(link);
        location.assign(result.completion_url);
      } else {
        box.appendChild(document.createTextNode(" Please return to Prolific. The researcher has not configured an automatic completion link yet."));
      }
    }).catch(function () {
      var box = message("Your responses have not been confirmed as saved. Please keep this page open and retry.");
      var retry = document.createElement("button");
      retry.textContent = "Retry saving";
      retry.onclick = function () { submit(); };
      box.appendChild(retry);
    }).finally(function () {
      clearTimeout(timeout);
      saving = false;
    });
  }

  window.studyHost = { submit: submit, conditionId: conditionId };
  window.addEventListener("beforeunload", function (event) {
    if (pending && !saved) { event.preventDefault(); event.returnValue = ""; }
  });
  window.addEventListener("load", function () {
    var id = params.get("PROLIFIC_PID");
    if (id) {
      document.getElementById("prolific_id").value = id;
      document.getElementById("prolific_id").readOnly = true;
      document.getElementById("start_button").disabled = false;
    }
    try { pending = JSON.parse(sessionStorage.getItem(key)); } catch (e) {}
    if (pending) {
      document.getElementById("start_button").disabled = true;
      submit();
    }
  });
}());
