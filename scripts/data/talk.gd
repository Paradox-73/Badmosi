class_name Talk
## Conversations with the gang on campus, as a node graph. Writers add lines
## here without touching code.
##
## START: npc id -> [[node id, condition], ...]. The first whose condition holds opens the talk.
## NODES: node id -> {text, who (optional), effects (optional), next or options}
##   who: a Roster id, "me" (the character you play), or a plain name. Default: the npc talked to.
##   text: up to 3 lines (about 150 characters). "@key" reads LINES[key][npc].
##   effects: applied when the node opens (see apply()).
##   next: the node after this one; without next or options the talk ends.
##   options: 2 to 4 of {text, tone, effects, next, if}. tone is a TONES key.
##     Keep text + tone under 50 characters.
## SHARED: options added to every gang member's first node while their "if" holds,
##   for quests that need the whole gang. "{npc}" in keys stands for the npc talked to.
##
## Conditions ("if"), every key must hold:
##   "q.<quest>": state        "" (not started), "active", "done" or "failed"
##   "step.<quest>": n         the quest is active and on step n (0 is the first)
##   "avail": quest            the quest can be started (see Quests.available)
##   "f.<flag>": value         Game.flags[flag] == value (missing flags read false)
##   "min.<part>": n           good, helpful, fun, badmosi, bp or mood is at least n
##   "max.<part>": n           ... is below n
##   "only": [ids], "not": [ids]   which npcs the condition holds for
## Effects:
##   good, helpful, fun: meter shift    bp, hype, heal: amounts
##   flags: {name: value}               quest: {quest: state}
##   mood: n (how much this npc likes you; the friendliest fights beside you at HIGH HELPFUL)
##   item: an Items id given free       once: a flag name; the effects apply only the first time

const TONES := {"CHILL": "cyan", "HELP": "lime", "BADMOSI": "red", "SNARKY": "gold", "HYPE": "pink", "HONEST": "white"}

const VALORANT := ["ivan", "gupta", "modi", "nirbhay", "gary", "pratham", "bhavya", "sodhi", "gathik"]

const START := {
	"gupta": [["gupta.done", {"q.gupta_streak": "done"}], ["gupta.fail", {"q.gupta_streak": "failed"}],
		["gupta.report", {"step.gupta_streak": 1}], ["gupta.wait", {"q.gupta_streak": "active"}], ["gupta.hi", {}]],
	"betala": [["betala.done", {"q.betala_bald": "done"}], ["betala.report", {"step.betala_bald": 1}],
		["betala.wait", {"q.betala_bald": "active"}], ["betala.hi", {}]],
	"mittal": [["mittal.done", {"q.mittal_backout": "done"}], ["mittal.after", {"q.mittal_backout": "failed"}],
		["mittal.collect", {"step.mittal_backout": 2}], ["mittal.wait", {"q.mittal_backout": "active"}], ["mittal.hi", {}]],
	"sodhi": [["sodhi.done", {"q.sodhi_audience": "done"}], ["sodhi.fail", {"q.sodhi_audience": "failed"}],
		["sodhi.show", {"step.sodhi_audience": 1}], ["sodhi.wait", {"q.sodhi_audience": "active"}], ["sodhi.hi", {}]],
	"antala": [["antala.done", {"q.antala_posters": "done"}], ["antala.fail", {"q.antala_posters": "failed"}],
		["antala.wait", {"q.antala_posters": "active"}], ["antala.hi", {}]],
	"modi": [["modi.done", {"q.modi_envelope": "done"}], ["modi.fail", {"q.modi_envelope": "failed"}],
		["modi.wait", {"q.modi_envelope": "active"}], ["modi.hi", {"avail": "modi_envelope"}], ["modi.idle", {}]],
	"gary": [["gary.leak", {"avail": "gary_leak"}], ["gary.hi", {}]],
	"gathik": [["gathik.env", {"q.modi_envelope": "active"}], ["gathik.hi", {}]],
	"ivan": [["ivan.done", {"q.ivan_cover": "done"}], ["ivan.fail", {"q.ivan_cover": "failed"}],
		["ivan.wait", {"q.ivan_cover": "active"}], ["ivan.hi", {}]],
	"tyagi": [["tyagi.done", {"q.tyagi_shoot": "done"}], ["tyagi.wrap", {"step.tyagi_shoot": 1}],
		["tyagi.wait", {"q.tyagi_shoot": "active"}], ["tyagi.hi", {}]],
	"dhulli": [["dhulli.done", {"q.dhulli_poker": "done"}], ["dhulli.table", {"step.dhulli_poker": 1}],
		["dhulli.wait", {"q.dhulli_poker": "active"}], ["dhulli.hi", {}]],
	"aarpeet": [["aarpeet.done", {"q.aarpeet_stack": "done"}], ["aarpeet.report", {"step.aarpeet_stack": 1}],
		["aarpeet.wait", {"q.aarpeet_stack": "active"}], ["aarpeet.hi", {}]],
	"kaushal": [["kaushal.hi", {}]],
	"sachan": [["sachan.hi", {}]],
	"nikunj": [["nikunj.hi", {}]],
	"kanav": [["kanav.hi", {}]],
	"jayant": [["jayant.hi", {}]],
	"nirbhay": [["nirbhay.hi", {}]],
	"pratham": [["pratham.hi", {}]],
	"bhavya": [["bhavya.hi", {}]],
	"suryans": [["suryans.hi", {}]],
	"batra": [["batra.hi", {}]],
}

