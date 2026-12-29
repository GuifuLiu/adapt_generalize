


var test_pairs = [
	["might", "probably"],
	["could", "think"]
];

var reverse_sent_order = _.sample([true, false]);

var post_trial_idxs = _.range(percentages.length * test_pairs.length * colors.length);

function target_probability(stim) {
    var blue = Number(stim.percentage_blue);
    return stim.color === "blue" ? blue : 100 - blue;
}

// Keep impossible scenes in the sentence task, but never ask an attention
// question about a target colour that has no balls in the machine.
var eligible_post_trial_idxs = _.filter(post_trial_idxs, function(index) {
    var color = colors[index % colors.length];
    var percentage = percentages[Math.floor(index / colors.length) % percentages.length];
    return target_probability({color: color, percentage_blue: percentage}) > 0;
});
var post_catch_trial_idxs = _.sample(eligible_post_trial_idxs, 9);



function build_trials() {
    var trials = [];
    for (var i = 0; i < test_pairs.length; i++) {
        for (var j = 0; j < percentages.length; j++) {
            for (var k = 0; k < colors.length; k++) {
                var t_idx = trials.length;
                var col = colors[k];
                var pair = test_pairs[i];
                var trial_sentences = _.map(pair, function(modal) {
                    return [modal, sentences[col][modal]];
                });
                trials.push({
                    "catch_trial": (post_catch_trial_idxs.indexOf(t_idx) > -1),
                    "pair": pair.join("-"),
                    "sentences": reverse_sent_order ? [trial_sentences[1], trial_sentences[0]] : trial_sentences,
                    "color": col,
                    "percentage_blue": percentages[j],
                    "image": "./stimuli/scene_" + col + "_video_" + percentages[j] + ".gif",
                    "reverse_sent_order": reverse_sent_order ? 1 : 0
                });
            }
        }
    }
    return trials;
}


var exposure_video_finished = false;

function attention_complete(stim) {
    return !stim.catch_trial || stim.attention_rating !== null;
}

function update_trial_continue(stim, prefix, sentence_total) {
    var ready = attention_complete(stim);
    if (prefix === "exp") {
        ready = ready && exposure_video_finished;
    } else {
        var total = sentence_total === undefined
            ? $("#slider_1").slider("value") + $("#slider_2").slider("value") + $("#slider_3").slider("value")
            : sentence_total;
        ready = ready && total >= .99;
    }
    $("#" + prefix + "-button").prop("disabled", !ready);
}

// Null means unanswered; an explicit zero is a valid likelihood response.
function setup_attention_rating(stim, prefix) {
    $("#" + prefix + "-attention-check").toggle(!!stim.catch_trial);
    $("#" + prefix + "-slider-val").val("");
    stim.attention_rating = null;
    if (stim.catch_trial) {
        if (!(target_probability(stim) > 0)) {
            throw new Error("Attention checks require a positive target probability");
        }
        var slider_id = "#" + prefix + "-slider";
        // Reconfiguring an existing widget can call its OLD change handler
        // with zero, overwriting an exposure response already in the results.
        if ($(slider_id).hasClass("ui-slider")) $(slider_id).slider("destroy");
        utils.make_slider(slider_id, function(event, ui) {
            // Widget initialization and programmatic resets are not answers.
            if (!event.originalEvent || (prefix === "exp" && !exposure_video_finished)) return;
            stim.attention_rating = Math.round(ui.value * 100);
            $("#" + prefix + "-slider-val").val(stim.attention_rating);
            update_trial_continue(stim, prefix);
        });
        $(slider_id).slider("option", "disabled", prefix === "exp");
        $(slider_id + " .ui-slider-handle").attr("aria-label", "Likelihood that the girl gets the ball she wants");
    }
}

