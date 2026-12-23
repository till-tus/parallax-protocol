extends RefCounted

# Generated from the cue sheet by tools/dialogue.py.
enum Cue { SELECT, CHARM, STREAK, POWER, CRITICAL, SIGNAL, REVIVE, POWER_ALT, BOSS, PERFECT, STREAK_ALT, HIT }
enum Mission { LAUNCH, OBJECTIVE, CHECK_IN, FIRST_CIRCUIT, RESPONDING, SINGULARITY, VICTORY, CONTINUUM, LOST }
const LINES={
	"ayla": [
		"Give me three seconds. I'll make it four.",
		"Oh, that's going on the suit.",
		"Read you like a book!",
		"Slow down!",
		"Can't take another.",
		"Wait. Someone just waved back.",
		"I'm back. Keep moving!",
		"My turn!",
		"Big target. Small window.",
		"Right on time.",
		"Too late!",
		"Ah! My ribs!"
	],
	"ivo": [
		"You want a door? I'll make you one.",
		"Oh, I'm bolting this on.",
		"Ha! There they go!",
		"Heads down!",
		"Suit's torn!",
		"Hold on, crew. I'm coming through.",
		"Woo! Still got a pulse!",
		"Fire in the hole!",
		"How big's your fuel tank?",
		"Locked and loaded!",
		"Keep 'em coming!",
		"Ow! Damn it!"
	],
	"sora": [
		"My crew's still in there. Open the airlock.",
		"That'll hold.",
		"Who's next?",
		"Shields up!",
		"Armor's gone!",
		"I know that voice. Hold on.",
		"I'm up. Push forward!",
		"Try me!",
		"Eyes on me, big guy.",
		"Back on target.",
		"Stay down!",
		"I'm hit!"
	],
	"pax": [
		"I ran the numbers. They should run too.",
		"Mine, apparently.",
		"Lost count.",
		"Collapse!",
		"Hull critical.",
		"I recognize those voices.",
		"Reboot complete.",
		"Converge!",
		"You exceed the weight limit.",
		"Optimal.",
		"Subtracted.",
		"Fault detected."
	],
	"lumi": [
		"I need a live sample. Just one.",
		"Oh, that's a keeper.",
		"Ha. Beautiful.",
		"Freeze!",
		"Fingers going numb.",
		"Those are my lab lights. They're on!",
		"Still warm. Good.",
		"Ice up!",
		"How big's the freezer?",
		"Like clockwork.",
		"Next specimen?",
		"Ah! That stings!"
	],
	"niko": [
		"If it sparks, I can work with it.",
		"Fits like a glove.",
		"Ha! Chain reaction!",
		"Sic 'em!",
		"Suit's barely holding.",
		"Mess hall lights. Someone's home.",
		"Ha! That fixed it!",
		"Cover me, lass!",
		"I'll need a bigger wrench.",
		"Good contact!",
		"All wired up!",
		"Ah! That's hot!"
	],
	"vega": [
		"Hear that hum? That's my target.",
		"I like that sound.",
		"Ha! In the pocket!",
		"Back at you!",
		"Can't hear a thing!",
		"That's a heartbeat. I've got a heartbeat.",
		"I got my rhythm back!",
		"Rewind!",
		"You're loud. I'll fix that.",
		"On the beat!",
		"There's the echo!",
		"Ah! My ears!"
	],
	"mica": [
		"You called for backup? How many of me?",
		"Dibs!",
		"That one's mine too!",
		"Split up!",
		"I'm down to one life!",
		"That's our crew. Both of us heard it.",
		"Miss me? I'm back!",
		"Make it two!",
		"Bet I can take you solo.",
		"Beat you to it!",
		"Ha! Double or nothing!",
		"Ow! My tail!"
	],
	"control": [
		"Meridian here. The crew's trapped in a time loop.",
		"Close all five circuits. That's how we get them out.",
		"I've got your signal. Channel's yours.",
		"First circuit's live. Four to go.",
		"Wait. That's the crew. They're calling back!",
		"Last circuit. Inside the singularity. Bring them home.",
		"They're out. I've got everyone. You did it.",
		"Continuum is live. Hold that chamber.",
		"I've lost your signal. Pulling you back."
	]
}