const NODES := {
	# GUPTA: never misses a class. Ramanujan.
	"gupta.hi": {"text": "OI. YOU KNOW WHAT PROXY IS? A CRUTCH. I'VE NEVER GIVEN ONE. NEVER TAKEN ONE. 100% ORGANIC ATTENDANCE.",
		"options": [
			{"text": "YOU TOOK ONE IN 2ND SEM. I SAW.", "tone": "SNARKY", "effects": {"fun": 4, "mood": -1}, "next": "gupta.lie"},
			{"text": "TEACH ME, SENSEI.", "tone": "HELP", "effects": {"helpful": 3, "mood": 1}, "next": "gupta.bet"},
			{"text": "COOL STORY. VALORANT LATER?", "tone": "CHILL", "effects": {"fun": 2}, "next": "gupta.valo"}]},
	"gupta.lie": {"text": "THAT WAS A... NETWORK ISSUE. ANYWAY. BET YOU CAN'T GO CLEAN EVEN FOR TWO CLUBS.", "next": "gupta.bet"},
	"gupta.valo": {"text": "AFTER 11 PM. ATTENDANCE FIRST, RANKED LATER. THAT'S THE GUPTA WAY."},
	"gupta.bet": {"text": "BEAT TWO CLUBS WITHOUT ONE SDC WARNING. DO IT AND I PAY 450 BP. FAIL AND I TELL PLACECOMM.",
		"options": [
			{"text": "DEAL. WATCH THE PORTAL.", "tone": "HYPE", "effects": {"quest": {"gupta_streak": "active"}}, "next": "gupta.go"},
			{"text": "MAKE IT 500 AND YOU'RE ON.", "tone": "BADMOSI", "effects": {"fun": 3, "quest": {"gupta_streak": "active"}}, "next": "gupta.haggle"},
			{"text": "TOO MUCH PRESSURE, BRO.", "tone": "CHILL", "next": "gupta.no"}]},
	"gupta.go": {"text": "THE PORTAL NEVER LIES. I REFRESH IT EVERY 4 MINUTES. GO."},
	"gupta.haggle": {"text": "450. I'M A PLACECOMM GUY, NOT A BANK. GO."},
	"gupta.no": {"text": "PRESSURE IS JUST ATTENDANCE YOU HAVEN'T EARNED YET."},
	"gupta.wait": {"text": "TWO CLUBS. ZERO SDC WARNINGS. I'M WATCHING THE PORTAL LIKE A HAWK WITH A LAPTOP."},
	"gupta.report": {"text": "TWO CLUBS, CLEAN SHEET? SHOW ME THE PORTAL.",
		"options": [
			{"text": "PORTAL IS GREEN. PAY UP.", "tone": "HONEST", "effects": {"good": 3, "flags": {"gupta.shown": true}}, "next": "gupta.paid"},
			{"text": "PAY DOUBLE OR I SAY YOU NAP IN CLASS.", "tone": "BADMOSI", "effects": {"fun": 5, "good": -5, "flags": {"gupta.shown": true}}, "next": "gupta.paid2"}]},
	"gupta.paid": {"text": "RESPECT. HERE. DON'T SPEND IT ON CHAI. OKAY, SPEND IT ON CHAI."},
	"gupta.paid2": {"text": "BLACKMAIL? FROM YOU? ...FINE. SAME AMOUNT THOUGH. I ONLY NAPPED ONCE."},
	"gupta.done": {"text": "100% ATTENDANCE, ZERO PROXY. I'M PUTTING YOU ON MY LINKEDIN AS A REFERENCE.",
		"options": [
			{"text": "NEXT TIME, PROXY ME FOR VALORANT.", "tone": "SNARKY", "effects": {"fun": 2}},
			{"text": "TEACH THE FRESHERS YOUR WAYS.", "tone": "HELP", "effects": {"once": "gupta.freshers", "helpful": 3, "good": 2}}]},
	"gupta.fail": {"text": "AN SDC WARNING? BHAI. I HAD MONEY ON YOU. ACTUAL MONEY.",
		"options": [
			{"text": "I MESSED UP. SORRY.", "tone": "HONEST", "effects": {"once": "gupta.sorry", "good": 3, "mood": 1}},
			{"text": "YOUR BET, YOUR PROBLEM.", "tone": "SNARKY", "effects": {"once": "gupta.snub", "fun": 3, "mood": -2}}]},

	# BETALA: born on the beat, gave the barber his fame. MPH, by the SAC room.
	"betala.hi": {"text": "FEEL THAT BREEZE? THAT'S THE BETALA CUT. ZERO HAIR, ZERO DRAG, ZERO REGRETS.",
		"options": [
			{"text": "IT'S A MOVEMENT. I CAN FEEL IT.", "tone": "HYPE", "effects": {"fun": 3, "mood": 1}, "next": "betala.pitch"},
			{"text": "YOUR HEAD IS BLINDING THE GUARDS.", "tone": "SNARKY", "effects": {"fun": 4}, "next": "betala.shine"},
			{"text": "BRO, THAT WAS A BARBER ACCIDENT.", "tone": "HONEST", "effects": {"good": 2, "mood": -1}, "next": "betala.deny"}]},
	"betala.shine": {"text": "EXACTLY. TACTICAL SHINE. NOW LISTEN.", "next": "betala.pitch"},
	"betala.deny": {"text": "IT WAS DESTINY WITH A TRIMMER. GET OUT OF MY BREEZE."},
	"betala.pitch": {"text": "CONVINCE THREE OF THE GANG TO GET THE CUT. DEBSOC RULES: YOU NEED ARGUMENTS, NOT JUST VIBES.",
		"options": [
			{"text": "BALD SQUAD. LET'S GO.", "tone": "BADMOSI", "effects": {"fun": 2, "quest": {"betala_bald": "active"}}, "next": "betala.go"},
			{"text": "I'LL ASK NICELY. FOR SCIENCE.", "tone": "HELP", "effects": {"helpful": 2, "quest": {"betala_bald": "active"}}, "next": "betala.go"},
			{"text": "MAYBE NEXT SEM.", "tone": "CHILL", "next": "betala.later"}]},
	"betala.go": {"text": "THE BARBER IS AT THE TRACK CORNER BELOW THE HOSTEL. TELL THEM BETALA SENT YOU."},
	"betala.later": {"text": "NEXT SEM I'LL BE A MOVEMENT. YOU'LL BE A FOLLOWER."},
	"betala.wait": {"text": "HOW MANY HEADS SO FAR? I CAN'T COUNT ON YOU. I CAN ONLY COUNT HEADS."},
	"betala.report": {"text": "THREE? THREE SHINY HEADS? I'M TEARING UP. THE SAC WILL HEAR OF THIS.",
		"options": [
			{"text": "THE MOVEMENT IS REAL.", "tone": "HYPE", "effects": {"fun": 3, "flags": {"betala.told": true}}, "next": "betala.paid"},
			{"text": "THEY THINK IT'S A DARE.", "tone": "SNARKY", "effects": {"fun": 2, "flags": {"betala.told": true}}, "next": "betala.paid"}]},
	"betala.paid": {"text": "DARE, MOVEMENT, SAME THING. TAKE THIS. BUY WAX."},
	"betala.done": {"text": "THE BREEZE IS STRONG TODAY. THANKS TO YOU."},

	# MITTAL: counts every pixel. Promises, then pulls a Kunal ka backout. Bhaskara courtyard.
	"mittal.hi": {"text": "POKER NIGHT SNACKS? I'LL COVER IT. FULL ON. NO BACKOUT THIS TIME. PROMISE.",
		"options": [
			{"text": "YOU SAID THAT LAST TIME. AND BEFORE.", "tone": "SNARKY", "effects": {"fun": 3, "flags": {"mittal.promised": true}, "quest": {"mittal_backout": "active"}}, "next": "mittal.swear"},
			{"text": "GREAT, I'LL TELL DHULLI YOU'RE IN.", "tone": "HELP", "effects": {"helpful": 3, "flags": {"mittal.promised": true}, "quest": {"mittal_backout": "active"}}, "next": "mittal.swear"},
			{"text": "SURE, KUNAL. SURE.", "tone": "CHILL", "effects": {"fun": 2}, "next": "mittal.kunal"}]},
	"mittal.swear": {"text": "THIS TIME IS DIFFERENT. PINKY PROMISE. WIN A CLUB, THEN COME COLLECT THE SNACK MONEY."},
	"mittal.kunal": {"text": "WHO IS KUNAL? I'M MITTAL. KUNAL IS... A STATE OF MIND."},
	"mittal.wait": {"text": "WIN A CLUB FIRST. I'M ARRANGING THE SNACKS. DEFINITELY. 100%."},
	"mittal.collect": {"text": "ABOUT THE SNACKS... MY UPI IS DOWN. AND MY PHONE. AND MY WILL TO PAY.",
		"options": [
			{"text": "NO WORRIES BRO, NEXT TIME.", "tone": "CHILL", "effects": {"good": 2, "fun": -3, "quest": {"mittal_backout": "failed"}}, "next": "mittal.backout"},
			{"text": "I VOICE-NOTED YOUR PROMISE.", "tone": "SNARKY", "effects": {"fun": 4, "bp": 400, "flags": {"mittal.paid": true}}, "next": "mittal.pay"},
			{"text": "SPLIT IT 50-50 WITH ME?", "tone": "HELP", "effects": {"helpful": 6, "bp": 200, "mood": 2, "flags": {"mittal.paid": true}}, "next": "mittal.split"},
			{"text": "PAY OR CHAYCHITRA HEARS OF THE CHAI FUND.", "tone": "BADMOSI", "effects": {"good": -4, "fun": 4, "bp": 400, "flags": {"mittal.paid": true}}, "next": "mittal.pay"}]},
	"mittal.backout": {"text": "KUNAL KA BACKOUT. CLASSIC. THANKS FOR UNDERSTANDING, YOU'RE A REAL ONE."},
	"mittal.pay": {"text": "...FINE. 400 BP. DELETE THAT. PLEASE. MY REPUTATION HAS ONE PIXEL LEFT."},
	"mittal.split": {"text": "DEAL. 200 BP FROM ME. YOU'RE BETTER THAN KUNAL. KUNAL WOULD HAVE BACKED OUT."},
	"mittal.after": {"text": "HEY! POKER NIGHT? I'LL TOTALLY COVER THE SNACKS. PROMISE.",
		"options": [
			{"text": "KUNAL.", "tone": "SNARKY", "effects": {"once": "mittal.kunal2", "fun": 2}},
			{"text": "IT'S OKAY. I'LL BRING THEM.", "tone": "HELP", "effects": {"once": "mittal.bring", "helpful": 2, "mood": 1}}]},
	"mittal.done": {"text": "SNACKS COVERED. FIRST TIME IN HISTORY. SOMEONE FRAME THIS."},

	# SODHI: cartwheels into everything. Bhaskara canteen.
	"sodhi.hi": {"text": "WATCH THIS. NO WAIT, DON'T. NEW CARTWHEEL. I NEED A REAL AUDIENCE. THREE PEOPLE MINIMUM.",
		"options": [
			{"text": "I'LL GET YOU A CROWD!", "tone": "HYPE", "effects": {"fun": 3, "quest": {"sodhi_audience": "active"}}, "next": "sodhi.go"},
			{"text": "IT'S JUST A CARTWHEEL, SODHI.", "tone": "SNARKY", "effects": {"fun": 2, "mood": -1}, "next": "sodhi.hurt"},
			{"text": "DO IT FOR ME, BRO.", "tone": "CHILL", "effects": {"helpful": 1}, "next": "sodhi.solo"}]},
	"sodhi.hurt": {"text": "JUST?! IT'S A CARTWHEEL WITH A HALF TWIST THAT LANDS IN THE DOSA QUEUE.",
		"options": [
			{"text": "OKAY OKAY, I'LL FIND PEOPLE.", "tone": "HELP", "effects": {"helpful": 2, "quest": {"sodhi_audience": "active"}}, "next": "sodhi.go"},
			{"text": "STILL A CARTWHEEL.", "tone": "SNARKY", "effects": {"fun": 2}}]},
	"sodhi.solo": {"text": "AN AUDIENCE OF ONE? THAT'S A REHEARSAL. BRING THREE."},
	"sodhi.go": {"text": "THREE MINUTES BEFORE MY HAMSTRINGS COOL DOWN. GO GO GO."},
	"sodhi.wait": {"text": "HOW MANY? ONE? TWO? MY HAMSTRINGS ARE COUNTING DOWN."},
	"sodhi.show": {"text": "THEY CAME! OKAY. DEEP BREATH. TELL ME WHEN.",
		"options": [
			{"text": "GO! FULL SEND!", "tone": "HYPE", "effects": {"fun": 4, "flags": {"sodhi.shown": true}}, "next": "sodhi.wheel"},
			{"text": "WAIT TILL THE GUARDS LOOK.", "tone": "BADMOSI", "effects": {"fun": 7, "good": -3, "flags": {"sodhi.shown": true}}, "next": "sodhi.wheel2"}]},
	"sodhi.wheel": {"text": "*CARTWHEEL* *HALF TWIST* *LANDS IN THE DOSA QUEUE* NAILED IT. ANNA GAVE ME A FREE DOSA."},
	"sodhi.wheel2": {"text": "*CARTWHEELS RIGHT PAST SECURITY* THEY CLAPPED. SECURITY ACTUALLY CLAPPED."},
	"sodhi.fail": {"text": "TOO LATE. HAMSTRINGS COLD. CAREER OVER. TILL TOMORROW."},
	"sodhi.done": {"text": "VIRAL ON THE BATCH GROUP. 14 STICKERS. I'M BASICALLY FAMOUS."},

	# ANTALA: one big swing, BrandComm. By the main gate.
	"antala.hi": {"text": "BRANDCOMM NEEDS FEST POSTERS UP. SECURITY PEELS THEM IN SECONDS. I NEED FAST HANDS AND NO SHAME.",
		"options": [
			{"text": "GIVE ME THE POSTERS.", "tone": "HYPE", "effects": {"quest": {"antala_posters": "active"}}, "next": "antala.go"},
			{"text": "PUT MY FACE ON THEM AND I'M IN.", "tone": "BADMOSI", "effects": {"fun": 4, "good": -2, "quest": {"antala_posters": "active"}}, "next": "antala.face"},
			{"text": "ISN'T POSTERING BANNED NOW?", "tone": "HONEST", "effects": {"good": 3}, "next": "antala.rules"}]},
	"antala.rules": {"text": "EVERYTHING IS BANNED NOW. THAT'S WHY IT'S CALLED BRANDING.",
		"options": [
			{"text": "FAIR. HAND THEM OVER.", "tone": "HYPE", "effects": {"quest": {"antala_posters": "active"}}, "next": "antala.go"},
			{"text": "I'LL WATCH FROM A SAFE DISTANCE.", "tone": "CHILL"}]},
	"antala.go": {"text": "FOUNTAIN LAWN, THE BIG TREE, THE COURTYARD. TWO MINUTES. IF SECURITY CATCHES YOU, THEY TAKE THEM ALL."},
	"antala.face": {"text": "DONE. YOUR FACE, MY FONT. FOUNTAIN LAWN, BIG TREE, COURTYARD. TWO MINUTES. DON'T GET CAUGHT."},
	"antala.wait": {"text": "POSTERS DON'T STICK THEMSELVES. CLOCK'S RUNNING."},
	"antala.done": {"text": "ENGAGEMENT IS UP 400%. THE ADMIN SAW IT. THE ADMIN IS FURIOUS. PERFECT."},
	"antala.fail": {"text": "SECURITY GOT THE POSTERS. AND YOU. BRANDING IS PAIN."},

	# MODI: knows a guy for everything. MPH 8-Bit corner.
	"modi.hi": {"text": "PSST. I KNOW A GUY. THE GUY NEEDS AN ENVELOPE. YOU LOOK LIKE AN ENVELOPE PERSON.",
		"options": [
			{"text": "WHERE DOES IT GO?", "tone": "HELP", "effects": {"helpful": 3, "quest": {"modi_envelope": "active"}}, "next": "modi.go"},
			{"text": "IS IT LEGAL?", "tone": "SNARKY", "effects": {"fun": 2}, "next": "modi.legal"},
			{"text": "WHAT'S IN IT FOR ME?", "tone": "CHILL", "next": "modi.deal"}]},
	"modi.legal": {"text": "IT'S PAPER. PAPER IS LEGAL. MOSTLY. TAKE IT TO GATHIK AT RAMANUJAN.",
		"options": [
			{"text": "FINE. SEALED, I GET IT.", "tone": "HELP", "effects": {"helpful": 2, "quest": {"modi_envelope": "active"}}, "next": "modi.go"},
			{"text": "I DON'T CARRY MYSTERY PAPER.", "tone": "HONEST", "effects": {"good": 3}, "next": "modi.no"}]},
	"modi.deal": {"text": "300 BP AND MY UNDYING LOYALTY. LOYALTY SOLD SEPARATELY.",
		"options": [
			{"text": "300 WORKS. HAND IT OVER.", "tone": "HELP", "effects": {"quest": {"modi_envelope": "active"}}, "next": "modi.go"},
			{"text": "LOYALTY FIRST, THEN WE TALK.", "tone": "SNARKY", "effects": {"fun": 2}}]},
	"modi.go": {"text": "GATHIK, RAMANUJAN. SEALED. DO NOT OPEN IT. 300 BP WHEN IT ARRIVES. MY GUY TELLS ME EVERYTHING."},
	"modi.no": {"text": "YOUR LOSS. MY GUY'S LOSS. MOSTLY MY GUY'S."},
	"modi.wait": {"text": "GATHIK. RAMANUJAN. SEALED. WHY ARE YOU STILL HERE?"},
	"modi.done": {"text": "MY GUY IS HAPPY. WHEN MY GUY IS HAPPY, I AM HAPPY. 8-BIT WILL WRITE A HEADLINE."},
	"modi.fail": {"text": "YOU SOLD IT TO GARY?! THOSE WERE MY POKER IOUS. NOW PLACECOMM KNOWS I OWE EVERYONE.",
		"options": [
			{"text": "SORRY, MODI. THAT WAS LOW.", "tone": "HONEST", "effects": {"once": "modi.sorry", "good": 3, "mood": 1}},
			{"text": "PAY YOUR DEBTS THEN.", "tone": "SNARKY", "effects": {"once": "modi.snub", "fun": 3, "mood": -2}}]},
	"modi.idle": {"text": "I KNOW A GUY. TODAY THE GUY IS BUSY. TOMORROW THE GUY IS ALSO BUSY."},

	# GARY: can't be touched. Placecomm. Ramanujan.
	"gary.hi": {"text": "CAN'T BE TOUCHED. NOT BY GUARDS, NOT BY DEADLINES, NOT BY HR.",
		"options": [
			{"text": "HR TOUCHED YOUR RESUME THOUGH.", "tone": "SNARKY", "effects": {"fun": 4, "mood": -1}, "next": "gary.ouch"},
			{"text": "WANT A MOCK INTERVIEW?", "tone": "HELP", "effects": {"helpful": 3, "mood": 1}, "next": "gary.mock"},
			{"text": "VALORANT LATER?", "tone": "CHILL", "effects": {"fun": 2}, "next": "gary.valo"}]},
	"gary.ouch": {"text": "THE INTERNSHIP IS 'ON HOLD'. NOT REJECTED. ON HOLD. FOR 7 MONTHS."},
	"gary.mock": {"text": "TELL ME ABOUT YOURSELF. ...YOU'RE HIRED. AS MY VALORANT DUO.", "effects": {"once": "gary.mock", "hype": 2}},
	"gary.valo": {"text": "ALWAYS. I DODGE BULLETS LIKE I DODGE 8 AM CLASSES."},
	"gary.leak": {"text": "THAT ENVELOPE. MODI'S. IT'S THE PLACEMENT TEST, ISN'T IT? GIVE IT TO ME. 500 BP.",
		"options": [
			{"text": "500? IT'S YOURS.", "tone": "BADMOSI", "effects": {"flags": {"gary.got": true}, "quest": {"gary_leak": "active"}}, "next": "gary.got"},
			{"text": "IT'S MODI'S. NOT FOR SALE.", "tone": "HONEST", "effects": {"once": "gary.refused", "good": 5, "mood": -1}, "next": "gary.respect"},
			{"text": "PLACECOMM WANTS LEAKS? DESPERATE.", "tone": "SNARKY", "effects": {"fun": 3}, "next": "gary.snark"}]},
	"gary.snark": {"text": "DESPERATE IS A STRONG WORD. I PREFER 'PREPARED'. 500 BP. LAST OFFER.",
		"options": [
			{"text": "FINE. TAKE IT.", "tone": "BADMOSI", "effects": {"flags": {"gary.got": true}, "quest": {"gary_leak": "active"}}, "next": "gary.got"},
			{"text": "STILL NOT YOURS.", "tone": "HONEST", "effects": {"once": "gary.refused", "good": 3}}]},
	"gary.got": {"text": "*RIPS IT OPEN* ...POKER IOUS? MODI OWES EVERYONE ON CAMPUS? THIS IS BETTER THAN THE TEST."},
	"gary.respect": {"text": "UGH. INTEGRITY. FINE. CAN'T BE TOUCHED, CAN'T BE BRIBED. RESPECT."},

	# GATHIK: hype man. Ramanujan.
	"gathik.hi": {"text": "LET'S GOOOO! WHAT ARE WE HYPING TODAY? YOU? YOU! LET'S GOOOO!",
		"options": [
			{"text": "HYPE ME UP FOR THE NEXT CLUB!", "tone": "HYPE", "effects": {"fun": 2}, "next": "gathik.hype"},
			{"text": "DO YOU EVER RUN OUT OF BATTERY?", "tone": "SNARKY", "effects": {"fun": 2}, "next": "gathik.battery"},
			{"text": "HYPE THE FRESHERS INSTEAD.", "tone": "HELP", "effects": {"once": "gathik.freshers", "helpful": 4, "good": 2, "mood": 1}, "next": "gathik.freshers"}]},
	"gathik.hype": {"text": "YOU ARE THE MAIN CHARACTER! THE ADMIN IS AN NPC! GO GO GO!", "effects": {"once": "gathik.hype", "hype": 4}},
	"gathik.battery": {"text": "SLOWMO MODE IS HOW I SLEEP. FOUR HOURS. FULL CHARGE. LET'S GOOO."},
	"gathik.freshers": {"text": "FRESHERS! YOU MATTER! ATTENDANCE MATTERS! ...THEY CLAPPED. NICE."},
	"gathik.env": {"text": "THE ENVELOPE! MODI'S GUY IS... ME. I'M THE GUY. LET'S GOOO.",
		"options": [
			{"text": "SIGNED, SEALED, DELIVERED.", "tone": "HELP", "effects": {"helpful": 2, "flags": {"gathik.envelope": true}}, "next": "gathik.thanks"},
			{"text": "YOU'RE THE GUY? MODI SAID 'A GUY'.", "tone": "SNARKY", "effects": {"fun": 3, "flags": {"gathik.envelope": true}}, "next": "gathik.thanks"}]},
	"gathik.thanks": {"text": "HYPE MAN BY DAY, GUY BY NIGHT. IT'S QUIZSOC TIEBREAKERS. TELL MODI IT'S DONE."},

	# IVAN: hits first, asks later. Behind the basketball court.
	"ivan.hi": {"text": "SHH. SMOKE BREAK. SECURITY DOES ROUNDS HERE. KEEP THEM BUSY FOR A MINUTE?",
		"options": [
			{"text": "I'LL RUN DISTRACTION.", "tone": "HELP", "effects": {"helpful": 3, "quest": {"ivan_cover": "active"}}, "next": "ivan.go"},
			{"text": "ONLY IF I GET HALF THE BREAK.", "tone": "BADMOSI", "effects": {"fun": 3, "good": -3, "quest": {"ivan_cover": "active"}}, "next": "ivan.go2"},
			{"text": "THOSE WILL KILL YOU, BRO.", "tone": "HONEST", "effects": {"good": 4, "mood": -1}, "next": "ivan.honest"}]},
	"ivan.go": {"text": "DON'T GET CAUGHT FOR 60 SECONDS. IF THEY CATCH YOU, THEY CHECK HERE NEXT."},
	"ivan.go2": {"text": "HALF A BREAK. DEAL. 60 SECONDS, NO CATCHES."},
	"ivan.honest": {"text": "THE ADMIN WILL GET ME FIRST. ANYWAY, IT'S MOSTLY CHAI-FLAVOURED AIR."},
	"ivan.wait": {"text": "STILL HERE? GO BE LOUD SOMEWHERE ELSE!"},
	"ivan.done": {"text": "BEST BREAK OF THE SEM. I OWE YOU. NEXT FIGHT, I HIT THE CLUB HEAD FIRST. FOR YOU."},
	"ivan.fail": {"text": "THEY FOUND ME. HALF A BREAK WASTED. AND A FINE. HITS FIRST, GETS CAUGHT FIRST."},

	# TYAGI: a wall with a hoodie. Filmdiv. Auditorium.
	"tyagi.hi": {"text": "FILMDIV SHORT FILM. I NEED A TRACKING SHOT: SOMEONE RUNNING ONE FULL LAP OF THE JOGGING TRACK.",
		"options": [
			{"text": "I'M YOUR LEAD ACTOR.", "tone": "HYPE", "effects": {"fun": 2, "quest": {"tyagi_shoot": "active"}}, "next": "tyagi.go"},
			{"text": "WHAT'S THE FILM ABOUT?", "tone": "SNARKY", "next": "tyagi.plot"},
			{"text": "USE A STUNT DOUBLE?", "tone": "CHILL", "effects": {"fun": 1}, "next": "tyagi.double"}]},
	"tyagi.plot": {"text": "A STUDENT RUNS FROM HIS PROBLEMS. LITERALLY. ONE KILOMETRE. IT'S A METAPHOR.",
		"options": [
			{"text": "DEEP. I'M IN.", "tone": "HYPE", "effects": {"quest": {"tyagi_shoot": "active"}}, "next": "tyagi.go"},
			{"text": "SOUNDS LIKE CARDIO.", "tone": "SNARKY", "effects": {"fun": 2}}]},
	"tyagi.double": {"text": "YOU ARE THE STUNT DOUBLE. THE ACTOR IS ASLEEP IN V121."},
	"tyagi.go": {"text": "TOUCH EVERY TRACK POST AND COME BACK TO THE GATE. RUN LIKE THE ADMIN IS CHASING YOU. IT MIGHT BE."},
	"tyagi.wait": {"text": "ONE FULL LAP. THE CAMERA IS ROLLING. THE CAMERA IS MY PHONE. IT'S AT 4%."},
	"tyagi.wrap": {"text": "THAT'S A WRAP! YOUR FORM WAS TERRIBLE. PERFECT FOR THE FILM.",
		"options": [
			{"text": "PUT ME IN THE CREDITS.", "tone": "HYPE", "effects": {"fun": 3, "flags": {"tyagi.wrapped": true}}, "next": "tyagi.credits"},
			{"text": "NEED ANOTHER TAKE?", "tone": "HELP", "effects": {"helpful": 3, "flags": {"tyagi.wrapped": true}}, "next": "tyagi.take"}]},
	"tyagi.credits": {"text": "LEAD ACTOR, STUNTS AND CATERING. YOU BROUGHT NO FOOD, BUT STILL."},
	"tyagi.take": {"text": "NO. GOD, NO. ONE-TAKE WONDER. GO."},
	"tyagi.done": {"text": "FESTIVAL ENTRY: DONE. CATEGORY: SHORT, SWEATY, SINCERE."},

	# DHULLI: finds BP everywhere. Poker night at Bhaskara.
	"dhulli.hi": {"text": "POKER NIGHT AT BHASKARA. 200 BP BUY-IN. CHIPS ARE MESS COUPONS. STAKES ARE PRIDE.",
		"options": [
			{"text": "DEAL ME IN. (200 BP)", "tone": "BADMOSI", "if": {"min.bp": 200}, "effects": {"bp": -200, "fun": 2, "quest": {"dhulli_poker": "active"}}, "next": "dhulli.in"},
			{"text": "YOUR DECK HAS FIVE ACES.", "tone": "SNARKY", "effects": {"fun": 3}, "next": "dhulli.aces"},
			{"text": "LATER. I'M BROKE.", "tone": "CHILL", "next": "dhulli.broke"}]},
	"dhulli.in": {"text": "WIN A CLUB TO WARM UP YOUR HANDS. THE TABLE OPENS AFTER."},
	"dhulli.aces": {"text": "SIX. BUT WHO'S COUNTING? MITTAL. MITTAL IS COUNTING."},
	"dhulli.broke": {"text": "BROKE IS A MINDSET. ALSO A BANK BALANCE. COME BACK WITH 200."},
	"dhulli.wait": {"text": "TABLE OPENS AFTER YOU WIN A CLUB. I'M SHUFFLING. SLOWLY. SUSPICIOUSLY."},
	"dhulli.table": {"text": "RIVER CARD. POT IS 900 BP. MODI IS SWEATING. SODHI IS DOING A CARTWHEEL UNDER THE TABLE.",
		"options": [
			{"text": "ALL IN. STRAIGHT FACE.", "tone": "BADMOSI", "if": {"min.fun": 60}, "effects": {"fun": 3, "bp": 900, "flags": {"dhulli.played": true}}, "next": "dhulli.win"},
			{"text": "ALL IN. STRAIGHT FACE.", "tone": "BADMOSI", "if": {"max.fun": 60}, "effects": {"fun": 3, "flags": {"dhulli.played": true}}, "next": "dhulli.lose"},
			{"text": "PLAY IT SAFE.", "tone": "CHILL", "effects": {"bp": 350, "flags": {"dhulli.played": true}}, "next": "dhulli.safe"},
			{"text": "LET SODHI WIN. HE NEEDS IT.", "tone": "HELP", "effects": {"helpful": 8, "bp": 150, "flags": {"dhulli.played": true, "mood.sodhi": 3}}, "next": "dhulli.kind"}]},
	"dhulli.win": {"text": "THEY FOLDED! ALL OF THEM! YOUR FUN AURA IS ILLEGAL. 900 BP. (FUN 60+ WINS THIS HAND.)"},
	"dhulli.lose": {"text": "MODI HAD A FLUSH. YOUR POKER FACE NEEDS MORE FUN IN ITS LIFE. (FUN 60+ WINS THIS HAND.)"},
	"dhulli.safe": {"text": "SMALL WIN. 350 BP. BORING, BUT YOUR BANK ACCOUNT SAYS THANK YOU."},
	"dhulli.kind": {"text": "SODHI CRIED. THEN CARTWHEELED. HE GAVE YOU 150 BP AND HIS ETERNAL LOYALTY."},
	"dhulli.done": {"text": "TABLE'S CLOSED. THE MESS WANTS ITS COUPONS BACK. I'M NOT GIVING THEM."},

	# AARPEET: always in a hurry. Valorant. Visvesvaraya hostel.
	"aarpeet.hi": {"text": "BHAI QUICK QUICK. 5-STACK TONIGHT. I HAVE ME. I NEED FOUR. WHO PLAYS VALORANT ON THIS CAMPUS?",
		"options": [
			{"text": "I'LL ROUND THEM UP.", "tone": "HYPE", "effects": {"quest": {"aarpeet_stack": "active"}}, "next": "aarpeet.go"},
			{"text": "WHY IS EVERYTHING QUICK WITH YOU?", "tone": "SNARKY", "effects": {"fun": 2}, "next": "aarpeet.quick"},
			{"text": "DON'T YOU HAVE A LAB TOMORROW?", "tone": "HONEST", "effects": {"good": 3}, "next": "aarpeet.lab"}]},
	"aarpeet.quick": {"text": "BECAUSE THE SEM IS QUICK. LIFE IS QUICK. QUICK, FIND FOUR PLAYERS.",
		"options": [
			{"text": "ON IT. QUICK QUICK.", "tone": "HYPE", "effects": {"quest": {"aarpeet_stack": "active"}}, "next": "aarpeet.go"},
			{"text": "SLOW DOWN, BRO.", "tone": "CHILL", "effects": {"good": 1}}]},
	"aarpeet.lab": {"text": "LAB IS AT 2 PM. RANKED IS AT 2 AM. DIFFERENT 2S."},
	"aarpeet.go": {"text": "FIND FOUR VALORANT PLAYERS. HOSTEL, GROUND, MPH, ANYWHERE. ASK THEM. QUICK QUICK."},
	"aarpeet.wait": {"text": "HOW MANY? FOUR? NO? QUICK QUICK."},
	"aarpeet.report": {"text": "FULL STACK? LET'S GOOO. I'M INSTALLING THE UPDATE. ALL 40 GB.",
		"options": [
			{"text": "SEE YOU AT 2 AM.", "tone": "HYPE", "effects": {"fun": 3, "flags": {"aarpeet.queued": true}}, "next": "aarpeet.gg"},
			{"text": "I'LL BRING CHAI FOR THE SQUAD.", "tone": "HELP", "effects": {"helpful": 4, "flags": {"aarpeet.queued": true}}, "next": "aarpeet.gg"}]},
	"aarpeet.gg": {"text": "GG IN ADVANCE. QUICK QUICK."},
	"aarpeet.done": {"text": "WE LOST 13-0. BEST NIGHT OF MY LIFE. SAME TIME TOMORROW?"},

	# KAUSHAL: quick hands. Fountain lawn.
	"kaushal.hi": {"text": "QUICK HANDS, BRO. I CAN PEEL A BANANA IN 0.4 SECONDS. ASK ME HOW.",
		"options": [
			{"text": "HOW?", "tone": "SNARKY", "effects": {"fun": 2}, "next": "kaushal.how"},
			{"text": "TEACH ME. I'M SLOW AT MINIGAMES.", "tone": "HELP", "effects": {"helpful": 2, "mood": 1}, "next": "kaushal.teach"},
			{"text": "PICK THE GUARD'S POCKET THEN.", "tone": "BADMOSI", "effects": {"good": -4, "fun": 4}, "next": "kaushal.pick"}]},
	"kaushal.how": {"text": "I DON'T KNOW. THAT'S WHY IT'S A GIFT. HERE, 50 BP. I PICKED IT UP. QUICKLY.", "effects": {"once": "kaushal.how", "bp": 50}},
	"kaushal.teach": {"text": "RULE ONE: DON'T BLINK. RULE TWO: SEE RULE ONE.", "effects": {"once": "kaushal.teach", "hype": 2}},
	"kaushal.pick": {"text": "*0.4 SECONDS LATER* HIS WALLET HAD 1 BP AND A CROCIN. KEEP IT.", "effects": {"once": "kaushal.pick", "bp": 1}},

	# SACHAN: endless patience. Almost. By the big tree.
	"sachan.hi": {"text": "I AM CALM. I AM VERY CALM. THE ADMIN CANCELLED OUR FEST SLOT AND I AM VERY, VERY CALM.",
		"options": [
			{"text": "DEEP BREATHS. CHAI?", "tone": "CHILL", "effects": {"helpful": 2, "mood": 1}, "next": "sachan.chai"},
			{"text": "THE ADMIN CALLED YOUR SLOT 'MID'.", "tone": "BADMOSI", "effects": {"fun": 4, "good": -2, "mood": -1}, "next": "sachan.rage"},
			{"text": "LET'S GET IT BACK. TOGETHER.", "tone": "HELP", "effects": {"helpful": 3, "good": 2}, "next": "sachan.together"}]},
	"sachan.chai": {"text": "...CHAI. YES. YOU'RE A GOOD SOUL. HAVE ONE ON ME.", "effects": {"once": "sachan.chai", "item": "chai"}},
	"sachan.rage": {"text": "*THE DHAIRYA METER EMPTIES* I'M GOING TO THE ADMIN OFFICE. WITH A STAPLER."},
	"sachan.together": {"text": "TOGETHER. FREE THE CLUBS, FREE THE SLOT. I'M CALM AGAIN. MOSTLY."},

	# NIKUNJ: tops every quiz. By the gym.
	"nikunj.hi": {"text": "QUICK QUIZ. HOW MANY SENIORS ARE IN THE GYM BENCH QUEUE? WRONG ANSWERS GET PUSH-UPS.",
		"options": [
			{"text": "14. IT'S ON THE DOOR.", "tone": "SNARKY", "effects": {"fun": 3}, "next": "nikunj.right"},
			{"text": "NO IDEA, HONESTLY.", "tone": "HONEST", "effects": {"good": 2}, "next": "nikunj.push"},
			{"text": "WANT ME TO SPOT YOU?", "tone": "HELP", "effects": {"helpful": 3, "mood": 1}, "next": "nikunj.spot"}]},
	"nikunj.right": {"text": "CORRECT, BUT YOU READ IT. THAT'S CHEATING. QUIZSOC WOULD BE PROUD. 80 BP.", "effects": {"once": "nikunj.right", "bp": 80}},
	"nikunj.push": {"text": "TEN PUSH-UPS. OKAY, FIVE. OKAY, JUST STAND THERE AND THINK ABOUT IT."},
	"nikunj.spot": {"text": "THE BENCH IS TAKEN TILL NEXT SEM. BUT THANKS. POKER NIGHT, YOU'RE ON MY TEAM."},

	# KANAV: the plan guy. MPH 8-Bit corner.
	"kanav.hi": {"text": "I HAVE A PLAN. STEP ONE: FREE THE CLUBS. STEP TWO: BROWNIES. STEP THREE: I FORGOT STEP THREE.",
		"options": [
			{"text": "STEP THREE IS CORNER HOUSE.", "tone": "HYPE", "effects": {"fun": 3, "mood": 1}, "next": "kanav.ch"},
			{"text": "WRITE IT DOWN THIS TIME.", "tone": "HELP", "effects": {"helpful": 2}, "next": "kanav.write"},
			{"text": "YOUR PLANS ALWAYS END IN BROWNIES.", "tone": "SNARKY", "effects": {"fun": 3}, "next": "kanav.snark"}]},
	"kanav.ch": {"text": "YES! CORNER HOUSE! DEATH BY CHOCOLATE FOR EVERYONE. YOU GET IT. YOU ALWAYS GET IT."},
	"kanav.write": {"text": "GOOD IDEA. 8-BIT WILL PRINT IT. HERE, A BROWNIE FOR THE PLANNING COMMITTEE.", "effects": {"once": "kanav.brownie", "item": "brownie"}},
	"kanav.snark": {"text": "AND HAVE THEY EVER FAILED? ...DON'T ANSWER THAT."},

	# JAYANT: zero to hype. MPH, by the Vinci room.
	"jayant.hi": {"text": "VINCI IS PAINTING A MURAL OF THE ADMIN. AS A POTATO. I'M ON THE HYPE COMMITTEE.",
		"options": [
			{"text": "MAKE IT A BALD POTATO.", "tone": "HYPE", "effects": {"fun": 4}, "next": "jayant.bald"},
			{"text": "THE ADMIN WILL FINE YOU.", "tone": "HONEST", "effects": {"good": 3}, "next": "jayant.fine"},
			{"text": "NEED PAINT? HERE'S 50 BP.", "tone": "HELP", "if": {"min.bp": 50}, "effects": {"once": "jayant.paint", "bp": -50, "helpful": 5, "mood": 2}, "next": "jayant.thanks"}]},
	"jayant.bald": {"text": "BETALA WILL SUE. WORTH IT.", "effects": {"once": "jayant.bald", "hype": 3}},
	"jayant.fine": {"text": "FINE ME? I'LL PAINT THE FINE. INTO THE MURAL. AS A SMALLER POTATO."},
	"jayant.thanks": {"text": "50 BP OF PURE ART. YOUR FACE GOES IN THE CORNER. SMALL, BUT THERE."},

	# NIRBHAY: opens a black hole. Chaychitra. Auditorium.
	"nirbhay.hi": {"text": "CHAYCHITRA RULE: NO CONVERSATION WITHOUT CHAI. *HANDS YOU A CUTTING*", "effects": {"once": "nirbhay.chai", "item": "chai"},
		"options": [
			{"text": "CUTTING CHAI SOLVES EVERYTHING.", "tone": "CHILL", "effects": {"fun": 2, "good": 1}, "next": "nirbhay.chill"},
			{"text": "IS THE BLACK HOLE YOUR SLEEP CYCLE?", "tone": "SNARKY", "effects": {"fun": 4, "mood": -1}, "next": "nirbhay.sleep"},
			{"text": "SAVE SOME FOR PARVAAZ PRACTICE.", "tone": "HELP", "effects": {"helpful": 3, "mood": 1}, "next": "nirbhay.help"}]},
	"nirbhay.chill": {"text": "EXCEPT THE ADMIN. FOR THE ADMIN I HAVE A BLACK HOLE. ALSO MADE OF CHAI."},
	"nirbhay.sleep": {"text": "BOTH SWALLOW EVERYTHING. BOTH START AT 4 AM."},
	"nirbhay.help": {"text": "ALREADY DID. A FLASK, HIDDEN IN THE AUDITORIUM LIGHTS. DON'T TELL TYAGI."},

	# PRATHAM: first in, last out. Valorant. Visvesvaraya hostel.
	"pratham.hi": {"text": "FIRST IN THE MESS, LAST OUT OF RANKED. I HAVE NOT SEEN SUNLIGHT SINCE MIDSEMS.",
		"options": [
			{"text": "COME TO THE LAWN. GET SOME SUN.", "tone": "HELP", "effects": {"helpful": 3, "good": 2, "mood": 1}, "next": "pratham.sun"},
			{"text": "WHAT RANK THOUGH?", "tone": "SNARKY", "effects": {"fun": 3}, "next": "pratham.rank"},
			{"text": "SKIP CLASS. CLIMB RANKED.", "tone": "BADMOSI", "effects": {"good": -4, "fun": 4}, "next": "pratham.skip"}]},
	"pratham.sun": {"text": "SUN IS A BUFF? ...ONE MINUTE OF SUN. THEN BACK TO RANKED. HERE, HAVE MY SPARE PUFF.", "effects": {"once": "pratham.puff", "item": "veg_puff"}},
	"pratham.rank": {"text": "SILVER 2. BUT A VERY CONFIDENT SILVER 2."},
	"pratham.skip": {"text": "RANKED IS ETERNAL. ...WAIT, ATTENDANCE IS ACTUAL HEALTH NOW? WHO DECIDED THAT?"},

	# BHAVYA: one more scroll. Valorant. Visvesvaraya hostel.
	"bhavya.hi": {"text": "ONE SEC. ONE SEC. *SCROLLS* OKAY, WHAT. NO WAIT. ONE MORE REEL.",
		"options": [
			{"text": "PUT IT DOWN, SCROLL KING.", "tone": "SNARKY", "effects": {"fun": 3}, "next": "bhavya.down"},
			{"text": "SEND ME THE GOOD ONES LATER.", "tone": "HELP", "effects": {"helpful": 2, "mood": 1}, "next": "bhavya.send"},
			{"text": "*SCROLL WITH BHAVYA*", "tone": "CHILL", "effects": {"fun": 4, "good": -2}, "next": "bhavya.scroll"}]},
	"bhavya.down": {"text": "PUT IT... DOWN? LIKE ON A TABLE? WEIRD FLEX, BUT OKAY."},
	"bhavya.send": {"text": "SENT YOU 47. WATCH THEM IN ORDER. THERE WILL BE A QUIZ."},
	"bhavya.scroll": {"text": "...20 MINUTES PASS. A GUARD WALKS BY. HE IS ALSO SCROLLING. TRUCE."},

	# SURYANS: sunny, sharp, on time. Fountain lawn.
	"suryans.hi": {"text": "GOOD MORNING! IT'S 3 PM, BUT I SAY IT ANYWAY. ON TIME FOR EVERYTHING. EXCEPT MORNINGS.",
		"options": [
			{"text": "GOOD MORNING, SUNSHINE.", "tone": "CHILL", "effects": {"fun": 2, "good": 1}, "next": "suryans.gm"},
			{"text": "NEED A WAKE-UP CALL TOMORROW?", "tone": "HELP", "effects": {"helpful": 3, "mood": 1}, "next": "suryans.call"},
			{"text": "YOU SLEPT THROUGH THE FIRE DRILL.", "tone": "SNARKY", "effects": {"fun": 3}, "next": "suryans.drill"}]},
	"suryans.gm": {"text": "SEE? IT'S CONTAGIOUS. BY 6 PM THE WHOLE CAMPUS WILL BE SAYING IT."},
	"suryans.call": {"text": "SET IT FOR 7. NO, 8. NO, 11. I'LL SEND YOU A FORM."},
	"suryans.drill": {"text": "THE FIRE DRILL WAS ON TIME. I WASN'T. DIFFERENT THINGS."},

	# BATRA: Impulse dance club. MPH, by the Impulse room.
	"batra.hi": {"text": "IMPULSE PRACTICE IS AT 10. THE ADMIN BANNED MUSIC, SO WE DANCE TO THE AC HUM.",
		"options": [
			{"text": "SHOW ME A MOVE!", "tone": "HYPE", "effects": {"fun": 4}, "next": "batra.move"},
			{"text": "I'LL HUM THE BEAT FOR YOU.", "tone": "HELP", "effects": {"helpful": 3, "mood": 1}, "next": "batra.hum"},
			{"text": "THE AC HUMS IN 3/4.", "tone": "SNARKY", "effects": {"fun": 2}, "next": "batra.waltz"}]},
	"batra.move": {"text": "*DOES THE AC HUM SHUFFLE* THAT ONE'S CALLED THE 'CIRCULAR 404'."},
	"batra.hum": {"text": "OFF-BEAT. COMPLETELY OFF-BEAT. I LOVE IT. YOU'RE IN THE BACK ROW."},
	"batra.waltz": {"text": "THEN IT'S A WALTZ. IMPULSE DOES WALTZ NOW. TELL NO ONE."},

	# Replies to SHARED options. The npc talked to answers with LINES.
	"~bald": {"text": "@bald", "effects": {"fun": 2, "flags": {"bald.{npc}": true}}},
	"~bald_no": {"text": "@bald_no"},
	"~aud": {"text": "@aud", "effects": {"helpful": 1, "flags": {"aud.{npc}": true}}},
	"~valo": {"text": "@valo", "effects": {"fun": 1, "flags": {"valo.{npc}": true}}},
}