function make_slides(f) {
  var   slides = {};

  slides.i0 = slide({
     name : "i0",
     start: function() {
      exp.startT = Date.now();
     }
  });
	
	

  slides.instructions = slide({
    name : "instructions",
		start: function() {
			$("#instructions-part2").hide();
			$("#instructions-part3").hide();
			$("#instructions-part4").hide();
			this.step = 1;
		},
    button : function() {
			if (this.step == 4) return;
			if (this.step == 1) {
				$("#instructions-part1").hide();
				$("#instructions-part2").show();
				this.step = 2;
			} else  if (this.step == 3){
				$("#instructions-part3").hide();
				$("#instructions-part1").show();
				this.step = 1;
			} else {
				if (!$("input[name=checkquestion]:checked").val()) return;
				if ($("input[name=checkquestion]:checked").val() !== "too_short") {
					$("#instructions-part2").hide(); 
					exp.misread_instructions = (exp.misread_instructions || 0) + 1;
					this.step = exp.misread_instructions >= 2 ? 4 : 3;
					$("#instructions-part" + this.step).show();
					$("input[name=checkquestion]").prop("checked", false);
					if (this.step == 4) slides.thanks.start("comprehension_check_failed");
				} else {
					exp.misread_instructions = exp.misread_instructions === undefined ? 0 : exp.misread_instructions;;
		      exp.go(); //use exp.go() if and only if there is no "present" data.
				}
				
			}
			
			
    }
  });

  slides.test_instructions = slide({
    name : "test_instructions",
    button : function() {
      exp.go(); //use exp.go() if and only if there is no "present" data.
    }
  });
	
	slides.video_test = slide({
		name: "video_test",
		start: function() {
			$("#video_test-2").hide();
			window.setTimeout(function() {
				$("#test_player").trigger("play");
			}, 400);
			
			$("input[name=videoquestion]").click(function() {
				$("#video_test-button").attr("disabled", null);
			})
		},
		button: function() {
			if ($("input[name=videoquestion]:checked").val() !== "4") {
				$("#video_test-1").hide();
				$("#video_test-2").show();
				slides.thanks.start("audio_check_failed");
				
				
			} else {
				exp.go();
			}
		}
	});

  var present_handle_trial = function(stim) {
		
		this.step = 0;
		
		$(".err").hide();

		$("#post_trial-content").show();
		this.stim = stim;
		//$(".display_condition").html(stim.prompt);
    
		$("#post-canvas").css("background", "url('" + stim.image + "')");
		$("#sent_1").text(stim["sentences"][0][1]);
		$("#sent_2").text(stim["sentences"][1][1]);
		
        $("#post-button").prop("disabled", true);
        setup_attention_rating(stim, "post");

		var callback = function (event, ui) {
            // During slide, the widget still stores the PREVIOUS value.
            // Work in integer points to avoid floating-point budget errors.
            var other_points = 0;
            var current = this;
            $("#slider_1, #slider_2, #slider_3").each(function() {
                if (this !== current) other_points += Math.round($(this).slider("value") * 100);
            });
            var requested = Math.round(ui.value * 100);
            var points = Math.max(0, Math.min(requested, 100 - other_points));
            if (points !== requested) {
                $(this).slider("value", points / 100);
            }
            $("#" + this.id + "_val").val(points);
            update_trial_continue(stim, "post", (other_points + points) / 100);
            // Cancel the pending write when clamped, or jQuery UI overwrites
            // our correction with the original requested value after return.
            return points === requested;
		};
		$("#slider_1_val, #slider_2_val, #slider_3_val").val(0);
		utils.make_slider("#slider_1", callback);			
		utils.make_slider("#slider_2", callback);
		utils.make_slider("#slider_3", callback);
        update_trial_continue(stim, "post");
		
		$("#post_trial").fadeIn(700);
  };
	
	
	var button_trial = function() {
        if (!attention_complete(this.stim)) return;
        var total = $("#slider_1").slider("option", "value") + $("#slider_2").slider("option", "value") + $("#slider_3").slider("option", "value");
        if (total < .99) {
            $(".err").show();
        } else {
            this.log_responses();
            var t = this;
            $("#post_trial").fadeOut(300, function() {
                window.setTimeout(function() { _stream.apply(t); }, 700);
            });
        }
    };

	var log_response_trial = function() {
		var sent1 = this.stim.reverse_sent_order == 1 ? this.stim.sentences[1] : this.stim.sentences[0];
		var sent2 = this.stim.reverse_sent_order == 1 ? this.stim.sentences[0] : this.stim.sentences[1];
		
		
    exp.data_trials.push({
      "pair" : this.stim.pair,
      "reverse_sent_order" : this.stim.reverse_sent_order,
      "sentence1": sent1[1],
      "sentence2": sent2[1],
      "modal1" : sent1[0],
      "modal2" : sent2[0],
			"rating1" : this.stim.reverse_sent_order == 1 ? $("#slider_2").slider("option", "value") : $("#slider_1").slider("option", "value"),
			"rating2" : this.stim.reverse_sent_order == 1 ? $("#slider_1").slider("option", "value") : $("#slider_2").slider("option", "value"),
			"rating_other" : $("#slider_3").slider("option", "value"),
			"percentage_blue": this.stim.percentage_blue,
			"color": this.stim.color,
			"post_exposure": exp.post_exposure ? 1 : 0,
			"catch_trial": this.stim.catch_trial ? 1 : 0,
            "attention_rating": this.stim.attention_rating,
            "catch_trial_answer_correct": null
    });
	}

  slides.pre_trial = slide({
    name: "pre_trial",
    present: exp.pre_trials,
    present_handle: present_handle_trial,
    button : button_trial,
    log_responses : log_response_trial
  });
	
  slides.post_trial = slide({
    name: "post_trial",
    present: exp.post_trials,
    present_handle: present_handle_trial,
    button : button_trial,
    log_responses : log_response_trial
  });
	
  slides.exp_trial = slide({
    name: "exp_trial",
    present: exp.exp_trials,
    present_handle: function(stim) {
			
			this.step = 0;

			$("#exp_trial-content").show();
			
			this.stim = stim;
			exposure_video_finished = false;
			$("#exp-button").attr("disabled", "disabled");
			$("#exp-video-source-mp4").attr("src", "./stimuli/" + stim.video + ".mp4");
			$("#exp-video-source-ogg").attr("src", "./stimuli/" + stim.video + ".ogv");
			$("#exp-video").trigger("load");
			$("#exp-canvas").css({
				"background-image": "url('" + "./stimuli/" + stim.image +  "')"
			});
			
            setup_attention_rating(stim, "exp");

			$("#exp_trial").fadeIn(700, function() {
				window.setTimeout(function(){
					$("#exp-video").trigger("play");
				}, 400);
			});
			
			
    },
    button : function() {
        if (!exposure_video_finished || !attention_complete(this.stim)) return;
        this.stim.catch_trial = this.stim.catch_trial ? 1 : 0;
        // Likelihood ratings have no pass/fail criterion.
        this.stim.catch_trial_answer_correct = null;
        exp.data_exp_trials.push(_.extend({}, this.stim));
        var t = this;
        $("#exp_trial").fadeOut(300, function() {
            window.setTimeout(function() { _stream.apply(t); }, 700);
        });
    }

	  });
	





  slides.subj_info =  slide({
    name : "subj_info",
    submit : function(e){
      exp.subj_data = {
        language : $("#language").val(),
        asses : $('input[name="assess"]:checked').val() || null,
        comments : $("#comments").val()
      };
      exp.go(); //use exp.go() if and only if there is no "present" data.
    }
  });

  slides.thanks = slide({
    name : "thanks",
    start : function(failure_mode) {
      exp.data= {
          "failure_mode" : failure_mode || null,
          "trials" : exp.data_trials,
				  "exp_trials": exp.data_exp_trials,
          "catch_trials" : exp.catch_trials,
          "system" : exp.system,
          "condition" : exp.condition,
          "condition_id" : window.studyHost ? window.studyHost.conditionId : null,
          "speaker_condition" : SPEAKER_CONDITION,
				  "misread_instructions": exp.misread_instructions,
          "subject_information" : exp.subj_data,
          "prolific_id" : exp.prolific_id,
          "time_in_minutes" : (Date.now() - exp.startT)/60000
      };
      if (window.studyHost) {
        window.studyHost.submit(exp.data);
        return;
      }
      // Keep failure messages visible without the local MTurk debug dump.
      if ((failure_mode === "audio_check_failed" || failure_mode === "comprehension_check_failed")
          && (!turk.assignmentId || !turk.turkSubmitTo)) return;
      setTimeout(function() {turk.submit(exp.data);}, 1000);
    }
  });
  

  return slides;
}


  