const SHARED := [
	{"text": "BETALA SAYS GO BALD. YOU IN?", "tone": "BADMOSI", "next": "~bald",
		"if": {"step.betala_bald": 0, "f.bald.{npc}": false, "not": ["betala", "gary", "antala"]}},
	{"text": "BETALA SAYS GO BALD. YOU IN?", "tone": "BADMOSI", "next": "~bald_no",
		"if": {"step.betala_bald": 0, "only": ["gary", "antala"]}},
	{"text": "SODHI'S CARTWHEELING AT BHASKARA. COME!", "tone": "HYPE", "next": "~aud",
		"if": {"step.sodhi_audience": 0, "f.aud.{npc}": false, "not": ["sodhi"]}},
	{"text": "AARPEET'S 5-STACK TONIGHT. YOU IN?", "tone": "HYPE", "next": "~valo",
		"if": {"step.aarpeet_stack": 0, "f.valo.{npc}": false, "only": VALORANT}},
]

const LEAVE := {"text": "NEVER MIND. CATCH YOU LATER.", "tone": "CHILL"}

const LINES := {
	"bald": {"_": "...FOR THE MEME? FINE. BOOKING THE BARBER. TELL BETALA HE OWES ME A CAP.",
		"gupta": "BALD MEANS NO BAD HAIR DAYS. NO BAD HAIR DAYS MEANS 100% ATTENDANCE. LOGICAL. I'M IN.",
		"modi": "I KNOW A GUY. THE GUY IS THE BARBER. 20% OFF. I'M IN.",
		"sodhi": "LESS HAIR, FASTER CARTWHEELS. AERODYNAMICS. DONE.",
		"kanav": "IT WASN'T IN THE PLAN. NOW IT IS. STEP FOUR: BALD.",
		"nirbhay": "A SHINY HEAD REFLECTS LIGHT. A BLACK HOLE ABSORBS IT. BALANCE. I'M IN."},
	"bald_no": {"_": "NO. NEVER. ASK SOMEONE ELSE.",
		"gary": "MY HAIR IS MY PLACEMENT STRATEGY. NOBODY TOUCHES THE HAIR.",
		"antala": "THE HAIR IS THE BRAND. YOU DON'T REBRAND A WINNER."},
	"aud": {"_": "A CARTWHEEL? AT BHASKARA? I'M ALREADY WALKING.",
		"mittal": "I'LL COME. I'LL DEFINITELY COME. ...OKAY I'M ACTUALLY COMING. DON'T LOOK AT ME LIKE THAT.",
		"tyagi": "I'LL BRING THE PHONE. IT'S AT 3% NOW. ONE SHOT ONLY.",
		"gathik": "LET'S GOOOO! I'LL HYPE THE LANDING!"},
	"valo": {"_": "5-STACK? I'LL BE THERE. TELL AARPEET TO STOP SAYING QUICK.",
		"pratham": "I NEVER LEFT THE LOBBY. I'M ALREADY THERE.",
		"bhavya": "IN. LET ME FINISH THIS REEL. AND THIS ONE. OKAY, IN.",
		"sodhi": "ONLY IF I CAN CARTWHEEL IN THE SPAWN.",
		"gary": "THEY CAN'T TOUCH ME IN GAME EITHER. IN."},
}


# ---------------------------------------------------------------- reading the graph

## The node a talk with npc opens on.
static func start_node(npc: String) -> String:
	for pair in START.get(npc, []):
		if ok(pair[1], npc):
			return pair[0]
	return ""


## The page for a node: {who, text, look}.
static func page(id: String, npc: String) -> Dictionary:
	var n: Dictionary = NODES.get(id, {})
	var who: String = n.get("who", npc)
	var text: String = n.get("text", "")
	if text.begins_with("@"):
		var l: Dictionary = LINES.get(text.substr(1), {})
		text = l.get(npc, l.get("_", ""))
	var pg := {"text": text}
	if who == "me":
		pg.who = Game.char_name()
		pg.look = Game.pix_look()
	elif Roster.DATA.has(who):
		pg.who = Roster.get_char(who).name
		pg.look = Roster.get_char(who).look
	else:
		pg.who = who
	return pg


## The options shown on a node: its own that pass their "if", and on the first
## node of a talk the SHARED ones too. At most 4.
static func options(id: String, npc: String) -> Array:
	var out := []
	if id == start_node(npc):
		for o in SHARED:
			if ok(o.get("if", {}), npc):
				out.append(o)
	var own: Array = NODES.get(id, {}).get("options", [])
	if own.is_empty() and not out.is_empty():
		own = [LEAVE]   # a shared question on a plain line: the player can still walk away
	for o in own:
		if ok(o.get("if", {}), npc):
			out.append(o)
	return out.slice(0, 4)