/// init ///
function init() {
	exp.post_exposure = true;
  exp.condition = CONDITION;
  exp.exp_trials = build_exposure_trials(CONDITION); 
	exp.post_trials = _.shuffle(build_trials());
  exp.catch_trials = [];
  exp.system = {
      Browser : BrowserDetect.browser,
      OS : BrowserDetect.OS,
      screenH: screen.height,
      screenUH: exp.height,
      screenW: screen.width,
      screenUW: exp.width
    };
  //blocks of the experiment:
  exp.structure=["i0", "video_test", "instructions", "exp_trial", "test_instructions", "post_trial", 'subj_info', 'thanks'];

  exp.data_trials = [];
	exp.data_exp_trials = [];
  //make corresponding slides:
  exp.slides = make_slides(exp);

  exp.nQs = utils.get_exp_length(); //this does not work if there are stacks of stims (but does work for an experiment with this structure)
                    //relies on structure and slides being defined

  $('.slide').hide(); //hide everything

  //make sure turkers have accepted HIT (or you're not in mturk)
  $("#start_button").click(function() {
    exp.prolific_id = $("#prolific_id").val().trim();
    if (!exp.prolific_id) return;
    if (turk.previewMode) {
      $("#mustaccept").show();
    } else {
      $("#start_button").click(function() {$("#mustaccept").show();});
      exp.go();
    }
  });

 


  exp.go(); //show first slide
	
	imgs = [];
	
	for (var i = 0; i < exp.post_trials.length; i++) {
		imgs.push(exp.post_trials[i].image);
	}
	
	$("#exp-video").bind("ended", function() {
		if (_s.name !== "exp_trial") return;
        exposure_video_finished = true;
        if (_s.stim.catch_trial) $("#exp-slider").slider("enable");
        update_trial_continue(_s.stim, "exp");
		
	});
	
	preload(imgs);
  	
}