static func ok(cond: Dictionary, npc: String) -> bool:
	for raw in cond:
		var k: String = str(raw).replace("{npc}", npc)
		var v = cond[raw]
		if k == "only":
			if not npc in v:
				return false
		elif k == "not":
			if npc in v:
				return false
		elif k == "avail":
			if not Quests.available(v):
				return false
		elif k.begins_with("q."):
			if Quests.state(k.substr(2)) != v:
				return false
		elif k.begins_with("step."):
			var q := k.substr(5)
			if Quests.state(q) != "active" or Quests.step(q) != int(v):
				return false
		elif k.begins_with("f."):
			if Game.flags.get(k.substr(2), false) != v:
				return false
		elif k.begins_with("min.") or k.begins_with("max."):
			var have := _amount(k.substr(4), npc)
			if (have < int(v)) if k.begins_with("min.") else (have >= int(v)):
				return false
		else:
			push_error("talk: unknown condition " + k)
			return false
	return true


static func _amount(part: String, npc: String) -> int:
	match part:
		"bp": return Game.bp
		"mood": return int(Game.flags.get("mood." + npc, 0))
		"badmosi": return Game.badmosi()
	return int(Game.meter.get(part, 0))


## Applies effects (see the top of this file) for a talk with npc.
static func apply(e: Dictionary, npc: String) -> void:
	if e.has("once"):
		if Game.flags.get(e.once, false):
			return
		Game.flags[e.once] = true
	var why: String = Roster.get_char(npc).name if Roster.DATA.has(npc) else ""
	for part in ["good", "helpful", "fun"]:
		if e.has(part):
			Game.shift_meter(part, int(e[part]), why)
	if e.has("bp"):
		Game.add_bp(int(e.bp))
	if e.has("hype"):
		Game.add_hype(int(e.hype))
	if e.has("heal"):
		Game.heal(float(e.heal))
	if e.has("mood"):
		Game.flags["mood." + npc] = int(Game.flags.get("mood." + npc, 0)) + int(e.mood)
	for k in e.get("flags", {}):
		Game.flags[str(k).replace("{npc}", npc)] = e.flags[k]
	if e.has("item"):
		Game.gift(e.item)
	for q in e.get("quest", {}):
		Quests.set_state(q, e.quest[q])
	Quests.update()


## Opens a node: applies its effects. Returns its id.
static func enter(npc: String, id: String) -> String:
	apply(NODES.get(id, {}).get("effects", {}), npc)
	return id


## The player picks option i of opts, the options shown on node id. Applies the
## option's effects and opens the next node. Returns the next node id ("" ends
## the talk) and the analytics props sent.
static func choose(npc: String, id: String, opts: Array, i: int) -> Dictionary:
	var o: Dictionary = opts[i]
	var before: Dictionary = Game.meter.duplicate()
	apply(o.get("effects", {}), npc)
	var nxt: String = o.get("next", "")
	if nxt != "":
		enter(npc, nxt)
	var props := {"npc": npc, "node": id, "choice": i, "tone": o.tone,
		"good": int(Game.meter.good) - int(before.good), "helpful": int(Game.meter.helpful) - int(before.helpful),
		"fun": int(Game.meter.fun) - int(before.fun)}
	Analytics.track("dialogue_choice", props)
	Game.save_run()
	return {"next": nxt, "props": props}
